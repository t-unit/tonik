import 'package:multipart_3_2_api/multipart_3_2_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late RawRequestServer server;
  late VersionedApi api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = VersionedApi(CustomServer(baseUrl: server.baseUrl));
  });

  test('sends a text/plain allOf object as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        ownerText: PartOwner(
          partPerson: PartPerson(name: 'Ada'),
          partTeam: PartTeam(team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'ownerText');
    expect(part.bodyText, '{"name":"Ada","team":"core"}');
    expect(part.contentType, startsWith('text/plain'));
  });

  test(
    'sends an exploded form allOf object as one part per property',
    () async {
      final response = await api.postPartFormats(
        body: const PartFormatsForm(
          ownerExploded: PartOwner(
            partPerson: PartPerson(name: 'Ada'),
            partTeam: PartTeam(team: 'core'),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['name', 'team']);
      expect(wire.parts.map((part) => part.bodyText), ['Ada', 'core']);
    },
  );

  test('joins a non-exploded form allOf string array with commas', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        codesJoined: [
          PartCode(string: 'order-17', string2: 'order-17'),
          PartCode(string: 'order-18', string2: 'order-18'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'codesJoined');
    expect(part.bodyText, 'order-17,order-18');
  });

  test('sends one part per position of an exploded form tuple', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(pairExploded: (7, 'blue')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'pairExploded',
      'pairExploded',
    ]);
    expect(wire.parts.map((part) => part.bodyText), ['7', 'blue']);
  });

  test('joins a non-exploded form tuple with commas', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(pairJoined: (7, 'blue')),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'pairJoined');
    expect(part.bodyText, '7,blue');
  });

  test('sends a file with a form style as one file part', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        attachment: TonikFileBytes([1, 2, 3], fileName: 'photo.bin'),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'attachment');
    expect(part.filename, 'photo.bin');
    expect(part.bodyBytes, [1, 2, 3]);
    expect(part.contentType, startsWith('application/octet-stream'));
  });

  test('sends an untyped object with a form style as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(extra: {'env': 'prod'}),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'extra');
    expect(part.bodyText, '{"env":"prod"}');
    expect(part.contentType, startsWith('application/json'));
  });

  test('sends one JSON part per object of a non-exploded form array', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        peopleJoined: [
          PartPerson(name: 'Ada'),
          PartPerson(name: 'Alan'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'peopleJoined',
      'peopleJoined',
    ]);
    expect(wire.parts.map((part) => part.bodyText), [
      '{"name":"Ada"}',
      '{"name":"Alan"}',
    ]);
  });

  test('sends a text/plain oneOf string as text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(contactText: PartContactString('order-17')),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactText');
    expect(part.bodyText, 'order-17');
    expect(part.contentType, startsWith('text/plain'));
  });

  test('sends an exploded form oneOf string as text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactExploded: PartContactString('order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactExploded');
    expect(part.bodyText, 'order-17');
  });

  test(
    'sends an exploded form oneOf object as one part per property',
    () async {
      final response = await api.postPartFormats(
        body: const PartFormatsForm(
          contactExploded: PartContactPartPerson(PartPerson(name: 'Ada')),
        ),
      );

      expect(response, isTonikSuccess);
      final part = MultipartWire(await server.takeRequest()).parts.single;
      expect(part.name, 'name');
      expect(part.bodyText, 'Ada');
    },
  );

  test('joins a non-exploded pipeDelimited oneOf object with pipes', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactJoined: PartContactPartPerson(PartPerson(name: 'Ada')),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactJoined');
    expect(part.bodyText, 'name|Ada');
  });

  test('joins a non-exploded spaceDelimited oneOf array with spaces', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactsJoined: [
          PartContactString('order-17'),
          PartContactString('order-18'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactsJoined');
    expect(part.bodyText, 'order-17 order-18');
  });

  test('sends a JSON oneOf string as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(contactJson: PartContactString('order-17')),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactJson');
    expect(part.bodyText, '"order-17"');
    expect(part.contentType, startsWith('application/json'));
  });
}
