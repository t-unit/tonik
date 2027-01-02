import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late RawRequestServer server;
  late VersionedApi api;

  setUp(() async {
    server = await RawRequestServer.start();
    api = VersionedApi(CustomServer(baseUrl: server.baseUrl));
  });

  test('sends an application/json string with quotes', () async {
    final response = await api.postJsonScalars(
      body: const JsonScalarsForm(reference: 'order-17'),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['reference']);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends an application/json date-time as a JSON string', () async {
    final response = await api.postJsonScalars(
      body: JsonScalarsForm(createdAt: DateTime.utc(2027, 1, 2)),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['createdAt']);
    expect(wire.parts.map((part) => part.bodyText), [
      '"2027-01-02T00:00:00.000Z"',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends an application/json URI as a JSON string', () async {
    final response = await api.postJsonScalars(
      body: JsonScalarsForm(link: Uri.parse('https://a.example/x')),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['link']);
    expect(wire.parts.map((part) => part.bodyText), ['"https://a.example/x"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends an application/json string enum with quotes', () async {
    final response = await api.postJsonScalars(
      body: const JsonScalarsForm(priority: JsonScalarPriority.high),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['priority']);
    expect(wire.parts.map((part) => part.bodyText), ['"high"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends a text/plain untyped string without quotes', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(value: 'order-17'),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['value']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test('sends a text/plain untyped object as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(value: {'env': 'prod'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['value']);
    expect(wire.parts.map((part) => part.bodyText), ['{"env":"prod"}']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test('sends a text/plain untyped array as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(value: ['a', 1]),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['value']);
    expect(wire.parts.map((part) => part.bodyText), ['["a",1]']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test(
    'sends the strings of a text/plain untyped array without quotes',
    () async {
      final response = await api.postUntypedText(
        body: const UntypedTextForm(items: ['a', 'b']),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['items', 'items']);
      expect(wire.parts.map((part) => part.bodyText), ['a', 'b']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );

  test('sends the objects of a text/plain untyped array as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(
        items: [
          {'env': 'prod'},
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['items']);
    expect(wire.parts.map((part) => part.bodyText), ['{"env":"prod"}']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test('sends an untyped string without an encoding as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(plainValue: 'order-17'),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['plainValue']);
    expect(wire.parts.map((part) => part.bodyText), ['"order-17"']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test(
    'sends the items of an untyped array without an encoding as JSON',
    () async {
      final response = await api.postUntypedText(
        body: const UntypedTextForm(
          plainItems: [
            'a',
            {'env': 'prod'},
          ],
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['plainItems', 'plainItems']);
      expect(wire.parts.map((part) => part.bodyText), [
        '"a"',
        '{"env":"prod"}',
      ]);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('application/json')),
      );
    },
  );

  test(
    'sends the strings of an exploded form untyped array without quotes',
    () async {
      final response = await api.postUntypedText(
        body: const UntypedTextForm(exploded: ['a', 'b']),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['exploded', 'exploded']);
      expect(wire.parts.map((part) => part.bodyText), ['a', 'b']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );

  test('sends the objects of an exploded form untyped array as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(
        exploded: [
          {'env': 'prod'},
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['exploded']);
    expect(wire.parts.map((part) => part.bodyText), ['{"env":"prod"}']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test(
    'joins the items of a non-exploded form untyped array with commas',
    () async {
      final response = await api.postUntypedText(
        body: const UntypedTextForm(
          joined: [
            'a',
            {'env': 'prod'},
          ],
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['joined']);
      expect(wire.parts.map((part) => part.bodyText), ['a,{"env":"prod"}']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );

  test(
    'sends an untyped string in a text/plain tuple without quotes',
    () async {
      final response = await api.postUntypedText(
        body: const UntypedTextForm(
          position: ('a', StyledOwner(env: 'prod', team: 'core')),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['position', 'position']);
      expect(wire.parts.map((part) => part.bodyText), [
        'a',
        '{"env":"prod","team":"core"}',
      ]);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );

  test('sends an untyped object in a text/plain tuple as JSON', () async {
    final response = await api.postUntypedText(
      body: const UntypedTextForm(
        position: ({'env': 'prod'}, StyledOwner(env: 'prod', team: 'core')),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['position', 'position']);
    expect(wire.parts.map((part) => part.bodyText), [
      '{"env":"prod"}',
      '{"env":"prod","team":"core"}',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(anyOf(isNull, startsWith('text/plain'))),
    );
  });

  test(
    'sends an allOf string that two allOf members share as plain text',
    () async {
      final response = await api.postStyledMerged(
        body: const StyledMergedForm(
          styledMergedBase: StyledMergedBase(
            textCode: StyledCode(string: 'order-17', string2: 'order-17'),
          ),
          styledMergedExtension: StyledMergedExtension(
            textCode: StyledCode(string: 'order-17', string2: 'order-17'),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['textCode']);
      expect(wire.parts.map((part) => part.bodyText), ['order-17']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );

  test(
    'sends a form allOf string that two allOf members share as plain text',
    () async {
      final response = await api.postStyledMerged(
        body: const StyledMergedForm(
          styledMergedBase: StyledMergedBase(
            formCode: StyledCode(string: 'order-17', string2: 'order-17'),
          ),
          styledMergedExtension: StyledMergedExtension(
            formCode: StyledCode(string: 'order-17', string2: 'order-17'),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['formCode']);
      expect(wire.parts.map((part) => part.bodyText), ['order-17']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(anyOf(isNull, startsWith('text/plain'))),
      );
    },
  );
}
