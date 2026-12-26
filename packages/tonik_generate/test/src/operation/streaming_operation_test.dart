import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/operation/operation_generator.dart';
import 'package:tonik_generate/src/operation/parse_generator.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/transport/http_backend_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';

void main() {
  late NameManager names;
  late Operation operation;
  final emitter = DartEmitter(useNullSafetySyntax: true);

  setUp(() {
    names = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    final context = Context.initial();
    operation = Operation(
      operationId: 'getItems',
      context: context,
      summary: '',
      description: '',
      tags: const {},
      isDeprecated: false,
      path: '/items',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      securitySchemes: const {},
      servers: const [],
      responses: {
        const ExplicitResponseStatus(statusCode: 200): ResponseObject(
          name: 'Items',
          context: context,
          headers: const {},
          description: '',
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/x-ndjson',
              contentType: ContentType.bytes,
              examples: const [],
              delivery: ResponseDelivery.ndjson,
            ),
          },
        ),
      },
      nameOverride: null,
      requestBody: null,
    );
  });

  test('Dio generates a typed stream with native Response metadata', () {
    final generator = OperationGenerator(
      nameManager: names,
      package: 'api',
      defaultsCache: OperationDefaultsCache(nameManager: names, package: 'api'),
      backendGenerator: const DioBackendGenerator(),
      parseGenerator: ParseGenerator(
        nameManager: names,
        package: 'api',
        backendGenerator: const DioBackendGenerator(),
      ),
      operationBaseFilename: 'dio_operation.dart',
    );
    final generated = generator.generateClass(operation, 'GetItems');
    expect(
      generated.extend!.accept(emitter).toString(),
      'DioStreamingOperation<Stream<TonikResult<int,Response<Object?>>>>',
    );
    final call = generated.methods.singleWhere(
      (method) => method.name == 'call',
    );
    expect(
      call.returns!.accept(emitter).toString(),
      'Future<TonikResult<Stream<TonikResult<int,Response<Object?>>>,'
      'Response<Object?>>>',
    );
    final parse = generated.methods.singleWhere(
      (method) => method.name == '_parseResponse',
    );
    expect(
      parse.returns!.accept(emitter).toString(),
      'Stream<TonikResult<int,Response<Object?>>>',
    );
    expect(
      parse.requiredParameters.first.type!.accept(emitter).toString(),
      'Response<Object?>',
    );
    expect(parse.requiredParameters.last.type!.symbol, 'TonikCancellation');
  });

  test('HTTP generates a typed stream with BaseResponse metadata', () {
    final generator = OperationGenerator(
      nameManager: names,
      package: 'api',
      defaultsCache: OperationDefaultsCache(nameManager: names, package: 'api'),
      backendGenerator: const HttpBackendGenerator(),
      parseGenerator: ParseGenerator(
        nameManager: names,
        package: 'api',
        backendGenerator: const HttpBackendGenerator(),
      ),
      operationBaseFilename: 'http_operation.dart',
    );
    final generated = generator.generateClass(operation, 'GetItems');
    expect(
      generated.extend!.accept(emitter).toString(),
      'HttpStreamingOperation<Stream<TonikResult<int,BaseResponse>>>',
    );
    final call = generated.methods.singleWhere(
      (method) => method.name == 'call',
    );
    expect(
      call.returns!.accept(emitter).toString(),
      'Future<TonikResult<Stream<TonikResult<int,BaseResponse>>,BaseResponse>>',
    );
    final parse = generated.methods.singleWhere(
      (method) => method.name == '_parseResponse',
    );
    expect(
      parse.returns!.accept(emitter).toString(),
      'Stream<TonikResult<int,BaseResponse>>',
    );
    expect(parse.requiredParameters.first.type!.symbol, 'BaseResponse');
    expect(parse.requiredParameters.last.type!.symbol, 'TonikCancellation');
    final selection = generated.methods.singleWhere(
      (method) => method.name == '_isStreamingResponse',
    );
    expect(selection.returns!.symbol, 'bool?');
    expect(selection.requiredParameters.single.type!.symbol, 'BaseResponse');
  });

  test('HTTP parser can serve mixed streaming and ordinary operations', () {
    final context = Context.initial();
    final parser = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const HttpBackendGenerator(),
    );
    operation.responses[const ExplicitResponseStatus(
      statusCode: 400,
    )] = ResponseObject(
      name: 'Error',
      context: context,
      description: '',
      headers: const {},
      bodies: {
        ResponseBody(
          model: StringModel(context: context),
          rawContentType: 'text/plain',
          contentType: ContentType.text,
          examples: const [],
          delivery: ResponseDelivery.complete,
        ),
      },
    );
    final mixed = parser.generateParseResponseMethod(operation);
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;
    expect(
      collapseWhitespace(format(mixed.accept(emitter).toString())),
      collapseWhitespace(
        format(r'''
        GetItemsResponse _parseResponse(BaseResponse response, TonikCancellation cancellation) {
          final _$mediaType = extractMediaType(response.headers['content-type']);
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/x-ndjson'):
              final _$body = decodeResponseStream<int, BaseResponse>(
                ((response as StreamedResponse)).stream, decodeNdjson,
                (_$json) { return _$json.decodeJsonInt(); },
                cancellation: cancellation, response: response,
                sourceErrorType: (error) => error is RequestAbortedException && cancellation.isCancelled ? TonikErrorType.cancelled : TonikErrorType.network);
              return GetItemsResponse200(body: _$body);
            case (200, _):
              final _$content = response.headers['content-type'] ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
            case (400, r'text/plain'):
              final _$body = decodeResponseText(((response as Response)).bodyBytes, contentType: response.headers['content-type']);
              return GetItemsResponse400(body: _$body);
            default:
              final _$content = response.headers['content-type'] ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
      ),
    );

    final ordinaryOperation = Operation(
      operationId: 'getItem',
      context: context,
      tags: const {},
      isDeprecated: false,
      path: '/item',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      securitySchemes: const {},
      servers: const [],
      responses: {
        const ExplicitResponseStatus(statusCode: 200): ResponseObject(
          name: 'Item',
          context: context,
          headers: const {},
          description: '',
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        ),
      },
      nameOverride: null,
      summary: null,
      description: null,
      requestBody: null,
    );
    final ordinary = parser.generateParseResponseMethod(ordinaryOperation);
    expect(
      collapseWhitespace(format(ordinary.accept(emitter).toString())),
      collapseWhitespace(
        format(r'''
        int _parseResponse(Response response) {
          final _$mediaType = extractMediaType(response.headers['content-type']);
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.bodyBytes);
              final _$body = _$json.decodeJsonInt();
              return _$body;
            default:
              final _$content = response.headers['content-type'] ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
      ),
    );
  });

  test(
    'explicit streaming takes precedence over multipart content mapping',
    () {
      operation.responses.values.single.resolved.bodies.single.contentType =
          ContentType.multipart;
      final parse = ParseGenerator(
        nameManager: names,
        package: 'api',
        backendGenerator: const DioBackendGenerator(),
      ).generateParseResponseMethod(operation);
      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      expect(
        collapseWhitespace(format(parse.accept(emitter).toString())),
        collapseWhitespace(
          format(r'''
        Stream<TonikResult<int, Response<Object?>>> _parseResponse(Response<Object?> response, TonikCancellation cancellation) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/x-ndjson'):
              final _$body = decodeResponseStream<int, Response<Object?>>(
                ((response.data as ResponseBody)).stream, decodeNdjson,
                (_$json) { return _$json.decodeJsonInt(); },
                cancellation: cancellation, response: response,
                sourceErrorType: (error) => error is DioException && error.type == DioExceptionType.cancel ? TonikErrorType.cancelled : TonikErrorType.network);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
        ),
      );
    },
  );

  test('Dio SSE frames events before existing JSON item conversion', () {
    final context = Context.initial();
    operation.responses[const ExplicitResponseStatus(
      statusCode: 200,
    )] = ResponseObject(
      name: 'Events',
      context: context,
      description: '',
      headers: const {},
      bodies: {
        ResponseBody(
          model: AnyModel(context: context),
          rawContentType: 'text/event-stream',
          contentType: ContentType.bytes,
          examples: const [],
          delivery: ResponseDelivery.sse,
        ),
      },
    );
    final parse = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const DioBackendGenerator(),
    ).generateParseResponseMethod(operation);
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;
    expect(
      collapseWhitespace(format(parse.accept(emitter).toString())),
      collapseWhitespace(
        format(r'''
        Stream<TonikResult<Object?, Response<Object?>>> _parseResponse(Response<Object?> response, TonikCancellation cancellation) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'text/event-stream'):
              final _$body = decodeResponseStream<Object?, Response<Object?>>(
                ((response.data as ResponseBody)).stream, decodeSse,
                (_$json) { return _$json; },
                cancellation: cancellation, response: response,
                sourceErrorType: (error) => error is DioException && error.type == DioExceptionType.cancel ? TonikErrorType.cancelled : TonikErrorType.network);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
      ),
    );
  });

  test('Dio JSON sequence frames records before existing item conversion', () {
    final context = Context.initial();
    operation.responses[const ExplicitResponseStatus(
      statusCode: 200,
    )] = ResponseObject(
      name: 'Items',
      context: context,
      description: '',
      headers: const {},
      bodies: {
        ResponseBody(
          model: AnyModel(context: context),
          rawContentType: 'application/json-seq',
          contentType: ContentType.bytes,
          examples: const [],
          delivery: ResponseDelivery.jsonSequence,
        ),
      },
    );
    final parse = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const DioBackendGenerator(),
    ).generateParseResponseMethod(operation);
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;
    expect(
      collapseWhitespace(format(parse.accept(emitter).toString())),
      collapseWhitespace(
        format(r'''
        Stream<TonikResult<Object?, Response<Object?>>> _parseResponse(Response<Object?> response, TonikCancellation cancellation) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json-seq'):
              final _$body = decodeResponseStream<Object?, Response<Object?>>(
                ((response.data as ResponseBody)).stream, decodeJsonSequence,
                (_$json) { return _$json; },
                cancellation: cancellation, response: response,
                sourceErrorType: (error) => error is DioException && error.type == DioExceptionType.cancel ? TonikErrorType.cancelled : TonikErrorType.network);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
      ),
    );
  });

  test('HTTP SSE uses the shared streaming response and item converter', () {
    final context = Context.initial();
    operation.responses[const ExplicitResponseStatus(
      statusCode: 200,
    )] = ResponseObject(
      name: 'Events',
      context: context,
      description: '',
      headers: const {},
      bodies: {
        ResponseBody(
          model: AnyModel(context: context),
          rawContentType: 'text/event-stream',
          contentType: ContentType.bytes,
          examples: const [],
          delivery: ResponseDelivery.sse,
        ),
      },
    );
    final parse = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const HttpBackendGenerator(),
    ).generateParseResponseMethod(operation);
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;
    expect(
      collapseWhitespace(format(parse.accept(emitter).toString())),
      collapseWhitespace(
        format(r'''
        Stream<TonikResult<Object?, BaseResponse>> _parseResponse(BaseResponse response, TonikCancellation cancellation) {
          final _$mediaType = extractMediaType(response.headers['content-type']);
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'text/event-stream'):
              final _$body = decodeResponseStream<Object?, BaseResponse>(
                ((response as StreamedResponse)).stream, decodeSse,
                (_$json) { return _$json; },
                cancellation: cancellation, response: response,
                sourceErrorType: (error) => error is RequestAbortedException && cancellation.isCancelled ? TonikErrorType.cancelled : TonikErrorType.network);
              return _$body;
            default:
              final _$content = response.headers['content-type'] ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      '''),
      ),
    );
  });

  test('Dio rejects explicit status media before trying a range response', () {
    final streamResponse = operation.responses.values.single;
    final context = Context.initial();
    operation.responses = {
      const ExplicitResponseStatus(statusCode: 200): ResponseObject(
        name: 'Complete',
        context: context,
        headers: const {},
        description: '',
        bodies: {
          ResponseBody(
            model: IntegerModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      ),
      const RangeResponseStatus(min: 200, max: 299): streamResponse,
    };
    final generator = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const DioBackendGenerator(),
    );
    final selection = collapseWhitespace(
      generator
          .generateResponseSelectionMethod(operation)
          .accept(emitter)
          .toString(),
    );
    final parse = collapseWhitespace(
      generator
          .generateParseResponseMethod(operation)
          .accept(emitter)
          .toString(),
    );

    expect(
      selection,
      stringContainsInOrder([
        "case (200, r'application/json'):",
        'return false;',
        'case (200, _):',
        'throw ResponseDecodingException(',
        "case (var status, r'application/x-ndjson')",
        'return true;',
      ]),
    );
    expect(
      parse,
      stringContainsInOrder([
        "case (200, r'application/json'):",
        'decodeResponseJson<Object?>',
        'case (200, _):',
        'throw ResponseDecodingException(',
        "case (var status, r'application/x-ndjson')",
        'decodeResponseStream<int, Response<Object?>>',
      ]),
    );
  });

  test('HTTP rejects range status media before trying a default response', () {
    final streamResponse = operation.responses.values.single;
    final context = Context.initial();
    operation.responses = {
      const RangeResponseStatus(min: 200, max: 299): streamResponse,
      const DefaultResponseStatus(): ResponseObject(
        name: 'Complete',
        context: context,
        headers: const {},
        description: '',
        bodies: {
          ResponseBody(
            model: IntegerModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      ),
    };
    final generator = ParseGenerator(
      nameManager: names,
      package: 'api',
      backendGenerator: const HttpBackendGenerator(),
    );
    final selection = collapseWhitespace(
      generator
          .generateResponseSelectionMethod(operation)
          .accept(emitter)
          .toString(),
    );
    final parse = collapseWhitespace(
      generator
          .generateParseResponseMethod(operation)
          .accept(emitter)
          .toString(),
    );

    expect(
      selection,
      stringContainsInOrder([
        "case (var status, r'application/x-ndjson')",
        'return true;',
        'case (var status, _) when status >= 200 && status <= 299',
        'throw ResponseDecodingException(',
        "case (_, r'application/json'):",
        'return false;',
      ]),
    );
    expect(
      parse,
      stringContainsInOrder([
        "case (var status, r'application/x-ndjson')",
        'decodeResponseStream<int, BaseResponse>',
        'case (var status, _) when status >= 200 && status <= 299',
        'throw ResponseDecodingException(',
        "case (_, r'application/json'):",
        'decodeResponseJson<Object?>',
      ]),
    );
  });
}
