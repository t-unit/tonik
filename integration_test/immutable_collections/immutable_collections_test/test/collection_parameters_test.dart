import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late ItemsApi api;

  const tags = IListConst(['a b', 'c,d']);
  const counts = IMapConst({'x': 1, 'y': 2});
  const filters = IListConst([
    IMapConst({'k': 'v'}),
    IMapConst({'m': 'n'}),
  ]);

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = ItemsApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  test('sends immutable collections as simple path parameters', () async {
    final result = await api.getSimplePathCollections(
      tags: tags,
      counts: counts,
      filters: filters,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.path,
      '/simple-path-collections/a%20b,c%2Cd/x=1,y=2/k,v,m,n',
    );
  });

  test('sends immutable collections as label path parameters', () async {
    final result = await api.getLabelPathCollections(
      tags: tags,
      counts: counts,
      filters: filters,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.path,
      '/label-path-collections/.a%20b,c%2Cd/.x=1.y=2/..k,v,.m,n',
    );
  });

  test('sends immutable collections as matrix path parameters', () async {
    final result = await api.getMatrixPathCollections(
      tags: tags,
      counts: counts,
      filters: filters,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.path,
      '/matrix-path-collections/;tags=a%20b,c%2Cd/;x=1;y=2'
      '/;filters=;filters=k,v,;filters=m,n',
    );
  });

  test('sends immutable collections as query parameters', () async {
    final result = await api.getQueryCollections(
      tags: tags,
      aliasedTags: tags,
      ids: const IListConst([1, 2]),
      counts: counts,
      labels: const IMapConst({'color': 'dark red'}),
      spaceTags: tags,
      pipeTags: tags,
      spaceCounts: counts,
      pipeCounts: counts,
      nullableTags: tags,
      optionalTags: tags,
      optionalCounts: counts,
      pipeHashes: const IListConst([
        TonikFileBytes([1, 2, 3]),
        TonikFileBytes([4, 5, 6]),
      ]),
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.query,
      'tags=a%20b&tags=c%2Cd&aliasedTags=a%20b,c%2Cd&ids=1&ids=2'
      '&counts=x,1,y,2&color=dark%20red&spaceTags=a%20b%20c%2Cd'
      '&pipeTags=a%20b%7Cc%2Cd&spaceCounts=x%201%20y%202'
      '&pipeCounts=x%7C1%7Cy%7C2&nullableTags=a%20b&nullableTags=c%2Cd'
      '&optionalTags=a%20b&optionalTags=c%2Cd&x=1&y=2'
      '&pipeHashes=AQID%7CBAUG',
    );
  });

  test('omits null and absent immutable query parameters', () async {
    final result = await api.getQueryCollections(
      tags: tags,
      aliasedTags: tags,
      ids: const IListConst([1, 2]),
      counts: counts,
      labels: const IMapConst({'color': 'dark red'}),
      spaceTags: tags,
      pipeTags: tags,
      spaceCounts: counts,
      pipeCounts: counts,
      nullableTags: null,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.query,
      'tags=a%20b&tags=c%2Cd&aliasedTags=a%20b,c%2Cd&ids=1&ids=2'
      '&counts=x,1,y,2&color=dark%20red&spaceTags=a%20b%20c%2Cd'
      '&pipeTags=a%20b%7Cc%2Cd&spaceCounts=x%201%20y%202'
      '&pipeCounts=x%7C1%7Cy%7C2',
    );
  });

  test('sends immutable collections as content parameters', () async {
    final result = await api.getContentCollections(
      formTags: tags,
      jsonTags: tags,
      jsonCounts: counts,
      packedTags: tags,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.uri.query,
      'formTags=a%2Bb%26c%252Cd&jsonTags=%5B%22a%20b%22%2C%22c%2Cd%22%5D'
      '&jsonCounts=%7B%22x%22%3A1%2C%22y%22%3A2%7D',
    );
    expect(request.headers['x-packed-tags'], 'a+b&c%2Cd');
  });

  test('sends immutable collections as header parameters', () async {
    final result = await api.getHeaderCollections(
      tags: tags,
      counts: counts,
      optionalTags: tags,
      nullableTags: tags,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(request.headers['x-tags'], 'a b,c,d');
    expect(request.headers['x-counts'], 'x,1,y,2');
    expect(request.headers['x-optional-tags'], 'a b,c,d');
    expect(request.headers['x-nullable-tags'], 'a b,c,d');
  });

  test('sends immutable collections as cookie parameters', () async {
    final result = await api.getCookieCollections(
      formTags: tags,
      formCounts: counts,
      cookieTags: const IListConst(['a b', 'c']),
      cookieCounts: counts,
      optionalTags: tags,
    );

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(
      request.headers['cookie'],
      'formTags=a%20b,c%2Cd; formCounts=x,1,y,2; cookieTags=a b; cookieTags=c; '
      'x=1; y=2; optionalTags=a%20b,c%2Cd',
    );
  });

  test('sends an immutable list as a form body', () async {
    final result = await api.postFormList(body: tags);

    requireSuccess(result);
    final request = await imposterServer.takeRequest();
    expect(request.body, 'a+b&c%2Cd');
  });
}
