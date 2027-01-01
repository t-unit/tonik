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

  test('sends each entry of a form map with explode: true as a part', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(formExploded: {'env': 'prod', 'team': 'core'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['env', 'team']);
    expect(wire.parts.map((part) => part.bodyText), ['prod', 'core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends each entry of a map with only explode: true as a part', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(explodeOnly: {'env': 'prod', 'team': 'core'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['env', 'team']);
    expect(wire.parts.map((part) => part.bodyText), ['prod', 'core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends each entry of a map with only allowReserved as a part', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(
        allowReservedOnly: {'env': 'prod', 'team': 'core'},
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
  });

  test('joins a form map with explode: false with commas', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(formJoined: {'env': 'prod', 'team': 'core'}),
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

  test('joins a pipeDelimited map with explode: false with pipes', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(pipesJoined: {'env': 'prod', 'team': 'core'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod|team|core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('joins a spaceDelimited map with explode: false with spaces', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(spacesJoined: {'env': 'prod', 'team': 'core'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['spacesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env prod team core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('rejects a pipeDelimited map with explode: true', () async {
    final error = requireError(
      await api.postStyledMaps(
        body: const StyledMapsForm(
          pipesExploded: {'env': 'prod', 'team': 'core'},
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'pipeDelimited encoding of objects with explode: true is not '
            'defined by the specification (property: pipesExploded).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('rejects a spaceDelimited map with explode: true', () async {
    final error = requireError(
      await api.postStyledMaps(
        body: const StyledMapsForm(
          spacesExploded: {'env': 'prod', 'team': 'core'},
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'spaceDelimited encoding of objects with explode: true is not '
            'defined by the specification (property: spacesExploded).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test(
    'sends each entry of a deepObject map as a bracket-named part',
    () async {
      final response = await api.postStyledMaps(
        body: const StyledMapsForm(deepObject: {'env': 'prod', 'team': 'core'}),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'deepObject[env]',
        'deepObject[team]',
      ]);
      expect(wire.parts.map((part) => part.bodyText), ['prod', 'core']);
    },
  );

  test(
    'sends each entry of a form object with explode: true as a part',
    () async {
      final response = await api.postStyledObjects(
        body: const StyledObjectsForm(
          formExploded: StyledOwner(env: 'prod', team: 'core'),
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

  test(
    'sends each entry of a object with only explode: true as a part',
    () async {
      final response = await api.postStyledObjects(
        body: const StyledObjectsForm(
          explodeOnly: StyledOwner(env: 'prod', team: 'core'),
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

  test(
    'sends each entry of a object with only allowReserved as a part',
    () async {
      final response = await api.postStyledObjects(
        body: const StyledObjectsForm(
          allowReservedOnly: StyledOwner(env: 'prod', team: 'core'),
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

  test('joins a form object with explode: false with commas', () async {
    final response = await api.postStyledObjects(
      body: const StyledObjectsForm(
        formJoined: StyledOwner(env: 'prod', team: 'core'),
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

  test('joins a pipeDelimited object with explode: false with pipes', () async {
    final response = await api.postStyledObjects(
      body: const StyledObjectsForm(
        pipesJoined: StyledOwner(env: 'prod', team: 'core'),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod|team|core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test(
    'joins a spaceDelimited object with explode: false with spaces',
    () async {
      final response = await api.postStyledObjects(
        body: const StyledObjectsForm(
          spacesJoined: StyledOwner(env: 'prod', team: 'core'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), ['spacesJoined']);
      expect(wire.parts.map((part) => part.bodyText), ['env prod team core']);
      expect(
        wire.parts.map((part) => part.contentType),
        everyElement(startsWith('text/plain')),
      );
    },
  );

  test('joins a pipeDelimited oneOf object with pipes', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        pipesJoined: StyledOwnerOrNamesStyledOwner(
          StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod|team|core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('joins a spaceDelimited oneOf object with spaces', () async {
    final response = await api.postStyledUnions(
      body: const StyledUnionsForm(
        spacesJoined: StyledOwnerOrNamesStyledOwner(
          StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['spacesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env prod team core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('rejects a pipeDelimited object with explode: true', () async {
    final error = requireError(
      await api.postStyledObjects(
        body: const StyledObjectsForm(
          pipesExploded: StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'pipeDelimited encoding of objects with explode: true is not '
            'defined by the specification (property: pipesExploded).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('rejects a spaceDelimited object with explode: true', () async {
    final error = requireError(
      await api.postStyledObjects(
        body: const StyledObjectsForm(
          spacesExploded: StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'spaceDelimited encoding of objects with explode: true is not '
            'defined by the specification (property: spacesExploded).',
      ),
    );
    expect(server.requestCount, 0);
  });

  test(
    'sends each entry of a deepObject object as a bracket-named part',
    () async {
      final response = await api.postStyledObjects(
        body: const StyledObjectsForm(
          deepObject: StyledOwner(env: 'prod', team: 'core'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'deepObject[env]',
        'deepObject[team]',
      ]);
      expect(wire.parts.map((part) => part.bodyText), ['prod', 'core']);
    },
  );
}
