import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  group('NameManager', () {
    late NameGenerator generator;
    late NameManager manager;
    late Context context;

    setUp(() {
      generator = NameGenerator();
      manager = NameManager(
        generator: generator,
        stableModelSorter: StableModelSorter(),
      );
      context = Context.initial();
    });

    test('caches generated names', () {
      final tag = Tag(
        name: 'pets',
        summary: null,
        description: null,
        nameOverride: null,
      );

      final name1 = manager.tagName(tag);
      final name2 = manager.tagName(tag);

      expect(name1, 'PetsApi');
      expect(name2, 'PetsApi', reason: 'Should return cached name');
    });

    group('responseWrapperNames', () {
      test('returns correct base and subclass names and caches result', () {
        final operation = Operation(
          operationId: '_testOperation',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/test',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: 'SuccessResponse',
              context: context,
              description: 'Success',
              headers: const {},
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 404): ResponseObject(
              name: 'NotFoundResponse',
              context: context,
              description: 'Not found',
              headers: const {},
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'text/plain',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );
        final (baseName, subclassNames) = manager.responseWrapperNames(
          operation,
        );
        expect(baseName, 'TestOperationResponse');
        expect(subclassNames.keys, containsAll(operation.responses.keys));
        expect(
          subclassNames[const ExplicitResponseStatus(statusCode: 200)],
          'TestOperationResponse200',
        );
        expect(
          subclassNames[const ExplicitResponseStatus(statusCode: 404)],
          'TestOperationResponse404',
        );
        // Should be cached
        final (baseName2, subclassNames2) = manager.responseWrapperNames(
          operation,
        );
        expect(identical(subclassNames, subclassNames2), isTrue);
        expect(baseName2, baseName);
      });
    });

    test('primes names in correct order', () {
      final models = [
        ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        ListModel(
          content: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      ];
      final responses = [
        ResponseAlias(
          name: 'user',
          context: context,
          response: ResponseObject(
            name: 'users',
            context: context,
            description: 'A user response',
            headers: {
              'Content-Type': ResponseHeaderObject(
                name: 'Content-Type',
                description: '',
                isRequired: true,
                isDeprecated: false,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                context: context,
                examples: const [],
              ),
            },
            bodies: {
              ResponseBody(
                model: StringModel(context: context),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
          description: null,
        ),
        ResponseObject(
          name: 'user',
          context: context,
          description: 'Another user response',
          headers: {
            'Content-Type': ResponseHeaderObject(
              name: 'Content-Type',
              description: '',
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: context),
              context: context,
              examples: const [],
            ),
          },
          bodies: const {},
        ),
      ];
      final tags = [
        Tag(name: 'user', summary: null, description: null, nameOverride: null),
      ];

      manager.prime(
        models: models,
        responses: responses,
        operations: const [],
        tags: tags,
        requestBodies: const [],
        servers: const [],
      );

      expect(manager.modelName(models[1]), 'AnonymousModel');
      expect(manager.modelName(models[0]), 'AnonymousModel2');

      // Both responses have headers, so both should be cached
      expect(manager.responseNames(responses[0]).baseName, 'User');
      expect(manager.responseNames(responses[1]).baseName, 'UserResponse');

      // First tag gets Api suffix immediately
      expect(manager.tagName(tags[0]), 'UserApi');

      // Test request body naming
      final requestBody = RequestBodyObject(
        name: 'test',
        context: context,
        description: '',
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/vnd.api+json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      // First request body gets base name
      final (name1, _) = manager.requestBodyNames(requestBody);
      expect(name1, 'Test');

      // Second request body with same name gets RequestBody suffix
      final requestBody2 = RequestBodyObject(
        name: 'test',
        context: context,
        description: '',
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/vnd.api+json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );
      final (name2, _) = manager.requestBodyNames(requestBody2);
      expect(name2, 'TestRequestBody');

      // Third request body with same name gets numbered suffix
      final requestBody3 = RequestBodyObject(
        name: 'test',
        context: context,
        description: '',
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/vnd.api+json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );
      final (name3, _) = manager.requestBodyNames(requestBody3);
      expect(name3, 'TestRequestBody2');

      expect(manager.requestBodyNameCache.length, 3);
      expect(manager.requestBodyNameCache.containsKey(requestBody), isTrue);
      expect(manager.requestBodyNameCache.containsKey(requestBody2), isTrue);
      expect(manager.requestBodyNameCache.containsKey(requestBody3), isTrue);

      // Verify subclass names are consistent
      final (_, subclassNames1) = manager.requestBodyNames(requestBody);
      expect(subclassNames1, {
        'application/json': 'TestJson',
        'application/vnd.api+json': 'TestVndApiJson',
      });

      final (_, subclassNames2) = manager.requestBodyNames(requestBody2);
      expect(subclassNames2, {
        'application/json': 'TestRequestBodyJson',
        'application/vnd.api+json': 'TestRequestBodyVndApiJson',
      });

      final (_, subclassNames3) = manager.requestBodyNames(requestBody3);
      expect(subclassNames3, {
        'application/json': 'TestRequestBody2Json',
        'application/vnd.api+json': 'TestRequestBody2VndApiJson',
      });
    });

    test('skips empty responses when priming', () {
      // Given: Create test responses
      final emptyResponse = ResponseObject(
        name: 'empty',
        context: context,
        headers: const {},
        description: '',
        bodies: const {},
      );

      final bodyOnlyResponse = ResponseObject(
        name: 'bodyOnly',
        context: context,
        headers: const {},
        description: '',
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final headersOnlyResponse = ResponseObject(
        name: 'headersOnly',
        context: context,
        headers: {
          'Content-Type': ResponseHeaderObject(
            name: 'Content-Type',
            description: '',
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            model: StringModel(context: context),
            context: context,
            examples: const [],
          ),
        },
        description: '',
        bodies: const {},
      );

      final completeResponse = ResponseObject(
        name: 'complete',
        context: context,
        headers: {
          'Content-Type': ResponseHeaderObject(
            name: 'Content-Type',
            description: '',
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            model: StringModel(context: context),
            context: context,
            examples: const [],
          ),
        },
        description: '',
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final emptyAlias = ResponseAlias(
        name: 'emptyAlias',
        context: context,
        response: emptyResponse,
        description: null,
      );

      // When: Prime the name manager
      manager.prime(
        models: const [],
        responses: [
          emptyResponse,
          bodyOnlyResponse,
          headersOnlyResponse,
          completeResponse,
          emptyAlias,
        ],
        operations: const [],
        tags: const [],
        requestBodies: const [],
        servers: const [],
      );

      // Then: Verify cache contents
      expect(manager.responseAndImplementationNames.length, 2);
      expect(
        manager.responseAndImplementationNames.containsKey(headersOnlyResponse),
        isTrue,
      );
      expect(
        manager.responseAndImplementationNames.containsKey(completeResponse),
        isTrue,
      );
      expect(
        manager.responseAndImplementationNames.containsKey(emptyResponse),
        isFalse,
      );
      expect(
        manager.responseAndImplementationNames.containsKey(bodyOnlyResponse),
        isFalse,
      );
      expect(
        manager.responseAndImplementationNames.containsKey(emptyAlias),
        isFalse,
      );

      // And: Verify name generation still works consistently
      final emptyName1 = manager.responseNames(emptyResponse).baseName;
      final emptyName2 = manager.responseNames(emptyResponse).baseName;
      expect(emptyName1, emptyName2);

      final bodyOnlyName1 = manager.responseNames(bodyOnlyResponse);
      final bodyOnlyName2 = manager.responseNames(bodyOnlyResponse);
      expect(bodyOnlyName1, bodyOnlyName2);

      final headersOnlyName1 = manager.responseNames(headersOnlyResponse);
      final headersOnlyName2 = manager.responseNames(headersOnlyResponse);
      expect(headersOnlyName1, headersOnlyName2);
      expect(headersOnlyName1.baseName, 'HeadersOnly');

      final completeName1 = manager.responseNames(completeResponse);
      final completeName2 = manager.responseNames(completeResponse);
      expect(completeName1, completeName2);
      expect(completeName1.baseName, 'Complete');

      final emptyAliasName1 = manager.responseNames(emptyAlias);
      final emptyAliasName2 = manager.responseNames(emptyAlias);
      expect(emptyAliasName1, emptyAliasName2);
    });

    test('skips request bodies with single or no content when priming', () {
      final emptyBody = RequestBodyObject(
        name: 'empty',
        context: context,
        description: '',
        isRequired: true,
        content: const {},
      );

      final singleContentBody = RequestBodyObject(
        name: 'single',
        context: context,
        description: '',
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final multiContentBody = RequestBodyObject(
        name: 'multi',
        context: context,
        description: '',
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.json,
            rawContentType: 'application/vnd.api+json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      final bodyAlias = RequestBodyAlias(
        name: 'alias',
        context: context,
        requestBody: singleContentBody,
        description: null,
      );

      manager.prime(
        models: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        requestBodies: [
          emptyBody,
          singleContentBody,
          multiContentBody,
          bodyAlias,
        ],
        servers: const [],
      );

      // Then: Verify cache contents
      expect(manager.requestBodyNameCache.length, 1);
      expect(
        manager.requestBodyNameCache.containsKey(multiContentBody),
        isTrue,
      );
      expect(manager.requestBodyNameCache.containsKey(emptyBody), isFalse);
      expect(
        manager.requestBodyNameCache.containsKey(singleContentBody),
        isFalse,
      );
      expect(manager.requestBodyNameCache.containsKey(bodyAlias), isFalse);

      // And: Verify name generation still works consistently
      final (emptyName1, _) = manager.requestBodyNames(emptyBody);
      final (emptyName2, _) = manager.requestBodyNames(emptyBody);
      expect(emptyName1, emptyName2);

      final (singleName1, _) = manager.requestBodyNames(singleContentBody);
      final (singleName2, _) = manager.requestBodyNames(singleContentBody);
      expect(singleName1, singleName2);

      final (multiName1, _) = manager.requestBodyNames(multiContentBody);
      final (multiName2, _) = manager.requestBodyNames(multiContentBody);
      expect(multiName1, multiName2);
      expect(multiName1, 'Multi');

      final (aliasName1, _) = manager.requestBodyNames(bodyAlias);
      final (aliasName2, _) = manager.requestBodyNames(bodyAlias);
      expect(aliasName1, aliasName2);

      // Verify subclass names for multi content body
      final (_, subclassNames) = manager.requestBodyNames(multiContentBody);
      expect(subclassNames, {
        'application/json': 'MultiJson',
        'application/vnd.api+json': 'MultiVndApiJson',
      });

      final (_, subclassNames2) = manager.requestBodyNames(multiContentBody);
      expect(subclassNames2, subclassNames);
    });

    test('caches and names responses with multiple bodies', () {
      final multiBodyResponse = ResponseObject(
        name: 'multiBody',
        context: context,
        description: '',
        headers: const {},
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/xml',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      manager.prime(
        models: const [],
        responses: [multiBodyResponse],
        operations: const [],
        tags: const [],
        requestBodies: const [],
        servers: const [],
      );

      expect(manager.responseAndImplementationNames.length, 1);
      expect(manager.responseNames(multiBodyResponse).baseName, 'MultiBody');
    });

    test('responseNames returns base name and implementation names', () {
      final response = ResponseObject(
        name: 'UserResponse',
        context: context,
        description: 'A user response',
        headers: const {},
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/xml',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final (:baseName, :implementationNames) = manager.responseNames(response);

      expect(baseName, 'UserResponse');
      expect(implementationNames, {
        'application/json': 'UserResponseJson',
        'application/xml': 'UserResponseXml',
      });

      // Verify caching
      final (baseName: baseName2, implementationNames: implementationNames2) =
          manager.responseNames(response);
      expect(baseName2, baseName);
      expect(identical(implementationNames, implementationNames2), isTrue);
    });

    test('responseNames handles content types with version numbers', () {
      final response = ResponseObject(
        name: 'UserResponse',
        context: context,
        description: 'A user response',
        headers: const {},
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json+v2',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final (:baseName, :implementationNames) = manager.responseNames(response);

      expect(baseName, 'UserResponse');
      expect(implementationNames, isEmpty);

      // Verify caching
      final (baseName: baseName2, implementationNames: implementationNames2) =
          manager.responseNames(response);
      expect(baseName2, baseName);
      expect(identical(implementationNames, implementationNames2), isTrue);
    });

    group('operationMethodName', () {
      test(r'starts with a lowercase letter when the path starts with $', () {
        final operation = Operation(
          operationId: null,
          context: context.pushAll(['paths', r'/$batch', 'post']),
          tags: const {},
          isDeprecated: false,
          path: r'/$batch',
          method: HttpMethod.post,
          headers: const {},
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

        expect(manager.operationMethodName(operation), 'batchPost');
      });

      test(
        r'starts with a lowercase letter when the operationId starts with $',
        () {
          final operation = Operation(
            operationId: r'$runBatch',
            context: context,
            tags: const {},
            isDeprecated: false,
            path: '/batch',
            method: HttpMethod.post,
            headers: const {},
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

          expect(manager.operationMethodName(operation), 'runBatch');
        },
      );

      test(r'escapes a keyword operationId that starts with $', () {
        final operation = Operation(
          operationId: r'$switch',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/switch',
          method: HttpMethod.get,
          headers: const {},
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

        expect(manager.operationMethodName(operation), r'$switch');
      });

      test('starts with a lowercase letter for the operationId Function', () {
        final operation = Operation(
          operationId: 'Function',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/function',
          method: HttpMethod.get,
          headers: const {},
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

        expect(manager.operationMethodName(operation), 'function');
      });
    });

    group('model naming behavior', () {
      late Context userContext;

      setUp(() {
        userContext = Context.initial().pushAll([
          'components',
          'schemas',
          'user',
        ]);
      });

      test(
        'named model keeps original name and anonymous model gets Model suffix',
        () {
          final models = [
            ClassModel(
              isDeprecated: false,
              name: 'User',
              properties: const [],
              context: userContext,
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
            ClassModel(
              isDeprecated: false,
              properties: const [],
              context: userContext,
              examples: const [],
              name: null,
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ];

          manager.prime(
            models: models,
            responses: const [],
            operations: const [],
            tags: const [],
            requestBodies: const [],
            servers: const [],
          );

          expect(manager.modelName(models[0]), 'User');
          expect(manager.modelName(models[1]), 'UserModel');
        },
      );

      test(
        'named model takes precedence over anonymous model with same context',
        () {
          final models = [
            ClassModel(
              isDeprecated: false,
              properties: const [],
              context: userContext,
              examples: const [],
              name: null,
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            ClassModel(
              isDeprecated: false,
              name: 'User',
              properties: const [],
              context: userContext,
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
          ];

          manager.prime(
            models: models,
            responses: const [],
            operations: const [],
            tags: const [],
            requestBodies: const [],
            servers: const [],
          );

          expect(manager.modelName(models[0]), 'UserModel');
          expect(manager.modelName(models[1]), 'User');
        },
      );
    });

    test('uses stable model key for sorting unnamed models', () {
      final sharedContext = context.push('Test').push('allOf');

      final model1 = AllOfModel(
        isDeprecated: false,
        models: [StringModel(context: sharedContext)],
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model2 = AllOfModel(
        isDeprecated: false,
        models: [IntegerModel(context: sharedContext)],
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      manager.prime(
        models: {model1, model2},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      final name1 = manager.modelName(model1);
      final name2 = manager.modelName(model2);

      // Different models should get different names.
      expect(name1, isNot(name2));
      expect(name1, startsWith('TestAllOf'));
      expect(name2, startsWith('TestAllOf'));
    });
  });

  test('escapes operation names of a path that starts with a digit', () {
    final manager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    final operation = Operation(
      operationId: null,
      context: Context.initial().pushAll([
        'paths',
        '/2010-04-01/accounts',
        'get',
      ]),
      tags: const {},
      isDeprecated: false,
      path: '/2010-04-01/accounts',
      method: HttpMethod.get,
      headers: const {},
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

    expect(manager.operationMethodName(operation), r'$20100401AccountsGet');
    expect(manager.operationFieldName(operation), r'_$20100401AccountsGet');
  });

  group('Server names with list-based caching', () {
    late NameGenerator generator;
    late NameManager manager;

    setUp(() {
      generator = NameGenerator();
      manager = NameManager(
        generator: generator,
        stableModelSorter: StableModelSorter(),
      );
    });

    test('caches and returns the same result for identical server lists', () {
      final servers = [
        const Server(
          url: 'https://api.example.com',
          name: null,
          description: null,
          variables: [],
        ),
        const Server(
          url: 'https://staging.example.com',
          name: null,
          description: null,
          variables: [],
        ),
        const Server(
          url: 'https://dev.example.com',
          name: null,
          description: null,
          variables: [],
        ),
      ];

      // First call should generate names
      final result1 = manager.serverNames(servers);

      // Generate a new identical list to test content equality
      final identicalContentServers = [
        const Server(
          url: 'https://api.example.com',
          name: null,
          description: null,
          variables: [],
        ),
        const Server(
          url: 'https://staging.example.com',
          name: null,
          description: null,
          variables: [],
        ),
        const Server(
          url: 'https://dev.example.com',
          name: null,
          description: null,
          variables: [],
        ),
      ];

      // Identity should be different but content equal
      expect(identical(servers, identicalContentServers), isFalse);

      // Second call with different list but same content should use cache
      final result2 = manager.serverNames(identicalContentServers);

      // Verify results match
      expect(result1.serverMap.length, result2.serverMap.length);
      expect(result1.baseName, result2.baseName);
      expect(result1.customName, result2.customName);

      // The cache should only have one entry despite using two different lists
      expect(manager.serverNamesCache.length, 1);

      // Check that corresponding servers in each list have the same names
      for (var i = 0; i < servers.length; i++) {
        final server1 = servers[i];
        final server2 = identicalContentServers[i];

        final name1 = result1.serverMap[server1];
        final name2 = result2.serverMap[server2];

        expect(name1, name2);
      }
    });

    test('primes names for a list of servers', () {
      final servers = [
        const Server(
          url: 'https://api.example.com',
          name: null,
          description: null,
          variables: [],
        ),
        const Server(
          url: 'https://staging.example.com',
          name: null,
          description: null,
          variables: [],
        ),
      ];

      // Prime the name manager
      manager.prime(
        models: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        requestBodies: const [],
        servers: servers,
      );

      // Create a cache key from the servers list
      final cacheKey = manager.createServerCacheKey(servers);

      // Verify the server names are cached
      expect(manager.serverNamesCache.length, 1);

      // Verify the cache contains the correct key
      expect(manager.serverNamesCache.containsKey(cacheKey), isTrue);

      // Get the cached result
      final cachedResult = manager.serverNamesCache[cacheKey]!;

      // Verify the cached result has correct server map size
      expect(cachedResult.serverMap.length, 2);

      // Check that the servers are properly mapped to their expected names
      for (final server in servers) {
        final name = cachedResult.serverMap[server];
        expect(name != null, isTrue);

        if (server.url == 'https://api.example.com') {
          expect(name!.startsWith('Api'), isTrue);
        } else if (server.url == 'https://staging.example.com') {
          expect(name!.startsWith('Staging'), isTrue);
        }
      }

      // Verify custom name exists
      expect(cachedResult.customName.contains('Custom'), isTrue);
    });

    test('server lists differing only by name are cached separately', () {
      const unnamed = Server(
        url: 'https://api.example.com',
        name: null,
        description: null,
        variables: [],
      );
      const named = Server(
        url: 'https://api.example.com',
        name: 'Primary',
        description: null,
        variables: [],
      );

      manager.serverNames([unnamed]);

      expect(manager.serverNames([named]).serverMap[named], 'PrimaryServer');
    });
  });

  group('nameOverride support', () {
    late NameGenerator generator;
    late NameManager manager;
    late Context context;

    setUp(() {
      generator = NameGenerator();
      manager = NameManager(
        generator: generator,
        stableModelSorter: StableModelSorter(),
      );
      context = Context.initial();
    });

    group('modelName', () {
      test('uses nameOverride when set on ClassModel', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'UserProfile',
          nameOverride: 'CustomUser',
          properties: const [],
          context: context,
          examples: const [],
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final name = manager.modelName(model);

        expect(name, 'CustomUser');
      });

      test('sanitizes and makes nameOverride unique', () {
        final model1 = ClassModel(
          isDeprecated: false,
          name: 'User',
          nameOverride: 'special-name',
          properties: const [],
          context: context,
          examples: const [],
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final model2 = ClassModel(
          isDeprecated: false,
          name: 'Profile',
          nameOverride: 'special_name',
          properties: const [],
          context: context.push('other'),
          examples: const [],
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final name1 = manager.modelName(model1);
        final name2 = manager.modelName(model2);

        expect(name1, 'SpecialName');
        expect(name2, 'SpecialNameModel');
      });

      test('uses generated name when nameOverride is null', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: context,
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

        final name = manager.modelName(model);

        expect(name, 'User');
      });

      test('uses nameOverride for EnumModel', () {
        final model = EnumModel(
          name: 'Status',
          nameOverride: 'CustomStatus',
          values: {const EnumEntry(value: 'active', nameOverride: null)},
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final name = manager.modelName(model);

        expect(name, 'CustomStatus');
      });

      test('uses nameOverride for AliasModel', () {
        final model = AliasModel(
          name: 'UserId',
          nameOverride: 'CustomId',
          model: StringModel(context: context),
          context: context,
          examples: const [],
          defaultValue: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final name = manager.modelName(model);

        expect(name, 'CustomId');
      });

      test('uses nameOverride for ListModel', () {
        final model = ListModel(
          name: 'UserList',
          nameOverride: 'Users',
          content: StringModel(context: context),
          context: context,
          examples: const [],
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final name = manager.modelName(model);

        expect(name, 'Users');
      });
    });

    group('operationName', () {
      test('uses nameOverride when set on Operation', () {
        final operation = Operation(
          operationId: 'getUserById',
          nameOverride: 'fetchUser',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          summary: null,
          description: null,
          requestBody: null,
        );

        final name = manager.operationName(operation);

        expect(name, 'FetchUser');
      });

      test('sanitizes and makes operationName override unique', () {
        final operation1 = Operation(
          operationId: 'getUser',
          nameOverride: 'fetch-user',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          summary: null,
          description: null,
          requestBody: null,
        );
        final operation2 = Operation(
          operationId: 'updateUser',
          nameOverride: 'fetch_user',
          context: context.push('other'),
          tags: const {},
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.put,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          summary: null,
          description: null,
          requestBody: null,
        );

        final name1 = manager.operationName(operation1);
        final name2 = manager.operationName(operation2);

        expect(name1, 'FetchUser');
        expect(name2, 'FetchUserOperation');
      });

      test('uses generated name when nameOverride is null', () {
        final operation = Operation(
          operationId: 'getUserById',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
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

        final name = manager.operationName(operation);

        expect(name, 'GetUserById');
      });

      test('caches operation filenames as names are generated', () {
        final operation = Operation(
          operationId: 'getUserById',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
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

        final filenames = manager.operationFilenames;
        expect(filenames, isEmpty);

        manager.operationName(operation);

        expect(identical(filenames, manager.operationFilenames), isTrue);
        expect(filenames, {'get_user_by_id.dart'});
        expect(
          () => filenames.add('another_operation.dart'),
          throwsUnsupportedError,
        );
      });

      test('caches operation base filename resolution', () {
        final operation = Operation(
          operationId: 'HttpOperation',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.get,
          headers: const {},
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
        manager.operationName(operation);

        final first = manager.operationBaseFilename('http_operation.dart');
        final second = manager.operationBaseFilename('http_operation.dart');

        expect(first, 'http_operation_base.dart');
        expect(identical(first, second), isTrue);
      });
    });

    group('tagName', () {
      test('uses nameOverride when set on Tag', () {
        final tag = Tag(
          name: 'users',
          summary: null,
          nameOverride: 'UserManagement',
          description: null,
        );
        final name = manager.tagName(tag);

        expect(name, 'UserManagementApi');
      });

      test('sanitizes and makes tagName override unique', () {
        final tag1 = Tag(
          name: 'users',
          summary: null,
          nameOverride: 'my-api',
          description: null,
        );
        final tag2 = Tag(
          name: 'products',
          summary: null,
          nameOverride: 'my_api',
          description: null,
        );

        final name1 = manager.tagName(tag1);
        final name2 = manager.tagName(tag2);

        expect(name1, 'MyApiApi');
        expect(name2, 'MyApiApi2');
      });

      test('uses generated name when nameOverride is null', () {
        final tag = Tag(
          name: 'pets',
          summary: null,
          description: null,
          nameOverride: null,
        );
        final name = manager.tagName(tag);

        expect(name, 'PetsApi');
      });
    });

    group('enumVariantNames', () {
      test('returns normalized names in iteration order for plain entries', () {
        final model = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry<String>(value: 'active', nameOverride: null),
            const EnumEntry<String>(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = manager.enumVariantNames(model);

        expect(result.valueNames, ['active', 'inactive']);
        expect(result.fallbackName, isNull);
      });

      test('respects nameOverride on entries', () {
        final model = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry<String>(value: 'active', nameOverride: 'Activated'),
            const EnumEntry<String>(
              value: 'inactive',
              nameOverride: 'Deactivated',
            ),
          },
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = manager.enumVariantNames(model);

        expect(result.valueNames, ['activated', 'deactivated']);
        expect(result.fallbackName, isNull);
      });

      test('emits fallbackName at the end when fallbackValue is set', () {
        final model = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry<String>(value: 'active', nameOverride: null),
            const EnumEntry<String>(value: 'inactive', nameOverride: null),
          },
          fallbackValue: const EnumEntry<String>(
            value: 'unknown',
            nameOverride: null,
          ),
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = manager.enumVariantNames(model);

        expect(result.valueNames, ['active', 'inactive']);
        expect(result.fallbackName, 'unknown');
      });

      test('collision between two normalized names disambiguates the second '
          'occurrence — the first keeps the base name', () {
        final model = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry<String>(value: 'active', nameOverride: 'Activated'),
            const EnumEntry<String>(value: 'inactive', nameOverride: null),
          },
          fallbackValue: const EnumEntry<String>(
            value: 'unknown',
            nameOverride: 'Activated',
          ),
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = manager.enumVariantNames(model);

        expect(result.valueNames, ['activated', 'inactive']);
        expect(result.fallbackName, 'activated2');
      });

      test('caches per model — second call returns the same record', () {
        final model = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry<String>(value: 'active', nameOverride: null),
            const EnumEntry<String>(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          isDeprecated: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final first = manager.enumVariantNames(model);
        final second = manager.enumVariantNames(model);

        expect(identical(first.valueNames, second.valueNames), isTrue);
        expect(first.fallbackName, second.fallbackName);
      });
    });
  });

  group('operation names for paths that differ only by a dollar sign', () {
    late NameManager manager;

    setUp(() {
      manager = NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      );
    });

    Operation operationAt(String path) => Operation(
      operationId: null,
      context: Context.initial().pushAll(['paths', path, 'get']),
      tags: const {},
      isDeprecated: false,
      path: path,
      method: HttpMethod.get,
      headers: const {},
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

    void prime(List<Operation> operations) => manager.prime(
      models: const [],
      requestBodies: const [],
      responses: const [],
      operations: operations,
      tags: const [],
      servers: const [],
    );

    test('second operation gets a suffix when the dollar path comes first', () {
      final dollar = operationAt(r'/gift-cards/$25');
      final plain = operationAt('/gift-cards/25');
      prime([dollar, plain]);

      expect(manager.operationName(dollar), r'GiftCards$25Get');
      expect(manager.operationMethodName(dollar), 'giftCards25Get');
      expect(manager.operationName(plain), 'GiftCards25GetOperation');
      expect(manager.operationMethodName(plain), 'giftCards25GetOperation');
    });

    test('second operation gets a suffix when the plain path comes first', () {
      final plain = operationAt('/gift-cards/25');
      final dollar = operationAt(r'/gift-cards/$25');
      prime([plain, dollar]);

      expect(manager.operationName(plain), 'GiftCards25Get');
      expect(manager.operationMethodName(plain), 'giftCards25Get');
      expect(manager.operationName(dollar), r'GiftCards$25GetOperation');
      expect(manager.operationMethodName(dollar), 'giftCards25GetOperation');
    });

    test('third operation gets a number when the suffix is taken', () {
      final nested = operationAt(r'/gift-cards/$25');
      final flat = operationAt(r'/gift-cards-$25');
      final plain = operationAt('/gift-cards/25');
      prime([nested, flat, plain]);

      expect(manager.operationMethodName(nested), 'giftCards25Get');
      expect(manager.operationMethodName(flat), 'giftCards25GetOperation');
      expect(manager.operationMethodName(plain), 'giftCards25GetOperation2');
    });

    test('second operation gets a suffix when the path starts with a dollar '
        'sign', () {
      final dollar = operationAt(r'/$batch/$25');
      final plain = operationAt('/batch/25');
      prime([dollar, plain]);

      expect(manager.operationName(dollar), r'$Batch$25Get');
      expect(manager.operationName(plain), 'Batch25GetOperation');
    });

    test('method names do not depend on the order they are requested in', () {
      final dollar = operationAt(r'/gift-cards/$25');
      final plain = operationAt('/gift-cards/25');
      prime([dollar, plain]);

      expect(manager.operationMethodName(plain), 'giftCards25GetOperation');
      expect(manager.operationMethodName(dollar), 'giftCards25Get');
    });

    test('a dollar sign before a word keeps its current names', () {
      final dollar = operationAt(r'/orders/$count');
      final plain = operationAt('/orders/count');
      prime([dollar, plain]);

      expect(manager.operationName(dollar), r'Orders$CountGet');
      expect(manager.operationMethodName(dollar), 'ordersCountGet');
      expect(manager.operationName(plain), 'OrdersCountGetOperation');
      expect(manager.operationMethodName(plain), 'ordersCountGetOperation');
    });
  });
}
