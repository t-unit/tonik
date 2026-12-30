import 'package:server_variables_api/server_variables_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('path servers replace the path of the API server', () async {
    final endpoint = await RawRequestServer.start();
    final server = Server7(origin: Uri.parse(endpoint.baseUrl));
    addTearDown(server.close);

    requireSuccess(await FilesApi(server).listFiles());

    final request = await endpoint.takeRequest();
    expect(request.method, 'GET');
    expect(request.uri.path, '/path-level/v1/files');
  });

  test('operation servers win over path servers', () async {
    final endpoint = await RawRequestServer.start();
    final server = Server7(origin: Uri.parse(endpoint.baseUrl));
    addTearDown(server.close);

    requireSuccess(await FilesApi(server).uploadFile());

    final request = await endpoint.takeRequest();
    expect(request.method, 'POST');
    expect(request.uri.path, '/operation-level/uploads/files');
  });

  test('overrides win over CustomServer', () async {
    final endpoint = await RawRequestServer.start();
    final server = CustomServer(baseUrl: '${endpoint.baseUrl}/custom');
    addTearDown(server.close);

    requireSuccess(await FilesApi(server).listFiles());

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/path-level/v1/files');
  });

  test(
    'serverUrl redirects one call and keeps the configured client',
    () async {
      final apiEndpoint = await RawRequestServer.start();
      final otherEndpoint = await RawRequestServer.start();
      final server = CustomServer(
        baseUrl: apiEndpoint.baseUrl,
        serverConfig: testServerConfig(headers: {'x-client': 'configured'}),
      );
      addTearDown(server.close);
      final api = FilesApi(server);

      requireSuccess(
        await api.uploadFile(serverUrl: '${otherEndpoint.baseUrl}/preview'),
      );
      requireSuccess(await api.uploadFile());

      final redirected = await otherEndpoint.takeRequest();
      expect(redirected.uri.path, '/preview/files');
      expect(redirected.header('x-client'), 'configured');
      final regular = await apiEndpoint.takeRequest();
      expect(regular.uri.path, '/operation-level/uploads/files');
      expect(regular.header('x-client'), 'configured');
    },
  );

  test('serverUrl replaces an absolute override', () async {
    final endpoint = await RawRequestServer.start();
    final server = Server2();
    addTearDown(server.close);

    requireSuccess(
      await FilesApi(server).downloadFile(
        fileId: 'a1',
        serverUrlQuery: 'sent as query',
        serverUrl: endpoint.baseUrl,
      ),
    );

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/downloads/a1');
    expect(request.uri.queryParameters, {'serverUrl': 'sent as query'});
  });

  test('serverUrl selects one of several servers', () async {
    final endpoint = await RawRequestServer.start();
    final server = Server2();
    addTearDown(server.close);

    requireSuccess(
      await FilesApi(server).getReport(serverUrl: '${endpoint.baseUrl}/test'),
    );

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/test/reports');
  });

  test('selected relative server keeps the host of the API server', () async {
    final endpoint = await RawRequestServer.start();
    final server = CustomServer(baseUrl: '${endpoint.baseUrl}/api');
    addTearDown(server.close);

    requireSuccess(await FilesApi(server).listArchives(serverUrl: '/b'));

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/b/archives');
  });

  test('relative serverUrl replaces a single relative server', () async {
    final endpoint = await RawRequestServer.start();
    final server = CustomServer(baseUrl: '${endpoint.baseUrl}/api');
    addTearDown(server.close);

    requireSuccess(
      await FilesApi(server).uploadFile(serverUrl: '/preview/uploads'),
    );

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/preview/uploads/files');
  });

  test('relative serverUrl resolves against the API server when the '
      'operation server is absolute', () async {
    final endpoint = await RawRequestServer.start();
    final server = CustomServer(baseUrl: '${endpoint.baseUrl}/api');
    addTearDown(server.close);

    requireSuccess(
      await FilesApi(server).downloadFile(fileId: 'a1', serverUrl: '/local'),
    );

    final request = await endpoint.takeRequest();
    expect(request.uri.path, '/local/downloads/a1');
  });

  test('invalid serverUrl returns an error result', () async {
    final server = Server2();
    addTearDown(server.close);

    final error = requireError(
      await FilesApi(server).getReport(serverUrl: 'http://[invalid'),
    );

    expect(error.error, isA<FormatException>());
  });
}
