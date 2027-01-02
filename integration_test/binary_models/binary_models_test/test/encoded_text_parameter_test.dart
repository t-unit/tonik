import 'dart:convert';

import 'package:binary_models_api/binary_models_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late ContentEncodedApi api;
  final token = TonikFileBytes(utf8.encode('a-_b'));

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = ContentEncodedApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/api/v1',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  test('base64url path parameter is sent as its text', () async {
    final result = await api.getBySimpleToken(token: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.uri.path, '/api/v1/content-encoded/tokens/simple/a-_b');
  });

  test('base64url label path parameter is sent as its text', () async {
    final result = await api.getByLabelToken(token: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.uri.path, '/api/v1/content-encoded/tokens/label/.a-_b');
  });

  test('base64url matrix path parameter is sent as its text', () async {
    final result = await api.getByMatrixToken(token: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.path,
      '/api/v1/content-encoded/tokens/matrix/;token=a-_b',
    );
  });

  test('base64url query parameter is sent as its text', () async {
    final result = await api.listByToken(cursor: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.uri.query, 'cursor=a-_b');
  });

  test('base64url query parameter list sends the text of each item', () async {
    final result = await api.listByToken(
      cursors: [token, TonikFileBytes(utf8.encode('c-_d'))],
    );

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.uri.query, 'cursors=a-_b&cursors=c-_d');
  });

  test('quoted-printable query parameter is percent-encoded', () async {
    final result = await api.listByToken(
      note: TonikFileBytes(utf8.encode('caf=C3=A9')),
    );

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.uri.query, 'note=caf%3DC3%3DA9');
  });

  test('base64url header parameter is sent as its text', () async {
    final result = await api.listByToken(trace: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.headers['x-trace'], 'a-_b');
  });

  test('base64url cookie parameter is sent as its text', () async {
    final result = await api.listByToken(session: token);

    expect(result, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.headers['cookie'], 'session=a-_b');
  });
}
