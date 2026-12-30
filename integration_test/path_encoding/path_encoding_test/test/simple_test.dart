import 'package:path_encoding_api/path_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  SimpleApi buildSimpleApi() {
    return SimpleApi(
      CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
    );
  }

  group('Simple style - string-value map with literal suffix', () {
    test('map (explode=false) encodes key,value pairs before suffix', () async {
      final api = buildSimpleApi();
      final response = await api.testSimpleMapStringWithSuffix(
        m: const {'k': 'v'},
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.path,
        '/v1/simple/encode-suffix/map-string/k,v.json',
      );
    });

    test('map (explode=true) encodes key=value pairs before suffix', () async {
      final api = buildSimpleApi();
      final response = await api.testSimpleMapStringExplodeWithSuffix(
        m: const {'k': 'v'},
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.path,
        '/v1/simple/encode-suffix/map-string-explode/k=v.json',
      );
    });
  });

  group('Simple style - Arrays', () {
    test('nullable-map array empties null', () async {
      final api = buildSimpleApi();
      final response = await api.testSimpleArrayNullableMap(
        values: [
          {'a': 1},
          null,
          {'b': 2},
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/simple/array/nullable-map/a,1,,b,2',
      );
    });

    test('base64 array percent-encodes reserved characters', () async {
      final api = buildSimpleApi();
      final response = await api.testSimpleArrayNullableBase64(
        values: const [
          TonikFileBytes([255, 239, 255]),
          TonikFileBytes([1]),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/simple/array/nullable-base64/%2F%2B%2F%2F,AQ%3D%3D',
      );
    });

    test(
      'nullable-base64 array base64-encodes elements and empties null',
      () async {
        final api = buildSimpleApi();
        final response = await api.testSimpleArrayNullableBase64(
          values: const [
            TonikFileBytes([1, 2, 3]),
            null,
            TonikFileBytes([4, 5, 6]),
          ],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/simple/array/nullable-base64/AQID,,BAUG',
        );
      },
    );
  });

  group('Simple style - Special character property names', () {
    test(
      'special keys (explode=false) encodes keys with URI encoding',
      () async {
        final api = buildSimpleApi();
        final response = await api.testSimpleSpecialKeys(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        // explode=false: k1,v1,k2,v2
        expect(
          recordedRequest.uri.path,
          '/v1/simple/special-keys/my.field,hello,a%3Db,42',
        );
      },
    );

    test(
      'special keys (explode=true) encodes keys with URI encoding',
      () async {
        final api = buildSimpleApi();
        final response = await api.testSimpleSpecialKeysExplode(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        // explode=true: k1=v1,k2=v2 — a=b must be encoded as a%3Db
        expect(
          recordedRequest.uri.path,
          '/v1/simple/special-keys/explode/my.field=hello,a%3Db=42',
        );
      },
    );

    test(
      'object with empty property (explode=false) keeps an empty slot',
      () async {
        final api = buildSimpleApi();
        final response = await api.testSimpleSpecialKeys(
          value: const SpecialKeyObject(myField: '', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/simple/special-keys/my.field,,a%3Db,42',
        );
      },
    );

    test(
      'object with empty property (explode=true) drops the trailing equals',
      () async {
        final api = buildSimpleApi();
        final response = await api.testSimpleSpecialKeysExplode(
          value: const SpecialKeyObject(myField: '', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/simple/special-keys/explode/my.field,a%3Db=42',
        );
      },
    );
  });
}
