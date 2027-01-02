import 'package:multipart_api/multipart_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late RawRequestServer server;
  late VersionedApi api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = VersionedApi(CustomServer(baseUrl: server.baseUrl));
  });

  test('sends every map as JSON and ignores the style fields', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(
        formExploded: {'env': 'prod', 'team': 'core'},
        explodeOnly: {'env': 'prod', 'team': 'core'},
        allowReservedOnly: {'env': 'prod', 'team': 'core'},
        formJoined: {'env': 'prod', 'team': 'core'},
        pipesJoined: {'env': 'prod', 'team': 'core'},
        spacesJoined: {'env': 'prod', 'team': 'core'},
        pipesExploded: {'env': 'prod', 'team': 'core'},
        spacesExploded: {'env': 'prod', 'team': 'core'},
        deepObject: {'env': 'prod', 'team': 'core'},
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'formExploded',
      'explodeOnly',
      'allowReservedOnly',
      'formJoined',
      'pipesJoined',
      'spacesJoined',
      'pipesExploded',
      'spacesExploded',
      'deepObject',
    ]);
    expect(
      wire.parts.map((part) => part.bodyText),
      everyElement('{"env":"prod","team":"core"}'),
    );
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends every object as JSON and ignores the style fields', () async {
    final response = await api.postStyledObjects(
      body: const StyledObjectsForm(
        formExploded: StyledOwner(env: 'prod', team: 'core'),
        explodeOnly: StyledOwner(env: 'prod', team: 'core'),
        allowReservedOnly: StyledOwner(env: 'prod', team: 'core'),
        formJoined: StyledOwner(env: 'prod', team: 'core'),
        pipesJoined: StyledOwner(env: 'prod', team: 'core'),
        spacesJoined: StyledOwner(env: 'prod', team: 'core'),
        pipesExploded: StyledOwner(env: 'prod', team: 'core'),
        spacesExploded: StyledOwner(env: 'prod', team: 'core'),
        deepObject: StyledOwner(env: 'prod', team: 'core'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'formExploded',
      'explodeOnly',
      'allowReservedOnly',
      'formJoined',
      'pipesJoined',
      'spacesJoined',
      'pipesExploded',
      'spacesExploded',
      'deepObject',
    ]);
    expect(
      wire.parts.map((part) => part.bodyText),
      everyElement('{"env":"prod","team":"core"}'),
    );
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });
}
