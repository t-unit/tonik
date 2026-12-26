import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/local_json_pointer.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/operation.dart';
import 'package:tonik_parse/src/model/parameter.dart';
import 'package:tonik_parse/src/model/path_item.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model/response.dart';
import 'package:tonik_parse/src/model/tag.dart';
import 'package:tonik_parse/src/model_importer.dart';
import 'package:tonik_parse/src/request_body_importer.dart';
import 'package:tonik_parse/src/request_parameter_importer.dart';
import 'package:tonik_parse/src/response_importer.dart';
import 'package:tonik_parse/src/security_scheme_importer.dart';
import 'package:tonik_parse/src/server_importer.dart';

class OperationImporter({
  required final OpenApiObject openApiObject,
  required final ModelImporter modelImporter,
  required final RequestParameterImporter parameterImporter,
  required final ResponseImporter responseImporter,
  required final RequestBodyImporter requestBodyImporter,
  required final SecuritySchemeImporter securitySchemeImporter,
  required final ServerImporter serverImporter,
}) {
  static core.Context get rootContext =>
      core.Context.initial().pushAll(['paths']);

  final log = Logger('OperationImporter');

  late Set<core.Operation> operations;
  late Map<String, core.Tag> _tagsByName;
  final _pathItemReferences = <String, ReferenceWrapper<PathItem>>{};

  void import() {
    _pathItemReferences.clear();
    _tagsByName = {
      for (final tag in openApiObject.tags ?? <Tag>[])
        tag.name: core.Tag(
          name: tag.name,
          summary: tag.summary,
          description: tag.description,
          nameOverride: tag.xDartName,
        ),
    };

    operations = <core.Operation>{};

    for (final pathEntry in openApiObject.paths.entries) {
      final path = pathEntry.key;
      final pathItem = _resolvePathItem(pathEntry.value);
      final context = rootContext.push(pathEntry.key);

      _addOperation(pathItem.get, context, core.HttpMethod.get, pathItem, path);
      _addOperation(pathItem.put, context, core.HttpMethod.put, pathItem, path);
      _addOperation(
        pathItem.post,
        context,
        core.HttpMethod.post,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.delete,
        context,
        core.HttpMethod.delete,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.patch,
        context,
        core.HttpMethod.patch,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.head,
        context,
        core.HttpMethod.head,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.options,
        context,
        core.HttpMethod.options,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.trace,
        context,
        core.HttpMethod.trace,
        pathItem,
        path,
      );
      _addOperation(
        pathItem.query,
        context,
        core.HttpMethod.query,
        pathItem,
        path,
      );
      for (final MapEntry(key: method, value: operation)
          in pathItem.additionalOperations?.entries ??
              const <MapEntry<String, Operation>>[]) {
        _addOperation(
          operation,
          context,
          core.HttpMethod(method),
          pathItem,
          path,
        );
      }
    }
  }

  Map<core.ResponseStatus, core.Response> _importResponses(
    Map<String, ReferenceWrapper<Response>> responses,
    core.Context context,
  ) {
    final result = <core.ResponseStatus, core.Response>{};

    for (final entry in responses.entries) {
      final statusCode = entry.key;
      final response = entry.value;

      log.finer('Importing response $statusCode at ${context.path.join('.')}');

      final importedResponse = responseImporter.importResponse(
        name: null,
        wrapper: response,
        context: context.push(statusCode),
      );

      final status = _parseResponseStatus(statusCode);
      result[status] = importedResponse;
    }

    return result;
  }

  core.ResponseStatus _parseResponseStatus(String status) {
    if (status == 'default') {
      return const core.DefaultResponseStatus();
    }

    final rangeMatch = RegExp(
      r'^([1-5])XX$',
      caseSensitive: false,
    ).firstMatch(status);
    if (rangeMatch != null) {
      final rangeStart = int.parse('${rangeMatch.group(1)}00');
      return core.RangeResponseStatus(min: rangeStart, max: rangeStart + 99);
    }

    // Parse as explicit status code
    return core.ExplicitResponseStatus(statusCode: int.parse(status));
  }

  void _addOperation(
    Operation? operation,
    core.Context context,
    core.HttpMethod httpMethod,
    PathItem pathItem,
    String path,
  ) {
    if (operation == null) return;

    final methodContext = context.push(httpMethod.name.toLowerCase());

    final tags = operation.tags
        ?.map(
          (name) => _tagsByName.putIfAbsent(
            name,
            () => core.Tag(
              name: name,
              summary: null,
              description: null,
              nameOverride: null,
            ),
          ),
        )
        .toSet();

    final pathParameters = pathItem.parameters ?? [];
    final operationParameters = operation.parameters ?? [];
    final allParameters = _dedupeParameters([
      ...pathParameters,
      ...operationParameters,
    ]);

    final (headers, queryParams, pathParams, cookieParams) = parameterImporter
        .importOperationParameters(allParameters, context.push('parameters'));

    final querystringCount = queryParams
        .where((p) => p.resolve().serialization is core.QuerystringContent)
        .length;
    if (querystringCount > 0 && querystringCount < queryParams.length) {
      log.warning(
        '${httpMethod.name} $path declares both query and '
        'querystring parameters, which OpenAPI does not allow. '
        'Joining them with "&".',
      );
    }

    final responses = _importResponses(operation.responses, methodContext);

    core.RequestBody? requestBody;
    if (operation.requestBody != null) {
      requestBody = requestBodyImporter.importRequestBody(
        name: null,
        wrapper: operation.requestBody!,
        context: methodContext.push('body'),
      );
    }

    final coreOperation = core.Operation(
      method: httpMethod,
      operationId: operation.operationId,
      context: methodContext,
      path: path,
      tags: tags ?? {},
      isDeprecated: operation.isDeprecated ?? false,
      summary: operation.summary,
      description: operation.description,
      headers: headers,
      queryParameters: queryParams,
      pathParameters: pathParams,
      cookieParameters: cookieParams,
      responses: responses,
      requestBody: requestBody,
      securitySchemes: _importSecuritySchemes(
        operation.security ?? openApiObject.security,
      ),
      servers: serverImporter.importOverrides(
        pathServers: pathItem.servers,
        operationServers: operation.servers,
      ),
      nameOverride: null,
    );

    if (operation.xDartName != null) {
      coreOperation.nameOverride = operation.xDartName;
    }

    operations.add(coreOperation);
  }

  Set<core.SecurityScheme> _importSecuritySchemes(
    List<Map<String, List<String>>>? security,
  ) {
    if (security == null || security.isEmpty) {
      return const {};
    }

    final schemes = <core.SecurityScheme>{};

    for (final requirement in security) {
      for (final schemeName in requirement.keys) {
        final scheme = securitySchemeImporter.schemeForRequirementKey(
          schemeName,
        );
        if (scheme != null) {
          schemes.add(scheme);
        }
      }
    }

    return schemes;
  }

  /// Later entries win, so an operation-level parameter (appended after
  /// path-item-level ones) overrides an identically keyed path-item one.
  /// Parameters whose key cannot be resolved are never dropped.
  /// An operation has one query string, so its name is not part of the key.
  List<ReferenceWrapper<Parameter>> _dedupeParameters(
    List<ReferenceWrapper<Parameter>> parameters,
  ) {
    final result = <ReferenceWrapper<Parameter>>[];
    final keyToIndex = <(ParameterLocation, String), int>{};

    for (final wrapper in parameters) {
      final parameter = _resolveParameter(wrapper);

      if (parameter == null) {
        result.add(wrapper);
        continue;
      }

      final key = (
        parameter.location,
        parameter.location == ParameterLocation.querystring
            ? ''
            : parameter.name,
      );
      final existingIndex = keyToIndex[key];
      if (existingIndex == null) {
        keyToIndex[key] = result.length;
        result.add(wrapper);
      } else {
        result[existingIndex] = wrapper;
      }
    }

    return result;
  }

  Parameter? _resolveParameter(
    ReferenceWrapper<Parameter> wrapper, [
    Set<String>? visitedRefs,
  ]) {
    switch (wrapper) {
      case InlinedObject<Parameter>():
        return wrapper.object;
      case Reference<Parameter>():
        if (isExternalReference(wrapper.ref)) return null;
        final pointer = LocalJsonPointer.parse(wrapper.ref);
        final refName = pointer.componentName('parameters');
        if (refName == null) return null;

        final seen = visitedRefs ?? <String>{};
        if (!seen.add(pointer.reference)) {
          throw ArgumentError('Cyclic parameter reference: ${wrapper.ref}');
        }

        final refParameter = openApiObject.components?.parameters?[refName];
        if (refParameter == null) return null;

        return _resolveParameter(refParameter, seen);
    }
  }

  PathItem _resolvePathItem(
    ReferenceWrapper<PathItem> wrapper, [
    Set<String>? visitedRefs,
  ]) {
    switch (wrapper) {
      case Reference<PathItem>():
        final pointer = LocalJsonPointer.parse(wrapper.ref);
        final seen = visitedRefs ?? <String>{};
        if (!seen.add(pointer.reference)) {
          throw ArgumentError('Cyclic path item reference: ${wrapper.ref}');
        }

        final component = pointer.componentName('pathItems');
        final ReferenceWrapper<PathItem>? target;
        if (component != null) {
          target = openApiObject.components?.pathItems?[component];
        } else if (pointer.tokens.length == 2 &&
            pointer.tokens.first == 'paths') {
          target = openApiObject.paths[pointer.tokens.last];
        } else if (openApiObject.source != null) {
          target = _pathItemReferences.putIfAbsent(pointer.reference, () {
            final parsed = ReferenceWrapper<PathItem>.fromJson(
              pointer.resolve(openApiObject.source),
            );
            return parsed;
          });
        } else {
          target = null;
        }
        if (target == null) {
          throw ArgumentError('PathItem ${wrapper.ref} not found');
        }
        modelImporter.registerLocalPathItem(target, pointer);
        return _resolvePathItem(target, seen);

      case InlinedObject<PathItem>():
        return wrapper.object;
    }
  }
}
