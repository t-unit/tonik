import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/generator.dart';

void main() {
  group('Generator library security information', () {
    late Directory tempDir;
    late Context ctx;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      ctx = Context.initial();
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test(
      'includes security schemes information in library documentation',
      () async {
        final models = <Model>{
          ClassModel(
            isDeprecated: false,
            name: 'User',
            properties: const [],
            context: ctx,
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
        };

        final apiDoc = ApiDocument(
          title: 'Pet Store API',
          version: '1.0.0',
          description: 'A sample Pet Store API',
          models: models,
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {
            Operation(
              operationId: 'getPet',
              context: ctx,
              summary: 'Get pet',
              description: 'Get pet by ID',
              tags: {
                Tag(
                  name: 'pets',
                  summary: null,
                  description: null,
                  nameOverride: null,
                ),
              },
              isDeprecated: false,
              path: '/pets/{id}',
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
            ),
          },
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        const packageName = 'petstore_api';
        await const Generator().generate(
          apiDocument: apiDoc,
          outputDirectory: tempDir.path,
          package: packageName,
        );

        final libraryFile = File(
          path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
        );
        expect(libraryFile.existsSync(), isTrue);

        final content = libraryFile.readAsStringSync();

        // Check that security schemes are documented
        expect(content, contains('/// Security Schemes:'));
        expect(
          content,
          contains('/// - API Key (header): API Key authentication'),
        );
        expect(
          content,
          contains('/// - HTTP Bearer: Bearer token authentication'),
        );
      },
    );

    test('includes OAuth2 security scheme information', () async {
      final models = <Model>{
        ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: ctx,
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
      };

      final apiDoc = ApiDocument(
        title: 'OAuth API',
        version: '1.0.0',
        description: 'An API with OAuth2',
        models: models,
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {
          Operation(
            operationId: 'getUser',
            context: ctx,
            summary: 'Get user',
            description: 'Get user info',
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
                    scopes: {'read': 'Read access', 'write': 'Write access'},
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
          ),
        },
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const packageName = 'oauth_api';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final libraryFile = File(
        path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
      );
      final content = libraryFile.readAsStringSync();

      expect(content, contains('/// Security Schemes:'));
      expect(content, contains('/// - OAuth2: OAuth2 authentication'));
      expect(
        content,
        contains('///   Authorization URL: https://example.com/auth'),
      );
      expect(content, contains('///   Token URL: https://example.com/token'));
      expect(content, contains('///   Scopes: read, write'));
    });

    test(
      'documents OAuth2 device flow, metadata URL and deprecated schemes',
      () async {
        final apiDoc = ApiDocument(
          title: 'Device API',
          version: '1.0.0',
          description: null,
          models: const {},
          responseHeaders: const {},
          requestHeaders: const {},
          servers: const {},
          operations: {
            Operation(
              operationId: 'getUser',
              context: ctx,
              summary: null,
              description: null,
              tags: const {},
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
                      scopes: {'read': 'Read access'},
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
              requestBody: null,
            ),
          },
          responses: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          requestBodies: const {},
          summary: null,
          contact: null,
          license: null,
          termsOfService: null,
          externalDocs: null,
        );

        const packageName = 'device_api';
        await const Generator().generate(
          apiDocument: apiDoc,
          outputDirectory: tempDir.path,
          package: packageName,
        );

        final content = File(
          path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
        ).readAsStringSync();

        expect(
          content,
          contains('''
/// Security Schemes:
/// - OAuth2 (deprecated): Device login
///   Metadata URL: https://example.com/oauth-metadata
///   Device Authorization URL: https://example.com/device
///   Token URL: https://example.com/token
///   Scopes: read
/// - HTTP Basic (deprecated)
'''),
        );
      },
    );

    test('includes mutual TLS security scheme information', () async {
      final models = <Model>{
        ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: ctx,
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
      };

      final apiDoc = ApiDocument(
        title: 'Mutual TLS API',
        version: '1.0.0',
        description: 'An API with mutual TLS',
        models: models,
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {
          Operation(
            operationId: 'getUser',
            context: ctx,
            summary: 'Get user',
            description: 'Get user info',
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
              MutualTlsSecurityScheme(
                isDeprecated: false,
                type: SecuritySchemeType.mutualTLS,
                description: 'Client certificate authentication',
              ),
            },
            servers: const [],
            nameOverride: null,
            requestBody: null,
          ),
        },
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const packageName = 'mutual_tls_api';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final libraryFile = File(
        path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
      );
      final content = libraryFile.readAsStringSync();

      expect(content, contains('/// Security Schemes:'));
      expect(
        content,
        contains('/// - Mutual TLS: Client certificate authentication'),
      );
    });

    test('handles empty security schemes', () async {
      final models = <Model>{
        ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: ctx,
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
      };

      final apiDoc = ApiDocument(
        title: 'Simple API',
        version: '1.0.0',
        description: 'An API without security',
        models: models,
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {
          Operation(
            operationId: 'getPublicData',
            context: ctx,
            summary: 'Get public data',
            description: 'Get public data',
            tags: {
              Tag(
                name: 'public',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/public',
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
          ),
        },
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const packageName = 'simple_api';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final libraryFile = File(
        path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
      );
      final content = libraryFile.readAsStringSync();

      // Should not include security schemes section when empty
      expect(content, isNot(contains('/// Security Schemes:')));
    });

    test('omits description when none provided', () async {
      final models = <Model>{
        ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: ctx,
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
      };

      final apiDoc = ApiDocument(
        title: 'API without descriptions',
        version: '1.0.0',
        description: 'An API with security schemes without descriptions',
        models: models,
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {
          Operation(
            operationId: 'getSecureData',
            context: ctx,
            summary: 'Get secure data',
            description: 'Get secure data',
            tags: {
              Tag(
                name: 'secure',
                summary: null,
                description: null,
                nameOverride: null,
              ),
            },
            isDeprecated: false,
            path: '/secure',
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
          ),
        },
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const packageName = 'no_desc_api';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final libraryFile = File(
        path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
      );
      final content = libraryFile.readAsStringSync();

      expect(content, contains('/// Security Schemes:'));
      expect(content, contains('/// - API Key (header)'));
      expect(content, contains('/// - HTTP Bearer'));
      // Should not contain "No description"
      expect(content, isNot(contains('No description')));
      // Should not have descriptions after the scheme names
      expect(content, isNot(contains('/// - API Key (header):')));
      expect(content, isNot(contains('/// - HTTP Bearer:')));
    });
  });
}
