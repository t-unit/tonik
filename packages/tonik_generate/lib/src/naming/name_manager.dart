import 'dart:collection';

import 'package:change_case/change_case.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_utils.dart';
import 'package:tonik_generate/src/naming/property_name_normalizer.dart';

/// Manages name generation and caches results for consistent naming.
class NameManager({
  required final NameGenerator generator,
  required final StableModelSorter stableModelSorter,
}) {
  final modelNames = <Model, String>{};

  final _schemaNames = <(Context, String), String>{};
  final _rawObjectNames = <String, String>{};
  final _rawModelNames = <Model, String>{};

  final operationNames = <Operation, String>{};
  final _operationFilenames = <String>{};
  final _operationBaseFilenames = <String, String>{};
  final _usedOperationMemberNames = <String>{};

  /// File names for all cached operation names.
  late final Set<String> operationFilenames = UnmodifiableSetView(
    _operationFilenames,
  );

  final tagNames = <Tag, String>{};

  final variantNames = <(String, Model, String?), String>{};

  @visibleForTesting
  final Map<
    String,
    ({String baseName, Map<Server, String> serverMap, String customName})
  >
  serverNamesCache = {};

  @visibleForTesting
  final Map<RequestBody, (String baseName, Map<String, String> subclassNames)>
  requestBodyNameCache = {};

  @visibleForTesting
  final Map<(String, String), String> serverVariableEnumNames = {};

  @visibleForTesting
  final Map<
    Operation,
    (String baseName, Map<ResponseStatus, String> subclassNames)
  >
  responseWrapperNameCache = {};

  @visibleForTesting
  final Map<
    Response,
    ({String baseName, Map<String, String> implementationNames})
  >
  responseAndImplementationNames = {};

  final Map<
    EnumModel<dynamic>,
    ({List<String> valueNames, String? fallbackName})
  >
  _enumVariantNamesCache = {};

  /// File names already claimed by generated classes. Uniqueness state
  /// lives here; [NameGenerator] itself is stateless.
  final _usedFileNames = <String>{};

  // Getter (not field) keeps NameManager sendable across isolates.
  Logger get log => Logger('NameManager');

  /// Derives the generated file name for [className].
  String fileNameForClass(String className) =>
      NameGenerator.fileNameForClass(className);

  /// Primes the name generator with all names from the given objects.
  /// This ensures consistent naming across multiple calls.
  void prime({
    required Iterable<Model> models,
    required Iterable<RequestBody> requestBodies,
    required Iterable<Response> responses,
    required Iterable<Operation> operations,
    required Iterable<Tag> tags,
    required Iterable<Server> servers,
  }) {
    final result = serverNames(servers.toList());
    for (final entry in result.serverMap.entries) {
      _logServerName(entry.value, entry.key);
    }

    // Root-level models claim names before nested models to avoid conflicts.
    final declarations =
        [
          for (final model in models)
            (
              context: model.context,
              name: model is NamedModel ? model.name : null,
              key: () => stableModelSorter.stableKeyOf(model),
              claim: () => _logModelName(modelName(model), model),
            ),
        ]..sort((a, b) {
          final aPathLength = a.context.path.length;
          final bPathLength = b.context.path.length;
          if (aPathLength != bPathLength) {
            return aPathLength.compareTo(bPathLength);
          }

          final aName = a.name ?? '';
          final bName = b.name ?? '';
          final nameComp = aName.compareTo(bName);
          if (nameComp != 0) return nameComp;

          final contextComp = a.context.toString().compareTo(
            b.context.toString(),
          );
          if (contextComp != 0) return contextComp;

          return a.key().compareTo(b.key());
        });

    for (final declaration in declarations.where((d) => d.name != null)) {
      declaration.claim();
    }

    for (final declaration in declarations.where((d) => d.name == null)) {
      declaration.claim();
    }
    for (final response in responses) {
      if (response.hasHeaders || response.bodyCount > 1) {
        final (:baseName, :implementationNames) = responseNames(response);
        _logResponseName(baseName, response);
      }
    }

    for (final operation in operations) {
      final name = operationName(operation);
      _logOperationName(name, operation);
    }

    for (final tag in tags) {
      final name = tagName(tag);
      _logTagName(name, tag);
    }

    for (final requestBody in requestBodies) {
      // Skip request bodies with only one content type as content
      // is used directly.
      if (requestBody.contentCount > 1) {
        requestBodyNames(requestBody);
        _logRequestBodyNames(requestBody);
      }
    }

    for (final model in models) {
      switch (model) {
        case ClassModel(isNullable: true):
          rawObjectName(modelName(model));
        case OneOfModel():
          final parentClassName = model.isNullable
              ? rawModelName(model)
              : modelName(model);
          for (final member in model.models) {
            generateVariantName(
              parentClassName: parentClassName,
              model: member.model,
              discriminatorValue: member.discriminatorValue,
            );
          }
        case AnyOfModel(isNullable: true) ||
            AllOfModel(isNullable: true) ||
            EnumModel<String>(isNullable: true) ||
            EnumModel<int>(isNullable: true):
          rawModelName(model);
        default:
          break;
      }
    }
  }

  /// Gets a cached or generates a new unique class name for a model.
  String modelName(Model model) => modelNames.putIfAbsent(model, () {
    final name = generator.generateModelName(model, _usedFileNames);
    if (model case NamedModel(name: final sourceName?)) {
      _schemaNames.putIfAbsent((model.context, sourceName), () => name);
    }
    return name;
  });

  String rawObjectName(String name) => _rawObjectNames.putIfAbsent(
    name,
    () => generator.generateObjectName(
      name: '\$Raw$name',
      context: Context.initial(),
      usedFileNames: _usedFileNames,
    ),
  );

  String rawModelName(Model model) => _rawModelNames.putIfAbsent(
    model,
    () => modelName(
      AliasModel(
        name: '\$Raw${modelName(model)}',
        model: model,
        context: model.context,
        defaultValue: null,
        examples: const [],
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
    ),
  );

  /// Gets a cached or generates a new unique response class
  /// name and implementation names.
  ///
  /// Returns a record with the base name and a map of content
  /// types to implementation names.
  ({String baseName, Map<String, String> implementationNames}) responseNames(
    Response response,
  ) => responseAndImplementationNames.putIfAbsent(response, () {
    final baseName = generator.generateResponseName(response, _usedFileNames);
    final implementationNames = <String, String>{};

    if (response is ResponseObject && response.bodies.length > 1) {
      for (final body in response.bodies) {
        implementationNames[body.rawContentType] = generator
            .generateResponseImplementationName(baseName, body, _usedFileNames);
      }
    }

    return (baseName: baseName, implementationNames: implementationNames);
  });

  /// Gets a cached or generates a new unique operation name in PascalCase.
  ///
  /// Used for operation class names (e.g., `Switch`, `GetUser`).
  /// For API client method names, use [operationMethodName] instead.
  String operationName(Operation operation) =>
      operationNames.putIfAbsent(operation, () {
        var name = generator.generateOperationName(operation, _usedFileNames);
        // `A$1` and `A1` have different file names but share a method name.
        // A rejected name stays claimed, so the next call picks a new one.
        while (!_usedOperationMemberNames.add(
          name.replaceFirst(RegExp(r'^\$+'), '').toCamelCase(),
        )) {
          name = generator.generateOperationName(operation, _usedFileNames);
        }
        _operationFilenames.add(fileNameForClass(name));
        return name;
      });

  /// Resolves and caches a base filename that does not collide with an
  /// operation filename.
  ///
  /// All operation names must be generated before calling this method.
  String operationBaseFilename(String preferredFilename) =>
      _operationBaseFilenames.putIfAbsent(preferredFilename, () {
        var filename = preferredFilename;
        while (_operationFilenames.contains(filename)) {
          filename = '${filename.substring(0, filename.length - 5)}_base.dart';
        }
        return filename;
      });

  /// Gets a camelCase method name for an operation, suitable for use
  /// in API client classes.
  ///
  /// Converts the PascalCase [operationName] to camelCase and applies
  /// keyword escaping, since camelCase names like `switch` or `class`
  /// collide with Dart reserved words.
  String operationMethodName(Operation operation) =>
      ensureNotKeyword(_operationCamelCaseName(operation));

  /// Gets the name of the private API client field that holds an operation.
  String operationFieldName(Operation operation) {
    final camelName = _operationCamelCaseName(operation);
    // Generated files use `_i1`, `_i2`, ... as import prefixes.
    return RegExp(r'^i[1-9]\d*$').hasMatch(camelName)
        ? '_\$$camelName'
        : '_$camelName';
  }

  String _operationCamelCaseName(Operation operation) {
    // toCamelCase treats a leading `$` as an empty first word and would keep
    // the next word uppercase.
    final camelName = operationName(operation)
        .replaceFirst(RegExp(r'^\$+'), '')
        .toCamelCase();
    // A leading digit needs its `$` back.
    return camelName.startsWith(RegExp(r'\d')) ? '\$$camelName' : camelName;
  }

  /// Gets a cached or generates a new unique API class name for a tag.
  String tagName(Tag tag) => tagNames.putIfAbsent(
    tag,
    () => generator.generateTagName(tag, _usedFileNames),
  );

  /// Generates a unique variant name for composite model variants.
  ///
  /// This method generates unique names for OneOf, AllOf, and AnyOf variants
  /// without creating dummy models. It uses the original model's name
  /// if available, falls back to discriminator values, and ensures uniqueness
  /// within the context.
  ///
  /// Parameters:
  /// - [parentClassName]: The name of the parent composite model
  /// - [model]: The model to generate a variant name for
  /// - [discriminatorValue]: Optional discriminator value to use as fallback
  String generateVariantName({
    required String parentClassName,
    required Model model,
    required String? discriminatorValue,
  }) {
    final cacheKey = (parentClassName, model, discriminatorValue);

    return variantNames.putIfAbsent(
      cacheKey,
      () => generator.generateVariantName(
        parentClassName,
        model,
        discriminatorValue,
        _usedFileNames,
      ),
    );
  }

  /// Returns the base name and subclass names for a request body.
  ///
  /// The base name is used for the sealed class, while the subclass
  /// names are used for the concrete implementations for each content type.
  (String baseName, Map<String, String> subclassNames) requestBodyNames(
    RequestBody requestBody,
  ) => requestBodyNameCache.putIfAbsent(
    requestBody,
    () => generator.generateRequestBodyNames(requestBody, _usedFileNames),
  );

  /// Returns the base name and subclass names for a response wrapper.
  ///
  /// The base name is used for the sealed class, while the subclass
  /// names are used for the concrete implementations for each status.
  (String baseName, Map<ResponseStatus, String> subclassNames)
  responseWrapperNames(Operation operation) =>
      responseWrapperNameCache.putIfAbsent(
        operation,
        () => generator.generateResponseWrapperNames(
          operationName(operation),
          operation.responses,
          _usedFileNames,
        ),
      );

  /// Creates a cache key from a list of servers.
  ///
  /// Lists with equal content generate the same key.
  @visibleForTesting
  String createServerCacheKey(List<Server> servers) => servers
      .map((s) => '${s.url}|${s.name ?? "null"}|${s.description ?? "null"}')
      .join(',');

  /// Generates names for a list of servers at once, using a smart algorithm
  /// that creates concise, intuitive names.
  ///
  /// This method caches results based on the content equality of servers,
  /// so lists with the same server content will always return the same result.
  ///
  /// Returns a record with a map of servers to names and a custom server name.
  ({String baseName, Map<Server, String> serverMap, String customName})
  serverNames(List<Server> servers) {
    final cacheKey = createServerCacheKey(servers);

    if (serverNamesCache.containsKey(cacheKey)) {
      return serverNamesCache[cacheKey]!;
    }

    final result = generator.generateServerNames(servers, _usedFileNames);

    serverNamesCache[cacheKey] = result;

    return result;
  }

  /// Gets a cached or generates a new unique enum name for a server variable.
  ///
  /// The enum name is derived from the server name combined with the variable
  /// name, ensuring uniqueness across the entire API.
  ///
  /// [serverName] should be the already-generated name from [serverNames].
  String serverVariableEnumName(String serverName, ServerVariable variable) {
    final cacheKey = (serverName, variable.name);
    return serverVariableEnumNames.putIfAbsent(
      cacheKey,
      () => generator.generateServerVariableEnumName(
        serverName,
        variable,
        _usedFileNames,
      ),
    );
  }

  /// Picks a static-member name for a class property's default value.
  ///
  /// See [NameGenerator.generateDefaultMemberName]. Class-body scoped — the
  /// caller owns and mutates [reservedNames].
  String defaultMemberName({
    required String propertyName,
    required Set<String> reservedNames,
  }) => generator.generateDefaultMemberName(
    propertyName: propertyName,
    reservedNames: reservedNames,
  );

  /// Cached per model so the enum generator and default-value materialiser
  /// cannot drift on variant naming.
  ({List<String> valueNames, String? fallbackName}) enumVariantNames(
    EnumModel<dynamic> model,
  ) => _enumVariantNamesCache.putIfAbsent(model, () {
    final values = model.values.toList();
    final inputs = [
      ...values.map((v) => v.nameOverride ?? v.value.toString()),
      if (model.fallbackValue != null)
        model.fallbackValue!.nameOverride ??
            model.fallbackValue!.value.toString(),
    ];
    final normalized = normalizeEnumValues(
      inputs,
      additionalReservedNames: {
        r'$rawValue',
        if (model is DateTimeEnumModel) 'toDateTime',
      },
    );
    final result = (
      valueNames: List<String>.unmodifiable(
        normalized.take(values.length).map((n) => n.normalizedName),
      ),
      fallbackName: model.fallbackValue != null
          ? normalized[values.length].normalizedName
          : null,
    );
    assert(
      (result.fallbackName == null) == (model.fallbackValue == null),
      'enumVariantNames: fallbackName must be non-null iff '
      'model.fallbackValue is non-null',
    );
    return result;
  });

  /// Picks a field name for a class's additional-properties map.
  ///
  /// See [NameGenerator.generateAdditionalPropertiesFieldName].
  String additionalPropertiesFieldName(
    List<({String normalizedName, Property property})> normalizedProperties, {
    List<PatternProperty> patternProperties = const [],
  }) => generator.generateAdditionalPropertiesFieldName(
    reservedNames: {
      for (final p in normalizedProperties) p.normalizedName,
      ...patternPropertiesFieldNames(normalizedProperties, patternProperties),
    },
  );

  /// Picks one field name per pattern of a class.
  ///
  /// See [NameGenerator.generatePatternPropertiesFieldNames].
  List<String> patternPropertiesFieldNames(
    List<({String normalizedName, Property property})> normalizedProperties,
    List<PatternProperty> patternProperties,
  ) => generator.generatePatternPropertiesFieldNames(
    patternProperties: patternProperties,
    reservedNames: {for (final p in normalizedProperties) p.normalizedName},
  );

  void _logModelName(String name, Model model) {
    final modelName = model is NamedModel && model.name != null
        ? model.name
        : model.context;
    log.fine('Name for model $modelName: $name');
  }

  void _logResponseName(String name, Response response) {
    final responseName = response.name ?? response.context;
    log.fine('Name for response $responseName: $name');
  }

  void _logOperationName(String name, Operation operation) {
    final operationName =
        operation.operationId ?? '${operation.method}:${operation.path}';
    log.fine('Name for operation $operationName: $name');
  }

  void _logTagName(String name, Tag tag) {
    final tagName = tag.name;
    log.fine('Name for tag $tagName: $name');
  }

  void _logRequestBodyNames(RequestBody requestBody) {
    final requestBodyName = requestBody.name ?? requestBody.context;
    log.fine('Name for request body $requestBodyName: $requestBodyName');
  }

  void _logServerName(String name, Server server) {
    final serverDesc = server.description ?? server.url;
    log.fine('Name for server $serverDesc: $name');
  }
}
