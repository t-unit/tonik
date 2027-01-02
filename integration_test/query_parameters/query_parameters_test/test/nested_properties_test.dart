import 'package:query_parameters_api/query_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late QueryApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = QueryApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  void expectEncodingError(TestError error, String message) {
    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having((e) => e.message, 'message', message),
    );
  }

  group('unset nested properties are left out', () {
    test('form with explode', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(status: 'open'),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'status=open');
    });

    test('form without explode', () async {
      final response = await api.testNestedProperties(
        joined: const OptionalNestedFilter(status: 'open'),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'joined=status,open');
    });

    test('pipeDelimited', () async {
      final response = await api.testNestedProperties(
        pipes: const OptionalNestedFilter(status: 'open'),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipes=status%7Copen');
    });

    test('spaceDelimited', () async {
      final response = await api.testNestedProperties(
        spaces: const OptionalNestedFilter(status: 'open'),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaces=status%20open');
    });

    test('form keeps additional properties', () async {
      final response = await api.testNestedProperties(
        extensible: const ExtensibleNestedFilter(
          status: 'open',
          additionalProperties: {'owner': 'me'},
        ),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'status=open&owner=me');
    });
  });

  group('set nested properties are rejected', () {
    test('object in form with explode', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('map in form with explode', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(
          status: 'open',
          labels: {'a': 'b'},
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.labels: '
        'nested values are not supported in this format.',
      );
    });

    test('list of objects in form with explode', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(
          status: 'open',
          ranges: [NestedRange(from: 1)],
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.ranges: '
        'nested values are not supported in this format.',
      );
    });

    test('empty object', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('empty map', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(status: 'open', labels: {}),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.labels: '
        'nested values are not supported in this format.',
      );
    });

    test('empty list of objects', () async {
      final response = await api.testNestedProperties(
        exploded: const OptionalNestedFilter(status: 'open', ranges: []),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.ranges: '
        'nested values are not supported in this format.',
      );
    });

    test('object in form without explode', () async {
      final response = await api.testNestedProperties(
        joined: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('object in pipeDelimited', () async {
      final response = await api.testNestedProperties(
        pipes: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('object in spaceDelimited', () async {
      final response = await api.testNestedProperties(
        spaces: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode OptionalNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('object next to additional properties', () async {
      final response = await api.testNestedProperties(
        extensible: const ExtensibleNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
          additionalProperties: {'owner': 'me'},
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode ExtensibleNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('required object', () async {
      final response = await api.testNestedProperties(
        strict: const RequiredNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode RequiredNestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });
  });

  group('deepObject', () {
    test('leaves out unset nested properties', () async {
      final response = await api.testNestedProperties(
        deep: const OptionalNestedFilter(status: 'open'),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'deep%5Bstatus%5D=open');
    });

    test('sends set nested properties', () async {
      final response = await api.testNestedProperties(
        deep: const OptionalNestedFilter(
          status: 'open',
          range: NestedRange(from: 1),
        ),
      );

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'deep%5Bstatus%5D=open&deep%5Brange%5D%5Bfrom%5D=1',
      );
    });
  });
}
