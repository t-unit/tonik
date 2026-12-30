import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  Object? raw(ParameterValue? value) => switch (value) {
    null => null,
    ScalarPropertyValue(:final value) => value,
    ArrayPropertyValue(:final values) => values,
    ObjectParameterValue(:final properties) => {
      for (final MapEntry(:key, :value) in properties.entries) key: raw(value),
    },
  };

  group('mergeAnyOfValues', () {
    test('returns null when no member is set', () {
      expect(mergeAnyOfValues([], typeName: 'Pet'), isNull);
    });

    test('sends the first text or list', () {
      expect(
        raw(
          mergeAnyOfValues([
            (null, null),
            (const PropertyValue.scalar('1'), null),
            (const PropertyValue.array(['2']), null),
          ], typeName: 'Pet'),
        ),
        '1',
      );
    });

    test('merges objects and lets later properties win', () {
      expect(
        raw(
          mergeAnyOfValues([
            (
              const ObjectParameterValue({
                'a': PropertyValue.scalar('1'),
                'b': PropertyValue.scalar('1'),
              }),
              null,
            ),
            (
              const ObjectParameterValue({'b': PropertyValue.scalar('2')}),
              null,
            ),
          ], typeName: 'Pet'),
        ),
        {'a': '1', 'b': '2'},
      );
    });

    test('adds the first discriminator value', () {
      expect(
        raw(
          mergeAnyOfValues(
            [
              (const ObjectParameterValue({}), null),
              (const ObjectParameterValue({}), 'cat'),
              (const ObjectParameterValue({}), 'dog'),
            ],
            typeName: 'Pet',
            discriminator: 'type',
          ),
        ),
        {'type': 'cat'},
      );
    });

    test('keeps a discriminator that a member sends itself', () {
      expect(
        raw(
          mergeAnyOfValues(
            [
              (const ObjectParameterValue({}), 'cat'),
              (
                const ObjectParameterValue({
                  'type': PropertyValue.scalar('lion'),
                }),
                'dog',
              ),
            ],
            typeName: 'Pet',
            discriminator: 'type',
          ),
        ),
        {'type': 'lion'},
      );
    });

    test('rejects text next to an object', () {
      expect(
        () => mergeAnyOfValues([
          (const PropertyValue.scalar('1'), null),
          (const ObjectParameterValue({}), null),
        ], typeName: 'Pet'),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Ambiguous anyOf encoding for Pet: '
                'mixing simple and complex values',
          ),
        ),
      );
    });
  });

  group('mergeAllOfValues', () {
    test('returns null when every member is null', () {
      expect(mergeAllOfValues([null, null], typeName: 'Pet'), isNull);
    });

    test('merges objects and lets later properties win', () {
      expect(
        raw(
          mergeAllOfValues([
            const ObjectParameterValue({
              'a': PropertyValue.scalar('1'),
              'b': PropertyValue.scalar('1'),
            }),
            null,
            const ObjectParameterValue({'b': PropertyValue.scalar('2')}),
          ], typeName: 'Pet'),
        ),
        {'a': '1', 'b': '2'},
      );
    });

    test('sends the first text', () {
      expect(
        raw(
          mergeAllOfValues([
            const PropertyValue.scalar('1'),
            const PropertyValue.scalar('1.0'),
          ], typeName: 'Pet'),
        ),
        '1',
      );
    });

    test('sends equal lists once', () {
      expect(
        raw(
          mergeAllOfValues([
            const PropertyValue.array(['a', 'b']),
            const PropertyValue.array(['a', 'b']),
          ], typeName: 'Pet'),
        ),
        ['a', 'b'],
      );
    });

    test('rejects lists that differ', () {
      expect(
        () => mergeAllOfValues([
          const PropertyValue.array(['a,b']),
          const PropertyValue.array(['a', 'b']),
        ], typeName: 'Pet'),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Inconsistent allOf encoding for Pet: '
                'all values must encode to the same result',
          ),
        ),
      );
    });

    test('rejects text next to an object', () {
      expect(
        () => mergeAllOfValues([
          const PropertyValue.scalar('1'),
          const ObjectParameterValue({}),
        ], typeName: 'Pet'),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Cannot encode Pet: '
                'mixing simple and complex values is not supported',
          ),
        ),
      );
    });
  });

  group('withDiscriminator', () {
    test('overwrites the property of an object', () {
      expect(
        raw(
          const ObjectParameterValue({
            'type': PropertyValue.scalar('old'),
            'name': PropertyValue.scalar('Tom'),
          }).withDiscriminator('type', 'cat'),
        ),
        {'type': 'cat', 'name': 'Tom'},
      );
    });

    test('leaves text as is', () {
      expect(
        raw(const PropertyValue.scalar('Tom').withDiscriminator('type', 'cat')),
        'Tom',
      );
    });
  });
}
