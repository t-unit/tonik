import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';
import 'package:tonik_generate/src/util/operation_parameter_generator.dart';

import '../transport/multipart_test_support.dart';

void main() {
  late NameManager nameManager;
  late NameGenerator nameGenerator;
  late Context context;
  late DartEmitter emitter;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('generateParameters', () {
    test('generates parameters for cookie parameters', () {
      final cookieParam = CookieParameterObject(
        name: 'sessionId',
        rawName: 'session_id',
        description: 'Session identifier',
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.name, 'sessionId');
      expect(parameters.first.required, isTrue);
      expect(parameters.first.named, isTrue);
      expect(parameters.first.type?.accept(emitter).toString(), 'String');
    });

    test('generates optional parameters for optional cookies', () {
      final cookieParam = CookieParameterObject(
        name: 'trackingId',
        rawName: 'tracking_id',
        description: 'Tracking identifier',
        isRequired: false,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.name, 'trackingId');
      expect(parameters.first.required, isFalse);
      expect(parameters.first.type?.accept(emitter).toString(), 'String?');
    });

    test('adds deprecation annotation for deprecated cookie parameters', () {
      final cookieParam = CookieParameterObject(
        name: 'oldCookie',
        rawName: 'old_cookie',
        description: 'Old cookie',
        isRequired: true,
        isDeprecated: true,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.annotations.length, 1);

      // Use object introspection for annotation.
      final annotation = parameters.first.annotations.first;
      expect(annotation, isA<InvokeExpression>());
      final invoke = annotation as InvokeExpression;
      expect(invoke.target, isA<Reference>());
      final ref = invoke.target as Reference;
      expect(ref.symbol, 'Deprecated');
      expect(ref.url, 'dart:core');
    });

    test('normalizes cookie parameter names', () {
      final cookieParam = CookieParameterObject(
        name: null,
        rawName: 'session_id',
        description: 'Session',
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // Name should be normalized from 'session_id' to 'sessionId'.
      expect(parameters.first.name, 'sessionId');
    });

    test('generates parameters for integer cookie', () {
      final cookieParam = CookieParameterObject(
        name: 'pageNum',
        rawName: 'page_num',
        description: 'Page number',
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: IntegerModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.name, 'pageNum');
      expect(parameters.first.type?.accept(emitter).toString(), 'int');
    });

    test('generates parameters for boolean cookie', () {
      final cookieParam = CookieParameterObject(
        name: 'debugMode',
        rawName: 'debug_mode',
        description: 'Debug mode',
        isRequired: false,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: BooleanModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.name, 'debugMode');
      expect(parameters.first.type?.accept(emitter).toString(), 'bool?');
    });

    test('adds type suffix when cookie name conflicts with other params', () {
      final pathParam = PathParameterObject(
        name: null,
        rawName: 'id',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final cookieParam = CookieParameterObject(
        name: null,
        rawName: 'id',
        description: null,
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test/{id}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 2);

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('idPath'));
      expect(paramNames, contains('idCookie'));
    });

    test('includes cookies along with other parameter types', () {
      final pathParam = PathParameterObject(
        name: null,
        rawName: 'userId',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'filter',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final headerParam = RequestHeaderObject(
        name: null,
        rawName: 'X-Api-Key',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const RequestHeaderStyle(
          encoding: HeaderParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final cookieParam = CookieParameterObject(
        name: null,
        rawName: 'session_id',
        description: null,
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/users/{userId}',
        method: HttpMethod.get,
        headers: {headerParam},
        queryParameters: {queryParam},
        pathParameters: {pathParam},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 4);

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('userId'));
      expect(paramNames, contains('filter'));
      expect(paramNames, contains('apiKey')); // x- prefix removed.
      expect(paramNames, contains('sessionId'));
    });
  });

  group('multipart per-part header parameters', () {
    test('generates parameter for property with one header', () {
      final partModel1 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel1, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Rate-Limit-Limit': ResponseHeaderObject(
                  name: 'X-Rate-Limit-Limit',
                  context: context,
                  description: 'Rate limit',
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: IntegerModel(context: context),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // body + one header param
      expect(parameters.length, 2);
      final headerParam = parameters.firstWhere(
        (p) => p.name == 'fileRateLimitLimit',
      );
      expect(headerParam.named, isTrue);
      expect(headerParam.required, isTrue);
      expect(headerParam.type?.accept(emitter).toString(), 'int');
    });

    test('generates multiple header parameters for multiple headers', () {
      final partModel2 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel2, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Rate-Limit-Limit': ResponseHeaderObject(
                  name: 'X-Rate-Limit-Limit',
                  context: context,
                  description: 'Rate limit',
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: IntegerModel(context: context),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
                'X-Custom-Tag': ResponseHeaderObject(
                  name: 'X-Custom-Tag',
                  context: context,
                  description: 'Custom tag',
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: false,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // body + two header params
      expect(parameters.length, 3);

      final rateLimitParam = parameters.firstWhere(
        (p) => p.name == 'fileRateLimitLimit',
      );
      expect(rateLimitParam.required, isTrue);
      expect(rateLimitParam.type?.accept(emitter).toString(), 'int');

      final customTagParam = parameters.firstWhere(
        (p) => p.name == 'fileCustomTag',
      );
      expect(customTagParam.required, isFalse);
      expect(customTagParam.type?.accept(emitter).toString(), 'String?');
    });

    test(
      'optional property with required header produces optional parameter',
      () {
        final partModel3 = _multipartContent(
          rawContentType: 'multipart/form-data',
          name: 'UploadForm',
          parts: [
            MultipartPartFixture(
              encoding: _binaryEncoding,
              name: 'avatar',
              model: BinaryModel(context: context),
              isRequired: false,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
            ),
          ],
          context: context,
          examples: const [],
        );
        final requestBody = RequestBodyObject(
          name: 'uploadBody',
          context: context,
          description: null,
          isRequired: true,
          content: {
            _withEncoding(partModel3, {
              'avatar': PartEncoding(
                contentType: ContentType.bytes,
                rawContentType: 'application/octet-stream',
                headers: {
                  'X-Custom': ResponseHeaderObject(
                    name: 'X-Custom',
                    context: context,
                    description: null,
                    serialization: const ResponseHeaderStyle(
                      encoding: ResponseHeaderEncoding.simple,
                      explode: false,
                    ),
                    model: StringModel(context: context),
                    isRequired: true,
                    isDeprecated: false,
                    examples: const [],
                  ),
                },
                style: null,
                explode: null,
                allowReserved: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            }),
          },
        );

        final operation = Operation(
          operationId: 'upload',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/upload',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          requestBody: requestBody,
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
        );

        final parameters = generateParameters(
          operation: operation,
          nameManager: nameManager,
          package: 'api',
        );

        final headerParam = parameters.firstWhere(
          (p) => p.name == 'avatarCustom',
        );
        // Optional because the property itself is optional.
        expect(headerParam.required, isFalse);
        expect(headerParam.type?.accept(emitter).toString(), 'String?');
      },
    );

    test('does not filter out Content-Type header', () {
      final partModel4 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel4, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'Content-Type': ResponseHeaderObject(
                  name: 'Content-Type',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: false,
                  isDeprecated: false,
                  examples: const [],
                ),
                'X-Custom': ResponseHeaderObject(
                  name: 'X-Custom',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: false,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // body + Content-Type + X-Custom (Content-Type is not filtered)
      expect(parameters.length, 3);
      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('body'));
      expect(paramNames, contains('fileContentType'));
      expect(paramNames, contains('fileCustom'));
    });

    test('no extra parameters for property without headers', () {
      final partModel5 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'name',
            model: StringModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel5, {
            'name': const PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // Only body parameter, no extra header params.
      expect(parameters.length, 1);
      expect(parameters.first.name, 'body');
    });

    test('multipart header parameter name does not collide with query '
        'parameter of same normalized name', () {
      // Query param "file_custom" normalizes to "fileCustom".
      // Multipart header "X-Custom" on property "file" also normalizes to
      // "fileCustom". We need unique names.
      final partModel6 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel6, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Custom': ResponseHeaderObject(
                  name: 'X-Custom',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'file_custom',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // body + query param + multipart header param = 3 parameters.
      expect(parameters.length, 3);

      final paramNames = parameters.map((p) => p.name).toList();
      // All names must be unique.
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('multipart header parameter does not collide with cancellation', () {
      final model = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'c',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(model, {
            'c': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'ancellation': ResponseHeaderObject(
                  name: 'ancellation',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );
      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.map((parameter) => parameter.name).toList(), [
        'body',
        'cAncellationPartHeader',
      ]);
    });

    test('multipart headers remain unique after repeated normalization '
        'collisions', () {
      final model = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final headers = {
        for (final rawName in ['X-Trace-Id', 'Trace-Id', 'Trace_Id'])
          rawName: ResponseHeaderObject(
            name: rawName,
            context: context,
            description: null,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            model: StringModel(context: context),
            isRequired: true,
            isDeprecated: false,
            examples: const [],
          ),
      };
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(model, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: headers,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );
      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameterNames = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      ).map((parameter) => parameter.name).toList();

      expect(parameterNames, [
        'body',
        'fileTraceId',
        'fileTraceIdPartHeader',
        'fileTraceIdPartHeader2',
      ]);
    });

    test('generates deprecated annotation for deprecated multipart header', () {
      final partModel7 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel7, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Legacy': ResponseHeaderObject(
                  name: 'X-Legacy',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: false,
                  isDeprecated: true,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final headerParam = parameters.firstWhere((p) => p.name != 'body');
      expect(headerParam.annotations, hasLength(1));
      expect(
        headerParam.annotations.first.accept(emitter).toString(),
        contains('Deprecated'),
      );
    });

    test('resolves ResponseHeaderAlias to underlying header object', () {
      final underlyingHeader = ResponseHeaderObject(
        name: 'X-Trace-Id',
        context: context,
        description: 'Trace identifier',
        serialization: const ResponseHeaderStyle(
          encoding: ResponseHeaderEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        isRequired: true,
        isDeprecated: false,
        examples: const [],
      );

      final bodyModel = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );

      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: 'Upload',
        isRequired: true,
        content: {
          _withEncoding(bodyModel, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Trace-Id': ResponseHeaderAlias(
                  name: 'X-Trace-Id',
                  context: context,
                  header: underlyingHeader,
                  description: null,
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      // body + 1 resolved header = 2 parameters.
      expect(parameters.length, 2);

      final headerParam = parameters.firstWhere((p) => p.name != 'body');
      expect(headerParam.name, 'fileTraceId');
      expect(headerParam.required, isTrue);
      // The type should come from the resolved underlying header (String).
      final typeCode = headerParam.type?.accept(emitter).toString();
      expect(typeCode, contains('String'));
    });

    test('per-part header backed by an alias with a default does not receive a '
        'defaultTo or static const field (defaults pipeline is operation '
        'parameters only)', () {
      final aliasedModel = AliasModel(
        name: 'TraceIdHeader',
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: 'static-trace-id',
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final partModel8 = _multipartContent(
        rawContentType: 'multipart/form-data',
        name: 'UploadForm',
        parts: [
          MultipartPartFixture(
            encoding: _binaryEncoding,
            name: 'file',
            model: BinaryModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
          ),
        ],
        context: context,
        examples: const [],
      );
      final requestBody = RequestBodyObject(
        name: 'uploadBody',
        context: context,
        description: null,
        isRequired: true,
        content: {
          _withEncoding(partModel8, {
            'file': PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Trace-Id': ResponseHeaderObject(
                  name: 'X-Trace-Id',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: aliasedModel,
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          }),
        },
      );

      final operation = Operation(
        operationId: 'upload',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/upload',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final headerParam = parameters.firstWhere((p) => p.name == 'fileTraceId');
      expect(headerParam.defaultTo, isNull);
      expect(headerParam.required, isTrue);
    });
  });

  group('body parameter name collision', () {
    test('adds Query suffix to query parameter named body when '
        'request body is present', () {
      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'body',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final requestBody = RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: ClassModel(
              name: 'Payload',
              properties: const [],
              context: context,
              isDeprecated: false,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final operation = Operation(
        operationId: 'createWithBodyQuery',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('body'));
      expect(paramNames, contains('bodyQuery'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('adds Header suffix to header parameter named body when '
        'request body is present', () {
      final headerParam = RequestHeaderObject(
        name: null,
        rawName: 'body',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const RequestHeaderStyle(
          encoding: HeaderParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final requestBody = RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: ClassModel(
              name: 'Payload',
              properties: const [],
              context: context,
              isDeprecated: false,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final operation = Operation(
        operationId: 'createWithBodyHeader',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.post,
        headers: {headerParam},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('body'));
      expect(paramNames, contains('bodyHeader'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('adds Cookie suffix to cookie parameter named body when '
        'request body is present', () {
      final cookieParam = CookieParameterObject(
        name: null,
        rawName: 'body',
        description: null,
        isRequired: false,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final requestBody = RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: ClassModel(
              name: 'Payload',
              properties: const [],
              context: context,
              isDeprecated: false,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final operation = Operation(
        operationId: 'createWithBodyCookie',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('body'));
      expect(paramNames, contains('bodyCookie'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test(
      'does not add suffix when parameter named body has no request body',
      () {
        final queryParam = QueryParameterObject(
          name: null,
          rawName: 'body',
          description: null,
          isRequired: false,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: StringModel(context: context),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final operation = Operation(
          operationId: 'getWithBody',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/test',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {queryParam},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );

        final parameters = generateParameters(
          operation: operation,
          nameManager: nameManager,
          package: 'api',
        );

        expect(parameters.length, 1);
        expect(parameters.first.name, 'body');
      },
    );
  });

  group('OpenAPI cancelToken parameters', () {
    test('preserves a query parameter named cancelToken', () {
      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'cancelToken',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithCancelTokenQuery',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('cancelToken'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('preserves a path parameter named cancelToken', () {
      final pathParam = PathParameterObject(
        name: null,
        rawName: 'cancelToken',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithCancelTokenPath',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test/{cancelToken}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('cancelToken'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('preserves a header parameter named cancelToken', () {
      final headerParam = RequestHeaderObject(
        name: null,
        rawName: 'cancelToken',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const RequestHeaderStyle(
          encoding: HeaderParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithCancelTokenHeader',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: {headerParam},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('cancelToken'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('preserves a cookie parameter named cancelToken', () {
      final cookieParam = CookieParameterObject(
        name: null,
        rawName: 'cancelToken',
        description: null,
        isRequired: false,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithCancelTokenCookie',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {cookieParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('cancelToken'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('preserves a query parameter named cancelToken when '
        'request body is present', () {
      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'cancelToken',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final requestBody = RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: ClassModel(
              name: 'Payload',
              properties: const [],
              context: context,
              isDeprecated: false,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final operation = Operation(
        operationId: 'createWithCancelTokenQuery',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.post,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        requestBody: requestBody,
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final paramNames = parameters.map((p) => p.name).toList();
      expect(paramNames, contains('body'));
      expect(paramNames, contains('cancelToken'));
      expect(
        paramNames.toSet().length,
        paramNames.length,
        reason: 'Parameter names must be unique: $paramNames',
      );
    });

    test('preserves an unrelated query parameter named token', () {
      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'token',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithToken',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.name, 'token');
    });
  });

  group('cancellation parameter name collision', () {
    test('adds Query suffix to a query parameter named cancellation', () {
      final queryParam = QueryParameterObject(
        name: null,
        rawName: 'cancellation',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getWithCancellationQuery',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.map((parameter) => parameter.name).toList(), [
        'cancellationQuery',
      ]);
    });
  });

  group('generateParameters — defaultsByName', () {
    Operation operationWith({
      Set<QueryParameterObject> queryParameters = const {},
      Set<PathParameterObject> pathParameters = const {},
      Set<RequestHeaderObject> headers = const {},
      Set<CookieParameterObject> cookieParameters = const {},
      String path = '/things',
    }) => Operation(
      operationId: 'op',
      context: context,
      tags: const {},
      isDeprecated: false,
      path: path,
      method: HttpMethod.get,
      headers: headers,
      queryParameters: queryParameters,
      pathParameters: pathParameters,
      cookieParameters: cookieParameters,
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      summary: null,
      description: null,
      requestBody: null,
    );

    test('optional query string with materialised default becomes non-required '
        'with defaultTo and non-nullable type', () {
      final region = QueryParameterObject(
        name: 'region',
        rawName: 'region',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: 'us',
        nameOverride: null,
      );

      final operation = operationWith(queryParameters: {region});
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'region': const OperationParameterDefault.local(
            memberName: 'regionDefault',
          ),
        },
      );

      expect(parameters.length, 1);
      final param = parameters.single;
      expect(param.name, 'region');
      expect(param.required, isFalse);
      expect(param.named, isTrue);
      expect(param.defaultTo?.accept(emitter).toString(), 'regionDefault');
      expect(param.type?.accept(emitter).toString(), 'String');
    });

    test('required query int with materialised default becomes non-required '
        'with defaultTo', () {
      final page = QueryParameterObject(
        name: 'page',
        rawName: 'page',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: IntegerModel(context: context),
        context: context,
        examples: const [],
        defaultValue: 1,
        nameOverride: null,
      );

      final operation = operationWith(queryParameters: {page});
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'page': const OperationParameterDefault.local(
            memberName: 'pageDefault',
          ),
        },
      );

      final param = parameters.single;
      expect(param.required, isFalse);
      expect(param.defaultTo?.accept(emitter).toString(), 'pageDefault');
      expect(param.type?.accept(emitter).toString(), 'int');
    });

    test('header integer with materialised default exposes defaultTo + '
        'non-nullable int type', () {
      final retries = RequestHeaderObject(
        name: 'retries',
        rawName: 'X-Retries',
        description: null,
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const RequestHeaderStyle(
          encoding: HeaderParameterEncoding.simple,
          explode: false,
        ),
        model: IntegerModel(context: context),
        context: context,
        examples: const [],
        defaultValue: 5,
        nameOverride: null,
      );

      final operation = operationWith(headers: {retries});
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'retries': const OperationParameterDefault.local(
            memberName: 'retriesDefault',
          ),
        },
      );

      final param = parameters.single;
      expect(param.name, 'retries');
      expect(param.required, isFalse);
      expect(param.defaultTo?.accept(emitter).toString(), 'retriesDefault');
      expect(param.type?.accept(emitter).toString(), 'int');
    });

    test('cookie boolean with materialised default exposes defaultTo + '
        'non-nullable bool type', () {
      final tracking = CookieParameterObject(
        name: 'tracking',
        rawName: 'tracking',
        description: null,
        isRequired: false,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: BooleanModel(context: context),
        context: context,
        examples: const [],
        defaultValue: false,
        nameOverride: null,
      );

      final operation = operationWith(cookieParameters: {tracking});
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'tracking': const OperationParameterDefault.local(
            memberName: 'trackingDefault',
          ),
        },
      );

      final param = parameters.single;
      expect(param.name, 'tracking');
      expect(param.required, isFalse);
      expect(param.defaultTo?.accept(emitter).toString(), 'trackingDefault');
      expect(param.type?.accept(emitter).toString(), 'bool');
    });

    test('path string with materialised default becomes non-required + '
        'defaultTo, no warning', () {
      final id = PathParameterObject(
        name: 'id',
        rawName: 'id',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: 'x',
        nameOverride: null,
      );

      final operation = operationWith(
        pathParameters: {id},
        path: '/things/{id}',
      );
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'id': const OperationParameterDefault.local(memberName: 'idDefault'),
        },
      );

      final param = parameters.single;
      expect(param.required, isFalse);
      expect(param.defaultTo?.accept(emitter).toString(), 'idDefault');
      expect(param.type?.accept(emitter).toString(), 'String');
    });

    test('parameter without a defaults entry retains normal required/optional '
        'rules — defaultTo stays null', () {
      final region = QueryParameterObject(
        name: 'region',
        rawName: 'region',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = operationWith(queryParameters: {region});
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      final param = parameters.single;
      expect(param.required, isTrue);
      expect(param.defaultTo, isNull);
      expect(param.type?.accept(emitter).toString(), 'String');
    });

    test('runtime-default path parameter (DateTime, isRequired=true) preserves '
        'required + non-nullable type, wires no defaultTo — static getter is '
        'not const', () {
      final since = PathParameterObject(
        name: 'since',
        rawName: 'since',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: DateTimeModel(context: context),
        context: context,
        examples: const [],
        defaultValue: '2024-01-01T00:00:00Z',
        nameOverride: null,
      );

      final operation = operationWith(
        pathParameters: {since},
        path: '/things/{since}',
      );
      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
        defaultsByName: {
          'since': const OperationParameterDefault.local(
            memberName: 'sinceDefault',
            isRuntime: true,
          ),
        },
      );

      final param = parameters.single;
      expect(param.name, 'since');
      expect(param.named, isTrue);
      expect(param.required, isTrue);
      expect(param.defaultTo, isNull);
      expect(param.type?.accept(emitter).toString(), 'DateTime');
    });

    test(
      'runtime-default query parameter (DateTime) keeps nullable type, '
      'is not required, and wires no defaultTo — static getter is not const',
      () {
        final since = QueryParameterObject(
          name: 'since',
          rawName: 'since',
          description: null,
          isRequired: false,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: DateTimeModel(context: context),
          context: context,
          examples: const [],
          defaultValue: '2024-01-01T00:00:00Z',
          nameOverride: null,
        );

        final operation = operationWith(queryParameters: {since});
        final parameters = generateParameters(
          operation: operation,
          nameManager: nameManager,
          package: 'api',
          defaultsByName: {
            'since': const OperationParameterDefault.local(
              memberName: 'sinceDefault',
              isRuntime: true,
            ),
          },
        );

        final param = parameters.single;
        expect(param.name, 'since');
        expect(param.named, isTrue);
        expect(param.required, isFalse);
        expect(param.defaultTo, isNull);
        expect(param.type?.accept(emitter).toString(), 'DateTime?');
      },
    );
  });
}

MultipartRequestContent _multipartContent({
  required String rawContentType,
  required String name,
  required List<MultipartPartFixture> parts,
  required Context context,
  required List<Example> examples,
}) => multipartRequestContentFixture(
  model: ClassModel(
    name: name,
    context: context,
    properties: [for (final part in parts) part.property],
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    unionKeys: const {},
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  ),
  encoding: {for (final part in parts) part.property.name: part.encoding},
  rawContentType: rawContentType,
  examples: examples,
  wireContentType: null,
  textEncoding: TextEncoding.utf8,
);

final class MultipartPartFixture._({
  required final Property property,
  required final PartEncoding encoding,
}) {
  new({
    required String name,
    required Model model,
    required bool isRequired,
    required bool isNullable,
    required bool isDeprecated,
    required List<Example> examples,
    required Object? defaultValue,
    required PartEncoding encoding,
  }) : this._(
         property: Property(
           name: name,
           model: model,
           isRequired: isRequired,
           isNullable: isNullable,
           isDeprecated: isDeprecated,
           examples: examples,
           defaultValue: defaultValue,
           isReadOnly: false,
           isWriteOnly: false,
           nameOverride: null,
           description: null,
         ),
         encoding: encoding,
       );
}

MultipartRequestContent _withEncoding(
  MultipartRequestContent content,
  Map<String, PartEncoding> byName,
) => multipartRequestContentFixture(
  model: content.model,
  encoding: {
    for (final part in content.layout.fields) part.wireName: part.encoding,
    ...byName,
  },
  rawContentType: content.rawContentType,
  wireContentType: content.wireContentType,
  textEncoding: content.textEncoding,
  examples: content.examples,
);

const _binaryEncoding = PartEncoding(
  contentType: ContentType.bytes,
  rawContentType: 'application/octet-stream',
  headers: null,
  style: null,
  explode: null,
  allowReserved: null,
  wireContentType: null,
  textEncoding: TextEncoding.utf8,
);
