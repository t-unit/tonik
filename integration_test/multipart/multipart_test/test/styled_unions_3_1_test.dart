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

  test('sends an exploded form oneOf string as plain text', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        referenceFormExploded: StyledReferenceString('order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['referenceFormExploded']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a non-exploded form oneOf string as plain text', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        referenceFormJoined: StyledReferenceString('order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['referenceFormJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test(
    'sends a non-exploded pipeDelimited oneOf string as plain text',
    () async {
      final response = await api.postStyledTextUnions(
        body: const StyledTextUnionsForm(
          referencePipesJoined: StyledReferenceString('order-17'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['referencePipesJoined']);
      expect(wire.parts.map((part) => part.bodyText), ['order-17']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test(
    'sends a non-exploded spaceDelimited oneOf string as plain text',
    () async {
      final response = await api.postStyledTextUnions(
        body: const StyledTextUnionsForm(
          referenceSpacesJoined: StyledReferenceString('order-17'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['referenceSpacesJoined']);
      expect(wire.parts.map((part) => part.bodyText), ['order-17']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test('sends an exploded form anyOf string as plain text', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        labelFormExploded: StyledLabel(string: 'order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['labelFormExploded']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a non-exploded form anyOf string as plain text', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        labelFormJoined: StyledLabel(string: 'order-17'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['labelFormJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test(
    'sends each item of an exploded form oneOf array as plain text',
    () async {
      final response = await api.postStyledTextUnions(
        body: const StyledTextUnionsForm(
          referencesFormExploded: [
            StyledReferenceString('order-17'),
            StyledReferenceInt(5),
          ],
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'referencesFormExploded',
        'referencesFormExploded',
      ]);
      expect(wire.parts.map((part) => part.bodyText), ['order-17', '5']);
    },
  );

  test('joins a non-exploded form oneOf array with commas', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        referencesFormJoined: [
          StyledReferenceString('order-17'),
          StyledReferenceInt(5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['referencesFormJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17,5']);
  });

  test('joins a non-exploded pipeDelimited oneOf array with pipes', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        referencesPipesJoined: [
          StyledReferenceString('order-17'),
          StyledReferenceInt(5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['referencesPipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17|5']);
  });

  test('joins a non-exploded spaceDelimited oneOf array with spaces', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        referencesSpacesJoined: [
          StyledReferenceString('order-17'),
          StyledReferenceInt(5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['referencesSpacesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17 5']);
  });

  test(
    'sends each item of an exploded form anyOf array as plain text',
    () async {
      final response = await api.postStyledTextUnions(
        body: const StyledTextUnionsForm(
          labelsFormExploded: [
            StyledLabel(string: 'order-17'),
            StyledLabel(int: 5),
          ],
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'labelsFormExploded',
        'labelsFormExploded',
      ]);
      expect(wire.parts.map((part) => part.bodyText), ['order-17', '5']);
    },
  );

  test('joins a non-exploded form anyOf array with commas', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        labelsFormJoined: [
          StyledLabel(string: 'order-17'),
          StyledLabel(int: 5),
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['labelsFormJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17,5']);
  });

  test(
    'sends each name of an exploded form oneOf list as plain text',
    () async {
      final response = await api.postStyledUnions(
        body: const StyledUnionsForm(
          formExploded: StyledOwnerOrNamesList(['ada', 'grace']),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'formExploded',
        'formExploded',
      ]);
      expect(wire.parts.map((part) => part.bodyText), ['ada', 'grace']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test('joins a non-exploded form oneOf list with commas', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        formJoined: StyledOwnerOrNamesList(['ada', 'grace']),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['formJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['ada,grace']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('joins a non-exploded pipeDelimited oneOf list with pipes', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        pipesJoined: StyledOwnerOrNamesList(['ada', 'grace']),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['ada|grace']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('joins a non-exploded spaceDelimited oneOf list with spaces', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        spacesJoined: StyledOwnerOrNamesList(['ada', 'grace']),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['spacesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['ada grace']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test(
    'sends each property of an exploded form oneOf object as a part',
    () async {
      final response = await api.postStyledUnions(
        body: const StyledUnionsForm(
          formExploded: StyledOwnerOrNamesStyledOwner(
            StyledOwner(env: 'prod', team: 'core'),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['env', 'team']);
      expect(wire.parts.map((part) => part.bodyText), ['prod', 'core']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test('joins a non-exploded form oneOf object with commas', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        formJoined: StyledOwnerOrNamesStyledOwner(
          StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['formJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env,prod,team,core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a oneOf string in a text/plain tuple as plain text', () async {
    final response = await api.postStyledTextUnions(
      body: const StyledTextUnionsForm(
        textTuple: (StyledReferenceString('order-17'), 'ada'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['textTuple', 'textTuple']);
    expect(wire.parts.map((part) => part.bodyText), ['order-17', 'ada']);
  });

  test(
    'sends a oneOf string in an exploded form tuple as plain text',
    () async {
      final response = await api.postStyledTextUnions(
        body: const StyledTextUnionsForm(
          formTuple: (StyledReferenceString('order-17'), 'ada'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['formTuple', 'formTuple']);
      expect(wire.parts.map((part) => part.bodyText), ['order-17', 'ada']);
    },
  );
}
