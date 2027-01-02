import 'package:change_case/change_case.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_utils.dart';

/// Naming algorithms for generated Dart code.
///
/// Stateless: the claimed-file-name set passed as `usedFileNames` is owned
/// by the caller (`NameManager` in production).
class NameGenerator() {
  static const _modelSuffix = 'Model';
  static const _responseSuffix = 'Response';
  static const _operationSuffix = 'Operation';
  static const _apiSuffix = 'Api';
  static const _requestBodySuffix = 'RequestBody';

  /// File systems allow 255 bytes, including the `.dart` extension.
  static const _maxFileNameLength = 250;

  /// Derives the generated file name for [className].
  ///
  /// `$` prefixes would otherwise leave a private-looking leading `_`;
  /// digit-leading names keep it because of the `file_names` lint.
  static String fileNameForClass(String className) {
    final snake = className.toSnakeCase();
    final stripped = snake.replaceFirst(RegExp('^_+'), '');
    final name = stripped.isEmpty || RegExp(r'^\d').hasMatch(stripped)
        ? snake
        : stripped;
    if (name.length <= _maxFileNameLength) return '$name.dart';

    final hash = _stableHash(name);
    final start = name.substring(0, _maxFileNameLength - hash.length - 1);
    return '${start}_$hash.dart';
  }

  /// 32-bit FNV-1a, because `String.hashCode` may differ between Dart versions.
  static String _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// Uniqueness is tracked on the derived file name, not the class name:
  /// class names differing only in `$` (e.g. `$User` vs `$$User`) map to
  /// the same file and would silently overwrite each other.
  static bool _isTaken(String name, Set<String> usedFileNames) =>
      usedFileNames.contains(fileNameForClass(name));

  static void _claim(String name, Set<String> usedFileNames) =>
      usedFileNames.add(fileNameForClass(name));

  /// Generates a unique class name for a model.
  ///
  /// Names are generated with the following priority:
  /// 1. Model's explicit name if available
  /// 2. Model type-based name for primitive models
  /// 3. Combined context path components
  /// 4. 'Anonymous' as fallback
  /// Generates a unique variant name for composite models
  /// (OneOf, AnyOf, AllOf).
  ///
  /// This method handles the specific naming requirements for variant classes
  /// within composite models, ensuring proper uniqueness tracking.
  String generateVariantName(
    String parentClassName,
    Model model,
    String? discriminatorValue,
    Set<String> usedFileNames,
  ) {
    if (model is NamedModel && model.name != null && model.name!.isNotEmpty) {
      // No keyword check needed: variant names are always combined with
      // a parent prefix (e.g., 'ResultError'), making them safe.
      final sanitizedName = _sanitizeName(model.name!);
      final variantName = '$parentClassName$sanitizedName';
      return _makeUnique(variantName, '', usedFileNames);
    }

    final rawName = discriminatorValue ?? _generateDiscriminatorName(model);
    final variantName = '$parentClassName${_toClassNamePart(rawName)}';
    return _makeUnique(variantName, '', usedFileNames);
  }

  String generateModelName(Model model, Set<String> usedFileNames) {
    String? name;
    if (model is NamedModel) {
      name = model.nameOverride ?? model.name;
    }

    String baseName;
    if (name == null || name.isEmpty) {
      final typeBasedName = _getPrimitiveModelName(model);
      if (typeBasedName != null) {
        baseName = typeBasedName;
      } else {
        baseName = _generateBaseName(name: name, context: model.context);
      }
    } else {
      baseName = ensureValidClassName(
        _generateBaseName(name: name, context: model.context),
      );
    }

    if (name == null || name.isEmpty) {
      final typeSuffix = switch (model) {
        AllOfModel() => 'AllOf',
        OneOfModel() => 'OneOf',
        AnyOfModel() => 'AnyOf',
        PrimitiveModel() => '',
        _ => 'Model',
      };

      if (typeSuffix.isNotEmpty && !baseName.endsWith(typeSuffix)) {
        baseName = '$baseName$typeSuffix';
      }
      return _makeUnique(baseName, _modelSuffix, usedFileNames);
    } else {
      return _makeUniqueWithTypeSuffix(baseName, _modelSuffix, usedFileNames);
    }
  }

  String generateObjectName({
    required String? name,
    required Context context,
    required Set<String> usedFileNames,
  }) {
    var baseName = _generateBaseName(name: name, context: context);
    if (name == null || name.isEmpty) {
      if (!baseName.endsWith(_modelSuffix)) baseName += _modelSuffix;
      return _makeUnique(baseName, _modelSuffix, usedFileNames);
    }
    baseName = ensureValidClassName(baseName);
    return _makeUniqueWithTypeSuffix(baseName, _modelSuffix, usedFileNames);
  }

  /// Get a type-based name for primitive models
  String? _getPrimitiveModelName(Model model) => switch (model) {
    StringModel() => 'String',
    IntegerModel() => 'Int',
    BooleanModel() => 'Bool',
    NumberModel() => 'Number',
    DateModel() => 'Date',
    DateTimeModel() => 'DateTime',
    DoubleModel() => 'Double',
    DecimalModel() => 'Decimal',
    UriModel() => 'Uri',
    _ => null,
  };

  /// Generates a meaningful discriminator name based on the model type.
  ///
  /// This method is used by composite models (OneOf, AllOf, AnyOf) to generate
  /// meaningful discriminator names for their variants when no explicit
  /// discriminator value is provided.
  ///
  /// Examples:
  /// - StringModel → 'string'
  /// - AllOfModel → 'allOf'
  /// - ClassModel with name 'User' → 'User'
  /// - ClassModel without name → 'class'
  /// - ClassModel without name for the branch `required: [email]` → 'Email'
  /// - Model with alias → uses alias name or recurses to wrapped model
  String _generateDiscriminatorName(Model model) => switch (model) {
    AliasModel(:final name?) => _sanitizeName(name),
    AliasModel(:final model) => _generateDiscriminatorName(model),
    StringModel() => 'string',
    IntegerModel() => 'int',
    BooleanModel() => 'bool',
    NumberModel() => 'number',
    DateModel() => 'date',
    DateTimeModel() => 'dateTime',
    DoubleModel() => 'double',
    DecimalModel() => 'decimal',
    UriModel() => 'uri',
    AllOfModel() => model.name ?? 'allOf',
    AnyOfModel() => model.name ?? 'anyOf',
    OneOfModel() => model.name ?? 'oneOf',
    ClassModel() => model.name ?? _requiredBranchName(model) ?? 'class',
    EnumModel() => model.name ?? 'enum',
    BinaryModel() => 'binary',
    Base64Model() => 'base64',
    ListModel() => 'list',
    TupleModel() => 'tuple',
    _ => 'unknown',
  };

  /// The context of a union branch that only lists required names ends with
  /// those names.
  String? _requiredBranchName(ClassModel model) {
    final path = model.context.path;
    final union = path.lastIndexOf('oneOf');
    if (union == -1 || union == path.length - 1) return null;
    return path
        .skip(union + 1)
        .map((part) => _sanitizeName(part, isPathComponent: true))
        .join();
  }

  /// Generates a unique response class name from a Response object.
  ///
  /// Names are generated with the following priority:
  /// 1. Response's explicit name if available
  /// 2. Combined context path components
  /// 3. 'Anonymous' as fallback
  String generateResponseName(Response response, Set<String> usedFileNames) {
    final rawBaseName = _generateBaseName(
      name: response.name,
      context: response.context,
    );

    // Only apply keyword check when the response has an explicit name
    final baseName = response.name != null && response.name!.isNotEmpty
        ? ensureValidClassName(rawBaseName)
        : rawBaseName;

    // Only add Response suffix for anonymous responses
    if (response.name == null || (response.name?.isEmpty ?? false)) {
      return _makeUnique(baseName, _responseSuffix, usedFileNames);
    } else {
      return _makeUniqueWithTypeSuffix(
        baseName,
        _responseSuffix,
        usedFileNames,
      );
    }
  }

  /// Generates a unique name for an operation.
  ///
  /// Names are generated with the following priority:
  /// 1. Operation's nameOverride if available
  /// 2. Operation's operationId if available
  /// 3. Combined context path components
  /// 4. 'Anonymous' as fallback
  String generateOperationName(Operation operation, Set<String> usedFileNames) {
    final name = operation.nameOverride ?? operation.operationId;
    final baseName = ensureValidClassName(
      _generateBaseName(name: name, context: operation.context),
    );
    return _makeUniqueWithTypeSuffix(baseName, _operationSuffix, usedFileNames);
  }

  /// Generates a unique API class name for a tag.
  String generateTagName(Tag tag, Set<String> usedFileNames) {
    final name = tag.nameOverride ?? tag.name;
    final baseName = ensureValidClassName(_sanitizeName(name));
    final nameWithSuffix = '$baseName$_apiSuffix';

    if (!_isTaken(nameWithSuffix, usedFileNames)) {
      _claim(nameWithSuffix, usedFileNames);
      return nameWithSuffix;
    }

    return _addNumberSuffix(nameWithSuffix, usedFileNames);
  }

  /// Generates a unique request body class name.
  ///
  /// Names are generated with the following priority:
  /// 1. Request body's explicit name if available
  /// 2. Combined context path components
  /// 3. 'Anonymous' as fallback
  ///
  /// For request bodies with multiple content types, this will generate
  /// a base class name and subclass names for each content type.
  /// Returns a record with the base name and a map of content types
  /// to subclass names.
  (String baseName, Map<String, String> subclassNames) generateRequestBodyNames(
    RequestBody requestBody,
    Set<String> usedFileNames,
  ) {
    final baseName = _generateBaseName(
      name: requestBody.name,
      context: requestBody.context,
    );

    // Only add RequestBody suffix for anonymous request bodies
    final uniqueBaseName =
        requestBody.name == null || (requestBody.name?.isEmpty ?? false)
        ? _makeUnique(baseName, _requestBodySuffix, usedFileNames)
        : _makeUniqueWithTypeSuffix(
            ensureValidClassName(baseName),
            _requestBodySuffix,
            usedFileNames,
          );

    final subclassNames = <String, String>{};
    if (requestBody is RequestBodyObject && requestBody.contentCount > 1) {
      for (final content in requestBody.resolvedContent) {
        final suffix = _toClassNamePart(
          content.rawContentType.split('/').lastOrNull ?? 'Default',
        );
        final subclassBaseName = '$uniqueBaseName$suffix';
        subclassNames[content.rawContentType] = _makeUnique(
          subclassBaseName,
          '',
          usedFileNames,
        );
      }
    }

    return (uniqueBaseName, subclassNames);
  }

  /// Generates a unique response wrapper base class name and subclass names
  /// for each response status.
  ///
  /// Returns a record with the base name and a map of ResponseStatus keys
  /// to subclass names.
  (String baseName, Map<ResponseStatus, String> subclassNames)
  generateResponseWrapperNames(
    String operationName,
    Map<ResponseStatus, Response> responses,
    Set<String> usedFileNames,
  ) {
    String statusSuffix(ResponseStatus status) {
      if (status is ExplicitResponseStatus) {
        return status.statusCode.toString();
      } else if (status is DefaultResponseStatus) {
        return 'Default';
      } else if (status is RangeResponseStatus) {
        final min = status.min;
        final max = status.max;
        if (min % 100 == 0 && max == min + 99) {
          return '${min ~/ 100}XX';
        }
        return '${min}To$max';
      }
      return 'Unknown';
    }

    final baseName = _makeUniqueWithTypeSuffix(
      '${operationName}Response',
      'Wrapper',
      usedFileNames,
    );

    final subclassNames = <ResponseStatus, String>{};
    for (final entry in responses.entries) {
      final status = entry.key;
      final statusSuffixStr = statusSuffix(status);
      final subclassName = '$baseName$statusSuffixStr';
      subclassNames[status] = _makeUnique(subclassName, '', usedFileNames);
    }
    return (baseName, subclassNames);
  }

  /// Generates a unique implementation name for a response body.
  ///
  /// The name is based on the base response name and the content type.
  /// For example, a response named "UserResponse" with content type
  /// "application/json" would generate "UserResponseJson".
  ///
  /// If multiple responses have the same content type, numbers are appended
  /// to make the names unique.
  String generateResponseImplementationName(
    String baseName,
    ResponseBody body,
    Set<String> usedFileNames,
  ) {
    final contentType = body.rawContentType.split('/').lastOrNull;
    if (contentType == null) {
      return _makeUnique(baseName, '', usedFileNames);
    }

    // Preserve version suffixes from content types like application/json+v2.
    final parts = contentType.split('+');
    final baseContentType = parts.first;
    final version = parts.length > 1 ? parts.last : null;

    final suffix = _toClassNamePart(baseContentType);
    final versionSuffix = version != null ? _toClassNamePart(version) : '';
    final fullSuffix = '$suffix$versionSuffix';

    return _makeUnique(baseName, fullSuffix, usedFileNames);
  }

  String _toClassNamePart(String value) =>
      value.toPascalCase().replaceAll(RegExp(r'[^\w$]'), '');

  /// Generates a base name using the following priority:
  /// 1. Explicit name if available
  /// 2. Combined context path components
  /// 3. 'Anonymous' as fallback
  String _generateBaseName({required String? name, required Context context}) {
    if (name != null && name.isNotEmpty) {
      return _sanitizeName(name);
    }

    final path = context.path;
    if (path.isEmpty) {
      return 'Anonymous';
    }

    // Filter path components.
    final filteredPath = _removeOpenApiPrefixes(path);
    if (filteredPath.isEmpty) {
      return 'Anonymous';
    }

    final joined = filteredPath
        .map((part) => _sanitizeName(part, isPathComponent: true))
        .join();

    return RegExp(r'^\d').hasMatch(joined) ? '\$$joined' : joined;
  }

  /// Removes OpenAPI-specific prefixes from a context path
  List<String> _removeOpenApiPrefixes(List<String> path) {
    if (path.isEmpty) {
      return path;
    }

    if (path.first == 'paths') {
      return path.skip(1).toList();
    }

    if (path.length >= 2 && path[0] == 'components') {
      final secondComponent = path[1];
      if ([
        'schemas',
        'requestBodies',
        'responses',
        'parameters',
        'headers',
        'pathItems',
      ].contains(secondComponent)) {
        return path.skip(2).toList();
      }
    }

    return path;
  }

  /// Sanitizes a name for use as a Dart class name.
  ///
  /// Examples:
  /// - 'my_class_name' → 'MyClassName'
  /// - '_my_class_name' → 'MyClassName'
  /// - 'hello_world_test' → 'HelloWorldTest'
  /// - 'Model23' → 'Model23'
  /// - '2Model' → 'Model' (for full names)
  /// - '200' → '200' (for context path components)
  /// - '2_Model12String33' → 'Model12String33' (for full names)
  /// - 'X-Rate-Limit' → 'RateLimit' (for headers with X prefix)
  String _sanitizeName(String name, {bool isPathComponent = false}) {
    var inputName = name;
    if (inputName.startsWith('X-') || inputName.startsWith('x-')) {
      inputName = inputName.substring(2);
    }

    var cleaned = inputName.replaceAll('-', '_').replaceAll('.', '_');
    cleaned = cleaned.replaceAll(RegExp(r'[^\w$]'), '');
    cleaned = cleaned.replaceFirst(RegExp('^_+'), '');

    if (isPathComponent && RegExp(r'^\d+$').hasMatch(cleaned)) {
      return cleaned;
    }

    if (isPathComponent && cleaned.startsWith('x_')) {
      cleaned = cleaned.substring(2);
    }

    cleaned = cleaned
        .split(RegExp(r'[_\s]+'))
        .map((part) {
          var p = part;
          if (!isPathComponent) {
            p = p.replaceFirst(RegExp(r'^\d+'), '');
          }
          if (p.isEmpty) return '';

          // Extract $ characters before toPascalCase (which strips them)
          final dollars = p.replaceAll(RegExp(r'[^$]'), '');
          final partWithoutDollars = p.replaceAll(r'$', '');

          if (partWithoutDollars.isEmpty) {
            return dollars;
          }

          return dollars + partWithoutDollars.toPascalCase();
        })
        .where((part) => part.isNotEmpty)
        .join();

    if (!isPathComponent && RegExp(r'^\d').hasMatch(cleaned)) {
      cleaned = cleaned.replaceFirst(RegExp(r'^\d+'), '');
    }

    if (cleaned.isEmpty) {
      cleaned = 'Anonymous';
    }

    return cleaned;
  }

  /// Makes a name unique by first trying to add the given suffix,
  /// then appending appropriate type-specific suffix for
  /// conflicts, then numeric suffixes.
  ///
  /// Example with Model suffix: [User, User, User]
  /// → [User, UserModel, UserModel2]
  /// Example with Response suffix: [User, User]
  /// → [User, UserResponse, UserResponse2]
  String _makeUnique(String name, String suffix, Set<String> usedFileNames) {
    if (suffix.isEmpty) {
      if (!_isTaken(name, usedFileNames)) {
        _claim(name, usedFileNames);
        return name;
      }

      final nameWithModel = name.endsWith(_modelSuffix)
          ? name
          : '$name$_modelSuffix';
      if (!_isTaken(nameWithModel, usedFileNames)) {
        _claim(nameWithModel, usedFileNames);
        return nameWithModel;
      }

      return _addNumberSuffix(nameWithModel, usedFileNames);
    }

    final nameWithSuffix = name.endsWith(suffix) ? name : '$name$suffix';

    if (!_isTaken(nameWithSuffix, usedFileNames)) {
      _claim(nameWithSuffix, usedFileNames);
      return nameWithSuffix;
    }

    return _addNumberSuffix(nameWithSuffix, usedFileNames);
  }

  /// Makes a name unique by first trying the name as-is,
  /// then adding the type-specific suffix for conflicts.
  String _makeUniqueWithTypeSuffix(
    String name,
    String typeSuffix,
    Set<String> usedFileNames,
  ) {
    if (!_isTaken(name, usedFileNames)) {
      _claim(name, usedFileNames);
      return name;
    }

    final nameWithTypeSuffix = name.endsWith(typeSuffix)
        ? name
        : '$name$typeSuffix';
    if (!_isTaken(nameWithTypeSuffix, usedFileNames)) {
      _claim(nameWithTypeSuffix, usedFileNames);
      return nameWithTypeSuffix;
    }

    return _addNumberSuffix(nameWithTypeSuffix, usedFileNames);
  }

  /// Makes a name unique by first trying the name as-is,
  /// then adding numeric suffixes.
  String _makeUniqueWithNumericSuffix(String name, Set<String> usedFileNames) {
    if (!_isTaken(name, usedFileNames)) {
      _claim(name, usedFileNames);
      return name;
    }
    return _addNumberSuffix(name, usedFileNames);
  }

  String _addNumberSuffix(String baseName, Set<String> usedFileNames) {
    var counter = 2;
    while (_isTaken('$baseName$counter', usedFileNames)) {
      counter++;
    }
    final picked = '$baseName$counter';
    _claim(picked, usedFileNames);
    return picked;
  }

  String _firstFreeSuffix(String baseName, Set<String> taken) {
    var counter = 2;
    while (taken.contains('$baseName$counter')) {
      counter++;
    }
    return '$baseName$counter';
  }

  /// Generates names for a list of servers.
  ///
  /// Servers with a `name` are named after it; the rest are named based on
  /// their domains.
  ///
  /// Returns a record with the server map and a custom server name.
  ({String baseName, Map<Server, String> serverMap, String customName})
  generateServerNames(List<Server> servers, Set<String> usedFileNames) {
    final result = _generateUrlServerNames(
      servers.where((server) => server.name == null).toList(),
      usedFileNames,
    );

    for (final server in servers) {
      final name = server.name;
      if (name == null) continue;
      final base = _sanitizeName(name.replaceAll(RegExp(r'\s+'), '_'));
      result.serverMap[server] = _makeUniqueWithNumericSuffix(
        base.endsWith('Server') ? base : '${base}Server',
        usedFileNames,
      );
    }

    return result;
  }

  ({String baseName, Map<Server, String> serverMap, String customName})
  _generateUrlServerNames(List<Server> servers, Set<String> usedFileNames) {
    // Try to parse all server URLs
    final parsedUrls = <Uri>[];
    try {
      for (final server in servers) {
        parsedUrls.add(Uri.parse(server.url));
      }
    } on Exception {
      return _generateFallbackServerNames(servers, usedFileNames);
    }

    final subdomains = parsedUrls.map((uri) {
      final hostParts = uri.host.split('.');
      if (hostParts.length > 2) {
        // For multi-level subdomains, combine all subdomain parts
        // e.g., api.dev.example.com -> ApiDev
        final subdomain = hostParts
            .sublist(0, hostParts.length - 2)
            .map(_sanitizeName)
            .join('_')
            .toPascalCase();
        return subdomain;
      } else {
        // For single-level subdomains like api.example.com,
        // just use the first part
        return _sanitizeName(hostParts.first);
      }
    }).toList();
    final hosts = parsedUrls.map((uri) {
      final parts = uri.host.split('.');
      return parts.length > 1 ? _sanitizeName(parts[parts.length - 2]) : '';
    }).toList();
    final paths = parsedUrls.map((uri) => _sanitizeName(uri.path)).toList();

    final hasDuplicateSubdomains =
        subdomains.toSet().length != subdomains.length;
    final hasDuplicateHosts = hosts.toSet().length != hosts.length;
    final hasDuplicatePaths = paths.toSet().length != paths.length;

    if (!hasDuplicateSubdomains) {
      return _generateServerNames(servers, subdomains, usedFileNames);
    } else if (!hasDuplicateHosts) {
      return _generateServerNames(servers, hosts, usedFileNames);
    } else if (!hasDuplicatePaths) {
      return _generateServerNames(servers, paths, usedFileNames);
    } else {
      return _generateFallbackServerNames(servers, usedFileNames);
    }
  }

  ({String baseName, Map<Server, String> serverMap, String customName})
  _generateServerNames(
    List<Server> servers,
    List<String> uniqueNames,
    Set<String> usedFileNames,
  ) {
    final baseName = _makeUniqueWithNumericSuffix('Server', usedFileNames);

    final resultMap = <Server, String>{};
    for (var index = 0; index < servers.length; index++) {
      final server = servers[index];
      final name = uniqueNames[index];
      resultMap[server] = _makeUniqueWithNumericSuffix(
        '${name}Server',
        usedFileNames,
      );
    }

    return (
      baseName: baseName,
      serverMap: resultMap,
      customName: _makeUniqueWithNumericSuffix('CustomServer', usedFileNames),
    );
  }

  ({String baseName, Map<Server, String> serverMap, String customName})
  _generateFallbackServerNames(
    List<Server> servers,
    Set<String> usedFileNames,
  ) {
    final baseName = _makeUniqueWithNumericSuffix('Server', usedFileNames);

    final resultMap = <Server, String>{};
    for (final server in servers) {
      resultMap[server] = _makeUniqueWithNumericSuffix('Server', usedFileNames);
    }
    return (
      baseName: baseName,
      serverMap: resultMap,
      customName: _makeUniqueWithNumericSuffix('CustomServer', usedFileNames),
    );
  }

  /// Generates a unique enum name for a server variable.
  ///
  /// The name is derived from the server name (already generated) combined
  /// with the variable name.
  String generateServerVariableEnumName(
    String serverName,
    ServerVariable variable,
    Set<String> usedFileNames,
  ) {
    final variablePart = _sanitizeName(variable.name);
    final baseName = '$serverName$variablePart';

    return _makeUnique(baseName, '', usedFileNames);
  }

  /// Picks a static-member name for the default value of a class property,
  /// avoiding collisions with anything already reserved on the class.
  ///
  /// The candidate is `<propertyName>Default`; on collision a numeric suffix
  /// is appended starting at 2.
  ///
  /// Scoped to a single class body — not the global `usedFileNames`
  /// domain — so the caller manages [reservedNames].
  String generateDefaultMemberName({
    required String propertyName,
    required Set<String> reservedNames,
  }) => _pickWithSuffix(
    baseName: '${propertyName}Default',
    reservedNames: reservedNames,
  );

  /// Picks a field name for the additional-properties map on a class,
  /// avoiding collisions with the already-normalised property names.
  ///
  /// The candidate is `additionalProperties`; on collision a numeric suffix
  /// is appended starting at 2. Scoped to a single class body.
  String generateAdditionalPropertiesFieldName({
    required Set<String> reservedNames,
  }) => _pickWithSuffix(
    baseName: 'additionalProperties',
    reservedNames: reservedNames,
  );

  /// Picks one field name per pattern, in the order of [patternProperties].
  ///
  /// A custom name wins. Otherwise the name comes from the fixed text of the
  /// regex, so `^x-` becomes `xProperties`. A regex without such text becomes
  /// `patternProperties`. On collision a numeric suffix is appended starting
  /// at 2.
  List<String> generatePatternPropertiesFieldNames({
    required List<PatternProperty> patternProperties,
    required Set<String> reservedNames,
  }) {
    final usedNames = {...reservedNames};
    final names = <String>[];
    for (final property in patternProperties) {
      final baseName = normalizeSingle(
        property.nameOverride ??
            '${_fixedTextOfRegex(property.pattern)} properties',
        preserveNumbers: true,
      );
      final name = _pickWithSuffix(
        baseName: baseName.isEmpty || baseName == 'properties'
            ? 'patternProperties'
            : baseName,
        reservedNames: usedNames,
      );
      usedNames.add(name);
      names.add(name);
    }
    return names;
  }

  /// One regex element with its quantifier: an escape, a character class or a
  /// single character.
  static final _regexElement = RegExp(
    r'(\\u\w{4}|\\x\w{2}|\\.|\[(?:\\.|[^\]\\])*\]|.)([*+?]|\{[\d,]*\})?\??',
    dotAll: true,
  );
  static final _fixedElement = RegExp(r'^(?:[\w\-/:]|\\[^a-zA-Z0-9])$');
  static final _letter = RegExp('[a-zA-Z]');

  /// The words every match of [pattern] starts with, or else ends with.
  ///
  /// Empty when there are none.
  String _fixedTextOfRegex(String pattern) {
    final elements = _regexElement.allMatches(pattern).toList();

    var depth = 0;
    for (final element in elements) {
      switch (element.group(1)) {
        case '(':
          depth++;
        case ')':
          depth--;
        case '|' when depth == 0:
          return '';
      }
    }

    if (elements.firstOrNull?.group(0) == '^') elements.removeAt(0);
    if (elements.lastOrNull?.group(0) == r'$') elements.removeLast();

    List<String> fixedText(Iterable<RegExpMatch> elements) {
      final text = <String>[];
      for (final element in elements) {
        final value = element.group(1)!;
        final quantifier = element.group(2);
        if (!_fixedElement.hasMatch(value)) break;
        if (quantifier != null && quantifier != '+') break;
        text.add(value);
        if (quantifier != null) break;
      }
      return text;
    }

    final start = fixedText(elements).join();
    final text = _letter.hasMatch(start)
        ? start
        : fixedText(elements.reversed).reversed.join();
    if (!_letter.hasMatch(text)) return '';
    return text.replaceAll(RegExp('[^a-zA-Z0-9]+'), ' ').trim();
  }

  String _pickWithSuffix({
    required String baseName,
    required Set<String> reservedNames,
  }) {
    if (!reservedNames.contains(baseName)) return baseName;
    return _firstFreeSuffix(baseName, reservedNames);
  }
}
