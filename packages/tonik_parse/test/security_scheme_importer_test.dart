import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/security_scheme_importer.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  final fileContent = {
    'openapi': '3.1.0',
    'info': {'title': 'Test', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {
      'securitySchemes': {
        'api_key_header': {
          'type': 'apiKey',
          'description': 'API Key authentication',
          'name': 'X-API-Key',
          'in': 'header',
        },
        'api_key_query': {
          'type': 'apiKey',
          'description': 'API Key in query parameter',
          'name': 'api_key',
          'in': 'query',
        },
        'api_key_cookie': {
          'type': 'apiKey',
          'description': 'API Key in cookie',
          'name': 'session_id',
          'in': 'cookie',
        },
        'bearer_auth': {
          'type': 'http',
          'description': 'HTTP Bearer authentication',
          'scheme': 'bearer',
          'bearerFormat': 'JWT',
        },
        'basic_auth': {
          'type': 'http',
          'description': 'HTTP Basic authentication',
          'scheme': 'basic',
        },
        'oauth2': {
          'type': 'oauth2',
          'description': 'OAuth2 authentication',
          'flows': {
            'authorizationCode': {
              'authorizationUrl': 'https://example.com/auth',
              'tokenUrl': 'https://example.com/token',
              'refreshUrl': 'https://example.com/refresh',
              'scopes': {'read': 'Read access', 'write': 'Write access'},
            },
            'implicit': {
              'authorizationUrl': 'https://example.com/auth',
              'scopes': {'read': 'Read access'},
            },
          },
        },
        'openid': {
          'type': 'openIdConnect',
          'description': 'OpenID Connect authentication',
          'openIdConnectUrl':
              'https://example.com/.well-known/openid_configuration',
        },
        'mutual_tls': {
          'type': 'mutualTLS',
          'description': 'Mutual TLS authentication',
        },
      },
    },
  };

  group('SecuritySchemeImporter', () {
    test('imports API key security scheme in header', () {
      Importer().import(fileContent);
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      expect(importer.securitySchemes, hasLength(8));
      expect(
        importer.securitySchemes['api_key_header'],
        isA<core.ApiKeySecurityScheme>(),
      );

      final scheme =
          importer.securitySchemes['api_key_header']!
              as core.ApiKeySecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.apiKey);
      expect(scheme.description, 'API Key authentication');
      expect(scheme.location, core.ApiKeyLocation.header);
    });

    test('imports API key security scheme in query', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['api_key_query']!
              as core.ApiKeySecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.apiKey);
      expect(scheme.description, 'API Key in query parameter');
      expect(scheme.location, core.ApiKeyLocation.query);
    });

    test('imports API key security scheme in cookie', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['api_key_cookie']!
              as core.ApiKeySecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.apiKey);
      expect(scheme.description, 'API Key in cookie');
      expect(scheme.location, core.ApiKeyLocation.cookie);
    });

    test('imports HTTP Bearer security scheme', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['bearer_auth']! as core.HttpSecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.http);
      expect(scheme.description, 'HTTP Bearer authentication');
      expect(scheme.scheme, 'bearer');
      expect(scheme.bearerFormat, 'JWT');
    });

    test('imports HTTP Basic security scheme', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['basic_auth']! as core.HttpSecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.http);
      expect(scheme.description, 'HTTP Basic authentication');
      expect(scheme.scheme, 'basic');
      expect(scheme.bearerFormat, isNull);
    });

    test('imports OAuth2 security scheme with multiple flows', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['oauth2']! as core.OAuth2SecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.oauth2);
      expect(scheme.description, 'OAuth2 authentication');

      expect(scheme.flows.authorizationCode, isNotNull);
      expect(
        scheme.flows.authorizationCode!.authorizationUrl,
        'https://example.com/auth',
      );
      expect(
        scheme.flows.authorizationCode!.tokenUrl,
        'https://example.com/token',
      );
      expect(
        scheme.flows.authorizationCode!.refreshUrl,
        'https://example.com/refresh',
      );
      expect(scheme.flows.authorizationCode!.scopes['read'], 'Read access');
      expect(scheme.flows.authorizationCode!.scopes['write'], 'Write access');

      expect(scheme.flows.implicit, isNotNull);
      expect(
        scheme.flows.implicit!.authorizationUrl,
        'https://example.com/auth',
      );
      expect(scheme.flows.implicit!.scopes['read'], 'Read access');

      expect(scheme.flows.password, isNull);
      expect(scheme.flows.clientCredentials, isNull);
    });

    test('imports OpenID Connect security scheme', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['openid']!
              as core.OpenIdConnectSecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.openIdConnect);
      expect(scheme.description, 'OpenID Connect authentication');
      expect(
        scheme.openIdConnectUrl,
        'https://example.com/.well-known/openid_configuration',
      );
    });

    test('imports mutual TLS security scheme', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final scheme =
          importer.securitySchemes['mutual_tls']!
              as core.MutualTlsSecurityScheme;
      expect(scheme.type, core.SecuritySchemeType.mutualTLS);
      expect(scheme.description, 'Mutual TLS authentication');
    });

    test('imports all defined security schemes', () {
      final openApiObject = OpenApiObject.fromJson(fileContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      expect(importer.securitySchemes, hasLength(8));
      expect(
        importer.securitySchemes.keys,
        containsAll([
          'api_key_header',
          'api_key_query',
          'api_key_cookie',
          'bearer_auth',
          'basic_auth',
          'oauth2',
          'openid',
          'mutual_tls',
        ]),
      );
    });

    test('handles empty security schemes', () {
      final emptyContent = {
        'openapi': '3.1.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {'securitySchemes': <String, dynamic>{}},
      };

      final openApiObject = OpenApiObject.fromJson(emptyContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      expect(importer.securitySchemes, isEmpty);
    });

    test('handles missing components', () {
      final noComponentsContent = {
        'openapi': '3.1.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
      };

      final openApiObject = OpenApiObject.fromJson(noComponentsContent);
      final importer = SecuritySchemeImporter(openApiObject)..import();

      expect(importer.securitySchemes, isEmpty);
    });

    test('throws FormatException for invalid security scheme type', () {
      final invalidTypeContent = {
        'openapi': '3.1.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'securitySchemes': {
            'invalid_scheme': {
              'type': 'invalidType',
              'description': 'Invalid security scheme type',
            },
          },
        },
      };

      expect(
        () => OpenApiObject.fromJson(invalidTypeContent),
        throwsA(isA<FormatException>()),
      );
    });

    test('imports OAuth2 deviceAuthorization flow', () {
      final importer = importSchemes({
        'device': {
          'type': 'oauth2',
          'flows': {
            'deviceAuthorization': {
              'deviceAuthorizationUrl': 'https://example.com/device',
              'tokenUrl': 'https://example.com/token',
              'refreshUrl': 'https://example.com/refresh',
              'scopes': {'read': 'Read access'},
            },
          },
        },
      });

      final scheme =
          importer.securitySchemes['device']! as core.OAuth2SecurityScheme;
      final flow = scheme.flows.deviceAuthorization!;
      expect(flow.deviceAuthorizationUrl, 'https://example.com/device');
      expect(flow.tokenUrl, 'https://example.com/token');
      expect(flow.refreshUrl, 'https://example.com/refresh');
      expect(flow.scopes, {'read': 'Read access'});
    });

    test('imports OAuth2 oauth2MetadataUrl', () {
      final importer = importSchemes({
        'oauth': {
          'type': 'oauth2',
          'oauth2MetadataUrl':
              'https://example.com/.well-known/oauth-authorization-server',
          'flows': {
            'clientCredentials': {
              'tokenUrl': 'https://example.com/token',
              'scopes': <String, String>{},
            },
          },
        },
      });

      final scheme =
          importer.securitySchemes['oauth']! as core.OAuth2SecurityScheme;
      expect(
        scheme.oauth2MetadataUrl,
        'https://example.com/.well-known/oauth-authorization-server',
      );
    });

    test('imports deprecated security scheme as deprecated', () {
      final importer = importSchemes({
        'legacy': {'type': 'http', 'scheme': 'basic', 'deprecated': true},
      });

      expect(importer.securitySchemes['legacy']!.isDeprecated, isTrue);
    });

    test('imports security scheme without deprecated as not deprecated', () {
      final importer = importSchemes({
        'current': {'type': 'http', 'scheme': 'basic'},
      });

      expect(importer.securitySchemes['current']!.isDeprecated, isFalse);
    });

    test('warns per flow only about URLs that flow requires', () {
      final logs = <LogRecord>[];
      final sub = Logger.root.onRecord.listen(logs.add);
      addTearDown(sub.cancel);

      importSchemes({
        'oauth': {
          'type': 'oauth2',
          'flows': {
            'implicit': {'scopes': <String, String>{}},
            'password': {'scopes': <String, String>{}},
            'clientCredentials': {
              'tokenUrl': 'https://example.com/token',
              'scopes': <String, String>{},
            },
            'deviceAuthorization': {'scopes': <String, String>{}},
          },
        },
      });

      expect(
        logs
            .where((r) => r.level == Level.WARNING)
            .map((r) => r.message)
            .toList(),
        [
          'OAuth2 implicit flow is missing authorizationUrl.',
          'OAuth2 password flow is missing tokenUrl.',
          'OAuth2 deviceAuthorization flow is missing deviceAuthorizationUrl.',
          'OAuth2 deviceAuthorization flow is missing tokenUrl.',
        ],
      );
    });

    test('throws FormatException for invalid API key location', () {
      final invalidLocationContent = {
        'openapi': '3.1.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'securitySchemes': {
            'invalid_location': {
              'type': 'apiKey',
              'name': 'X-API-Key',
              'in': 'invalidLocation',
            },
          },
        },
      };

      expect(
        () => OpenApiObject.fromJson(invalidLocationContent),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('security scheme references', () {
    test('imports a reference as the scheme it points to', () {
      final importer = importSchemes({
        'bearer': {'type': 'http', 'scheme': 'bearer'},
        'alias': {r'$ref': '#/components/securitySchemes/bearer'},
      });

      expect(importer.securitySchemes.keys, ['bearer', 'alias']);
      expect(
        importer.securitySchemes['alias'],
        same(importer.securitySchemes['bearer']),
      );
    });

    test('follows a chain of references declared before their target', () {
      final importer = importSchemes({
        'first': {r'$ref': '#/components/securitySchemes/second'},
        'second': {r'$ref': '#/components/securitySchemes/bearer'},
        'bearer': {'type': 'http', 'scheme': 'bearer'},
      });

      final bearer = importer.securitySchemes['bearer'];
      expect(bearer, isA<core.HttpSecurityScheme>());
      expect(importer.securitySchemes['first'], same(bearer));
      expect(importer.securitySchemes['second'], same(bearer));
    });

    test('resolves a reference to a scheme outside securitySchemes', () {
      final openApiObject = OpenApiObject.fromJson({
        'openapi': '3.2.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'x-shared': {
          'bearer': {
            'type': 'http',
            'description': 'Shared bearer',
            'scheme': 'bearer',
          },
        },
        'components': {
          'securitySchemes': {
            'alias': {r'$ref': '#/x-shared/bearer'},
          },
        },
      });
      final importer = SecuritySchemeImporter(openApiObject)..import();

      final alias =
          importer.securitySchemes['alias']! as core.HttpSecurityScheme;
      expect(alias.description, 'Shared bearer');
      expect(alias.scheme, 'bearer');
    });

    test('description next to a reference replaces only the description', () {
      final importer = importSchemes({
        'bearer': {
          'type': 'http',
          'description': 'Original',
          'scheme': 'bearer',
          'bearerFormat': 'JWT',
          'deprecated': true,
        },
        'alias': {
          r'$ref': '#/components/securitySchemes/bearer',
          'description': 'Replaced',
        },
      });

      final alias =
          importer.securitySchemes['alias']! as core.HttpSecurityScheme;
      expect(alias.type, core.SecuritySchemeType.http);
      expect(alias.description, 'Replaced');
      expect(alias.scheme, 'bearer');
      expect(alias.bearerFormat, 'JWT');
      expect(alias.isDeprecated, isTrue);
      expect(importer.securitySchemes['bearer']!.description, 'Original');
    });

    test('reference to a missing scheme names the reference', () {
      expect(
        () => importSchemes({
          'alias': {r'$ref': '#/components/securitySchemes/missing'},
        }),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            'Security scheme #/components/securitySchemes/missing not found',
          ),
        ),
      );
    });

    test('references that form a loop are reported as cyclic', () {
      expect(
        () => importSchemes({
          'first': {r'$ref': '#/components/securitySchemes/second'},
          'second': {r'$ref': '#/components/securitySchemes/first'},
        }),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            startsWith('Cyclic security scheme reference'),
          ),
        ),
      );
    });

    test('reference to another file names the reference', () {
      expect(
        () => importSchemes({
          'alias': {r'$ref': 'other.yaml#/components/securitySchemes/bearer'},
        }),
        throwsA(
          isA<UnimplementedError>().having(
            (e) => e.message,
            'message',
            'Only local security scheme references are supported, '
                'found other.yaml#/components/securitySchemes/bearer',
          ),
        ),
      );
    });
  });
}

SecuritySchemeImporter importSchemes(Map<String, dynamic> schemes) {
  final openApiObject = OpenApiObject.fromJson({
    'openapi': '3.2.0',
    'info': {'title': 'Test', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {'securitySchemes': schemes},
  });
  return SecuritySchemeImporter(openApiObject)..import();
}
