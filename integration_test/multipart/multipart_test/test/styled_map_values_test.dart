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

  test('keeps reserved characters in names and values unescaped', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(formExploded: {'a/b': 'x&y=z%20 ?'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['a/b']);
    expect(wire.parts.map((part) => part.bodyText), ['x&y=z%20 ?']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('keeps delimiters in values unescaped', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(pipesJoined: {'env': 'a|b', 'team': 'c d'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|a|b|team|c d']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends an empty joined map as one empty part', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(formJoined: {}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['formJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends no part for an empty exploded map', () async {
    final response = await api.postStyledMaps(
      body: const StyledMapsForm(
        formExploded: {},
        pipesJoined: {'env': 'prod'},
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['pipesJoined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends integer map values as text', () async {
    final response = await api.postStyledMapValues(
      body: const StyledMapValuesForm(counts: {'x': 1, 'y': 2}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['counts']);
    expect(wire.parts.map((part) => part.bodyText), ['x,1,y,2']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends date-time map values as ISO 8601 text', () async {
    final response = await api.postStyledMapValues(
      body: StyledMapValuesForm(
        dates: {'start': DateTime.utc(2024, 5, 6, 7, 8, 9)},
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['start']);
    expect(wire.parts.map((part) => part.bodyText), [
      '2024-05-06T07:08:09.000Z',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends enum map values as their wire value', () async {
    final response = await api.postStyledMapValues(
      body: const StyledMapValuesForm(
        levels: {'env': StyledLevel.low, 'team': StyledLevel.high},
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['levels']);
    expect(wire.parts.map((part) => part.bodyText), ['env|low|team|high']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('omits null map values', () async {
    final response = await api.postStyledMapValues(
      body: const StyledMapValuesForm(nullables: {'env': null, 'team': 'core'}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['team']);
    expect(wire.parts.map((part) => part.bodyText), ['core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends untyped scalar map values as text', () async {
    final response = await api.postStyledMapValues(
      body: const StyledMapValuesForm(untyped: {'env': 'prod', 'count': 2}),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['untyped']);
    expect(wire.parts.map((part) => part.bodyText), ['env,prod,count,2']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('rejects nested untyped map values', () async {
    final error = requireError(
      await api.postStyledMapValues(
        body: const StyledMapValuesForm(
          untyped: {
            'env': {'nested': true},
          },
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(error.error, isA<EncodingException>());
    expect(server.requestCount, 0);
  });

  test('rejects a styled map of objects', () async {
    final error = requireError(
      await api.postStyledMapValues(
        body: const StyledMapValuesForm(
          owners: {'a': StyledOwner(env: 'prod', team: 'core')},
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'ClassModel values have no flat representation for multipart '
            'property "owners"',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('rejects a styled map of arrays', () async {
    final error = requireError(
      await api.postStyledMapValues(
        body: const StyledMapValuesForm(
          lists: {
            'a': ['x', 'y'],
          },
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'ListModel values have no flat map representation for multipart '
            'property "lists"',
      ),
    );
    expect(server.requestCount, 0);
  });

  test('sends one JSON part per map of an exploded array', () async {
    final response = await api.postStyledMapArrays(
      body: const StyledMapArraysForm(
        exploded: [
          {'env': 'prod'},
          {'team': 'core'},
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['exploded', 'exploded']);
    expect(wire.parts.map((part) => part.bodyText), [
      '{"env":"prod"}',
      '{"team":"core"}',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('sends one JSON part per map of a joined array', () async {
    final response = await api.postStyledMapArrays(
      body: const StyledMapArraysForm(
        joined: [
          {'env': 'prod'},
          {'team': 'core'},
        ],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['joined', 'joined']);
    expect(wire.parts.map((part) => part.bodyText), [
      '{"env":"prod"}',
      '{"team":"core"}',
    ]);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('application/json')),
    );
  });

  test('merges the entries of an exploded map declared twice', () async {
    final response = await api.postStyledMerged(
      body: const StyledMergedForm(
        styledMergedBase: StyledMergedBase(exploded: {'env': 'prod'}),
        styledMergedExtension: StyledMergedExtension(
          exploded: {'team': 'core'},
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
  });

  test('merges the entries of a joined map declared twice', () async {
    final response = await api.postStyledMerged(
      body: const StyledMergedForm(
        styledMergedBase: StyledMergedBase(joined: {'env': 'prod'}),
        styledMergedExtension: StyledMergedExtension(
          joined: {'env': 'prod', 'team': 'core'},
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['joined']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod|team|core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('sends a styled map that only one allOf member sets', () async {
    final response = await api.postStyledMerged(
      body: const StyledMergedForm(
        styledMergedBase: StyledMergedBase(),
        styledMergedExtension: StyledMergedExtension(
          exploded: {'team': 'core'},
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['team']);
    expect(wire.parts.map((part) => part.bodyText), ['core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('joins an object declared twice with pipes', () async {
    final response = await api.postStyledMerged(
      body: const StyledMergedForm(
        styledMergedBase: StyledMergedBase(
          owner: StyledOwner(env: 'prod', team: 'core'),
        ),
        styledMergedExtension: StyledMergedExtension(
          owner: StyledOwner(env: 'prod', team: 'core'),
        ),
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['owner']);
    expect(wire.parts.map((part) => part.bodyText), ['env|prod|team|core']);
    expect(
      wire.parts.map((part) => part.contentType),
      everyElement(startsWith('text/plain')),
    );
  });

  test('rejects conflicting values of a styled map declared twice', () async {
    final error = requireError(
      await api.postStyledMerged(
        body: const StyledMergedForm(
          styledMergedBase: StyledMergedBase(exploded: {'env': 'prod'}),
          styledMergedExtension: StyledMergedExtension(
            exploded: {'env': 'dev'},
          ),
        ),
      ),
    );

    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (exception) => exception.message,
        'message',
        'Conflicting values for multipart property "exploded" at "env".',
      ),
    );
    expect(server.requestCount, 0);
  });
}
