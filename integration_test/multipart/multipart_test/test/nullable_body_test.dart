import 'package:multipart_api/multipart_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late RawRequestServer server;
  late MultipartApi api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = MultipartApi(CustomServer(baseUrl: server.baseUrl));
  });

  test('sends the fields of an optional nullable body', () async {
    expect(
      await api.postOptionalNullablePhoto(
        body: const NullablePhotoUpload(
          title: 'Beach',
          caption: 'Sunset',
          additionalProperties: {'camera': 'X100'},
        ),
      ),
      isTonikSuccess,
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['title', 'caption', 'camera']);
    expect(wire.single('title').bodyText, 'Beach');
    expect(wire.single('caption').bodyText, 'Sunset');
    expect(wire.single('camera').bodyText, 'X100');
  });

  test('leaves out an absent field of an optional nullable body', () async {
    expect(
      await api.postOptionalNullablePhoto(
        body: const NullablePhotoUpload(title: 'Beach'),
      ),
      isTonikSuccess,
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['title']);
  });

  test('sends no content when an optional nullable body is omitted', () async {
    expect(await api.postOptionalNullablePhoto(), isTonikSuccess);

    expect((await server.takeRequest()).bodyBytes, isEmpty);
  });

  test('sends the entries of an optional nullable map body', () async {
    expect(
      await api.postOptionalNullableMap(body: {'camera': 'X100'}),
      isTonikSuccess,
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['camera']);
    expect(wire.single('camera').bodyText, 'X100');
  });

  test('rejects null for a required nullable body', () async {
    final error = requireError(await api.postRequiredNullablePhoto(body: null));

    expect(error.type, TonikErrorType.encoding);
  });
}
