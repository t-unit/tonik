import 'package:path_encoding_api/path_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('declared double slash keeps its empty segment', () async {
    final server = await RawRequestServer.start();
    final api = SimpleApi(CustomServer(baseUrl: '${server.baseUrl}/v1'));

    final result = await api.testEmptyPathSegment(id: '42');

    expect(result, isTonikSuccess);
    final request = await server.takeRequest();
    expect(request.uri.path, '/v1/reports//daily/42');
  });
}
