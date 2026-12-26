import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';

/// Normalizes models based on HTTP content type.
///
/// Ensures response/request body models, and the models of text-content
/// parameters and headers, match their HTTP content type, regardless of what
/// the schema says. This transformer is applied after parsing completes.
@immutable
class const ContentTypeNormalizer() {
  static final log = Logger('ContentTypeNormalizer');

  /// Parameter and header models are replaced in place on the original
  /// objects; responses and request bodies are returned as new objects.
  ApiDocument apply(ApiDocument document) {
    _normalizeParameterAndHeaderModels(document);

    final responseCache = <Response, Response>{};
    final requestBodyCache = <RequestBody, RequestBody>{};

    final requestBodyMap = <RequestBody, RequestBody>{};
    for (final original in document.requestBodies) {
      final normalized = _normalizeRequestBody(original, requestBodyCache);
      requestBodyMap[original] = normalized;
    }

    final responseMap = <Response, Response>{};
    for (final original in document.responses) {
      final normalized = _normalizeResponse(original, responseCache);
      responseMap[original] = normalized;
    }

    final normalizedResponses = responseMap.values.toSet();
    final normalizedRequestBodies = requestBodyMap.values.toSet();

    final normalizedOperations = document.operations.map((operation) {
      final normalizedRequestBody = operation.requestBody != null
          ? _normalizeRequestBody(operation.requestBody!, requestBodyCache)
          : null;

      final normalizedOperationResponses = <ResponseStatus, Response>{};
      var responsesChanged = false;
      for (final entry in operation.responses.entries) {
        final normalized = _normalizeResponse(entry.value, responseCache);
        if (!identical(normalized, entry.value)) {
          normalizedOperationResponses[entry.key] = normalized;
          responsesChanged = true;
        } else {
          normalizedOperationResponses[entry.key] = entry.value;
        }
      }

      if ((normalizedRequestBody != null &&
              !identical(normalizedRequestBody, operation.requestBody)) ||
          responsesChanged) {
        return Operation(
          operationId: operation.operationId,
          context: operation.context,
          path: operation.path,
          method: operation.method,
          tags: operation.tags,
          isDeprecated: operation.isDeprecated,
          headers: operation.headers,
          queryParameters: operation.queryParameters,
          pathParameters: operation.pathParameters,
          cookieParameters: operation.cookieParameters,
          responses: normalizedOperationResponses,
          securitySchemes: operation.securitySchemes,
          servers: operation.servers,
          nameOverride: operation.nameOverride,
          summary: operation.summary,
          description: operation.description,
          requestBody: normalizedRequestBody,
        );
      }
      return operation;
    }).toSet();

    return ApiDocument(
      title: document.title,
      version: document.version,
      summary: document.summary,
      description: document.description,
      contact: document.contact,
      license: document.license,
      termsOfService: document.termsOfService,
      externalDocs: document.externalDocs,
      models: document.models,
      responseHeaders: document.responseHeaders,
      requestHeaders: document.requestHeaders,
      servers: document.servers,
      operations: normalizedOperations,
      responses: normalizedResponses,
      queryParameters: document.queryParameters,
      pathParameters: document.pathParameters,
      cookieParameters: document.cookieParameters,
      requestBodies: normalizedRequestBodies,
    );
  }

  // Parameter and header objects are shared by identity between components,
  // aliases and operations, so updating them in place reaches every use.
  void _normalizeParameterAndHeaderModels(ApiDocument document) {
    final operations = document.operations;
    [
      ...document.requestHeaders,
      for (final operation in operations) ...operation.headers,
    ].forEach(_normalizeRequestHeaderModel);
    [
      ...document.queryParameters,
      for (final operation in operations) ...operation.queryParameters,
    ].forEach(_normalizeQueryParameterModel);
    [
      ...document.pathParameters,
      for (final operation in operations) ...operation.pathParameters,
    ].forEach(_normalizePathParameterModel);
    [
      ...document.cookieParameters,
      for (final operation in operations) ...operation.cookieParameters,
    ].forEach(_normalizeCookieParameterModel);
    [
      ...document.responseHeaders,
      for (final response in document.responses)
        ...response.resolved.headers.values,
      for (final operation in operations)
        for (final response in operation.responses.values)
          ...response.resolved.headers.values,
    ].forEach(_normalizeResponseHeaderModel);
  }

  void _normalizeRequestHeaderModel(RequestHeader header) {
    switch (header) {
      case RequestHeaderAlias():
        _normalizeRequestHeaderModel(header.header);
      case RequestHeaderObject():
        header.model = switch (header.serialization) {
          final ContentSerialization content => _normalizeContentModel(
            header.model,
            content,
            header.context,
          ),
          RequestHeaderStyle() => header.model,
        };
    }
  }

  void _normalizeQueryParameterModel(QueryParameter parameter) {
    switch (parameter) {
      case QueryParameterAlias():
        _normalizeQueryParameterModel(parameter.parameter);
      case QueryParameterObject():
        parameter.model = switch (parameter.serialization) {
          final ContentSerialization content ||
          QuerystringContent(:final content) => _normalizeContentModel(
            parameter.model,
            content,
            parameter.context,
          ),
          QueryParameterStyle() => parameter.model,
        };
    }
  }

  void _normalizePathParameterModel(PathParameter parameter) {
    switch (parameter) {
      case PathParameterAlias():
        _normalizePathParameterModel(parameter.parameter);
      case PathParameterObject():
        parameter.model = switch (parameter.serialization) {
          final ContentSerialization content => _normalizeContentModel(
            parameter.model,
            content,
            parameter.context,
          ),
          PathParameterStyle() => parameter.model,
        };
    }
  }

  void _normalizeCookieParameterModel(CookieParameter parameter) {
    switch (parameter) {
      case CookieParameterAlias():
        _normalizeCookieParameterModel(parameter.parameter);
      case CookieParameterObject():
        parameter.model = switch (parameter.serialization) {
          final ContentSerialization content => _normalizeContentModel(
            parameter.model,
            content,
            parameter.context,
          ),
          CookieParameterStyle() => parameter.model,
        };
    }
  }

  void _normalizeResponseHeaderModel(ResponseHeader header) {
    switch (header) {
      case ResponseHeaderAlias():
        _normalizeResponseHeaderModel(header.header);
      case ResponseHeaderObject():
        header.model = switch (header.serialization) {
          final ContentSerialization content => _normalizeContentModel(
            header.model,
            content,
            header.context,
          ),
          ResponseHeaderStyle() => header.model,
        };
    }
  }

  // Parameter nullability lives on the model, so string aliases are kept
  // rather than collapsed to a bare StringModel.
  Model _normalizeContentModel(
    Model model,
    ContentSerialization content,
    Context context,
  ) => switch (content.contentType) {
    ContentType.text when model.resolved is StringModel => model,
    final contentType => _normalizeModel(model, contentType, context),
  };

  Response _normalizeResponse(
    Response response,
    Map<Response, Response> cache,
  ) {
    final cached = cache[response];
    if (cached != null) return cached;

    final Response result;
    switch (response) {
      case ResponseAlias(response: final inner):
        final normalized = _normalizeResponse(inner, cache);
        if (identical(normalized, inner)) {
          result = response;
        } else {
          result = ResponseAlias(
            name: response.name,
            context: response.context,
            summary: response.summary,
            description: response.description,
            response: normalized,
          );
        }
      case ResponseObject(:final bodies):
        final normalizedBodies = <ResponseBody>{};
        var hasChanges = false;
        for (final body in bodies) {
          final normalized = _normalizeResponseBody(body, response.context);
          normalizedBodies.add(normalized);
          if (!identical(normalized, body)) {
            hasChanges = true;
          }
        }
        if (!hasChanges) {
          result = response;
        } else {
          result = ResponseObject(
            name: response.name,
            context: response.context,
            summary: response.summary,
            description: response.description,
            headers: response.headers,
            bodies: normalizedBodies,
          );
        }
    }

    cache[response] = result;
    return result;
  }

  ResponseBody _normalizeResponseBody(ResponseBody body, Context context) {
    if (body.delivery != ResponseDelivery.complete) return body;

    final normalizedModel = _normalizeModel(
      body.model,
      body.contentType,
      context,
    );

    if (identical(normalizedModel, body.model)) {
      return body;
    }

    return ResponseBody(
      model: normalizedModel,
      rawContentType: body.rawContentType,
      contentType: body.contentType,
      examples: body.examples,
      delivery: body.delivery,
    );
  }

  RequestBody _normalizeRequestBody(
    RequestBody requestBody,
    Map<RequestBody, RequestBody> cache,
  ) {
    final cached = cache[requestBody];
    if (cached != null) return cached;

    final RequestBody result;
    switch (requestBody) {
      case RequestBodyAlias(requestBody: final inner):
        final normalized = _normalizeRequestBody(inner, cache);
        if (identical(normalized, inner)) {
          result = requestBody;
        } else {
          result = RequestBodyAlias(
            name: requestBody.name,
            context: requestBody.context,
            description: requestBody.description,
            requestBody: normalized,
          );
        }
      case RequestBodyObject(:final content):
        final normalizedContent = <RequestContent>{};
        var hasChanges = false;
        for (final contentItem in content) {
          final normalized = _normalizeRequestContent(
            contentItem,
            requestBody.context,
          );
          normalizedContent.add(normalized);
          if (!identical(normalized, contentItem)) {
            hasChanges = true;
          }
        }
        if (!hasChanges) {
          result = requestBody;
        } else {
          result = RequestBodyObject(
            name: requestBody.name,
            context: requestBody.context,
            description: requestBody.description,
            isRequired: requestBody.isRequired,
            content: normalizedContent,
          );
        }
    }

    cache[requestBody] = result;
    return result;
  }

  RequestContent _normalizeRequestContent(
    RequestContent content,
    Context context,
  ) {
    if (content is MultipartRequestContent) return content;
    content as ModelRequestContent;
    final normalizedModel = _normalizeModel(
      content.model,
      content.contentType,
      context,
    );

    if (identical(normalizedModel, content.model)) {
      return content;
    }

    return ModelRequestContent(
      model: normalizedModel,
      contentType: content.contentType,
      rawContentType: content.rawContentType,
      wireContentType: content.wireContentType,
      textEncoding: content.textEncoding,
      formEncoding: content.formEncoding,
      examples: content.examples,
    );
  }

  Model _normalizeModel(
    Model model,
    ContentType contentType,
    Context context,
  ) => switch (contentType) {
    ContentType.bytes when model is! BinaryModel => _replaceToBinary(
      model,
      context,
    ),
    ContentType.text when model is! StringModel => _replaceToString(
      model,
      context,
    ),
    ContentType.json => model,
    _ => model,
  };

  Model _replaceToBinary(Model originalModel, Context context) {
    log.warning(
      'Replacing ${originalModel.runtimeType} with BinaryModel '
      'for ContentType.bytes at $context',
    );
    return BinaryModel(context: context);
  }

  Model _replaceToString(Model originalModel, Context context) {
    log.warning(
      'Replacing ${originalModel.runtimeType} with StringModel '
      'for ContentType.text at $context',
    );
    return StringModel(context: context);
  }
}
