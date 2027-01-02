import 'package:path_encoding_api/path_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late CustomServer server;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    server = CustomServer(
      baseUrl: 'http://localhost:${imposterServer.port}/v1',
      serverConfig: testServerConfig(),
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
    test('simple', () async {
      final response = await SimpleApi(server)
          .testSimpleNestedFilter(value: const NestedFilter(status: 'open'));

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/simple/object/nested/status=open');
    });

    test('label', () async {
      final response = await LabelApi(server)
          .testLabelNestedFilter(value: const NestedFilter(status: 'open'));

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/label/object/nested/.status=open');
    });

    test('matrix', () async {
      final response = await MatrixApi(server)
          .testMatrixNestedFilter(value: const NestedFilter(status: 'open'));

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/matrix/object/nested/;status=open');
    });
  });

  group('set nested properties are rejected', () {
    test('object in simple', () async {
      final response = await SimpleApi(server).testSimpleNestedFilter(
        value: const NestedFilter(status: 'open', range: NestedRange(from: 1)),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode NestedFilter.range: '
        'nested values are not supported in this format.',
      );
    });

    test('map in label', () async {
      final response = await LabelApi(server).testLabelNestedFilter(
        value: const NestedFilter(status: 'open', labels: {'a': 'b'}),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode NestedFilter.labels: '
        'nested values are not supported in this format.',
      );
    });

    test('list of objects in matrix', () async {
      final response = await MatrixApi(server).testMatrixNestedFilter(
        value: const NestedFilter(
          status: 'open',
          ranges: [NestedRange(from: 1)],
        ),
      );

      expectEncodingError(
        requireError(response),
        'Cannot encode NestedFilter.ranges: '
        'nested values are not supported in this format.',
      );
    });
  });
}
