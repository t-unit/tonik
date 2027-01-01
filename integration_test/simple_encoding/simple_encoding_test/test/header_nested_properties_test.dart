import 'package:simple_encoding_api/simple_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late SimpleEncodingApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = SimpleEncodingApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  test('header object leaves out unset nested properties', () async {
    final response = await api.testNestedFilterHeader(
      filter: const NestedFilter(status: 'open'),
    );

    expect(response, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.headers['x-filter'], 'status,open');
  });

  test('header object rejects a set nested property', () async {
    final response = await api.testNestedFilterHeader(
      filter: const NestedFilter(status: 'open', range: NestedRange(from: 1)),
    );

    final error = requireError(response);
    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (e) => e.message,
        'message',
        'Cannot encode NestedFilter.range: '
            'nested values are not supported in this format.',
      ),
    );
  });
}
