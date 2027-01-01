import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late RawRequestServer server;
  late Multipart31Api api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));
  });

  void expectEncodingError(TestError error, String message) {
    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having((e) => e.message, 'message', message),
    );
    expect(server.requestCount, 0);
  }

  test('form style part leaves out unset nested properties', () async {
    final response = await api.postNestedFilters(
      body: const NestedFiltersForm(styled: NestedFilter(status: 'open')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((p) => p.name), ['status']);
    expect(wire.parts.map((p) => p.bodyText), ['open']);
  });

  test('url-encoded part leaves out unset nested properties', () async {
    final response = await api.postNestedFilters(
      body: const NestedFiltersForm(encoded: NestedFilter(status: 'open')),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).single('encoded');
    expect(part.bodyText, 'status=open');
  });

  test('form style part rejects a set nested property', () async {
    final response = await api.postNestedFilters(
      body: const NestedFiltersForm(
        styled: NestedFilter(status: 'open', range: NestedRange(from: 1)),
      ),
    );

    expectEncodingError(
      requireError(response),
      'Cannot encode NestedFilter.range: '
      'nested values are not supported in this format.',
    );
  });

  test('url-encoded part rejects a set nested property', () async {
    final response = await api.postNestedFilters(
      body: const NestedFiltersForm(
        encoded: NestedFilter(status: 'open', range: NestedRange(from: 1)),
      ),
    );

    expectEncodingError(
      requireError(response),
      'Cannot encode NestedFilter.range: '
      'nested values are not supported in this format.',
    );
  });
}
