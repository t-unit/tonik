import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/api_client/api_client_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';

void main() {
  late ApiClientGenerator generator;
  late NameManager nameManager;
  late Context testContext;
  late List<Server> testServers;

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

    testServers = [
      const Server(
        url: 'https://api.example.com',
        name: null,
        description: 'Production server',
        variables: [],
      ),
    ];
  });

  group('ApiClientGenerator Security Information', () {
    test('comments multiline security names, scopes and discovery URLs', () {
      final operation = Operation(
        operationId: 'getSecureData',
        context: testContext,
        tags: {
          Tag(
            name: 'secure',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/secure/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          HttpSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.http,
            description: null,
            scheme: 'custom\nsecond',
            bearerFormat: null,
          ),
          HttpSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.http,
            description: 'Details\ncontinued',
            scheme: 'other\r\nkind',
            bearerFormat: null,
          ),
          OAuth2SecurityScheme(
            oauth2MetadataUrl: null,
            isDeprecated: false,
            type: SecuritySchemeType.oauth2,
            description: null,
            flows: OAuth2Flows(
              deviceAuthorization: null,
              authorizationCode: OAuth2Flow(
                deviceAuthorizationUrl: null,
                authorizationUrl: 'https://example.com/auth',
                tokenUrl: 'https://example.com/token',
                scopes: {'read\nclass Injected {}\n': 'Access'},
                refreshUrl: null,
              ),
              implicit: null,
              password: null,
              clientCredentials: null,
            ),
          ),
          OpenIdConnectSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.openIdConnect,
            description: null,
            openIdConnectUrl: 'https://example.com\rdiscovery\r\ncontinued',
          ),
        },
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'secure',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );
      expect(generatedClass.methods.first.docs, [
        '///',
        '/// Security:',
        '/// - HTTP CUSTOM',
        '/// SECOND',
        '/// - HTTP OTHER',
        '/// KIND: Details',
        '/// continued',
        '/// - OAuth2',
        '///   Required scopes: read',
        '/// class Injected {}',
        '/// ',
        '/// - OpenID Connect',
        '///   Discovery URL: https://example.comdiscovery',
        '/// continued',
      ]);
      expect(
        () => generator.generate(
          {operation},
          Tag(
            name: 'secure',
            summary: null,
            description: null,
            nameOverride: null,
          ),
          testServers,
        ),
        returnsNormally,
      );
    });

    test('documents OAuth2 device flow scopes and deprecated schemes', () {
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
        path: '/users/me',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          OAuth2SecurityScheme(
            type: SecuritySchemeType.oauth2,
            description: 'Device login',
            isDeprecated: true,
            oauth2MetadataUrl: 'https://example.com/oauth-metadata',
            flows: OAuth2Flows(
              authorizationCode: null,
              implicit: null,
              password: null,
              clientCredentials: null,
              deviceAuthorization: OAuth2Flow(
                authorizationUrl: '',
                deviceAuthorizationUrl: 'https://example.com/device',
                tokenUrl: 'https://example.com/token',
                scopes: {'read': 'Read access', 'write': 'Write access'},
                refreshUrl: null,
              ),
            ),
          ),
          HttpSecurityScheme(
            type: SecuritySchemeType.http,
            description: null,
            isDeprecated: true,
            scheme: 'basic',
            bearerFormat: null,
          ),
        },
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
      expect(generatedClass.methods.first.docs, [
        '///',
        '/// Security:',
        '/// - OAuth2 (deprecated): Device login',
        '///   Required scopes: read, write',
        '/// - HTTP Basic (deprecated)',
      ]);
    });

    test('includes security information in method documentation', () {
      final operation = Operation(
        operationId: 'getSecureData',
        context: testContext,
        summary: 'Get secure data',
        description: 'Get secure data with authentication',
        tags: {
          Tag(
            name: 'secure',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/secure/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          ApiKeySecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.apiKey,
            description: 'API Key authentication',
            location: ApiKeyLocation.header,
          ),
          HttpSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.http,
            description: 'Bearer token authentication',
            scheme: 'bearer',
            bearerFormat: 'JWT',
          ),
        },
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'secure',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      // Check that security information is included in method documentation
      expect(method.docs, isNotEmpty);
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(
        docsString,
        contains('- API Key (header): API Key authentication'),
      );
      expect(
        docsString,
        contains('- HTTP Bearer: Bearer token authentication'),
      );
    });

    test('includes OAuth2 security information in method documentation', () {
      final operation = Operation(
        operationId: 'getUserProfile',
        context: testContext,
        summary: 'Get user profile',
        description: 'Get authenticated user profile',
        tags: {
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/users/me',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          OAuth2SecurityScheme(
            oauth2MetadataUrl: null,
            isDeprecated: false,
            type: SecuritySchemeType.oauth2,
            description: 'OAuth2 authentication',
            flows: OAuth2Flows(
              deviceAuthorization: null,
              authorizationCode: OAuth2Flow(
                deviceAuthorizationUrl: null,
                authorizationUrl: 'https://example.com/auth',
                tokenUrl: 'https://example.com/token',
                scopes: {'read:profile': 'Read user profile'},
                refreshUrl: null,
              ),
              implicit: null,
              password: null,
              clientCredentials: null,
            ),
          ),
        },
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
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(docsString, contains('- OAuth2: OAuth2 authentication'));
      expect(docsString, contains('Required scopes: read:profile'));
    });

    test('includes OpenID Connect security information', () {
      final operation = Operation(
        operationId: 'getIdentity',
        context: testContext,
        summary: 'Get identity',
        description: 'Get user identity',
        tags: {
          Tag(
            name: 'identity',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/identity',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          OpenIdConnectSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.openIdConnect,
            description: 'OpenID Connect authentication',
            openIdConnectUrl:
                'https://example.com/.well-known/openid_configuration',
          ),
        },
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'identity',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      expect(method.docs, isNotEmpty);
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(
        docsString,
        contains('- OpenID Connect: OpenID Connect authentication'),
      );
      expect(
        docsString,
        contains(
          'Discovery URL: https://example.com/.well-known/openid_configuration',
        ),
      );
    });

    test('includes mutual TLS security information', () {
      final operation = Operation(
        operationId: 'getMutualTlsData',
        context: testContext,
        summary: 'Get data with mutual TLS',
        description: 'Get data with client certificate authentication',
        tags: {
          Tag(
            name: 'secure',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/secure/mtls',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          MutualTlsSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.mutualTLS,
            description: 'Client certificate authentication',
          ),
        },
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'secure',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      expect(method.docs, isNotEmpty);
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(
        docsString,
        contains('- Mutual TLS: Client certificate authentication'),
      );
    });

    test('omits security section when no security schemes', () {
      final operation = Operation(
        operationId: 'getPublicData',
        context: testContext,
        summary: 'Get public data',
        description: 'Get public data without authentication',
        tags: {
          Tag(
            name: 'public',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/public/data',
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
          name: 'public',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      // Should not include security section when no security schemes
      final docsString = method.docs.join('\n');
      expect(docsString, isNot(contains('Security:')));
    });

    test('handles multiple security schemes correctly', () {
      final operation = Operation(
        operationId: 'getMultiSecureData',
        context: testContext,
        summary: 'Get multi-secure data',
        description: 'Get data with multiple authentication options',
        tags: {
          Tag(
            name: 'secure',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/multi-secure/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          ApiKeySecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.apiKey,
            description: 'API Key in header',
            location: ApiKeyLocation.header,
          ),
          ApiKeySecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.apiKey,
            description: 'API Key in query',
            location: ApiKeyLocation.query,
          ),
          HttpSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.http,
            description: 'Basic authentication',
            scheme: 'basic',
            bearerFormat: null,
          ),
        },
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'secure',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      expect(method.docs, isNotEmpty);
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(docsString, contains('- API Key (header): API Key in header'));
      expect(docsString, contains('- API Key (query): API Key in query'));
      expect(docsString, contains('- HTTP Basic: Basic authentication'));
    });

    test('omits description when none provided', () {
      final operation = Operation(
        operationId: 'getNoDescData',
        context: testContext,
        summary: 'Get data without descriptions',
        description: 'Get data with security schemes without descriptions',
        tags: {
          Tag(
            name: 'noDesc',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/noDesc/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {
          ApiKeySecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.apiKey,
            description: null, // No description
            location: ApiKeyLocation.header,
          ),
          HttpSecurityScheme(
            isDeprecated: false,
            type: SecuritySchemeType.http,
            description: '', // Empty description
            scheme: 'bearer',
            bearerFormat: null,
          ),
        },
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final generatedClass = generator.generateClass(
        {operation},
        Tag(
          name: 'noDesc',
          summary: null,
          description: null,
          nameOverride: null,
        ),
        testServers,
      );

      final method = generatedClass.methods.first;

      expect(method.docs, isNotEmpty);
      final docsString = method.docs.join('\n');
      expect(docsString, contains('Security:'));
      expect(docsString, contains('- API Key (header)'));
      expect(docsString, contains('- HTTP Bearer'));
      // Should not contain "No description"
      expect(docsString, isNot(contains('No description')));
      // Should not have descriptions after the scheme names
      expect(docsString, isNot(contains('- API Key (header):')));
      expect(docsString, isNot(contains('- HTTP Bearer:')));
    });
  });
}
