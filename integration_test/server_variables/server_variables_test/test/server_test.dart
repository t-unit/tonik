import 'dart:convert';

import 'package:server_variables_api/server_variables_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  group('Static server', () {
    test('Server2 has correct static URL', () {
      final server = Server2();
      expect(server.baseUrl, 'https://production.example.com/api/v1');
    });

    test('Server2 can be instantiated with custom config', () {
      final server = Server2();
      expect(server.baseUrl, 'https://production.example.com/api/v1');
    });
  });

  group('Server with enum variable', () {
    test('Server3 uses default region', () {
      final server = Server3();
      expect(server.baseUrl, 'https://us-east.example.com/api/v1');
      expect(server.region, Server3Region.usEast);
    });

    test('Server3 can use different region', () {
      final server = Server3(region: Server3Region.euCentral);
      expect(server.baseUrl, 'https://eu-central.example.com/api/v1');
      expect(server.region, Server3Region.euCentral);
    });

    test('Server3 supports all enum values', () {
      expect(
        Server3().baseUrl, // default is usEast
        'https://us-east.example.com/api/v1',
      );
      expect(
        Server3(region: Server3Region.usWest).baseUrl,
        'https://us-west.example.com/api/v1',
      );
      expect(
        Server3(region: Server3Region.euCentral).baseUrl,
        'https://eu-central.example.com/api/v1',
      );
      expect(
        Server3(region: Server3Region.apSoutheast).baseUrl,
        'https://ap-southeast.example.com/api/v1',
      );
    });

    test('Server3Region enum has correct values', () {
      expect(Server3Region.usEast.value, 'us-east');
      expect(Server3Region.usWest.value, 'us-west');
      expect(Server3Region.euCentral.value, 'eu-central');
      expect(Server3Region.apSoutheast.value, 'ap-southeast');
    });
  });

  group('Server with string variable', () {
    test('Server4 uses default environment', () {
      final server = Server4();
      expect(server.baseUrl, 'https://dev.staging.example.com/api/v1');
      expect(server.environment, 'dev');
    });

    test('Server4 can use custom environment', () {
      final server = Server4(environment: 'qa');
      expect(server.baseUrl, 'https://qa.staging.example.com/api/v1');
      expect(server.environment, 'qa');
    });

    test('Server4 accepts any string value', () {
      expect(
        Server4(environment: 'test').baseUrl,
        'https://test.staging.example.com/api/v1',
      );
      expect(
        Server4(environment: 'staging').baseUrl,
        'https://staging.staging.example.com/api/v1',
      );
      expect(
        Server4(environment: 'my-custom-env').baseUrl,
        'https://my-custom-env.staging.example.com/api/v1',
      );
    });
  });

  group('Server with multiple variables', () {
    test('Server5 uses all default values', () {
      final server = Server5();
      expect(server.baseUrl, 'https://default.us-east.example.com:443/api/v1');
      expect(server.tenant, 'default');
      expect(server.region, Server5Region.usEast);
      expect(server.port, Server5Port.fourHundredFortyThree);
    });

    test('Server5 can customize all variables', () {
      final server = Server5(
        tenant: 'acme',
        region: Server5Region.euCentral,
        port: Server5Port.eightThousandFourHundredFortyThree,
      );
      expect(server.baseUrl, 'https://acme.eu-central.example.com:8443/api/v1');
      expect(server.tenant, 'acme');
      expect(server.region, Server5Region.euCentral);
      expect(server.port, Server5Port.eightThousandFourHundredFortyThree);
    });

    test('Server5 can mix default and custom values', () {
      final server = Server5(
        tenant: 'widgets-inc',
        region: Server5Region.usWest,
        // port uses default
      );
      expect(
        server.baseUrl,
        'https://widgets-inc.us-west.example.com:443/api/v1',
      );
    });

    test('Server5Region enum has correct values', () {
      expect(Server5Region.usEast.value, 'us-east');
      expect(Server5Region.usWest.value, 'us-west');
      expect(Server5Region.euCentral.value, 'eu-central');
    });

    test('Server5Port enum has correct values', () {
      expect(Server5Port.fourHundredFortyThree.value, '443');
      expect(Server5Port.eightThousandFourHundredFortyThree.value, '8443');
    });
  });

  group('Server with enum variable whose default is not a member', () {
    test('Server6 builds URL from explicitly provided zone', () {
      expect(
        Server6(zone: Server6Zone.usEast).baseUrl,
        'https://us-east.fallback.example.com/api/v1',
      );
      expect(
        Server6(zone: Server6Zone.euWest).baseUrl,
        'https://eu-west.fallback.example.com/api/v1',
      );
      expect(
        Server6(zone: Server6Zone.apSouth).baseUrl,
        'https://ap-south.fallback.example.com/api/v1',
      );
    });

    test('Server6Zone has only the declared values', () {
      expect(Server6Zone.values, hasLength(3));
      expect(Server6Zone.usEast.value, 'us-east');
      expect(Server6Zone.euWest.value, 'eu-west');
      expect(Server6Zone.apSouth.value, 'ap-south');
    });
  });

  group('Relative servers', () {
    test('root-relative server resolves against the supplied origin', () {
      final server = Server7(
        origin: Uri.parse('https://api.example.com/spec/openapi.yaml'),
      );
      expect(server.baseUrl, 'https://api.example.com/relative/api');
    });

    test('path-relative server resolves against the document location', () {
      final server = Server8(
        origin: Uri.parse('https://api.example.com/spec/openapi.yaml'),
      );
      expect(server.baseUrl, 'https://api.example.com/api');
    });

    test('network-relative server inherits the origin scheme', () {
      final server = Server9(origin: Uri.parse('http://docs.example.com'));
      expect(server.baseUrl, 'http://api.example.com/api');
    });

    test('relative variables are substituted before resolution', () {
      final server = Server10(
        origin: Uri.parse('https://api.example.com'),
        $origin: Server10Origin.tenant,
        version: 'v2',
      );
      expect(server.baseUrl, 'https://api.example.com/tenant/v2');
      expect(server.$origin, Server10Origin.tenant);
      expect(server.version, 'v2');
    });

    test('absolute scheme variables do not require an origin URI', () {
      final server = Server11(scheme: Server11Scheme.http, origin: 'v2');
      expect(server.baseUrl, 'http://api.example.com/v2');
      expect(server.origin, 'v2');
    });

    test('root-relative server makes a successful request', () async {
      final endpoint = await RawRequestServer.start(
        responseStatusCode: 200,
        responseHeaders: {'content-type': 'application/json'},
        responseBody: utf8.encode(
          '{"status":"healthy","timestamp":"2026-01-01T00:00:00Z"}',
        ),
      );
      final server = Server7(origin: Uri.parse(endpoint.baseUrl));
      addTearDown(server.close);

      final result = await HealthApi(server).getHealth();

      expect(result, isTonikSuccess);
      final request = await endpoint.takeRequest();
      expect(request.method, 'GET');
      expect(request.uri.path, '/relative/api/health');
    });

    test('templated relative server makes a successful request', () async {
      final endpoint = await RawRequestServer.start(
        responseStatusCode: 200,
        responseHeaders: {'content-type': 'application/json'},
        responseBody: utf8.encode(
          '{"status":"healthy","timestamp":"2026-01-01T00:00:00Z"}',
        ),
      );
      final server = Server10(
        origin: Uri.parse(endpoint.baseUrl),
        $origin: Server10Origin.tenant,
        version: 'v2',
      );
      addTearDown(server.close);

      final result = await HealthApi(server).getHealth();

      expect(result, isTonikSuccess);
      final request = await endpoint.takeRequest();
      expect(request.method, 'GET');
      expect(request.uri.path, '/tenant/v2/health');
    });
  });

  test('escaped enum constants preserve defaults and raw values', () {
    final server = Server12();

    expect(server.mode, Server12Mode.$value);
    expect(server.mode.value, 'value');
    expect(server.baseUrl, 'https://value.example.com/api/v1');
    expect(Server12Mode.$value2.value, 'VALUE');
    expect(Server12Mode.$value3.value, '_');
    expect(Server12Mode.$values.value, 'values');
    expect(Server12Mode.$index.value, 'index');
    expect(
      Server12(mode: Server12Mode.$value3).baseUrl,
      'https://_.example.com/api/v1',
    );
  });

  test('named server class uses the server name', () {
    expect(PrimaryServer().baseUrl, 'https://named.example.com/api/v1');
  });

  group('Server whose URL is one variable', () {
    test('string variable is the base URL', () {
      expect(EndpointServer().baseUrl, 'https://search.example.com');
      expect(
        EndpointServer(endpoint: 'https://eu.example.com').baseUrl,
        'https://eu.example.com',
      );
    });

    test('enum variable value is the base URL', () {
      expect(FixedEndpointServer().baseUrl, 'https://search.example.com');
      expect(
        FixedEndpointServer(
          endpoint: FixedEndpointServerEndpoint.httpsSlashSlashTestExampleCom,
        ).baseUrl,
        'https://test.example.com',
      );
    });

    test('relative string variable resolves against the origin', () {
      final origin = Uri.parse('https://api.example.com');
      expect(
        BasePathServer(origin: origin).baseUrl,
        'https://api.example.com/v1',
      );
      expect(
        BasePathServer(origin: origin, basePath: '/v2').baseUrl,
        'https://api.example.com/v2',
      );
    });

    test('relative enum variable value resolves against the origin', () {
      final origin = Uri.parse('https://api.example.com');
      expect(
        FixedBasePathServer(origin: origin).baseUrl,
        'https://api.example.com/v1',
      );
      expect(
        FixedBasePathServer(
          origin: origin,
          basePath: FixedBasePathServerBasePath.slashV2,
        ).baseUrl,
        'https://api.example.com/v2',
      );
    });
  });

  group('CustomServer', () {
    test('CustomServer can use any base URL', () {
      final server = CustomServer(baseUrl: 'https://custom.example.com/api');
      expect(server.baseUrl, 'https://custom.example.com/api');
    });

    test('CustomServer works with localhost', () {
      final server = CustomServer(baseUrl: 'http://localhost:3000');
      expect(server.baseUrl, 'http://localhost:3000');
    });
  });

  group('Server base class', () {
    test('all servers extend Server', () {
      expect(Server2(), isA<Server>());
      expect(Server3(), isA<Server>());
      expect(Server4(), isA<Server>());
      expect(Server5(), isA<Server>());
      expect(Server6(zone: Server6Zone.usEast), isA<Server>());
      expect(CustomServer(baseUrl: 'https://test.com'), isA<Server>());
    });
  });
}
