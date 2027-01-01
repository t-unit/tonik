import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

MultipartRequestContent multipartRequestContentForTest({
  required Model model,
  required Map<String, PartEncoding> encoding,
  required String rawContentType,
  required List<Example> examples,
  required String? wireContentType,
  required TextEncoding textEncoding,
}) => MultipartRequestContent(
  model: model,
  encoding: encoding,
  rawContentType: rawContentType,
  examples: examples,
  wireContentType: wireContentType,
  textEncoding: textEncoding,
);

ApiDocument documentWithOperation({
  required Context context,
  Set<RequestHeader> requestHeaders = const {},
  Set<QueryParameter> queryParameters = const {},
  Set<PathParameter> pathParameters = const {},
  Set<CookieParameter> cookieParameters = const {},
  Set<ResponseHeader> responseHeaders = const {},
  Set<Response> responses = const {},
  Set<RequestHeader> operationHeaders = const {},
  Set<QueryParameter> operationQueryParameters = const {},
  Set<PathParameter> operationPathParameters = const {},
  Set<CookieParameter> operationCookieParameters = const {},
  Map<ResponseStatus, Response> operationResponses = const {},
}) => ApiDocument(
  title: 'Test API',
  version: '1.0.0',
  summary: null,
  description: null,
  contact: null,
  license: null,
  termsOfService: null,
  externalDocs: null,
  models: const {},
  responseHeaders: responseHeaders,
  requestHeaders: requestHeaders,
  servers: const {},
  operations: {
    Operation(
      operationId: 'search',
      context: context,
      path: '/search',
      method: HttpMethod.get,
      tags: const {},
      isDeprecated: false,
      headers: operationHeaders,
      queryParameters: operationQueryParameters,
      pathParameters: operationPathParameters,
      cookieParameters: operationCookieParameters,
      responses: operationResponses,
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      summary: null,
      description: null,
      requestBody: null,
    ),
  },
  responses: responses,
  queryParameters: queryParameters,
  pathParameters: pathParameters,
  cookieParameters: cookieParameters,
  requestBodies: const {},
);

void main() {
  group('ContentTypeNormalizer', () {
    late ContentTypeNormalizer normalizer;
    late List<LogRecord> logRecords;
    late Context context;

    setUp(() {
      logRecords = [];
      ContentTypeNormalizer.log.onRecord.listen(logRecords.add);
      normalizer = const ContentTypeNormalizer();
      context = Context.initial();
    });

    group('operation normalization', () {
      test('preserves unregistered request body when response changes', () {
        final requestBody = RequestBodyObject(
          name: null,
          context: context,
          description: 'JSON payload',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: IntegerModel(context: context),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              examples: const [],
              formEncoding: null,
            ),
          },
        );
        final response = ResponseObject(
          name: null,
          context: context,
          description: 'Text response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final operation = Operation(
          operationId: 'sendMessage',
          context: context,
          path: '/messages',
          method: HttpMethod.post,
          tags: {
            Tag(
              name: 'Messages',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: true,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {const ExplicitResponseStatus(statusCode: 201): response},
          securitySchemes: {},
          servers: const [
            Server(
              url: 'https://upload.example.com',
              name: null,
              description: null,
              variables: [],
            ),
          ],
          nameOverride: 'send',
          summary: 'Send a message',
          description: 'Sends a JSON payload',
          requestBody: requestBody,
        );
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {operation},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
        );

        final transformed = normalizer.apply(document);
        final result = transformed.operations.single;
        final resultResponse = result.responses.values.single as ResponseObject;

        expect(result, isNot(same(operation)));
        expect(result.requestBody, same(requestBody));
        expect(resultResponse.bodies.single.model, isA<StringModel>());
        expect(resultResponse, same(transformed.responses.single));
        expect(result.responses.keys, [
          const ExplicitResponseStatus(statusCode: 201),
        ]);
        expect(transformed.requestBodies, isEmpty);
        expect(result.operationId, 'sendMessage');
        expect(result.context, same(context));
        expect(result.path, '/messages');
        expect(result.method, HttpMethod.post);
        expect(result.tags, same(operation.tags));
        expect(result.isDeprecated, isTrue);
        expect(result.headers, same(operation.headers));
        expect(result.queryParameters, same(operation.queryParameters));
        expect(result.pathParameters, same(operation.pathParameters));
        expect(result.cookieParameters, same(operation.cookieParameters));
        expect(result.securitySchemes, same(operation.securitySchemes));
        expect(result.servers, same(operation.servers));
        expect(result.nameOverride, 'send');
        expect(result.summary, 'Send a message');
        expect(result.description, 'Sends a JSON payload');
        expect(operation.requestBody, same(requestBody));
        expect(operation.responses.values.single, same(response));
      });

      test('normalizes unregistered request body without response changes', () {
        final requestBody = RequestBodyObject(
          name: null,
          context: context,
          description: 'Text payload',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: IntegerModel(context: context),
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              wireContentType: 'text/plain; charset=utf-8',
              textEncoding: TextEncoding.utf8,
              examples: const [],
              formEncoding: null,
            ),
          },
        );
        final operation = Operation(
          operationId: null,
          context: context,
          path: '/messages',
          method: HttpMethod.post,
          tags: {},
          isDeprecated: false,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {},
          securitySchemes: {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: requestBody,
        );
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {operation},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
        );

        final transformed = normalizer.apply(document);
        final result = transformed.operations.single;
        final body = result.requestBody! as RequestBodyObject;
        final content = body.content.single as ModelRequestContent;

        expect(result, isNot(same(operation)));
        expect(content.model, isA<StringModel>());
        expect(content.rawContentType, 'text/plain');
        expect(content.wireContentType, 'text/plain; charset=utf-8');
        expect(content.textEncoding, TextEncoding.utf8);
        expect(body.description, 'Text payload');
        expect(body.isRequired, isTrue);
        expect(result.responses, isEmpty);
        expect(transformed.requestBodies, isEmpty);
        expect(transformed.responses, isEmpty);
      });

      test('normalizes unregistered response with absent request body', () {
        final response = ResponseObject(
          name: null,
          context: context,
          description: 'Binary response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/octet-stream',
              contentType: ContentType.bytes,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final operation = Operation(
          operationId: null,
          context: context,
          path: '/download',
          method: HttpMethod.get,
          tags: {},
          isDeprecated: false,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {const DefaultResponseStatus(): response},
          securitySchemes: {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {operation},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
        );

        final transformed = normalizer.apply(document);
        final result = transformed.operations.single;
        final body =
            (result.responses.values.single as ResponseObject).bodies.single;

        expect(result, isNot(same(operation)));
        expect(result.requestBody, isNull);
        expect(result.responses.keys, [const DefaultResponseStatus()]);
        expect(body.model, isA<BinaryModel>());
        expect(body.rawContentType, 'application/octet-stream');
        expect(transformed.responses, isEmpty);
        expect(transformed.requestBodies, isEmpty);
      });

      test('shares normalized alias targets with registered objects', () {
        final requestBody = RequestBodyObject(
          name: 'TextBody',
          context: context,
          description: null,
          isRequired: false,
          content: {
            ModelRequestContent(
              model: IntegerModel(context: context),
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              examples: const [],
              formEncoding: null,
            ),
          },
        );
        final requestAlias = RequestBodyAlias(
          name: 'BodyAlias',
          context: context,
          description: 'Request alias',
          requestBody: requestBody,
        );
        final response = ResponseObject(
          name: 'TextResponse',
          context: context,
          description: 'Text response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final responseAlias = ResponseAlias(
          name: 'ResponseAlias',
          context: context,
          description: 'Response alias',
          response: response,
        );
        final firstOperation = Operation(
          operationId: null,
          context: context,
          path: '/first',
          method: HttpMethod.post,
          tags: {},
          isDeprecated: false,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): responseAlias,
          },
          securitySchemes: {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: requestAlias,
        );
        final secondOperation = Operation(
          operationId: null,
          context: context,
          path: '/second',
          method: HttpMethod.post,
          tags: {},
          isDeprecated: false,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): responseAlias,
          },
          securitySchemes: {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: requestAlias,
        );
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {firstOperation, secondOperation},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
        );

        final transformed = normalizer.apply(document);
        final first = transformed.operations.first;
        final second = transformed.operations.last;
        final normalizedRequest = first.requestBody! as RequestBodyAlias;
        final normalizedResponse =
            first.responses.values.single as ResponseAlias;

        expect(second.requestBody, same(normalizedRequest));
        expect(second.responses.values.single, same(normalizedResponse));
        expect(
          normalizedRequest.requestBody,
          same(transformed.requestBodies.single),
        );
        expect(normalizedResponse.response, same(transformed.responses.single));
        expect(normalizedRequest.description, 'Request alias');
        expect(normalizedResponse.description, 'Response alias');
        expect(
          (normalizedRequest.resolvedContent.single as ModelRequestContent)
              .model,
          isA<StringModel>(),
        );
        expect(
          (normalizedResponse.response as ResponseObject).bodies.single.model,
          isA<StringModel>(),
        );
      });

      test('preserves operation when unregistered content is unchanged', () {
        final requestBody = RequestBodyObject(
          name: null,
          context: context,
          description: null,
          isRequired: false,
          content: {
            ModelRequestContent(
              model: IntegerModel(context: context),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              examples: const [],
              formEncoding: null,
            ),
          },
        );
        final response = ResponseObject(
          name: null,
          context: context,
          description: 'JSON response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final operation = Operation(
          operationId: null,
          context: context,
          path: '/messages',
          method: HttpMethod.post,
          tags: {},
          isDeprecated: false,
          headers: {},
          queryParameters: {},
          pathParameters: {},
          cookieParameters: {},
          responses: {const ExplicitResponseStatus(statusCode: 200): response},
          securitySchemes: {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: requestBody,
        );
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {operation},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
        );

        final transformed = normalizer.apply(document);

        expect(transformed.operations.single, same(operation));
        expect(transformed.operations.single.requestBody, same(requestBody));
        expect(
          transformed.operations.single.responses.values.single,
          same(response),
        );
        expect(transformed.requestBodies, isEmpty);
        expect(transformed.responses, isEmpty);
      });
    });

    test('preserves document metadata without body normalization', () {
      const contact = Contact(
        name: 'API Support',
        url: 'https://example.com/support',
        email: 'support@example.com',
      );
      const license = License(name: 'MIT', identifier: 'MIT', url: null);
      const externalDocs = ExternalDocumentation(
        description: 'API guide',
        url: 'https://example.com/docs',
      );
      final document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        summary: 'Summary',
        description: 'API description',
        contact: contact,
        license: license,
        termsOfService: 'https://example.com/terms',
        externalDocs: externalDocs,
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
      );

      final transformed = normalizer.apply(document);

      expect(transformed.summary, 'Summary');
      expect(transformed.description, 'API description');
      expect(transformed.contact, same(contact));
      expect(transformed.license, same(license));
      expect(transformed.termsOfService, 'https://example.com/terms');
      expect(transformed.externalDocs, same(externalDocs));
    });

    test('preserves document metadata while normalizing a response', () {
      const contact = Contact(
        name: 'API Support',
        url: 'https://example.com/support',
        email: 'support@example.com',
      );
      const license = License(name: 'MIT', identifier: 'MIT', url: null);
      const externalDocs = ExternalDocumentation(
        description: 'API guide',
        url: 'https://example.com/docs',
      );
      final response = ResponseObject(
        name: 'TextResponse',
        context: context,
        description: 'A text response',
        headers: const {},
        bodies: {
          ResponseBody(
            model: IntegerModel(context: context),
            rawContentType: 'text/plain',
            contentType: ContentType.text,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );
      final document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        summary: 'Summary',
        description: 'API description',
        contact: contact,
        license: license,
        termsOfService: 'https://example.com/terms',
        externalDocs: externalDocs,
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: {response},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
      );

      final transformed = normalizer.apply(document);
      final transformedResponse =
          transformed.responses.single as ResponseObject;

      expect(transformed.summary, 'Summary');
      expect(transformed.description, 'API description');
      expect(transformed.contact, same(contact));
      expect(transformed.license, same(license));
      expect(transformed.termsOfService, 'https://example.com/terms');
      expect(transformed.externalDocs, same(externalDocs));
      expect(transformedResponse.bodies.single.model, isA<StringModel>());
      expect(transformedResponse.bodies.single.rawContentType, 'text/plain');
    });

    test('preserves empty document metadata', () {
      const contact = Contact(name: '', url: '', email: '');
      const license = License(name: '', identifier: '', url: '');
      const externalDocs = ExternalDocumentation(description: '', url: '');
      final document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        summary: '',
        description: '',
        contact: contact,
        license: license,
        termsOfService: '',
        externalDocs: externalDocs,
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
      );

      final transformed = normalizer.apply(document);

      expect(transformed.summary, '');
      expect(transformed.description, '');
      expect(transformed.contact, same(contact));
      expect(transformed.license, same(license));
      expect(transformed.termsOfService, '');
      expect(transformed.externalDocs, same(externalDocs));
    });

    test('typed request text encodings survive model normalization', () {
      expect(TextEncoding.values, [
        TextEncoding.utf8,
        TextEncoding.latin1,
        TextEncoding.ascii,
      ]);

      final partProperty = Property(
        name: 'message',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      const partEncoding = PartEncoding(
        contentType: ContentType.text,
        rawContentType: 'text/plain; charset=iso-8859-1',
        wireContentType: 'text/plain; charset=iso-8859-1',
        textEncoding: TextEncoding.latin1,
        headers: null,
        style: null,
        explode: null,
        allowReserved: null,
      );
      final textContent = ModelRequestContent(
        model: BooleanModel(context: context),
        contentType: ContentType.text,
        rawContentType: 'text/plain; charset=us-ascii',
        wireContentType: 'text/plain; charset=us-ascii',
        textEncoding: TextEncoding.ascii,
        examples: const [],
        formEncoding: null,
      );
      final multipartContent = multipartRequestContentForTest(
        model: ClassModel(
          name: 'MultipartBody',
          properties: [partProperty],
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
        encoding: const {'message': partEncoding},
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      );
      final requestBody = RequestBodyObject(
        name: 'EncodedBody',
        context: context,
        description: null,
        isRequired: true,
        content: {textContent, multipartContent},
      );
      final document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: {requestBody},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      final transformed = normalizer.apply(document);
      final transformedBody =
          transformed.requestBodies.single as RequestBodyObject;
      final transformedText = transformedBody.content.singleWhere(
        (content) => content.contentType == ContentType.text,
      );
      final transformedMultipart = transformedBody.content.singleWhere(
        (content) => content.contentType == ContentType.multipart,
      );
      final transformedPart = (transformedMultipart as MultipartRequestContent)
          .layout
          .fields
          .single
          .encoding;

      expect(
        (transformedText as ModelRequestContent).model,
        isA<StringModel>(),
      );
      expect(transformedText.textEncoding, TextEncoding.ascii);
      expect(transformedText.wireContentType, 'text/plain; charset=us-ascii');
      expect(transformedMultipart.textEncoding, TextEncoding.utf8);
      expect(transformedPart.textEncoding, TextEncoding.latin1);
      expect(transformedPart.wireContentType, 'text/plain; charset=iso-8859-1');
    });

    group('ResponseBody normalization', () {
      test(
        'replaces model with BinaryModel for ContentType.bytes responses',
        () {
          final response = ResponseObject(
            name: 'FileResponse',
            context: context,
            description: 'A file download',
            headers: const {},
            bodies: Set.unmodifiable({
              ResponseBody(
                model: ClassModel(
                  name: 'FileMetadata',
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
                rawContentType: 'application/octet-stream',
                contentType: ContentType.bytes,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            }),
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: {response},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: const {},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedResponse =
              transformed.responses.first as ResponseObject;
          final body = transformedResponse.bodies.first;

          expect(body.model, isA<BinaryModel>());
          expect(body.rawContentType, 'application/octet-stream');
          expect(body.contentType, ContentType.bytes);
        },
      );

      test(
        'replaces model with StringModel for ContentType.text responses',
        () {
          final response = ResponseObject(
            name: 'TextResponse',
            context: context,
            description: 'A text response',
            headers: const {},
            bodies: Set.unmodifiable({
              ResponseBody(
                model: IntegerModel(context: context),
                rawContentType: 'text/plain',
                contentType: ContentType.text,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            }),
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: {response},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: const {},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedResponse =
              transformed.responses.first as ResponseObject;
          final body = transformedResponse.bodies.first;

          expect(body.model, isA<StringModel>());
        },
      );

      test('keeps original model for ContentType.json responses', () {
        final originalModel = ClassModel(
          name: 'User',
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
        );

        final response = ResponseObject(
          name: 'JsonResponse',
          context: context,
          description: 'A JSON response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: originalModel,
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedResponse =
            transformed.responses.first as ResponseObject;
        final body = transformedResponse.bodies.first;

        expect(body.model, isA<ClassModel>());
        expect((body.model as ClassModel).name, 'User');
      });

      test('keeps original model for ContentType.form responses', () {
        final originalModel = ClassModel(
          name: 'FormData',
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
        );

        final response = ResponseObject(
          name: 'FormResponse',
          context: context,
          description: 'A form-urlencoded response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: originalModel,
              rawContentType: 'application/x-www-form-urlencoded',
              contentType: ContentType.form,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedResponse =
            transformed.responses.first as ResponseObject;
        final body = transformedResponse.bodies.first;

        expect(body.model, isA<ClassModel>());
        expect((body.model as ClassModel).name, 'FormData');
      });

      test(
        'keeps BinaryModel for ContentType.json responses (nested binary)',
        () {
          final binaryModel = BinaryModel(context: context);

          final response = ResponseObject(
            name: 'JsonWithBinaryResponse',
            context: context,
            description: 'JSON with binary field',
            headers: const {},
            bodies: {
              ResponseBody(
                model: binaryModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: {response},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: const {},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedResponse =
              transformed.responses.first as ResponseObject;
          final body = transformedResponse.bodies.first;

          expect(body.model, isA<BinaryModel>());
        },
      );

      test('logs warning when replacing model for bytes content type', () {
        final response = ResponseObject(
          name: 'FileResponse',
          context: context.pushAll(['responses', 'FileResponse']),
          description: '',
          headers: const {},
          bodies: {
            ResponseBody(
              model: ClassModel(
                name: 'Wrong',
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
              rawContentType: 'application/octet-stream',
              contentType: ContentType.bytes,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        normalizer.apply(document);

        expect(logRecords, hasLength(1));
        expect(logRecords.first.level, Level.WARNING);
        expect(
          logRecords.first.message,
          contains('Replacing ClassModel with BinaryModel'),
        );
        expect(logRecords.first.message, contains('responses/FileResponse'));
      });

      test('handles ResponseAlias by normalizing referenced response', () {
        final referencedResponse = ResponseObject(
          name: 'OriginalResponse',
          context: context,
          description: '',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/octet-stream',
              contentType: ContentType.bytes,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final aliasResponse = ResponseAlias(
          name: 'AliasResponse',
          context: context,
          response: referencedResponse,
          description: null,
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {referencedResponse, aliasResponse},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedOriginal = transformed.responses.firstWhere(
          (r) => r.name == 'OriginalResponse',
        ) as ResponseObject;

        expect(transformedOriginal.bodies.first.model, isA<BinaryModel>());
      });

      test('preserves ResponseAlias when inner response is unchanged', () {
        final innerResponse = ResponseObject(
          name: 'JsonResponse',
          context: context,
          description: 'A JSON response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: ClassModel(
                name: 'User',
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
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final aliasContext = context.pushAll(['responses', 'MyAlias']);
        final alias = ResponseAlias(
          name: 'MyAlias',
          context: aliasContext,
          description: 'alias description',
          response: innerResponse,
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {innerResponse, alias},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedAlias = transformed.responses.firstWhere(
          (r) => r.name == 'MyAlias',
        );

        expect(transformedAlias, isA<ResponseAlias>());
        expect(transformedAlias.name, 'MyAlias');
        expect(transformedAlias.context, aliasContext);
        expect(transformedAlias.description, 'alias description');
      });

      test(
        'ResponseAlias retains own name/context when inner response changes',
        () {
          final innerResponse = ResponseObject(
            name: 'InnerResponse',
            context: context.pushAll(['responses', 'InnerResponse']),
            summary: 'Original summary',
            description: '',
            headers: const {},
            bodies: {
              ResponseBody(
                model: IntegerModel(context: context),
                rawContentType: 'application/octet-stream',
                contentType: ContentType.bytes,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          );

          final aliasContext = context.pushAll(['responses', 'AliasName']);
          final alias = ResponseAlias(
            name: 'AliasName',
            context: aliasContext,
            summary: 'Alias summary',
            description: 'my alias desc',
            response: innerResponse,
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: {innerResponse, alias},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: const {},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedAlias = transformed.responses.firstWhere(
            (r) => r.name == 'AliasName',
          ) as ResponseAlias;

          expect(transformedAlias.name, 'AliasName');
          expect(transformedAlias.context, aliasContext);
          expect(transformedAlias.summary, 'Alias summary');
          expect(transformedAlias.description, 'my alias desc');

          final normalizedInner = transformedAlias.response as ResponseObject;
          expect(normalizedInner.summary, 'Original summary');
          expect(normalizedInner.bodies.first.model, isA<BinaryModel>());
        },
      );

      test(
        'multiple aliases sharing inner response get same normalized instance',
        () {
          final sharedInner = ResponseObject(
            name: 'SharedResponse',
            context: context,
            description: '',
            headers: const {},
            bodies: {
              ResponseBody(
                model: IntegerModel(context: context),
                rawContentType: 'application/octet-stream',
                contentType: ContentType.bytes,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          );

          final alias1 = ResponseAlias(
            name: 'Alias1',
            context: context.pushAll(['responses', 'Alias1']),
            response: sharedInner,
            description: null,
          );

          final alias2 = ResponseAlias(
            name: 'Alias2',
            context: context.pushAll(['responses', 'Alias2']),
            response: sharedInner,
            description: null,
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: {sharedInner, alias1, alias2},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: const {},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedAlias1 = transformed.responses.firstWhere(
            (r) => r.name == 'Alias1',
          ) as ResponseAlias;
          final transformedAlias2 = transformed.responses.firstWhere(
            (r) => r.name == 'Alias2',
          ) as ResponseAlias;

          expect(
            identical(transformedAlias1.response, transformedAlias2.response),
            isTrue,
          );
        },
      );
    });

    group('RequestContent normalization', () {
      test(
        'replaces model with BinaryModel for ContentType.bytes requests',
        () {
          final requestBody = RequestBodyObject(
            name: 'FileUpload',
            context: context,
            description: 'Upload a file',
            isRequired: true,
            content: Set.unmodifiable({
              ModelRequestContent(
                model: StringModel(context: context),
                rawContentType: 'application/octet-stream',
                contentType: ContentType.bytes,
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            }),
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: {requestBody},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedBody =
              transformed.requestBodies.first as RequestBodyObject;
          final content = transformedBody.content.first as ModelRequestContent;

          expect(content.model, isA<BinaryModel>());
          expect(content.rawContentType, 'application/octet-stream');
          expect(content.contentType, ContentType.bytes);
        },
      );

      test('replaces model with StringModel for ContentType.text requests', () {
        final requestBody = RequestBodyObject(
          name: 'TextBody',
          context: context,
          description: 'Text body',
          isRequired: true,
          content: Set.unmodifiable({
            ModelRequestContent(
              model: BooleanModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          }),
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content = transformedBody.content.first as ModelRequestContent;

        expect(content.model, isA<StringModel>());
      });

      test('keeps original model for ContentType.json requests', () {
        final originalModel = ClassModel(
          name: 'CreateUserRequest',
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
        );

        final requestBody = RequestBodyObject(
          name: 'CreateUser',
          context: context,
          description: 'Create user',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: originalModel,
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content = transformedBody.content.first as ModelRequestContent;

        expect(content.model, isA<ClassModel>());
        expect((content.model as ClassModel).name, 'CreateUserRequest');
      });

      test('keeps original model for ContentType.form requests', () {
        final originalModel = ClassModel(
          name: 'FormRequest',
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
        );

        final requestBody = RequestBodyObject(
          name: 'SubmitForm',
          context: context,
          description: 'Submit form data',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: originalModel,
              rawContentType: 'application/x-www-form-urlencoded',
              contentType: ContentType.form,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content = transformedBody.content.first as ModelRequestContent;

        expect(content.model, isA<ClassModel>());
        expect((content.model as ClassModel).name, 'FormRequest');
      });

      test('preserves RequestBodyAlias when inner body is unchanged', () {
        final innerBody = RequestBodyObject(
          name: 'JsonBody',
          context: context,
          description: 'A JSON body',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: ClassModel(
                name: 'User',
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
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final aliasContext = context.pushAll(['requestBodies', 'MyAlias']);
        final alias = RequestBodyAlias(
          name: 'MyAlias',
          context: aliasContext,
          description: 'alias description',
          requestBody: innerBody,
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {innerBody, alias},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedAlias = transformed.requestBodies.firstWhere(
          (r) => r.name == 'MyAlias',
        );

        expect(transformedAlias, isA<RequestBodyAlias>());
        expect(transformedAlias.name, 'MyAlias');
        expect(transformedAlias.context, aliasContext);
        expect(transformedAlias.description, 'alias description');
      });

      test(
        'RequestBodyAlias retains own name/context when inner body changes',
        () {
          final innerBody = RequestBodyObject(
            name: 'InnerBody',
            context: context.pushAll(['requestBodies', 'InnerBody']),
            description: '',
            isRequired: true,
            content: {
              ModelRequestContent(
                model: DoubleModel(context: context),
                rawContentType: 'text/plain',
                contentType: ContentType.text,
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          final aliasContext = context.pushAll(['requestBodies', 'AliasName']);
          final alias = RequestBodyAlias(
            name: 'AliasName',
            context: aliasContext,
            description: 'my alias desc',
            requestBody: innerBody,
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: {innerBody, alias},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedAlias = transformed.requestBodies.firstWhere(
            (r) => r.name == 'AliasName',
          ) as RequestBodyAlias;

          expect(transformedAlias.name, 'AliasName');
          expect(transformedAlias.context, aliasContext);
          expect(transformedAlias.description, 'my alias desc');

          final normalizedInner =
              transformedAlias.requestBody as RequestBodyObject;
          expect(
            (normalizedInner.content.first as ModelRequestContent).model,
            isA<StringModel>(),
          );
        },
      );

      test(
        'multiple aliases sharing inner body get same normalized instance',
        () {
          final sharedInner = RequestBodyObject(
            name: 'SharedBody',
            context: context,
            description: '',
            isRequired: true,
            content: {
              ModelRequestContent(
                model: DoubleModel(context: context),
                rawContentType: 'text/plain',
                contentType: ContentType.text,
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          final alias1 = RequestBodyAlias(
            name: 'Alias1',
            context: context.pushAll(['requestBodies', 'Alias1']),
            requestBody: sharedInner,
            description: null,
          );

          final alias2 = RequestBodyAlias(
            name: 'Alias2',
            context: context.pushAll(['requestBodies', 'Alias2']),
            requestBody: sharedInner,
            description: null,
          );

          final document = ApiDocument(
            title: 'Test API',
            version: '1.0.0',
            models: const {},
            responseHeaders: const {},
            requestHeaders: const {},
            servers: const {},
            operations: const {},
            responses: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            requestBodies: {sharedInner, alias1, alias2},
            summary: null,
            description: null,
            contact: null,
            license: null,
            termsOfService: null,
            externalDocs: null,
          );

          final transformed = normalizer.apply(document);
          final transformedAlias1 = transformed.requestBodies.firstWhere(
            (r) => r.name == 'Alias1',
          ) as RequestBodyAlias;
          final transformedAlias2 = transformed.requestBodies.firstWhere(
            (r) => r.name == 'Alias2',
          ) as RequestBodyAlias;

          expect(
            identical(
              transformedAlias1.requestBody,
              transformedAlias2.requestBody,
            ),
            isTrue,
          );
        },
      );

      test('handles RequestBodyAlias by normalizing referenced body', () {
        final referencedBody = RequestBodyObject(
          name: 'OriginalBody',
          context: context,
          description: '',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: DoubleModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final aliasBody = RequestBodyAlias(
          name: 'AliasBody',
          context: context,
          requestBody: referencedBody,
          description: null,
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {referencedBody, aliasBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedOriginal = transformed.requestBodies.firstWhere(
          (r) => r.name == 'OriginalBody',
        ) as RequestBodyObject;

        expect(
          (transformedOriginal.content.first as ModelRequestContent).model,
          isA<StringModel>(),
        );
      });

      test('keeps multipart request content unchanged', () {
        final originalContent = multipartRequestContentForTest(
          model: ClassModel(
            name: 'MultipartData',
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
          encoding: const {},
          rawContentType: 'multipart/form-data',
          examples: const [],
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        );

        final requestBody = RequestBodyObject(
          name: 'UploadForm',
          context: context,
          description: 'Upload form data',
          isRequired: true,
          content: {originalContent},
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content = transformedBody.content.first;

        expect(content, same(originalContent));
      });

      test('preserves encoding when normalizing multipart request content', () {
        final fileProperty = Property(
          name: 'file',
          model: BinaryModel(context: context),
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        );
        const fileEncoding = PartEncoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
          headers: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        );

        final requestBody = RequestBodyObject(
          name: 'UploadForm',
          context: context,
          description: 'Upload with encoding',
          isRequired: true,
          content: {
            multipartRequestContentForTest(
              model: ClassModel(
                name: 'UploadData',
                properties: [fileProperty],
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
              encoding: const {'file': fileEncoding},
              rawContentType: 'multipart/form-data',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content =
            transformedBody.content.first as MultipartRequestContent;

        expect(
          (content.model as ClassModel).properties.single,
          same(fileProperty),
        );
        expect(
          content.layout.fields.single.encoding.contentType,
          fileEncoding.contentType,
        );
      });

      test('preserves encoding when normalizing form request content', () {
        final nameProperty = Property(
          name: 'name',
          model: StringModel(context: context),
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        );
        final encoding = {
          nameProperty: const FieldEncoding(
            allowReserved: true,
            style: EncodingStyle.form,
            explode: true,
          ),
        };

        final requestBody = RequestBodyObject(
          name: 'FilterForm',
          context: context,
          description: 'Form with encoding',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: ClassModel(
                name: 'FilterData',
                properties: [nameProperty],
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
              rawContentType: 'application/x-www-form-urlencoded',
              contentType: ContentType.form,
              formEncoding: encoding,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedBody =
            transformed.requestBodies.first as RequestBodyObject;
        final content = transformedBody.content.first as ModelRequestContent;

        expect(content.formEncoding, isNotNull);
        expect(content.formEncoding, encoding);
        expect(content.formEncoding!.keys.single, same(nameProperty));
      });

      test('logs warning when replacing model for text content type', () {
        final requestBody = RequestBodyObject(
          name: 'TextBody',
          context: context.pushAll(['requestBodies', 'TextBody']),
          description: '',
          isRequired: true,
          content: {
            ModelRequestContent(
              model: IntegerModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: {requestBody},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        normalizer.apply(document);

        expect(logRecords, hasLength(1));
        expect(logRecords.first.level, Level.WARNING);
        expect(
          logRecords.first.message,
          contains('Replacing IntegerModel with StringModel'),
        );
        expect(logRecords.first.message, contains('requestBodies/TextBody'));
      });
    });

    group('edge cases', () {
      test('returns document unchanged when no normalization needed', () {
        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        expect(transformed.responses, isEmpty);
        expect(transformed.requestBodies, isEmpty);
        expect(transformed.title, document.title);
        expect(transformed.summary, isNull);
        expect(transformed.description, isNull);
        expect(transformed.contact, isNull);
        expect(transformed.license, isNull);
        expect(transformed.termsOfService, isNull);
        expect(transformed.externalDocs, isNull);
      });

      test('handles multiple bodies in single response', () {
        final response = ResponseObject(
          name: 'MultiResponse',
          context: context,
          description: '',
          headers: const {},
          bodies: {
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/octet-stream',
              contentType: ContentType.bytes,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
            ResponseBody(
              model: BooleanModel(context: context),
              rawContentType: 'text/plain',
              contentType: ContentType.text,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final document = ApiDocument(
          title: 'Test API',
          version: '1.0.0',
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: const {},
          responses: {response},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          description: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        final transformed = normalizer.apply(document);
        final transformedResponse =
            transformed.responses.first as ResponseObject;
        final bodies = transformedResponse.bodies.toList();

        expect(
          bodies.where((b) => b.contentType == ContentType.bytes).first.model,
          isA<BinaryModel>(),
        );
        expect(
          bodies.where((b) => b.contentType == ContentType.text).first.model,
          isA<StringModel>(),
        );
        expect(
          bodies.where((b) => b.contentType == ContentType.json).first.model,
          isA<StringModel>(),
        );
      });
    });

    group('parameter and header content normalization', () {
      const textContent = ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );
      const jsonContent = ContentSerialization(
        contentType: ContentType.json,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );

      RequestHeaderObject requestHeader(ContentSerialization? content) =>
          RequestHeaderObject(
            name: 'Trace',
            rawName: 'X-Trace',
            description: null,
            isRequired: true,
            isDeprecated: false,
            allowEmptyValue: false,
            serialization:
                content ??
                const RequestHeaderStyle(
                  encoding: HeaderParameterEncoding.simple,
                  explode: false,
                ),
            model: IntegerModel(context: context),
            context: context.pushAll(['components', 'headers', 'Trace']),
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          );

      QueryParameterObject queryParameter(
        QueryParameterSerialization? content,
      ) => QueryParameterObject(
        name: 'Filter',
        rawName: 'filter',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization:
            content ??
            const QueryParameterStyle(
              encoding: QueryParameterEncoding.form,
              explode: true,
              allowReserved: false,
            ),
        model: IntegerModel(context: context),
        context: context.pushAll(['components', 'parameters', 'Filter']),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      PathParameterObject pathParameter(ContentSerialization? content) =>
          PathParameterObject(
            name: 'Selector',
            rawName: 'selector',
            description: null,
            isRequired: true,
            isDeprecated: false,
            allowEmptyValue: false,
            serialization:
                content ??
                const PathParameterStyle(
                  encoding: PathParameterEncoding.simple,
                  explode: false,
                ),
            model: IntegerModel(context: context),
            context: context.pushAll(['components', 'parameters', 'Selector']),
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          );

      CookieParameterObject cookieParameter(ContentSerialization? content) =>
          CookieParameterObject(
            name: 'Prefs',
            rawName: 'prefs',
            description: null,
            isRequired: true,
            isDeprecated: false,
            serialization:
                content ??
                const CookieParameterStyle(
                  encoding: CookieParameterEncoding.form,
                  explode: true,
                ),
            model: IntegerModel(context: context),
            context: context.pushAll(['components', 'parameters', 'Prefs']),
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          );

      ResponseHeaderObject responseHeader(ContentSerialization? content) =>
          ResponseHeaderObject(
            name: 'Rate',
            context: context.pushAll(['components', 'headers', 'Rate']),
            description: null,
            serialization:
                content ??
                const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
            model: IntegerModel(context: context),
            isRequired: true,
            isDeprecated: false,
            examples: const [],
          );

      ResponseObject responseWithHeader(ResponseHeader header) =>
          ResponseObject(
            name: 'RateLimited',
            context: context,
            description: '',
            headers: {'X-Rate': header},
            bodies: const {},
          );

      test('replaces text-content request header model with StringModel', () {
        final header = requestHeader(textContent);

        normalizer.apply(
          documentWithOperation(
            context: context,
            requestHeaders: {header},
            operationHeaders: {
              RequestHeaderAlias(
                name: 'Trace',
                header: header,
                context: context,
                description: null,
              ),
            },
          ),
        );

        expect(header.model, isA<StringModel>());
        expect(header.model.context, header.context);
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/headers/Trace',
        );
      });

      test('replaces text-content query parameter model with StringModel', () {
        final parameter = queryParameter(textContent);

        normalizer.apply(
          documentWithOperation(
            context: context,
            queryParameters: {parameter},
            operationQueryParameters: {
              QueryParameterAlias(
                name: 'Filter',
                parameter: parameter,
                context: context,
                description: null,
              ),
            },
          ),
        );

        expect(parameter.model, isA<StringModel>());
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/parameters/Filter',
        );
      });

      test('replaces text-content querystring model with StringModel', () {
        final parameter = queryParameter(
          const QuerystringContent(content: textContent),
        );

        normalizer.apply(
          documentWithOperation(
            context: context,
            queryParameters: {parameter},
            operationQueryParameters: {parameter},
          ),
        );

        expect(parameter.model, isA<StringModel>());
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/parameters/Filter',
        );
      });

      test('replaces text-content path parameter model with StringModel', () {
        final parameter = pathParameter(textContent);

        normalizer.apply(
          documentWithOperation(
            context: context,
            pathParameters: {parameter},
            operationPathParameters: {
              PathParameterAlias(
                name: 'Selector',
                parameter: parameter,
                context: context,
                description: null,
              ),
            },
          ),
        );

        expect(parameter.model, isA<StringModel>());
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/parameters/Selector',
        );
      });

      test('replaces text-content cookie parameter model with StringModel', () {
        final parameter = cookieParameter(textContent);

        normalizer.apply(
          documentWithOperation(
            context: context,
            cookieParameters: {parameter},
            operationCookieParameters: {
              CookieParameterAlias(
                name: 'Prefs',
                parameter: parameter,
                context: context,
                description: null,
              ),
            },
          ),
        );

        expect(parameter.model, isA<StringModel>());
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/parameters/Prefs',
        );
      });

      test('replaces text-content response header model with StringModel', () {
        final header = responseHeader(textContent);
        final response = responseWithHeader(
          ResponseHeaderAlias(
            name: 'Rate',
            header: header,
            context: context,
            description: null,
          ),
        );

        normalizer.apply(
          documentWithOperation(
            context: context,
            responseHeaders: {header},
            responses: {response},
            operationResponses: {
              const ExplicitResponseStatus(statusCode: 429): ResponseAlias(
                name: 'RateLimited',
                context: context,
                description: null,
                response: response,
              ),
            },
          ),
        );

        expect(header.model, isA<StringModel>());
        expect(logRecords.single.level, Level.WARNING);
        expect(
          logRecords.single.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/headers/Rate',
        );
      });

      test('replaces models of operation-only text-content parameter and '
          'response header with StringModel', () {
        final parameter = queryParameter(textContent);
        final header = responseHeader(textContent);

        normalizer.apply(
          documentWithOperation(
            context: context,
            operationQueryParameters: {parameter},
            operationResponses: {
              const ExplicitResponseStatus(statusCode: 429): responseWithHeader(
                header,
              ),
            },
          ),
        );

        expect(parameter.model, isA<StringModel>());
        expect(header.model, isA<StringModel>());
        expect(logRecords, hasLength(2));
        expect(
          logRecords.first.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/parameters/Filter',
        );
        expect(
          logRecords.last.message,
          'Replacing IntegerModel with StringModel for ContentType.text '
          'at components/headers/Rate',
        );
      });

      test('keeps nullable string model of text-content parameter', () {
        final model = AliasModel(
          model: StringModel(context: context),
          context: context,
          isNullable: true,
          defaultValue: null,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final parameter = queryParameter(textContent)..model = model;

        normalizer.apply(
          documentWithOperation(
            context: context,
            operationQueryParameters: {parameter},
          ),
        );

        expect(parameter.model, same(model));
        expect(parameter.model.isEffectivelyNullable, isTrue);
        expect(logRecords, isEmpty);
      });

      test('keeps models of json-content parameters and headers', () {
        final header = requestHeader(jsonContent);
        final query = queryParameter(jsonContent);
        final path = pathParameter(jsonContent);
        final cookie = cookieParameter(jsonContent);
        final response = responseHeader(jsonContent);
        final models = [
          header.model,
          query.model,
          path.model,
          cookie.model,
          response.model,
        ];

        normalizer.apply(
          documentWithOperation(
            context: context,
            operationHeaders: {header},
            operationQueryParameters: {query},
            operationPathParameters: {path},
            operationCookieParameters: {cookie},
            operationResponses: {
              const ExplicitResponseStatus(statusCode: 200): responseWithHeader(
                response,
              ),
            },
          ),
        );

        expect(header.model, same(models[0]));
        expect(query.model, same(models[1]));
        expect(path.model, same(models[2]));
        expect(cookie.model, same(models[3]));
        expect(response.model, same(models[4]));
        expect(logRecords, isEmpty);
      });

      test('keeps model and form encoding of form-content query parameter', () {
        final nameProperty = Property(
          name: 'name',
          model: StringModel(context: context),
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        );
        final model = ClassModel(
          name: 'Filter',
          properties: [nameProperty],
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
        );
        final encoding = {
          nameProperty: const FieldEncoding(
            allowReserved: true,
            style: EncodingStyle.form,
            explode: true,
          ),
        };
        final parameter = queryParameter(
          ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: encoding,
          ),
        )..model = model;

        normalizer.apply(
          documentWithOperation(
            context: context,
            operationQueryParameters: {parameter},
          ),
        );

        final content = parameter.serialization as ContentSerialization;
        expect(parameter.model, same(model));
        expect(content.formEncoding!.keys.single, same(nameProperty));
        expect(content.formEncoding, encoding);
        expect(logRecords, isEmpty);
      });

      test('keeps models of parameters and headers without content', () {
        final header = requestHeader(null);
        final query = queryParameter(null);
        final path = pathParameter(null);
        final cookie = cookieParameter(null);
        final response = responseHeader(null);
        final models = [
          header.model,
          query.model,
          path.model,
          cookie.model,
          response.model,
        ];

        normalizer.apply(
          documentWithOperation(
            context: context,
            operationHeaders: {header},
            operationQueryParameters: {query},
            operationPathParameters: {path},
            operationCookieParameters: {cookie},
            operationResponses: {
              const ExplicitResponseStatus(statusCode: 200): responseWithHeader(
                response,
              ),
            },
          ),
        );

        expect(header.model, same(models[0]));
        expect(query.model, same(models[1]));
        expect(path.model, same(models[2]));
        expect(cookie.model, same(models[3]));
        expect(response.model, same(models[4]));
        expect(logRecords, isEmpty);
      });
    });
  });
}
