import 'package:cookies_api/cookies_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late CookiesApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = CookiesApi(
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

  test('form cookie leaves out unset nested properties', () async {
    final response = await api.testNestedFilterCookie(
      filter: const NestedFilter(status: 'open'),
    );

    expect(response, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.headers['cookie'], 'status=open');
  });

  test('cookie style leaves out unset nested properties', () async {
    final response = await api.testNestedFilterCookie(
      rawFilter: const NestedFilter(status: 'open'),
    );

    expect(response, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.headers['cookie'], 'status=open');
  });

  test('form cookie rejects a set nested object', () async {
    final response = await api.testNestedFilterCookie(
      filter: const NestedFilter(status: 'open', range: NestedRange(from: 1)),
    );

    expectEncodingError(
      requireError(response),
      'Cannot encode NestedFilter.range: '
      'nested values are not supported in this format.',
    );
  });

  test('cookie style rejects a set nested map', () async {
    final response = await api.testNestedFilterCookie(
      rawFilter: const NestedFilter(status: 'open', labels: {'a': 'b'}),
    );

    expectEncodingError(
      requireError(response),
      'Cannot encode NestedFilter.labels: '
      'nested values are not supported in this format.',
    );
  });
}
