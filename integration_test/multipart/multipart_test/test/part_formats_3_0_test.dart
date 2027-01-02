import 'package:multipart_api/multipart_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late RawRequestServer server;
  late MultipartApi api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = MultipartApi(CustomServer(baseUrl: server.baseUrl));
  });

  test('sends an allOf object as JSON by default', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        owner: PartOwner(
          partPerson: PartPerson(name: 'Ada'),
          partTeam: PartTeam(team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'owner');
    expect(part.bodyText, '{"name":"Ada","team":"core"}');
    expect(part.contentType, startsWith('application/json'));
  });

  test('sends a form-urlencoded allOf object as one encoded part', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        ownerForm: PartOwner(
          partPerson: PartPerson(name: 'Ada Lovelace'),
          partTeam: PartTeam(team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'ownerForm');
    expect(part.bodyText, 'name=Ada+Lovelace&team=core');
    expect(part.contentType, startsWith('application/x-www-form-urlencoded'));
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

  test('sends a text/plain object as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(personText: PartPerson(name: 'Ada')),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'personText');
    expect(part.bodyText, '{"name":"Ada"}');
    expect(part.contentType, startsWith('text/plain'));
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

  test('sends a text/plain map as JSON', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(labelsText: {'env': 'prod'}),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'labelsText');
    expect(part.bodyText, '{"env":"prod"}');
    expect(part.contentType, startsWith('text/plain'));
  });

  test('sends a form-urlencoded oneOf object as one encoded part', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        contactForm: PartContactPartTeam(PartTeam(team: 'core & tools')),
      ),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'contactForm');
    expect(part.bodyText, 'team=core+%26+tools');
    expect(part.contentType, startsWith('application/x-www-form-urlencoded'));
  });

  test('sends each item of a text/plain allOf string array as text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(
        codes: [
          PartCode(string: 'order-17', string2: 'order-17'),
          PartCode(string: 'order-18', string2: 'order-18'),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['codes', 'codes']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17', 'order-18']);
  });

  test('sends an integer with a binary content type as plain text', () async {
    final response = await api.postPartFormats(
      body: const PartFormatsForm(size: 42),
    );

    expect(response, isTonikSuccess);
    final part = MultipartWire(await server.takeRequest()).parts.single;
    expect(part.name, 'size');
    expect(part.bodyText, '42');
    expect(part.contentType, startsWith('application/octet-stream'));
  });
}
