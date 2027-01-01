import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/api_client/api_client_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/transport/http_backend_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';

void main() {
  late ApiClientGenerator generator;
  late NameManager nameManager;
  late Context testContext;
  late DartEmitter emitter;
  late List<Server> testServers;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    generator = ApiClientGenerator(
      nameManager: nameManager,
      package: 'test_package',
      backendGenerator: const DioBackendGenerator(),
      defaultsCache: OperationDefaultsCache(
        nameManager: nameManager,
        package: 'test_package',
      ),
    );
    testContext = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);

    testServers = [
      const Server(
        url: 'https://api.example.com',
        name: null,
        description: 'Production server',
        variables: [],
      ),
    ];
  });

  group('ApiClientGenerator', () {
    group('class generation', () {
      test('generates API client class for a tag', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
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
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        expect(generatedClass.name, 'UsersApi');
        expect(generatedClass.fields.length, 1);
        expect(generatedClass.fields.first.name, '_getUser');
        expect(
          generatedClass.fields.first.type?.accept(emitter).toString(),
          'GetUser',
        );
        final serverNames = nameManager.serverNames(testServers);
        final serverBaseClassName = serverNames.baseName;
        final constructor = generatedClass.constructors.first;
        expect(constructor.requiredParameters.length, 1);
        expect(constructor.requiredParameters.first.name, 'server');
        expect(constructor.requiredParameters.first.toThis, isFalse);
        expect(
          constructor.requiredParameters.first.type?.accept(emitter).toString(),
          serverBaseClassName,
        );
        expect(constructor.initializers.length, 1);
        final initializerCode = constructor.initializers.first
            .accept(emitter)
            .toString();
        expect(
          initializerCode,
          '_getUser = GetUser(server.baseUrl, () => server.dio, )',
        );

        final method = generatedClass.methods.single;
        expect(method.optionalParameters, hasLength(1));
        final cancellation = method.optionalParameters.single;
        expect(cancellation.name, 'cancellation');
        expect(
          cancellation.type?.accept(emitter).toString(),
          'TonikCancellation?',
        );
        expect(
          method.body?.accept(emitter).toString(),
          'this._getUser(cancellation: cancellation)',
        );
      });

      test(r'generates lowercase member names when the path starts with $', () {
        final operation = Operation(
          operationId: null,
          context: testContext.pushAll(['paths', r'/$batch', 'post']),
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'batch',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        const expectedClass = r'''
class BatchApi {
  BatchApi(Server server)
    : _batchPost = $BatchPost(server.baseUrl, () => server.dio);

  final $BatchPost _batchPost;

  Future<TonikResult<void, Response<Object?>>> batchPost({
    TonikCancellation? cancellation,
  }) async => this._batchPost(cancellation: cancellation);
}
''';
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          collapseWhitespace(format(expectedClass)),
        );
      });

      test('generates API client class with server instead of Dio', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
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
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        expect(generatedClass.name, 'UsersApi');
        expect(generatedClass.fields.length, 1);
        expect(generatedClass.fields.first.name, '_getUser');
        expect(
          generatedClass.fields.first.type?.accept(emitter).toString(),
          'GetUser',
        );
        final serverNames = nameManager.serverNames(testServers);
        final serverBaseClassName = serverNames.baseName;
        final constructor = generatedClass.constructors.first;
        expect(constructor.requiredParameters.length, 1);
        expect(constructor.requiredParameters.first.name, 'server');
        expect(constructor.requiredParameters.first.toThis, isFalse);
        expect(
          constructor.requiredParameters.first.type?.accept(emitter).toString(),
          serverBaseClassName,
        );
        expect(constructor.initializers.length, 1);
        final initializerCode = constructor.initializers.first
            .accept(emitter)
            .toString();
        expect(
          initializerCode,
          '_getUser = GetUser(server.baseUrl, () => server.dio, )',
        );
      });

      test('captures the http client getter without resolving it', () {
        final httpGenerator = ApiClientGenerator(
          nameManager: nameManager,
          package: 'test_package',
          backendGenerator: const HttpBackendGenerator(),
          defaultsCache: OperationDefaultsCache(
            nameManager: nameManager,
            package: 'test_package',
          ),
        );
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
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

        final generatedClass = httpGenerator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final initializer =
            generatedClass.constructors.single.initializers.single;

        expect(
          initializer.accept(emitter).toString(),
          '_getUser = GetUser(server.baseUrl, () => server.client, )',
        );
      });

      test(
        'generates API client class with doc string for a tag with description',
        () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: 'User management API',
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: 'User management API',
              nameOverride: null,
            ),
            testServers,
          );
          expect(generatedClass.docs, isNotEmpty);
          expect(generatedClass.docs.first, '/// User management API');
        },
      );

      test('generates API client class with multiline doc string', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: 'User management API\nWith multiple lines',
              nameOverride: null,
            ),
          },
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
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: 'User management API\nWith multiple lines',
            nameOverride: null,
          ),
          testServers,
        );
        expect(generatedClass.docs, isNotEmpty);
        expect(generatedClass.docs.length, 2);
        expect(generatedClass.docs[0], '/// User management API');
        expect(generatedClass.docs[1], '/// With multiple lines');
      });

      test('generates API client class doc string from tag summary and '
          'description', () {
        final tag = Tag(
          name: 'users',
          summary: 'Users',
          description: 'User management API',
          nameOverride: null,
        );
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {tag},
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
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          tag,
          testServers,
        );
        expect(generatedClass.docs, ['/// Users', '/// User management API']);
      });

      test('generates API client class doc string from tag summary', () {
        final tag = Tag(
          name: 'users',
          summary: 'Users',
          description: null,
          nameOverride: null,
        );
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {tag},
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
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          tag,
          testServers,
        );
        expect(generatedClass.docs, ['/// Users']);
      });
    });

    group('method generation', () {
      group('basic method', () {
        late Class generatedClass;
        late Operation operation;

        setUp(() {
          operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
        });

        test('generates method with correct signature', () {
          final method = generatedClass.methods.first;
          expect(method.name, 'getUser');
          expect(method.modifier, MethodModifier.async);
          expect(
            method.returns?.accept(emitter).toString(),
            'Future<TonikResult<void,Response<Object?>>>',
          );
        });

        test('generates method body with operation call', () {
          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );

          const expectedMethod = '''
            Future<TonikResult<void, Response<Object?>>> getUser({
              TonikCancellation? cancellation,
            }) async => this._getUser(cancellation: cancellation);
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        });

        test('generates method with doc string from operation '
            'summary and description', () {
          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs, contains('/// Get user'));
          expect(method.docs, contains('/// Get user by ID'));
        });
      });

      group('method with path parameters', () {
        late Class generatedClass;
        late Operation operation;

        setUp(() {
          operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users/{id}',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: {
              PathParameterObject(
                name: 'id',
                rawName: 'id',
                description: 'User ID',
                isRequired: true,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const PathParameterStyle(
                  encoding: PathParameterEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                context: testContext,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
              ),
            },
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            cookieParameters: const {},
            nameOverride: null,
            requestBody: null,
          );

          generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
        });

        test('generates method with path parameter', () {
          final method = generatedClass.methods.first;
          expect(method.name, 'getUser');
          expect(method.optionalParameters.length, 2);
          expect(method.optionalParameters.first.name, 'id');
          expect(method.optionalParameters.last.name, 'cancellation');
          expect(
            method.optionalParameters.first.type?.accept(emitter).toString(),
            'String',
          );
        });

        test('generates method body with path parameter', () {
          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );

          const expectedMethod = '''
            Future<TonikResult<void, Response<Object?>>> getUser({
              required String id,
              TonikCancellation? cancellation,
            }) async => this._getUser(id: id, cancellation: cancellation);
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        });
      });

      group('method with query parameters', () {
        late Class generatedClass;
        late Operation operation;

        setUp(() {
          operation = Operation(
            operationId: 'getUsers',
            context: testContext,
            summary: 'Get users',
            description: 'Get users with filters',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: {
              QueryParameterObject(
                name: 'limit',
                rawName: 'limit',
                description: 'Limit results',
                isRequired: false,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const QueryParameterStyle(
                  encoding: QueryParameterEncoding.form,
                  explode: false,
                  allowReserved: false,
                ),
                model: IntegerModel(context: testContext),
                context: testContext,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
              ),
              QueryParameterObject(
                name: 'offset',
                rawName: 'offset',
                description: 'Offset results',
                isRequired: false,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const QueryParameterStyle(
                  encoding: QueryParameterEncoding.form,
                  explode: false,
                  allowReserved: false,
                ),
                model: IntegerModel(context: testContext),
                context: testContext,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
              ),
            },
            pathParameters: const {},
            cookieParameters: const {},
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );

          generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
        });

        test('generates method with query parameters', () {
          final method = generatedClass.methods.first;
          expect(method.name, 'getUsers');
          expect(method.optionalParameters.length, 3);
          expect(method.optionalParameters[0].name, 'limit');
          expect(method.optionalParameters[1].name, 'offset');
          expect(method.optionalParameters[2].name, 'cancellation');
          expect(
            method.optionalParameters[0].type?.accept(emitter).toString(),
            'int?',
          );
          expect(
            method.optionalParameters[1].type?.accept(emitter).toString(),
            'int?',
          );
        });

        test('generates method body with query parameters', () {
          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );

          const expectedMethod = '''
            Future<TonikResult<void, Response<Object?>>> getUsers({
              int? limit,
              int? offset,
              TonikCancellation? cancellation,
            }) async => this._getUsers(
              limit: limit,
              offset: offset,
              cancellation: cancellation,
            );
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        });
      });

      group('method with request body', () {
        late Class generatedClass;
        late Operation operation;

        setUp(() {
          operation = Operation(
            operationId: 'createUser',
            context: testContext,
            summary: 'Create user',
            description: 'Create a new user',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users',
            method: HttpMethod.post,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: const {},
            requestBody: RequestBodyObject(
              description: 'User data',
              isRequired: true,
              name: 'createUser',
              content: {
                ModelRequestContent(
                  contentType: ContentType.json,
                  rawContentType: 'application/json',
                  model: ClassModel(
                    isDeprecated: false,
                    name: 'CreateUserRequestBody',
                    properties: [
                      Property(
                        name: 'name',
                        model: StringModel(context: testContext),
                        isRequired: true,
                        isNullable: false,
                        isDeprecated: false,
                        examples: const [],
                        defaultValue: null,
                        isReadOnly: false,
                        isWriteOnly: false,
                        nameOverride: null,
                        description: null,
                      ),
                    ],
                    context: testContext,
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
                  examples: const [],
                  wireContentType: null,
                  textEncoding: TextEncoding.utf8,
                  formEncoding: null,
                ),
              },
              context: testContext,
            ),
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
          );

          generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
        });

        test('generates method with request body', () {
          final method = generatedClass.methods.first;
          expect(method.name, 'createUser');
          expect(method.optionalParameters.length, 2);
          expect(method.optionalParameters.first.name, 'body');
          expect(method.optionalParameters.last.name, 'cancellation');
          expect(
            method.optionalParameters.first.type?.accept(emitter).toString(),
            'CreateUserRequestBody',
          );
        });

        test('generates method body with request body', () {
          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );

          const expectedMethod = '''
            Future<TonikResult<void, Response<Object?>>> createUser({
              required CreateUserRequestBody body,
              TonikCancellation? cancellation,
            }) async => this._createUser(
              body: body,
              cancellation: cancellation,
            );
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        });
      });

      group('method with aliased parameters', () {
        late Class generatedClass;
        late Operation operation;

        setUp(() {
          operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users/{user_id}',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: {
              PathParameterAlias(
                name: 'myAlias',
                parameter: PathParameterObject(
                  name: null,
                  rawName: 'user_id',
                  description: 'User ID',
                  isRequired: true,
                  isDeprecated: false,
                  allowEmptyValue: false,
                  serialization: const PathParameterStyle(
                    encoding: PathParameterEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
                  context: testContext,
                  examples: const [],
                  defaultValue: null,
                  nameOverride: null,
                ),
                context: testContext,
                description: null,
              ),
            },
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            cookieParameters: const {},
            nameOverride: null,
            requestBody: null,
          );

          generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
        });

        test('generates method with aliased parameter', () {
          final method = generatedClass.methods.first;
          expect(method.name, 'getUser');
          expect(method.optionalParameters.length, 2);
          expect(method.optionalParameters.first.name, 'userId');
          expect(method.optionalParameters.last.name, 'cancellation');
          expect(
            method.optionalParameters.first.type?.accept(emitter).toString(),
            'String',
          );
        });

        test('generates method body with aliased parameter', () {
          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );

          const expectedMethod = '''
            Future<TonikResult<void, Response<Object?>>> getUser({
              required String userId,
              TonikCancellation? cancellation,
            }) async => this._getUser(
              userId: userId,
              cancellation: cancellation,
            );
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        });
      });

      group('method with only summary or description', () {
        test('generates method with doc string from only summary', () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            description: null,
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs, contains('/// Get user'));
          expect(method.docs.length, 1);
        });

        test('generates method with doc string from only description', () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs, contains('/// Get user by ID'));
          expect(method.docs.length, 1);
        });

        test('generates method with multiline doc strings', () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user\ndetails',
            description: 'Get user by ID\nand return profile data',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs.length, 4);

          expect(method.docs[0], '/// Get user');
          expect(method.docs[1], '/// details');
          expect(method.docs[2], '/// Get user by ID');
          expect(method.docs[3], '/// and return profile data');
        });
      });

      group('method with real operation docs ordering', () {
        test('places description before summary', () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            description: 'Get user by ID',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs.length, 2);

          expect(method.docs[0], '/// Get user');
          expect(method.docs[1], '/// Get user by ID');
        });

        test('works with multiline doc comments', () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user\nwith details',
            description: 'Get user by ID\nand return profile data',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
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
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;
          expect(method.docs, isNotEmpty);
          expect(method.docs.length, 4);

          expect(method.docs[0], '/// Get user');
          expect(method.docs[1], '/// with details');
          expect(method.docs[2], '/// Get user by ID');
          expect(method.docs[3], '/// and return profile data');
        });
      });
    });

    group('parameter descriptions in docs', () {
      test('includes parameter descriptions in method doc comments', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {
            QueryParameterObject(
              name: 'includeDetails',
              rawName: 'include_details',
              description: 'Whether to include additional details',
              isRequired: false,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: BooleanModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: {
            PathParameterObject(
              name: 'id',
              rawName: 'id',
              description: 'The unique user identifier',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const PathParameterStyle(
                encoding: PathParameterEncoding.simple,
                explode: false,
              ),
              model: IntegerModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          cookieParameters: {
            CookieParameterObject(
              name: 'sessionId',
              rawName: 'session_id',
              description: 'Session ID cookie',
              isRequired: false,
              isDeprecated: false,
              serialization: const CookieParameterStyle(
                encoding: CookieParameterEncoding.form,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          nameOverride: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.docs, contains('/// [id] The unique user identifier'));
        expect(
          method.docs,
          contains(
            '/// [includeDetails] Whether to include additional details',
          ),
        );
        expect(method.docs, contains('/// [sessionId] Session ID cookie'));
      });

      test('handles multi-line parameter descriptions with quotes', () {
        final operation = Operation(
          operationId: 'listAlerts',
          context: testContext,
          summary: 'List alerts',
          tags: {
            Tag(
              name: 'alerts',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/alerts',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {
            QueryParameterObject(
              name: 'sort',
              rawName: 'sort',
              description:
                  "Sort property.\n`updated` means the alert's state changed.",
              isRequired: false,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'alerts',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;

        expect(method.docs, [
          '/// List alerts',
          '/// [sort] Sort property.',
          "/// `updated` means the alert's state changed.",
        ]);
      });

      test('multi-line path parameter description produces valid code', () {
        final operation = Operation(
          operationId: 'getItem',
          context: testContext,
          summary: 'Get item',
          tags: {
            Tag(
              name: 'items',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/items/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: {
            PathParameterObject(
              name: 'id',
              rawName: 'id',
              description: "The item's unique ID.\nMust be a valid UUID.",
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const PathParameterStyle(
                encoding: PathParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'items',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;

        expect(method.docs, [
          '/// Get item',
          "/// [id] The item's unique ID.",
          '/// Must be a valid UUID.',
        ]);
      });

      test('multi-line header description produces valid code', () {
        final operation = Operation(
          operationId: 'getStuff',
          context: testContext,
          summary: 'Get stuff',
          tags: {
            Tag(
              name: 'stuff',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/stuff',
          method: HttpMethod.get,
          headers: {
            RequestHeaderObject(
              name: 'X-Custom',
              rawName: 'X-Custom',
              description: "Line one with quote's.\nLine two.",
              isRequired: false,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const RequestHeaderStyle(
                encoding: HeaderParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'stuff',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;

        expect(method.docs, [
          '/// Get stuff',
          "/// [custom] Line one with quote's.",
          '/// Line two.',
        ]);
      });

      test('includes overridden description from parameter alias', () {
        final originalParam = QueryParameterObject(
          name: 'limit',
          rawName: 'limit',
          description: 'Original description from component',
          isRequired: false,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: IntegerModel(context: testContext),
          context: testContext,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final aliasParam = QueryParameterAlias(
          name: 'limit',
          parameter: originalParam,
          context: testContext,
          description: 'Overridden description from reference',
        );

        final operation = Operation(
          operationId: 'listUsers',
          context: testContext,
          summary: 'List users',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {aliasParam},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.docs, [
          '/// List users',
          '/// [limit] Overridden description from reference',
        ]);
      });

      test(
        'parameter doc reference preserves an OpenAPI cancelToken identifier',
        () {
          final operation = Operation(
            operationId: 'getA',
            context: testContext,
            summary: 'Get A',
            tags: {
              Tag(
                name: 'a',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/a',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: {
              QueryParameterObject(
                name: 'cancelToken',
                rawName: 'cancelToken',
                description: 'Caller-supplied cancel token id',
                isRequired: true,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const QueryParameterStyle(
                  encoding: QueryParameterEncoding.form,
                  explode: false,
                  allowReserved: false,
                ),
                model: StringModel(context: testContext),
                context: testContext,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
              ),
            },
            pathParameters: const {},
            cookieParameters: const {},
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            description: null,
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'a',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;

          expect(
            method.docs,
            contains('/// [cancelToken] Caller-supplied cancel token id'),
          );
        },
      );
    });

    group('body examples in method docs', () {
      test('comments multiline media headings and example summaries', () {
        final operation = Operation(
          operationId: 'createUser',
          context: testContext,
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBody: RequestBodyObject(
            description: null,
            isRequired: true,
            name: 'createUser',
            content: {
              ModelRequestContent(
                contentType: ContentType.json,
                rawContentType: 'application/json\nclass Injected {}',
                model: StringModel(context: testContext),
                examples: const [
                  DataExample(
                    name: 'request\nname',
                    summary: 'Request\n',
                    description: null,
                    serializedValue: null,
                    value: 'alice',
                  ),
                ],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
            context: testContext,
          ),
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: testContext,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: testContext),
                  rawContentType: 'application/json\r\nresponse\rmedia',
                  contentType: ContentType.json,
                  examples: const [
                    DataExample(
                      name: null,
                      summary: 'Response\r\ncontinued',
                      description: null,
                      serializedValue: null,
                      value: 'bob',
                    ),
                  ],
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
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        expect(klass.methods.first.docs, [
          '///',
          '/// Request body (application/json',
          '/// class Injected {}):',
          '/// **Example** "request',
          '/// name" — Request',
          '/// :',
          '/// ```',
          '/// alice',
          '/// ```',
          '///',
          '/// Response 200 (application/json',
          '/// responsemedia):',
          '/// **Example** — Response',
          '/// continued:',
          '/// ```',
          '/// bob',
          '/// ```',
        ]);
        expect(
          () => generator.generate(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          ),
          returnsNormally,
        );
      });

      test('renders request body examples under a Request body heading', () {
        final operation = Operation(
          operationId: 'createUser',
          context: testContext,
          summary: 'Create user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          requestBody: RequestBodyObject(
            description: null,
            isRequired: true,
            name: 'createUser',
            content: {
              ModelRequestContent(
                contentType: ContentType.json,
                rawContentType: 'application/json',
                model: ClassModel(
                  isDeprecated: false,
                  name: 'CreateUserRequestBody',
                  properties: const [],
                  context: testContext,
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
                examples: const [
                  DataExample(
                    name: 'minimal',
                    summary: null,
                    description: null,
                    serializedValue: null,
                    value: {'name': 'alice'},
                  ),
                ],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
            context: testContext,
          ),
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs, [
          '/// Create user',
          '///',
          '/// Request body (application/json):',
          '/// **Example** "minimal":',
          '/// ```json',
          '/// {',
          '///   "name": "alice"',
          '/// }',
          '/// ```',
        ]);
      });

      test('renders response examples grouped by status and content-type', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: testContext,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: testContext),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [
                    DataExample(
                      name: null,
                      summary: null,
                      description: null,
                      serializedValue: null,
                      value: {'id': 1, 'name': 'alice'},
                    ),
                  ],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '///',
          '/// Response 200 (application/json):',
          '/// **Example**:',
          '/// ```json',
          '/// {',
          '///   "id": 1,',
          '///   "name": "alice"',
          '/// }',
          '/// ```',
        ]);
      });

      test('sorts response sections by status with default last', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const DefaultResponseStatus(): ResponseObject(
              name: null,
              context: testContext,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: testContext),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [
                    DataExample(
                      name: null,
                      summary: null,
                      description: null,
                      serializedValue: null,
                      value: 'fallback',
                    ),
                  ],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const RangeResponseStatus(min: 500, max: 599): ResponseObject(
              name: null,
              context: testContext,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: testContext),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [
                    DataExample(
                      name: null,
                      summary: null,
                      description: null,
                      serializedValue: null,
                      value: 'server-error',
                    ),
                  ],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: testContext,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: testContext),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [
                    DataExample(
                      name: null,
                      summary: null,
                      description: null,
                      serializedValue: null,
                      value: 'ok',
                    ),
                  ],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        final statusLines = method.docs
            .where((d) => d.startsWith('/// Response '))
            .toList();
        expect(statusLines, [
          '/// Response 200 (application/json):',
          '/// Response 500–599 (application/json):',
          '/// Response default (application/json):',
        ]);
      });

      test('renders multiple content types on a request body', () {
        final operation = Operation(
          operationId: 'createUser',
          context: testContext,
          summary: 'Create user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          requestBody: RequestBodyObject(
            description: null,
            isRequired: true,
            name: 'createUser',
            content: {
              ModelRequestContent(
                contentType: ContentType.json,
                rawContentType: 'application/json',
                model: StringModel(context: testContext),
                examples: const [
                  DataExample(
                    name: null,
                    summary: null,
                    description: null,
                    serializedValue: null,
                    value: 'json-form',
                  ),
                ],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                contentType: ContentType.json,
                rawContentType: 'application/hal+json',
                model: StringModel(context: testContext),
                examples: const [
                  DataExample(
                    name: null,
                    summary: null,
                    description: null,
                    serializedValue: null,
                    value: 'hal-form',
                  ),
                ],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
            context: testContext,
          ),
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        final bodyLines = method.docs
            .where((d) => d.startsWith('/// Request body'))
            .toList();
        expect(bodyLines, [
          '/// Request body (application/json):',
          '/// Request body (application/hal+json):',
        ]);
      });

      test('renders parameter examples in a Parameter examples block', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{userId}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {
            QueryParameterObject(
              name: 'limit',
              rawName: 'limit',
              description: 'Max results.',
              isRequired: false,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: IntegerModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: null,
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 100,
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: {
            PathParameterObject(
              name: 'userId',
              rawName: 'userId',
              description: 'The user id.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const PathParameterStyle(
                encoding: PathParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'admin',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'abc-123',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '/// [userId] The user id.',
          '/// [limit] Max results.',
          '///',
          '/// Parameter examples:',
          '/// [userId]:',
          '/// **Example** "admin":',
          '/// ```',
          '/// abc-123',
          '/// ```',
          '///',
          '/// [limit]:',
          '/// **Example**:',
          '/// ```json',
          '/// 100',
          '/// ```',
        ]);
      });

      test(
        'emits parameter examples even when the parameter has no description',
        () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users/{userId}',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: {
              PathParameterObject(
                name: 'userId',
                rawName: 'userId',
                description: null,
                isRequired: true,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const PathParameterStyle(
                  encoding: PathParameterEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                context: testContext,
                examples: const [
                  DataExample(
                    name: null,
                    summary: null,
                    description: null,
                    serializedValue: null,
                    value: 'abc-123',
                  ),
                ],
                defaultValue: null,
                nameOverride: null,
              ),
            },
            cookieParameters: const {},
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            description: null,
            requestBody: null,
          );

          final klass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
          final method = klass.methods.first;

          expect(method.docs, [
            '/// Get user',
            '///',
            '/// Parameter examples:',
            '/// [userId]:',
            '/// **Example**:',
            '/// ```',
            '/// abc-123',
            '/// ```',
          ]);
        },
      );

      test('documents inline parameters of all four locations', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{userId}',
          method: HttpMethod.get,
          headers: {
            RequestHeaderObject(
              name: null,
              rawName: 'X-Trace',
              description: 'The trace id.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const RequestHeaderStyle(
                encoding: HeaderParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'trace-1',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          queryParameters: {
            QueryParameterObject(
              name: null,
              rawName: 'status',
              description: 'The user status.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'active',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: {
            PathParameterObject(
              name: null,
              rawName: 'userId',
              description: 'The user id.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const PathParameterStyle(
                encoding: PathParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'abc-123',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          cookieParameters: {
            CookieParameterObject(
              name: null,
              rawName: 'session',
              description: 'The session id.',
              isRequired: true,
              isDeprecated: false,
              serialization: const CookieParameterStyle(
                encoding: CookieParameterEncoding.form,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'session-1',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '/// [userId] The user id.',
          '/// [status] The user status.',
          '/// [trace] The trace id.',
          '/// [session] The session id.',
          '///',
          '/// Parameter examples:',
          '/// [userId]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// abc-123',
          '/// ```',
          '///',
          '/// [status]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// active',
          '/// ```',
          '///',
          '/// [trace]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// trace-1',
          '/// ```',
          '///',
          '/// [session]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// session-1',
          '/// ```',
        ]);
      });

      test('keeps docs apart for inline parameters sharing a name', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {
            QueryParameterObject(
              name: null,
              rawName: 'id',
              description: 'The request id.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'req-9',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: {
            PathParameterObject(
              name: null,
              rawName: 'id',
              description: 'The user id.',
              isRequired: true,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const PathParameterStyle(
                encoding: PathParameterEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [
                DataExample(
                  name: 'sample',
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 'abc-123',
                ),
              ],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '/// [idPath] The user id.',
          '/// [idQuery] The request id.',
          '///',
          '/// Parameter examples:',
          '/// [idPath]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// abc-123',
          '/// ```',
          '///',
          '/// [idQuery]:',
          '/// **Example** "sample":',
          '/// ```',
          '/// req-9',
          '/// ```',
        ]);
      });

      test(
        'omits the Parameter examples block when no params carry examples',
        () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users/{userId}',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: {
              PathParameterObject(
                name: 'userId',
                rawName: 'userId',
                description: 'The user id.',
                isRequired: true,
                isDeprecated: false,
                allowEmptyValue: false,
                serialization: const PathParameterStyle(
                  encoding: PathParameterEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                context: testContext,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
              ),
            },
            cookieParameters: const {},
            responses: const {},
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            description: null,
            requestBody: null,
          );

          final klass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );
          final method = klass.methods.first;

          expect(
            method.docs.any((d) => d.contains('Parameter examples')),
            isFalse,
          );
        },
      );

      test('omits body sections when no examples are present', () {
        final operation = Operation(
          operationId: 'createUser',
          context: testContext,
          summary: 'Create user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          requestBody: RequestBodyObject(
            description: null,
            isRequired: true,
            name: 'createUser',
            content: {
              ModelRequestContent(
                contentType: ContentType.json,
                rawContentType: 'application/json',
                model: ClassModel(
                  isDeprecated: false,
                  name: 'CreateUserRequestBody',
                  properties: const [],
                  context: testContext,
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
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
            context: testContext,
          ),
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          description: null,
        );

        final klass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );
        final method = klass.methods.first;

        expect(method.docs.any((d) => d.contains('Request body')), isFalse);
        expect(method.docs.any((d) => d.contains('Response ')), isFalse);
      });
    });

    group('security scheme descriptions with newlines', () {
      test('multi-line API key description produces valid doc comments', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: {
            const ApiKeySecurityScheme(
              isDeprecated: false,
              type: SecuritySchemeType.apiKey,
              location: ApiKeyLocation.header,
              description:
                  "The API key.\nMust be a valid key from the admin's panel.",
            ),
          },
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '///',
          '/// Security:',
          '/// - API Key (header): The API key.',
          "/// Must be a valid key from the admin's panel.",
        ]);
      });

      test(
        'multi-line HTTP scheme description produces valid doc comments',
        () {
          final operation = Operation(
            operationId: 'getUser',
            context: testContext,
            summary: 'Get user',
            tags: {
              Tag(
                name: 'users',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/users/{id}',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: const {},
            securitySchemes: {
              const HttpSecurityScheme(
                isDeprecated: false,
                type: SecuritySchemeType.http,
                scheme: 'bearer',
                bearerFormat: null,
                description: 'Bearer token auth.\nUse the /login endpoint.',
              ),
            },
            servers: const [],
            nameOverride: null,
            description: null,
            requestBody: null,
          );

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.first;

          expect(method.docs, [
            '/// Get user',
            '///',
            '/// Security:',
            '/// - HTTP Bearer: Bearer token auth.',
            '/// Use the /login endpoint.',
          ]);
        },
      );

      test('multi-line OAuth2 description produces valid doc comments', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: {
            const OAuth2SecurityScheme(
              oauth2MetadataUrl: null,
              isDeprecated: false,
              type: SecuritySchemeType.oauth2,
              description: "OAuth2 authentication.\nSee the developer's guide.",
              flows: OAuth2Flows(
                deviceAuthorization: null,
                authorizationCode: null,
                implicit: null,
                password: null,
                clientCredentials: null,
              ),
            ),
          },
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;

        expect(method.docs, [
          '/// Get user',
          '///',
          '/// Security:',
          '/// - OAuth2: OAuth2 authentication.',
          "/// See the developer's guide.",
        ]);
      });

      test('multi-line security description does not crash '
          'DartFormatter', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          summary: 'Get user',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {
            QueryParameterObject(
              name: 'sort',
              rawName: 'sort',
              description:
                  "Sort property.\n`updated` means the alert's state changed.",
              isRequired: false,
              isDeprecated: false,
              allowEmptyValue: false,
              serialization: const QueryParameterStyle(
                encoding: QueryParameterEncoding.form,
                explode: false,
                allowReserved: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
            ),
          },
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: {
            const ApiKeySecurityScheme(
              isDeprecated: false,
              type: SecuritySchemeType.apiKey,
              location: ApiKeyLocation.header,
              description:
                  "The API key.\nMust be a valid key from admin's panel.",
            ),
          },
          servers: const [],
          nameOverride: null,
          description: null,
          requestBody: null,
        );

        // This should not throw - the bug was that DartFormatter would
        // crash with "Unterminated string literal" on multi-line descriptions
        final result = generator.generate(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        expect(result.code, contains('class UsersApi'));
      });
    });

    test('generates ready-to-use code and filename', () {
      final operation = Operation(
        operationId: 'getUser',
        context: testContext,
        summary: 'Get user',
        description: 'Get user by ID',
        tags: {
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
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
        requestBody: null,
      );

      final result = generator.generate(
        {operation},
        Tag(
          name: 'users',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      expect(result.filename, 'users_api.dart');
      expect(result.code, contains('class UsersApi'));
      const expectedMethod = '''
_i3.Future<_i4.TonikResult<void, _i5.Response<_i3.Object?>>>
getUser({
  _i4.TonikCancellation? cancellation,
}) async =>
    this._getUser(cancellation: cancellation);
''';
      expect(
        collapseWhitespace(result.code),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates separate members for paths that differ only by a dollar '
        'sign', () {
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

      final generatedClass = generator.generateClass(
        {operationAt(r'/gift-cards/$25'), operationAt('/gift-cards/25')},
        Tag(
          name: 'default',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      const expected = r'''
class DefaultApi {
  DefaultApi(Server server)
    : _giftCards25Get = GiftCards$25Get(server.baseUrl, () => server.dio),
      _giftCards25GetOperation = GiftCards25GetOperation(
        server.baseUrl,
        () => server.dio,
      );

  final GiftCards$25Get _giftCards25Get;

  final GiftCards25GetOperation _giftCards25GetOperation;

  Future<TonikResult<void, Response<Object?>>> giftCards25Get({
    TonikCancellation? cancellation,
  }) async => this._giftCards25Get(cancellation: cancellation);

  Future<TonikResult<void, Response<Object?>>> giftCards25GetOperation({
    TonikCancellation? cancellation,
  }) async => this._giftCards25GetOperation(cancellation: cancellation);
}
''';
      final library = Library((b) => b..body.add(generatedClass));
      expect(
        collapseWhitespace(format(library.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
    });

    group('keyword operationId method names', () {
      test('escapes keyword operationId in method name with dollar prefix', () {
        final operation = Operation(
          operationId: 'switch',
          context: testContext,
          tags: {
            Tag(
              name: 'keywords',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/keyword/switch',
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'keywords',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.name, r'$switch');
      });

      test('escapes return operationId in method name with dollar prefix', () {
        final operation = Operation(
          operationId: 'return',
          context: testContext,
          tags: {
            Tag(
              name: 'keywords',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/keyword/return',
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'keywords',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.name, r'$return');
      });

      test('does not escape non-keyword operationId in method name', () {
        final operation = Operation(
          operationId: 'getUser',
          context: testContext,
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.name, 'getUser');
      });

      test('uses escaped field name matching escaped method name', () {
        final operation = Operation(
          operationId: 'class',
          context: testContext,
          tags: {
            Tag(
              name: 'keywords',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/keyword/class',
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'keywords',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final method = generatedClass.methods.first;
        expect(method.name, r'$class');
      });
    });

    group('operations named like an import prefix', () {
      final bandsTag = Tag(
        name: 'bands',
        summary: null,
        description: null,
        nameOverride: null,
      );

      Operation bandOperation(String operationId) => Operation(
        operationId: operationId,
        context: testContext,
        tags: {bandsTag},
        isDeprecated: false,
        path: '/bands/$operationId',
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

      test('escapes the field of a single operation', () {
        final result = generator.generate(
          {bandOperation('I1')},
          bandsTag,
          testServers,
        );

        const expected = r'''
// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:dio/dio.dart' as _i5;
import 'package:test_package/src/operation/i1.dart' as _i2;
import 'package:test_package/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i4;

class BandsApi {
  BandsApi(_i1.Server server)
    : _$i1 = _i2.I1(server.baseUrl, () => server.dio);

  final _i2.I1 _$i1;

  _i3.Future<_i4.TonikResult<void, _i5.Response<_i3.Object?>>> i1({
    _i4.TonikCancellation? cancellation,
  }) async => this._$i1(cancellation: cancellation);
}
''';
        expect(collapseWhitespace(result.code), collapseWhitespace(expected));
      });

      test('escapes the fields of several operations', () {
        final result = generator.generate(
          {
            bandOperation('I1'),
            bandOperation('I2'),
            bandOperation('I3'),
            bandOperation('I4'),
            bandOperation('I5'),
          },
          bandsTag,
          testServers,
        );

        const expected = r'''
// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i7;

import 'package:dio/dio.dart' as _i9;
import 'package:test_package/src/operation/i1.dart' as _i2;
import 'package:test_package/src/operation/i2.dart' as _i3;
import 'package:test_package/src/operation/i3.dart' as _i4;
import 'package:test_package/src/operation/i4.dart' as _i5;
import 'package:test_package/src/operation/i5.dart' as _i6;
import 'package:test_package/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i8;

class BandsApi {
  BandsApi(_i1.Server server)
    : _$i1 = _i2.I1(server.baseUrl, () => server.dio),
      _$i2 = _i3.I2(server.baseUrl, () => server.dio),
      _$i3 = _i4.I3(server.baseUrl, () => server.dio),
      _$i4 = _i5.I4(server.baseUrl, () => server.dio),
      _$i5 = _i6.I5(server.baseUrl, () => server.dio);

  final _i2.I1 _$i1;

  final _i3.I2 _$i2;

  final _i4.I3 _$i3;

  final _i5.I4 _$i4;

  final _i6.I5 _$i5;

  _i7.Future<_i8.TonikResult<void, _i9.Response<_i7.Object?>>> i1({
    _i8.TonikCancellation? cancellation,
  }) async => this._$i1(cancellation: cancellation);

  _i7.Future<_i8.TonikResult<void, _i9.Response<_i7.Object?>>> i2({
    _i8.TonikCancellation? cancellation,
  }) async => this._$i2(cancellation: cancellation);

  _i7.Future<_i8.TonikResult<void, _i9.Response<_i7.Object?>>> i3({
    _i8.TonikCancellation? cancellation,
  }) async => this._$i3(cancellation: cancellation);

  _i7.Future<_i8.TonikResult<void, _i9.Response<_i7.Object?>>> i4({
    _i8.TonikCancellation? cancellation,
  }) async => this._$i4(cancellation: cancellation);

  _i7.Future<_i8.TonikResult<void, _i9.Response<_i7.Object?>>> i5({
    _i8.TonikCancellation? cancellation,
  }) async => this._$i5(cancellation: cancellation);
}
''';
        expect(collapseWhitespace(result.code), collapseWhitespace(expected));
      });

      test('escapes the field for a number with several digits', () {
        final result = generator.generate(
          {bandOperation('I120')},
          bandsTag,
          testServers,
        );

        const expected = r'''
// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:dio/dio.dart' as _i5;
import 'package:test_package/src/operation/i120.dart' as _i2;
import 'package:test_package/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i4;

class BandsApi {
  BandsApi(_i1.Server server)
    : _$i120 = _i2.I120(server.baseUrl, () => server.dio);

  final _i2.I120 _$i120;

  _i3.Future<_i4.TonikResult<void, _i5.Response<_i3.Object?>>> i120({
    _i4.TonikCancellation? cancellation,
  }) async => this._$i120(cancellation: cancellation);
}
''';
        expect(collapseWhitespace(result.code), collapseWhitespace(expected));
      });

      test('keeps the fields of similar names', () {
        final result = generator.generate(
          {bandOperation('I01'), bandOperation('I1Band'), bandOperation('Ii1')},
          bandsTag,
          testServers,
        );

        const expected = '''
// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i5;

import 'package:dio/dio.dart' as _i7;
import 'package:test_package/src/operation/i01.dart' as _i2;
import 'package:test_package/src/operation/i1_band.dart' as _i3;
import 'package:test_package/src/operation/ii1.dart' as _i4;
import 'package:test_package/src/server/server.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i6;

class BandsApi {
  BandsApi(_i1.Server server)
    : _i01 = _i2.I01(server.baseUrl, () => server.dio),
      _i1Band = _i3.I1Band(server.baseUrl, () => server.dio),
      _ii1 = _i4.Ii1(server.baseUrl, () => server.dio);

  final _i2.I01 _i01;

  final _i3.I1Band _i1Band;

  final _i4.Ii1 _ii1;

  _i5.Future<_i6.TonikResult<void, _i7.Response<_i5.Object?>>> i01({
    _i6.TonikCancellation? cancellation,
  }) async => this._i01(cancellation: cancellation);

  _i5.Future<_i6.TonikResult<void, _i7.Response<_i5.Object?>>> i1Band({
    _i6.TonikCancellation? cancellation,
  }) async => this._i1Band(cancellation: cancellation);

  _i5.Future<_i6.TonikResult<void, _i7.Response<_i5.Object?>>> ii1({
    _i6.TonikCancellation? cancellation,
  }) async => this._ii1(cancellation: cancellation);
}
''';
        expect(collapseWhitespace(result.code), collapseWhitespace(expected));
      });
    });

    group('parameter defaults', () {
      test(
        'forwards defaulted parameters with class-qualified defaultTo so the '
        'reference resolves outside the operation class',
        () {
          final queryParam = QueryParameterObject(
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
            model: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            defaultValue: 'us',
            nameOverride: null,
          );

          final operation = Operation(
            operationId: 'listThings',
            context: testContext,
            tags: {
              Tag(
                name: 'things',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/things',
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

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'things',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.firstWhere(
            (m) => m.name == 'listThings',
          );

          final regionParam = method.optionalParameters.firstWhere(
            (p) => p.name == 'region',
          );
          expect(regionParam.required, isFalse);
          expect(regionParam.type?.accept(emitter).toString(), 'String');
          expect(
            regionParam.defaultTo?.accept(emitter).toString(),
            'ListThings.regionDefault',
          );
        },
      );

      test('forwarder body invokes the operation with the parameter name, not '
          'the qualified default reference', () {
        final queryParam = QueryParameterObject(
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
          model: StringModel(context: testContext),
          context: testContext,
          examples: const [],
          defaultValue: 'us',
          nameOverride: null,
        );

        final operation = Operation(
          operationId: 'listThings',
          context: testContext,
          tags: {
            Tag(
              name: 'things',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/things',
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

        final generatedClass = generator.generateClass(
          {operation},
          Tag(
            name: 'things',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        );

        final generatedCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = '''
Future<TonikResult<void, Response<Object?>>> listThings({
  String region = ListThings.regionDefault,
  TonikCancellation? cancellation,
}) async => this._listThings(region: region, cancellation: cancellation);
''';

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test(
        'runtime-default query parameter (DateTime) forwards a class-qualified '
        'reference but the api-client call() parameter wires no defaultTo — '
        'a static getter is not a constant expression',
        () {
          final queryParam = QueryParameterObject(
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
            model: DateTimeModel(context: testContext),
            context: testContext,
            examples: const [],
            defaultValue: '2024-01-01T00:00:00Z',
            nameOverride: null,
          );

          final operation = Operation(
            operationId: 'listThings',
            context: testContext,
            tags: {
              Tag(
                name: 'things',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/things',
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

          final generatedClass = generator.generateClass(
            {operation},
            Tag(
              name: 'things',
              summary: null,
              description: null,
              nameOverride: null,
            ),
            testServers,
          );

          final method = generatedClass.methods.firstWhere(
            (m) => m.name == 'listThings',
          );

          final sinceParam = method.optionalParameters.firstWhere(
            (p) => p.name == 'since',
          );
          expect(sinceParam.required, isFalse);
          expect(sinceParam.defaultTo, isNull);
          expect(sinceParam.type?.accept(emitter).toString(), 'DateTime?');

          final generatedCode = format(
            generatedClass.accept(emitter).toString(),
          );
          const expectedMethod =
              'Future<TonikResult<void,Response<Object?>>> '
              'listThings({DateTime? since, TonikCancellation? cancellation}) '
              'async => this._listThings( '
              'since: since, cancellation: cancellation);';
          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(format(expectedMethod))),
          );
        },
      );
    });
  });
}
