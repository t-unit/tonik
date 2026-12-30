import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late ItemsApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = ItemsApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  test('sends default collections when parameters are omitted', () async {
    final result = await api.getDefaultCollections();

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(request.uri.query, 'tags=red&tags=dark%20blue&x=1&y=2');
    expect(request.headers['x-labels'], 'a,b');
    expect(request.headers['x-limits'], 'z,3');
  });

  test('sends given collections instead of the defaults', () async {
    final result = await api.getDefaultCollections(
      tags: const IListConst(['green']),
      counts: const IMapConst({'k': 5}),
      labels: const IListConst(['c']),
      limits: const IMapConst({'m': 7}),
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(request.uri.query, 'tags=green&k=5');
    expect(request.headers['x-labels'], 'c');
    expect(request.headers['x-limits'], 'm,7');
  });
}
