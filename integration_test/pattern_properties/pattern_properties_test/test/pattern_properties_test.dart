import 'dart:convert';

import 'package:pattern_properties_api/pattern_properties_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer server;
  late PatternsApi api;

  setUpAll(() async {
    server = await setupImposterServer();
    api = PatternsApi(
      CustomServer(baseUrl: 'http://localhost:${server.port}/v1'),
    );
  });

  Future<Object?> sentJson() async =>
      jsonDecode((await server.takeRequest()).body!);

  const resource = Resource(
    id: '1',
    xProperties: {'x-team': 'a b'},
    countProperties: {'count_open': 3},
    additionalProperties: {'archived': true},
  );

  group('an object with only a pattern', () {
    test('round-trips matching and unknown keys', () async {
      const labels = Labels(
        xProperties: {'x-team': 'backend'},
        additionalProperties: {'other': 1},
      );

      final result = await api.echoLabels(body: labels);

      expect(await sentJson(), {'x-team': 'backend', 'other': 1});
      expect(requireSuccess(result).value, labels);
    });

    test('is a typed map when other keys are forbidden', () async {
      const labels = {'x-team': 'backend'};

      final result = await api.echoStrictLabels(body: labels);

      expect(await sentJson(), {'x-team': 'backend'});
      final echoed = requireSuccess(result).value;
      expect(echoed, isA<Map<String, String>>());
      expect(echoed, labels);
    });
  });

  group('a schema with items and a pattern but no type', () {
    test('round-trips a list', () async {
      final body = ListOrLabels.fromJson(const ['ok']);

      final result = await api.echoListOrLabels(body: body);

      expect(await sentJson(), ['ok']);
      expect(requireSuccess(result).value.toJson(), ['ok']);
    });

    test('round-trips an object', () async {
      final body = ListOrLabels.fromJson(const {'x-id': 'ok'});

      final result = await api.echoListOrLabels(body: body);

      expect(await sentJson(), {'x-id': 'ok'});
      expect(requireSuccess(result).value.toJson(), {'x-id': 'ok'});
    });

    test('round-trips a list as an inline property', () {
      const json = {
        'value': ['ok'],
      };

      expect(ListOrLabelsHolder.fromJson(json).toJson(), json);
    });

    test('round-trips an object as an inline property', () {
      const json = {
        'value': {'x-id': 'ok'},
      };

      expect(ListOrLabelsHolder.fromJson(json).toJson(), json);
    });
  });

  group('an object with a property and a pattern', () {
    test('round-trips both', () async {
      const body = Host(id: '1', xProperties: {'x-team': 'backend'});

      final result = await api.echoHost(body: body);

      expect(await sentJson(), {'id': '1', 'x-team': 'backend'});
      final echoed = requireSuccess(result).value;
      expect(echoed, body);
      expect(echoed.hashCode, body.hashCode);
    });

    test('drops keys that match neither', () {
      final value = Host.fromJson(const {'id': '1', 'other': 2});

      expect(value, const Host(id: '1'));
    });
  });

  group('an object with patterns and additional properties', () {
    test('round-trips every key in its own map', () async {
      final result = await api.echoResource(body: resource);

      expect(await sentJson(), {
        'id': '1',
        'x-team': 'a b',
        'count_open': 3,
        'archived': true,
      });
      expect(requireSuccess(result).value, resource);
    });

    test('does not send a key from the wrong map', () async {
      final error = requireError(
        await api.echoResource(
          body: const Resource(id: '1', xProperties: {'team': 'backend'}),
        ),
      );

      expect(error.type, TonikErrorType.encoding);
    });

    test('rejects a value of the wrong type', () {
      expect(
        () => Resource.fromJson(const {'id': '1', 'count_open': 'three'}),
        throwsA(isA<InvalidTypeException>()),
      );
    });
  });

  test('patterns match anywhere, without unicode mode and without a name', () {
    const json = {
      'homepage_url_en': 'https://example.com',
      'x-team': 'backend',
      'ok': true,
    };

    final value = Loose.fromJson(json);

    expect(value.urlProperties, {
      'homepage_url_en': Uri.parse('https://example.com'),
    });
    expect(value.xProperties, {'x-team': 'backend'});
    expect(value.patternProperties, {'ok': true});
    expect(value.toJson(), json);
  });

  test('keys of an invalid regex stay in additional properties', () {
    const json = {'id': '1', '[key': 'value'};

    final value = Broken.fromJson(json);

    expect(value.additionalProperties, {'[key': 'value'});
    expect(value.toJson(), json);
  });

  test('values can be objects, lists, enums, null and recursive', () {
    const json = {
      'name': 'root',
      'child_a': {
        'child_b': {'name': 'leaf'},
      },
      'pet_a': {'id': 7},
      'tags_a': ['one', 'two'],
      'state_a': 'open',
      'note_a': null,
    };

    final value = Node.fromJson(json);

    expect(
      value.childProperties['child_a']!.childProperties['child_b']!.name,
      'leaf',
    );
    expect(value.petProperties['pet_a']!.id, 7);
    expect(value.tagsProperties, {
      'tags_a': ['one', 'two'],
    });
    expect(value.stateProperties['state_a']!.toJson(), 'open');
    expect(value.noteProperties, {'note_a': null});
    expect(value.toJson(), json);
    expect(value, Node.fromJson(json));
  });

  test('a pattern can have a custom name', () {
    const value = Custom(extensions: {'x-team': 'backend'});

    expect(value.toJson(), {'x-team': 'backend'});
    expect(Custom.fromJson(const {'x-team': 'backend'}), value);
  });

  group('patterns next to a composition', () {
    test(r'round-trip next to $ref', () {
      const json = {'id': '1', 'x-team': 'backend'};

      final value = ItemWithLabels.fromJson(json);

      expect(value.item, const Item(id: '1'));
      expect(value.toJson(), json);
    });

    test('round-trip next to allOf', () async {
      const json = {
        'id': '1',
        'x-id': '2',
        'x-team': 'backend',
        'size': 'large',
      };

      final result = await api.echoExtended(body: Extended.fromJson(json));

      expect(await sentJson(), json);
      final echoed = requireSuccess(result).value;
      expect(echoed.extendedModel.xProperties, {
        'x-id': '2',
        'x-team': 'backend',
      });
      expect(echoed.extendedModel.additionalProperties, {
        'id': '1',
        'size': 'large',
      });
      expect(echoed.toJson(), json);
    });

    test('do not send a property of allOf that was cleared', () {
      final value = Extended.fromJson(const {'id': '1', 'x-id': '2'});

      final cleared = value.copyWith(item: value.item.copyWith(xId: null));

      expect(cleared.toJson(), {'id': '1'});
    });

    test('keep the fields that additionalProperties adds to their objects', () {
      const json = {
        'part_1': {'a': 'x', 'b': 3},
        'other': {'b': 4},
      };

      final value = ExtendedParts.fromJson(json);

      expect(value.partsByKey.partProperties, {'part_1': const PartA(a: 'x')});
      expect(value.extendedPartsModel.additionalProperties, {
        'part_1': const PartB(b: 3),
        'other': const PartB(b: 4),
      });
      expect(value.toJson(), json);
    });

    test('round-trip next to oneOf', () async {
      const json = {'iban': 'DE1', 'x-team': 'backend'};

      final result = await api.echoChoice(body: Choice.fromJson(json));

      expect(await sentJson(), json);
      expect(requireSuccess(result).value.toJson(), json);
    });

    test('round-trip next to anyOf', () {
      const json = {'number': '4', 'x-team': 'backend'};

      expect(AnyChoice.fromJson(json).toJson(), json);
    });
  });

  test('a form body round-trips every key', () async {
    final result = await api.echoForm(body: resource);

    expect(Uri.splitQueryString((await server.takeRequest()).body!), {
      'id': '1',
      'x-team': 'a b',
      'count_open': '3',
      'archived': 'true',
    });
    expect(requireSuccess(result).value, resource);
  });

  group('a multipart body', () {
    late RawRequestServer rawServer;
    late PatternsApi rawApi;

    setUp(() async {
      rawServer = await RawRequestServer.start();
      rawApi = PatternsApi(CustomServer(baseUrl: rawServer.baseUrl));
    });

    test('sends every entry as its own part', () async {
      requireSuccess(
        await rawApi.uploadEntries(
          body: const Upload(
            id: '1',
            noteProperties: {'note_a': 'hello', 'note_b': null},
            tagsProperties: {
              'tags_a': ['one', 'two'],
            },
            metaProperties: {'meta_a': Host(id: '2')},
            fileProperties: {
              'file_a': TonikFileBytes([1, 2], fileName: 'a.bin'),
            },
            additionalProperties: {'size': 3},
          ),
        ),
      );

      final wire = MultipartWire(await rawServer.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'id',
        'note_a',
        'tags_a',
        'tags_a',
        'meta_a',
        'file_a',
        'size',
      ]);
      expect(wire.single('note_a').bodyText, 'hello');
      expect(wire.named('tags_a').map((part) => part.bodyText), ['one', 'two']);
      expect(jsonDecode(wire.single('meta_a').bodyText), {'id': '2'});
      expect(wire.single('meta_a').contentType, startsWith('application/json'));
      expect(wire.single('file_a').bodyBytes, [1, 2]);
      expect(wire.single('file_a').filename, 'a.bin');
      expect(
        wire.single('file_a').contentType,
        startsWith('application/octet-stream'),
      );
      expect(wire.single('size').bodyText, '3');
    });

    test('does not send a key from the wrong map', () async {
      final error = requireError(
        await rawApi.uploadEntries(
          body: const Upload(id: '1', noteProperties: {'tags_a': 'hello'}),
        ),
      );

      expect(error.type, TonikErrorType.encoding);
    });

    test('can have only a pattern', () async {
      requireSuccess(
        await rawApi.uploadLabels(
          body: const Labels(xProperties: {'x-team': 'backend'}),
        ),
      );

      final wire = MultipartWire(await rawServer.takeRequest());
      expect(wire.parts.single.name, 'x-team');
      expect(wire.parts.single.bodyText, 'backend');
    });

    test('does not send unknown keys without a type', () async {
      final error = requireError(
        await rawApi.uploadLabels(
          body: const Labels(
            xProperties: {'x-team': 'backend'},
            additionalProperties: {'other': 1},
          ),
        ),
      );

      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('parameters', () {
    test('query styles send every key', () async {
      requireSuccess(await api.search(exploded: resource, deep: resource));

      expect((await server.takeRequest()).uri.queryParameters, {
        'id': '1',
        'x-team': 'a b',
        'count_open': '3',
        'archived': 'true',
        'deep[id]': '1',
        'deep[x-team]': 'a b',
        'deep[count_open]': '3',
        'deep[archived]': 'true',
      });
    });

    test('path styles send every key', () async {
      requireSuccess(await api.getSegment(simple: resource, matrix: resource));

      expect(
        (await server.takeRequest()).uri.path,
        '/v1/segments/id=1,x-team=a%20b,count_open=3,archived=true'
        '/;id=1;x-team=a%20b;count_open=3;archived=true',
      );
    });

    test('headers carry every key in both directions', () async {
      final result = await api.getHeaders(filter: resource);

      expect(
        (await server.takeRequest()).headers['x-filter'],
        'id=1,x-team=a b,count_open=3,archived=true',
      );
      final labels = requireSuccess(result).value.xLabels;
      expect(
        labels,
        const Resource(
          id: '1',
          xProperties: {'x-team': 'backend'},
          countProperties: {'count_open': 3},
        ),
      );
    });

    test('a header with an empty property round-trips', () {
      const value = Host(id: '', xProperties: {'x-team': 'backend'});

      final header = value.toSimple(
        explode: true,
        allowEmpty: true,
        literal: true,
      );

      expect(header, 'id,x-team=backend');
      expect(Host.fromSimple(header, explode: true, isHeader: true), value);
    });
  });
}
