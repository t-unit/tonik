import 'dart:convert';

import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

class const _Object(final Map<String, PropertyValue> properties)
    extends ObjectParameterEncodable {
  this : super('Object');

  @override
  Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) =>
      properties;

  @override
  Object? toJson() => const <String, Object?>{};
}

class const _HookObject(
  final Map<String, PropertyValue> Function({required bool allowEmpty})
  onProperties,
) extends ObjectParameterEncodable {
  this : super('HookObject');

  @override
  Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) =>
      onProperties(allowEmpty: allowEmpty);

  @override
  Object? toJson() => null;
}

class const _JsonObject(final Object? Function() onToJson)
    extends ObjectParameterEncodable {
  this : super('JsonObject');

  @override
  Object? toJson() => onToJson();
}

class const _Unsupported() extends ObjectParameterEncodable {
  this : super(r'$RawPet');

  @override
  Object? toJson() => null;
}

void main() {
  const object = _Object({
    'na me': PropertyValue.scalar('a/b,c'),
    'tags': PropertyValue.array(['x,y', 'z']),
  });
  final encoders =
      <String, Object Function(ParameterEncodable, {required bool allowEmpty})>{
        'simple': (value, {required bool allowEmpty}) =>
            value.toSimple(explode: true, allowEmpty: allowEmpty),
        'form': (value, {required bool allowEmpty}) => value.toForm(
          'filter',
          explode: true,
          allowEmpty: allowEmpty,
          textEncoding: utf8,
        ),
        'label': (value, {required bool allowEmpty}) =>
            value.toLabel(explode: true, allowEmpty: allowEmpty),
        'matrix': (value, {required bool allowEmpty}) =>
            value.toMatrix('filter', explode: true, allowEmpty: allowEmpty),
        'pipeDelimited': (value, {required bool allowEmpty}) =>
            value.toPipeDelimited('filter', allowEmpty: allowEmpty),
        'spaceDelimited': (value, {required bool allowEmpty}) =>
            value.toSpaceDelimited('filter', allowEmpty: allowEmpty),
      };

  test('const subclass is assignable to ParameterEncodable', () {
    const ParameterEncodable value = _Object({
      'name': PropertyValue.scalar('pet'),
    });
    expect(
      identical(value, const _Object({'name': PropertyValue.scalar('pet')})),
      isTrue,
    );
    expect(value.toSimple(explode: true, allowEmpty: false), 'name=pet');
    expect(value.toJson(), <String, Object?>{});
  });

  group('simple', () {
    test('escapes scalar commas but preserves array element boundaries', () {
      expect(
        object.toSimple(explode: true, allowEmpty: false),
        'na%20me=a%2Fb%2Cc,tags=x%2Cy,z',
      );
      expect(
        object.toSimple(explode: false, allowEmpty: false),
        'na%20me,a%2Fb%2Cc,tags,x%2Cy,z',
      );
    });

    test('literal bypasses escaping for keys, scalars, and array elements', () {
      expect(
        object.toSimple(explode: true, allowEmpty: false, literal: true),
        'na me=a/b,c,tags=x,y,z',
      );
      expect(
        object.toSimple(explode: false, allowEmpty: false, literal: true),
        'na me,a/b,c,tags,x,y,z',
      );
    });
  });

  group('form', () {
    test('defaults encode keys and comma-join array elements', () {
      expect(
        object.toForm(
          'filter',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        [
          (name: 'na%20me', value: 'a%2Fb%2Cc'),
          (name: 'tags', value: 'x%2Cy,z'),
        ],
      );
      expect(
        object.toForm(
          'filter',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        [(name: 'filter', value: 'na%20me,a%2Fb%2Cc,tags,x%2Cy,z')],
      );
    });

    const encoded = _Object({
      'a/b': PropertyValue.scalar('café /&=+'),
      'tags': PropertyValue.array(['a,b', 'c/d']),
      'plain': PropertyValue.scalar('/value'),
    });
    const fields = {
      'a/b': FormFieldEncoding(),
      'tags': FormFieldEncoding(explode: true, allowReserved: true),
    };

    test('forwards charset, query spaces, reserved and field overrides', () {
      expect(
        encoded.toForm(
          'filter',
          explode: true,
          allowEmpty: false,
          textEncoding: latin1,
          useQueryComponent: true,
          allowReserved: true,
          fieldEncodings: fields,
        ),
        [
          (name: 'a/b', value: 'caf%E9+%2F%26%3D%2B'),
          (name: 'tags', value: 'a,b'),
          (name: 'tags', value: 'c/d'),
          (name: 'plain', value: '/value'),
        ],
      );
    });

    test('collapsed objects ignore field overrides and join arrays', () {
      expect(
        encoded.toForm(
          'filter',
          explode: false,
          allowEmpty: false,
          textEncoding: latin1,
          useQueryComponent: true,
          allowReserved: true,
          fieldEncodings: fields,
        ),
        [
          (
            name: 'filter',
            value: 'a/b,caf%E9+/%26%3D%2B,tags,a,b,c/d,plain,/value',
          ),
        ],
      );
    });

    test('field explode distinguishes a scalar comma from array elements', () {
      const value = _Object({
        'scalar': PropertyValue.scalar('a,b'),
        'array': PropertyValue.array(['a', 'b']),
      });
      expect(
        value.toForm(
          'filter',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
          fieldEncodings: const {
            'scalar': FormFieldEncoding(explode: true),
            'array': FormFieldEncoding(explode: true),
          },
        ),
        [
          (name: 'scalar', value: 'a%2Cb'),
          (name: 'array', value: 'a'),
          (name: 'array', value: 'b'),
        ],
      );
    });
  });

  test('label forwards explode and escapes typed property values', () {
    expect(
      object.toLabel(explode: true, allowEmpty: false),
      '.na%20me=a%2Fb%2Cc.tags=x%2Cy,z',
    );
    expect(
      object.toLabel(explode: false, allowEmpty: false),
      '.na%20me,a%2Fb%2Cc,tags,x%2Cy,z',
    );
  });

  test('matrix forwards parameter name and explode', () {
    expect(
      object.toMatrix('filter', explode: true, allowEmpty: false),
      ';na%20me=a%2Fb%2Cc;tags=x%2Cy,z',
    );
    expect(
      object.toMatrix('filter', explode: false, allowEmpty: false),
      ';filter=na%20me,a%2Fb%2Cc,tags,x%2Cy,z',
    );
  });

  group('deepObject', () {
    final value = _JsonObject(() => {'a/b': '/path?x=1&y=+'});

    test(
      'escapes keys even when reserved characters are allowed in values',
      () {
        expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
          (name: 'filter[a%2Fb]', value: '%2Fpath%3Fx%3D1%26y%3D%2B'),
        ]);
        expect(
          value.toDeepObject(
            'filter',
            explode: true,
            allowEmpty: false,
            allowReserved: true,
          ),
          [(name: 'filter[a%2Fb]', value: '/path?x%3D1%26y%3D%2B')],
        );
      },
    );

    test('rejects non-exploded objects with the existing exception', () {
      expect(
        () => value.toDeepObject('filter', explode: false, allowEmpty: true),
        throwsA(
          isA<EncodingException>().having(
            (error) => error.message,
            'message',
            'deepObject style requires explode=true',
          ),
        ),
      );
    });

    test('encodes flat scalars of every JSON type', () {
      final value = _JsonObject(
        () => {'text': 'a b', 'count': 7, 'ratio': 1.5, 'active': true},
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[text]', value: 'a%20b'),
        (name: 'filter[count]', value: '7'),
        (name: 'filter[ratio]', value: '1.5'),
        (name: 'filter[active]', value: 'true'),
      ]);
    });

    test('encodes objects three levels deep', () {
      final value = _JsonObject(
        () => {
          'owner': {
            'team': {'name': 'x'},
          },
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[owner][team][name]', value: 'x'),
      ]);
    });

    test('encodes array items with their index', () {
      final value = _JsonObject(
        () => {
          'tags': ['a', 'b'],
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[tags][0]', value: 'a'),
        (name: 'filter[tags][1]', value: 'b'),
      ]);
    });

    test('encodes arrays of objects', () {
      final value = _JsonObject(
        () => {
          'lines': [
            {'sku': 'a', 'quantity': 1},
            {'sku': 'b', 'quantity': 2},
          ],
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[lines][0][sku]', value: 'a'),
        (name: 'filter[lines][0][quantity]', value: '1'),
        (name: 'filter[lines][1][sku]', value: 'b'),
        (name: 'filter[lines][1][quantity]', value: '2'),
      ]);
    });

    test('encodes arrays of arrays', () {
      final value = _JsonObject(
        () => {
          'grid': [
            [1, 2],
            [3],
          ],
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[grid][0][0]', value: '1'),
        (name: 'filter[grid][0][1]', value: '2'),
        (name: 'filter[grid][1][0]', value: '3'),
      ]);
    });

    test('omits null properties at every depth', () {
      final value = _JsonObject(
        () => {
          'gone': null,
          'owner': {'team': 'x', 'gone': null},
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[owner][team]', value: 'x'),
      ]);
    });

    test('encodes null array items as empty strings', () {
      final value = _JsonObject(
        () => {
          'tags': ['a', null, 'b'],
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[tags][0]', value: 'a'),
        (name: 'filter[tags][1]', value: ''),
        (name: 'filter[tags][2]', value: 'b'),
      ]);
    });

    test('applies allowReserved to nested values but not to nested keys', () {
      final value = _JsonObject(
        () => {
          'owner': {
            'a/b': ['/path?x=1'],
          },
        },
      );
      expect(
        value.toDeepObject(
          'filter',
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        ),
        [(name: 'filter[owner][a%2Fb][0]', value: '/path?x%3D1')],
      );
    });

    test('rejects a model that encodes to a scalar', () {
      final value = _JsonObject(() => 'text');
      expect(
        () => value.toDeepObject('filter', explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });

    test('propagates the toJson exception', () {
      const error = EncodingException('Read-only model');
      final value = _JsonObject(() => throw error);
      expect(
        () => value.toDeepObject('filter', explode: true, allowEmpty: false),
        throwsA(same(error)),
      );
    });
  });

  test('pipeDelimited preserves array tokens and forwards allowReserved', () {
    expect(object.toPipeDelimited('filter', allowEmpty: false), [
      (name: 'filter', value: 'na%20me|a%2Fb%2Cc|tags|x%2Cy|z'),
    ]);
    expect(
      object.toPipeDelimited('filter', allowEmpty: false, allowReserved: true),
      [(name: 'filter', value: 'na%20me|a/b,c|tags|x,y|z')],
    );
  });

  test('spaceDelimited preserves array tokens and forwards allowReserved', () {
    expect(object.toSpaceDelimited('filter', allowEmpty: false), [
      (name: 'filter', value: 'na%20me%20a%2Fb%2Cc%20tags%20x%2Cy%20z'),
    ]);
    expect(
      object.toSpaceDelimited('filter', allowEmpty: false, allowReserved: true),
      [(name: 'filter', value: 'na%20me%20a/b,c%20tags%20x,y%20z')],
    );
  });

  group('empty values', () {
    const empty = _Object({});
    const emptyValues = _Object({
      'scalar': PropertyValue.scalar(''),
      'array': PropertyValue.array([]),
    });

    test('empty objects preserve each style response when allowed', () {
      expect(empty.toSimple(explode: true, allowEmpty: true), '');
      expect(empty.toLabel(explode: true, allowEmpty: true), '.');
      expect(empty.toMatrix('filter', explode: false, allowEmpty: true), '');
      expect(
        empty.toForm(
          'filter',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        <ParameterEntry>[],
      );
      expect(
        empty.toDeepObject('filter', explode: true, allowEmpty: true),
        <ParameterEntry>[],
      );
      expect(
        empty.toPipeDelimited('filter', allowEmpty: true),
        <ParameterEntry>[],
      );
      expect(
        empty.toSpaceDelimited('filter', allowEmpty: true),
        <ParameterEntry>[],
      );
    });

    test('simple rejects empty objects when disallowed', () {
      expect(
        () => empty.toSimple(explode: true, allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('form omits empty objects when allowEmpty=false', () {
      expect(
        empty.toForm(
          'filter',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        <ParameterEntry>[],
      );
    });

    test('label rejects empty objects when disallowed', () {
      expect(
        () => empty.toLabel(explode: true, allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('matrix omits empty objects when allowEmpty=false', () {
      expect(empty.toMatrix('filter', explode: true, allowEmpty: false), '');
      expect(empty.toMatrix('filter', explode: false, allowEmpty: false), '');
    });

    test('deepObject rejects empty objects when disallowed', () {
      expect(
        () => empty.toDeepObject('filter', explode: true, allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('pipeDelimited rejects empty objects when disallowed', () {
      expect(
        () => empty.toPipeDelimited('filter', allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('spaceDelimited rejects empty objects when disallowed', () {
      expect(
        () => empty.toSpaceDelimited('filter', allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test(
      'empty scalar and array properties remain valid for simple styles',
      () {
        expect(
          emptyValues.toSimple(explode: true, allowEmpty: false),
          'scalar,array',
        );
        expect(
          emptyValues.toSimple(explode: false, allowEmpty: false),
          'scalar,,array,',
        );
        expect(
          emptyValues.toLabel(explode: true, allowEmpty: false),
          '.scalar.array',
        );
        expect(
          emptyValues.toLabel(explode: false, allowEmpty: false),
          '.scalar,,array,',
        );
        expect(
          emptyValues.toMatrix('filter', explode: true, allowEmpty: false),
          ';scalar;array',
        );
        expect(
          emptyValues.toMatrix('filter', explode: false, allowEmpty: false),
          ';filter=scalar,,array,',
        );
        expect(emptyValues.toPipeDelimited('filter', allowEmpty: false), [
          (name: 'filter', value: 'scalar||array|'),
        ]);
        expect(emptyValues.toSpaceDelimited('filter', allowEmpty: false), [
          (name: 'filter', value: 'scalar%20%20array%20'),
        ]);
      },
    );

    test(
      'form omits empty arrays when exploded and preserves empty scalars',
      () {
        expect(
          emptyValues.toForm(
            'filter',
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          [(name: 'scalar', value: '')],
        );
        expect(
          emptyValues.toForm(
            'filter',
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          [(name: 'filter', value: 'scalar,,array,')],
        );
        expect(
          emptyValues.toForm(
            'filter',
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
            fieldEncodings: const {'scalar': FormFieldEncoding(explode: true)},
          ),
          [(name: 'scalar', value: '')],
        );
        for (final explode in [true, false]) {
          expect(
            () => emptyValues.toForm(
              'filter',
              explode: explode,
              allowEmpty: false,
              textEncoding: utf8,
            ),
            throwsA(isA<EmptyValueException>()),
          );
        }
      },
    );

    test('deepObject preserves empty scalars', () {
      final value = _JsonObject(() => {'scalar': ''});
      expect(value.toDeepObject('filter', explode: true, allowEmpty: false), [
        (name: 'filter[scalar]', value: ''),
      ]);
    });

    test('deepObject rejects an empty nested array when disallowed', () {
      final value = _JsonObject(() => {'status': 'open', 'tags': <Object?>[]});
      expect(
        () => value.toDeepObject('filter', explode: true, allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('deepObject omits an empty nested array when allowed', () {
      final value = _JsonObject(() => {'status': 'open', 'tags': <Object?>[]});
      expect(value.toDeepObject('filter', explode: true, allowEmpty: true), [
        (name: 'filter[status]', value: 'open'),
      ]);
    });

    test('deepObject rejects a nested object with only null properties', () {
      final value = _JsonObject(
        () => {
          'status': 'open',
          'owner': {'team': null},
        },
      );
      expect(
        () => value.toDeepObject('filter', explode: true, allowEmpty: false),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('deepObject omits a nested object with only null properties when '
        'allowed', () {
      final value = _JsonObject(
        () => {
          'status': 'open',
          'owner': {'team': null},
        },
      );
      expect(value.toDeepObject('filter', explode: true, allowEmpty: true), [
        (name: 'filter[status]', value: 'open'),
      ]);
    });
  });

  group('subclass without overrides', () {
    const value = _Unsupported();

    test('parameterProperties throws with the passed type name', () {
      expect(
        value.parameterProperties,
        throwsA(
          isA<EncodingException>().having(
            (error) => error.message,
            'message',
            r'parameterProperties not supported for $RawPet',
          ),
        ),
      );
    });

    for (final entry in encoders.entries) {
      test('${entry.key} throws the parameterProperties exception', () {
        expect(
          () => entry.value(value, allowEmpty: true),
          throwsA(
            isA<EncodingException>().having(
              (error) => error.message,
              'message',
              r'parameterProperties not supported for $RawPet',
            ),
          ),
        );
      });
    }

    test('uriEncode throws with the passed type name', () {
      expect(
        () => value.uriEncode(allowEmpty: true, textEncoding: utf8),
        throwsA(
          isA<EncodingException>().having(
            (error) => error.message,
            'message',
            r'Cannot uriEncode $RawPet: complex types cannot be URI-encoded',
          ),
        ),
      );
    });
  });

  group('subclass dispatch', () {
    for (final entry in encoders.entries) {
      test('${entry.key} calls the hook once per call with allowEmpty', () {
        final calls = <bool>[];
        final value = _HookObject(({required allowEmpty}) {
          calls.add(allowEmpty);
          return const {'name': PropertyValue.scalar('pet')};
        });
        entry.value(value, allowEmpty: false);
        entry.value(value, allowEmpty: true);
        expect(calls, [false, true]);
      });

      test('${entry.key} propagates the original hook exception', () {
        const error = EncodingException('Model-specific hook failure');
        final value = _HookObject(({required allowEmpty}) => throw error);
        expect(
          () => entry.value(value, allowEmpty: false),
          throwsA(same(error)),
        );
      });
    }

    test('inherited calls observe each fresh hook result', () {
      var count = 0;
      final value = _HookObject(
        ({required allowEmpty}) => {
          'count': PropertyValue.scalar('${++count}'),
        },
      );
      expect(value.toSimple(explode: true, allowEmpty: false), 'count=1');
      expect(value.toSimple(explode: true, allowEmpty: false), 'count=2');
    });

    test('toJson runs before deepObject validates explode', () {
      const error = EncodingException('Read-only model');
      final value = _JsonObject(() => throw error);
      expect(
        () => value.toDeepObject('filter', explode: false, allowEmpty: false),
        throwsA(same(error)),
      );
    });
  });
}
