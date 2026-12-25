import 'package:query_parameters_api/query_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('COPY operation sends its path and header parameters', () async {
    final server = await RawRequestServer.start(responseStatusCode: 201);
    final api = FilesApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.copyFile(
      id: 'report',
      destination: '/archive/report',
    );

    expect(response, isTonikSuccess);
    final request = await server.takeRequest();
    expect(request.method, 'COPY');
    expect(request.uri.path, '/files/report');
    expect(request.header('Destination'), '/archive/report');
    expect(request.bodyText, isEmpty);
  });

  test('MOVE operation sends a JSON body and decodes the response', () async {
    final server = await RawRequestServer.start(
      responseStatusCode: 200,
      responseHeaders: {'content-type': 'application/json'},
      responseBody: '"moved"'.codeUnits,
    );
    final api = FilesApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    final response = await api.moveFile(id: 'report', body: 'archive');

    expect(requireSuccess(response).value, 'moved');
    final request = await server.takeRequest();
    expect(request.method, 'MOVE');
    expect(request.uri.path, '/files/report');
    expect(request.bodyText, '"archive"');
  });
}
