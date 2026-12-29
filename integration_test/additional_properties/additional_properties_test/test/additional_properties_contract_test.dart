import 'dart:convert';

import 'package:additional_properties_api/additional_properties_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  group('pure-map operation wire encoding', () {
    test('form omits null while preserving empty and scalar values', () async {
      final result = await _api(baseUrl).encodePureMapForm(
        values: const {'gone': null, 'empty': '', 'count': 7},
      );

      requireSuccess(result);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'empty=&count=7');
    });

    test(
      'form allowReserved preserves map keys and values when collapsed',
      () async {
        final result = await _api(
          baseUrl,
        ).encodePureMapFormAllowReservedCollapsed(values: const {'a:b': 'c:d'});

        expect(result, isTonikSuccess);
        final recordedRequest = await imposterServer.takeRequest();
        expect(recordedRequest.uri.query, 'values=a:b,c:d');
      },
    );

    test(
      'form allowReserved preserves map keys and values when exploded',
      () async {
        final result = await _api(
          baseUrl,
        ).encodePureMapFormAllowReservedExploded(values: const {'a:b': 'c:d'});

        expect(result, isTonikSuccess);
        final recordedRequest = await imposterServer.takeRequest();
        expect(recordedRequest.uri.query, 'a:b=c:d');
      },
    );

    test(
      'deepObject omits null while preserving empty and scalar values',
      () async {
        final result = await _api(baseUrl).encodePureMapDeepObject(
          values: const {'gone': null, 'empty': '', 'count': 7},
        );

        expect(result, isTonikSuccess);
        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.uri.query,
          'values%5Bempty%5D=&values%5Bcount%5D=7',
        );
      },
    );

    test('form rejects nested values before network I/O', () async {
      final result = await _api(baseUrl).encodePureMapForm(
        values: const {
          'nested': {'value': 1},
        },
      );

      expect(result, isTonikError);
      expect(requireError(result).type, TonikErrorType.encoding);
      await expectLater(imposterServer.takeRequest(), throwsStateError);
    });
  });

  group('FreeformHolder (bare type: object property)', () {
    test('fromJson/toJson round-trips arbitrary freeform content', () {
      final holder = FreeformHolder.fromJson(const {
        'id': 'abc',
        'freeform': {
          'a': 1,
          'b': 'hello',
          'nested': {'x': true},
        },
      });

      expect(holder.toJson(), {
        'id': 'abc',
        'freeform': {
          'a': 1,
          'b': 'hello',
          'nested': {'x': true},
        },
      });
    });
  });

  group('MixedEnumAp (enum-valued AP)', () {
    test('fromSimple decodes enum-valued additional properties', () {
      final obj = MixedEnumAp.fromSimple(
        'name=server-a,web=active,db=pending',
        explode: true,
      );

      expect(obj.name, 'server-a');
      expect(obj.additionalProperties, {
        'web': Status.active,
        'db': Status.pending,
      });
    });

    test('fromForm decodes enum-valued additional properties', () {
      final obj = MixedEnumAp.fromForm(
        'name=server-a&web=active&db=pending',
        explode: true,
      );

      expect(obj.name, 'server-a');
      expect(obj.additionalProperties, {
        'web': Status.active,
        'db': Status.pending,
      });
    });

    test('toSimple encodes enum-valued additional properties', () {
      const obj = MixedEnumAp(
        name: 'server-a',
        additionalProperties: {'web': Status.active, 'db': Status.pending},
      );

      expect(
        obj.toSimple(explode: true, allowEmpty: true),
        'name=server-a,web=active,db=pending',
      );
    });

    test('toJson encodes enum-valued additional properties as raw values', () {
      const obj = MixedEnumAp(
        name: 'server-a',
        additionalProperties: {'web': Status.active},
      );

      expect(obj.toJson(), {'name': 'server-a', 'web': 'active'});
    });
  });

  group('MixedUntyped flat encoding of unrestricted AP values', () {
    test('toSimple encodes string, int, and bool AP values as scalars', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'s': 'hi', 'i': 7, 'b': true},
      );

      expect(
        obj.toSimple(explode: true, allowEmpty: true),
        'id=1,name=n,s=hi,i=7,b=true',
      );
    });

    test('toForm encodes DateTime AP values in ISO 8601', () {
      final obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'ts': DateTime.utc(2024, 1, 15, 10, 30)},
      );

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [
          (name: 'id', value: '1'),
          (name: 'name', value: 'n'),
          (name: 'ts', value: '2024-01-15T10%3A30%3A00.000Z'),
        ],
      );
    });

    test('parameterProperties throws EncodingException for map AP values', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'meta': {'level': 1},
        },
      );

      expect(
        () => obj.parameterProperties(),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toForm throws EncodingException for list AP values', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'tags': ['x', 'y'],
        },
      );

      expect(
        () => obj.toForm(
          'body',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toSimple throws EncodingException for custom object AP values', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'obj': Object()},
      );

      expect(
        () => obj.toSimple(explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toForm omits null AP entries', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'note': null},
      );

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [(name: 'id', value: '1'), (name: 'name', value: 'n')],
      );
    });

    test('toSimple omits null AP entries', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'note': null},
      );

      expect(obj.toSimple(explode: true, allowEmpty: true), 'id=1,name=n');
    });

    test('toForm keeps empty-string AP values as key=', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'note': ''},
      );

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [
          (name: 'id', value: '1'),
          (name: 'name', value: 'n'),
          (name: 'note', value: ''),
        ],
      );
    });
  });

  group('MixedNullableValues flat encoding', () {
    test('toForm omits null typed AP entries', () {
      const obj = MixedNullableValues(
        name: 'n',
        additionalProperties: {'gone': null, 'kept': 'v'},
      );

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [(name: 'name', value: 'n'), (name: 'kept', value: 'v')],
      );
    });

    test('toJson keeps explicit null typed AP entries', () {
      const obj = MixedNullableValues(
        name: 'n',
        additionalProperties: {'gone': null, 'kept': 'v'},
      );

      expect(obj.toJson(), {'name': 'n', 'gone': null, 'kept': 'v'});
    });
  });

  group('MixedUntyped JSON encoding of unrestricted AP values', () {
    test('toJson keeps nested JSON maps and lists', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'meta': {
            'level': 1,
            'flags': [true, false],
          },
        },
      );

      expect(obj.toJson(), {
        'id': 1,
        'name': 'n',
        'meta': {
          'level': 1,
          'flags': [true, false],
        },
      });
    });

    test('toJson encodes DateTime AP values as ISO 8601 strings', () {
      final obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'ts': DateTime.utc(2024, 1, 15, 10, 30)},
      );

      expect(obj.toJson(), {
        'id': 1,
        'name': 'n',
        'ts': '2024-01-15T10:30:00.000Z',
      });
    });

    test('toJson encodes DateTime values nested in list AP values', () {
      final obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'stamps': [DateTime.utc(2024, 1, 15, 10, 30)],
        },
      );

      expect(obj.toJson(), {
        'id': 1,
        'name': 'n',
        'stamps': ['2024-01-15T10:30:00.000Z'],
      });
    });

    test('toJson throws EncodingException for non-string map keys in AP '
        'values', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'm': {1: 'a'},
        },
      );

      expect(() => obj.toJson(), throwsA(isA<EncodingException>()));
    });

    test('toJson throws EncodingException for custom object AP values', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {'obj': Object()},
      );

      expect(obj.toJson, throwsA(isA<EncodingException>()));
    });
  });

  group('AnyCollectionHolder (Any-valued map property)', () {
    test('toJson converts DateTime values inside the Any map', () {
      final obj = AnyCollectionHolder(
        lookup: {'ts': DateTime.utc(2024, 1, 15, 10, 30)},
      );

      expect(obj.toJson(), {
        'lookup': {'ts': '2024-01-15T10:30:00.000Z'},
      });
    });

    test('toJson keeps plain JSON content inside the Any map', () {
      const obj = AnyCollectionHolder(
        lookup: {
          'k': 'v',
          'nested': {
            'flags': [true],
          },
        },
      );

      expect(obj.toJson(), {
        'lookup': {
          'k': 'v',
          'nested': {
            'flags': [true],
          },
        },
      });
    });

    test('toJson throws EncodingException for unsupported values inside '
        'the Any map', () {
      const obj = AnyCollectionHolder(lookup: {'bad': Object()});

      expect(obj.toJson, throwsA(isA<EncodingException>()));
    });

    test('json round-trip preserves Any map content', () {
      final decoded = AnyCollectionHolder.fromJson(const {
        'lookup': {
          'k': 'v',
          'nested': {'flag': true},
        },
      });

      expect(decoded.toJson(), {
        'lookup': {
          'k': 'v',
          'nested': {'flag': true},
        },
      });
    });
  });

  group('MixedTypedString typed AP wire parity', () {
    test('toForm encodes an AP value identically to a declared property', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'a b',
        additionalProperties: {'note': 'a b'},
      );

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [
          (name: 'id', value: '1'),
          (name: 'label', value: 'a%20b'),
          (name: 'note', value: 'a%20b'),
        ],
      );
    });

    test('toLabel includes AP entries', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'hi',
        additionalProperties: {'extra': 'val'},
      );

      expect(
        obj.toLabel(explode: true, allowEmpty: true),
        '.id=1.label=hi.extra=val',
      );
    });

    test('toMatrix includes AP entries', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'hi',
        additionalProperties: {'extra': 'val'},
      );

      expect(
        obj.toMatrix('filter', explode: true, allowEmpty: true),
        ';id=1;label=hi;extra=val',
      );
    });

    test('toDeepObject emits scalar AP entries as param[key]=value', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'hi',
        additionalProperties: {'extra': 'val'},
      );

      expect(obj.toDeepObject('filter', explode: true, allowEmpty: true), [
        (name: 'filter[id]', value: '1'),
        (name: 'filter[label]', value: 'hi'),
        (name: 'filter[extra]', value: 'val'),
      ]);
    });
  });

  group('MixedUntyped deepObject encoding', () {
    test('toDeepObject encodes map AP values as nested keys', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'n',
        additionalProperties: {
          'meta': {'level': 1},
        },
      );

      expect(obj.toDeepObject('filter', explode: true, allowEmpty: true), [
        (name: 'filter[id]', value: '1'),
        (name: 'filter[name]', value: 'n'),
        (name: 'filter[meta][level]', value: '1'),
      ]);
    });
  });

  group('declared/AP key collisions', () {
    test('toJson throws when an AP key collides with a declared wire key', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'declared',
        additionalProperties: {'label': 'shadow'},
      );

      expect(() => obj.toJson(), throwsA(isA<EncodingException>()));
    });

    test('toForm throws when an AP key collides with a declared wire key', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'declared',
        additionalProperties: {'label': 'shadow'},
      );

      expect(
        () => obj.toForm(
          'body',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  group('AuditedSettings (read-only declared property with active AP)', () {
    test('toForm emits AP entries', () {
      const obj = AuditedSettings(additionalProperties: {'theme': 'dark'});

      expect(
        obj.toForm('body', explode: true, allowEmpty: true, textEncoding: utf8),
        [(name: 'theme', value: 'dark')],
      );
    });

    test('toSimple emits AP entries', () {
      const obj = AuditedSettings(additionalProperties: {'theme': 'dark'});

      expect(obj.toSimple(explode: true, allowEmpty: true), 'theme=dark');
    });

    test('fromSimple captures AP entries', () {
      final obj = AuditedSettings.fromSimple('theme=dark', explode: true);

      expect(obj.additionalProperties, {'theme': 'dark'});
    });
  });

  group('ExtendedPerson (allOf with string-valued AP)', () {
    test('fromSimple captures the keys of all members and unknown keys', () {
      final obj = ExtendedPerson.fromSimple(
        'firstName=Ada,lastName=L,email=a@b.c,nick=JD',
        explode: true,
      );

      expect(obj.extendedPersonModel.additionalProperties, {
        'firstName': 'Ada',
        'lastName': 'L',
        'email': 'a@b.c',
        'nick': 'JD',
      });
    });
  });

  group('ExtendedScores (allOf with integer-valued AP)', () {
    test('fromSimple decodes the keys of all members and unknown keys', () {
      final obj = ExtendedScores.fromSimple(
        'total=95,bonus=5,math=90',
        explode: true,
      );

      expect(obj.extendedScoresModel.additionalProperties, {
        'total': 95,
        'bonus': 5,
        'math': 90,
      });
    });

    test('toSimple encodes integer AP entries', () {
      const obj = ExtendedScores(
        scoreSummary: ScoreSummary(total: 95),
        extendedScoresModel: ExtendedScoresModel(
          additionalProperties: {'math': 90},
        ),
        extendedScoresModel2: ExtendedScoresModel2(bonus: 5),
      );

      expect(
        obj.toSimple(explode: true, allowEmpty: true),
        'math=90,total=95,bonus=5',
      );
    });
  });
}

AdditionalPropertiesApi _api(String baseUrl) => AdditionalPropertiesApi(
  CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
);
