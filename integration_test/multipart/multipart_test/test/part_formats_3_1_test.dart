import 'package:multipart_3_1_api/multipart_3_1_api.dart';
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
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test('joins a non-exploded pipeDelimited allOf object with pipes', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        ownerPipesJoined: PartOwner(
          partPerson: PartPerson(name: 'Ada'),
          partTeam: PartTeam(team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'ownerPipesJoined');
    expect(part.bodyText, 'name|Ada|team|core');
  });

  test('sends a deepObject allOf object as bracket-named parts', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        ownerDeepObject: PartOwner(
          partPerson: PartPerson(name: 'Ada'),
          partTeam: PartTeam(team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'ownerDeepObject[name]',
      'ownerDeepObject[team]',
    ]);
    expect(wire.parts.map((part) => part.bodyText), ['Ada', 'core']);
  });

  test('sends an exploded form allOf string as text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        codeExploded: PartCode(string: 'order-17', string2: 'order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'codeExploded');
    expect(part.bodyText, 'order-17');
  });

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

  test('sends each position of a JSON tuple as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(pairJson: (7, 'blue')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pairJson', 'pairJson']);
    expect(wire.parts.map((part) => part.bodyText), ['7', '"blue"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends the object of an exploded form tuple as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(memberExploded: (7, PartPerson(name: 'Ada'))),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'memberExploded',
      'memberExploded',
    ]);
    expect(wire.parts.map((part) => part.bodyText), ['7', '{"name":"Ada"}']);
    expect(wire.parts.last.contentType, startsWith('application/json'));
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

  test('sends one file part per item of a non-exploded form array', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        attachments: [
          TonikFileBytes([1, 2], fileName: 'first.bin'),
          TonikFileBytes([3, 4], fileName: 'second.bin'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['attachments', 'attachments']);
    expect(wire.parts.map((part) => part.filename), [
      'first.bin',
      'second.bin',
    ]);
    expect(wire.parts.map((part) => part.bodyBytes), [
      [1, 2],
      [3, 4],
    ]);
  });

  test('sends a non-exploded form enum as text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(level: PartLevel.high),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'level');
    expect(part.bodyText, 'high');
    expect(part.contentType, startsWith('text/plain'));
  });

  test('sends a deepObject integer as text under its own name', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(size: 42),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'size');
    expect(part.bodyText, '42');
    expect(part.contentType, startsWith('text/plain'));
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

  test('sends each object of a text/plain array as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        peopleText: [
          PartPerson(name: 'Ada'),
          PartPerson(name: 'Alan'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['peopleText', 'peopleText']);
    expect(wire.parts.map((part) => part.bodyText), [
      '{"name":"Ada"}',
      '{"name":"Alan"}',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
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
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends an exploded pipeDelimited oneOf string as text', () async {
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

  test('rejects an exploded pipeDelimited oneOf object', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactExploded: PartContactPartPerson(PartPerson(name: 'Ada')),
      ),
    );

    expect(
      response,
      isA<TonikError<void, Object?>>().having(
        (error) => error.type,
        'type',
        TonikErrorType.encoding,
      ),
    );
  });

  test('sends a deepObject oneOf object as bracket-named parts', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactDeepObject: PartContactPartPerson(PartPerson(name: 'Ada')),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactDeepObject[name]');
    expect(part.bodyText, 'Ada');
  });
}
