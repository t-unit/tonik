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

  test('sends a oneOf string as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(reference: TextReferenceString('order-17')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['reference']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a oneOf integer as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(reference: TextReferenceInt(5)),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['reference']);
    expect(wire.parts.map((part) => part.bodyText), ['5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends an anyOf string as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(label: TextLabel(string: 'order-17')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['label']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends an anyOf integer as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(label: TextLabel(int: 5)),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['label']);
    expect(wire.parts.map((part) => part.bodyText), ['5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends each oneOf array item as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(
        references: [TextReferenceString('order-17'), TextReferenceInt(5)],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['references', 'references']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17', '5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends each anyOf array item as plain text', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(
        labels: [
          TextLabel(string: 'order-17'),
          TextLabel(int: 5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['labels', 'labels']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17', '5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a oneOf string with quotes as JSON', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(
        jsonReference: TextReferenceString('order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['jsonReference']);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends an anyOf string with quotes as JSON', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(jsonLabel: TextLabel(string: 'order-17')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['jsonLabel']);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends each oneOf array item as JSON', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(
        jsonReferences: [TextReferenceString('order-17'), TextReferenceInt(5)],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), [
      'jsonReferences',
      'jsonReferences',
    ]);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"', '5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends each anyOf array item as JSON', () async {
    final response = await api.postTextUnions(
      body: const TextUnionsForm(
        jsonLabels: [
          TextLabel(string: 'order-17'),
          TextLabel(int: 5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['jsonLabels', 'jsonLabels']);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"', '5']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });
}
