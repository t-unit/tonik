import 'package:content_parameters_3_0_api/content_parameters_3_0_api.dart'
    as oas30;
import 'package:content_parameters_api/content_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

const _reservedValue = 'a&b=c+d#e/f?g h é';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  ContentApi buildApi() => ContentApi(
    CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
  );

  group('query', () {
    test('json object is percent-encoded as one value', () async {
      final response = await buildApi().jsonObjectQuery(
        coordinates: const Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'coordinates=%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });

    test('json string with reserved characters is fully encoded', () async {
      final response = await buildApi().jsonStringQuery(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'value=%22a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9%22',
      );
    });

    test('text with reserved characters is fully encoded', () async {
      final response = await buildApi().textQuery(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'value=a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9');
    });

    test('OAS 3.0 json object is percent-encoded as one value', () async {
      final api = oas30.ContentApi(
        oas30.CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
      );
      final response = await api.legacyJsonObjectQuery(
        coordinates: const oas30.Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/legacy/query/json-object');
      expect(
        request.uri.query,
        'coordinates=%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });
  });

  group('required nullable json', () {
    test('null is sent as the json literal', () async {
      final response = await buildApi().nullableJsonQuery(
        filterQuery: null,
        filterHeader: null,
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=null');
      expect(request.headers['x-filter'], 'null');
    });

    test('string is sent as a json string', () async {
      final response = await buildApi().nullableJsonQuery(
        filterQuery: 'null',
        filterHeader: 'null',
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=%22null%22');
      expect(request.headers['x-filter'], '"null"');
    });
  });

  group('path', () {
    test('json object is percent-encoded as one segment', () async {
      final response = await buildApi().jsonObjectPath(
        coordinates: const Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/json-object/%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });

    test('json string with reserved characters is fully encoded', () async {
      final response = await buildApi().jsonStringPath(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/json-string/%22a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9%22',
      );
    });

    test('text with reserved characters is fully encoded', () async {
      final response = await buildApi().textPath(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/text/a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9',
      );
    });
  });

  group('header', () {
    test('json is sent literally with non-ASCII escaped', () async {
      final response = await buildApi().jsonHeaders(
        filter: const Filter(a: 'b,c'),
        person: const Person(name: 'Zoë'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['x-filter'], '{"a":"b,c"}');
      expect(request.headers['x-person'], r'{"name":"Zo\u00eb"}');
    });

    test('text is sent literally', () async {
      final response = await buildApi().textHeader(note: 'a b,c;%41="d"');

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['x-note'], 'a b,c;%41="d"');
    });
  });

  group('cookie', () {
    test('json is percent-encoded', () async {
      final response = await buildApi().jsonCookie(
        prefs: const Filter(a: 'b,c; d'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.headers['cookie'],
        'prefs=%7B%22a%22%3A%22b%2Cc%3B%20d%22%7D',
      );
    });
  });

  group('response header', () {
    test('server json decodes without percent-decoding', () async {
      final response = await buildApi().responseHeaders();

      final success = requireSuccess(response);
      expect(success.value.xFilter, const Filter(a: 'x,y%41'));
    });

    test('server text decodes literally', () async {
      final response = await buildApi().responseHeaders();

      final success = requireSuccess(response);
      expect(success.value.xNote, 'plain, text;%41=b');
    });
  });
}
