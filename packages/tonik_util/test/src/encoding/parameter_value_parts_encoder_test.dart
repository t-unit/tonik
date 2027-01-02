import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('encodeParameterValueToText', () {
    test('returns a single value without quotes', () {
      expect(
        encodeParameterValueToText(
          const PropertyValue.scalar('order-17'),
          context: 'reference',
        ),
        'order-17',
      );
    });

    test('keeps reserved characters and quotes of the value', () {
      expect(
        encodeParameterValueToText(
          const PropertyValue.scalar('a b&"c"/%20'),
          context: 'reference',
        ),
        'a b&"c"/%20',
      );
    });

    test('returns empty text for null', () {
      expect(encodeParameterValueToText(null, context: 'reference'), '');
    });

    test('rejects an object', () {
      expect(
        () => encodeParameterValueToText(
          const ObjectParameterValue({'env': PropertyValue.scalar('prod')}),
          context: 'reference',
        ),
        throwsA(
          isA<EncodingException>().having(
            (exception) => exception.message,
            'message',
            'Objects and arrays cannot be sent as plain text '
                '(property: reference).',
          ),
        ),
      );
    });

    test('rejects an array', () {
      expect(
        () => encodeParameterValueToText(
          const PropertyValue.array(['ada']),
          context: 'reference',
        ),
        throwsA(
          isA<EncodingException>().having(
            (exception) => exception.message,
            'message',
            'Objects and arrays cannot be sent as plain text '
                '(property: reference).',
          ),
        ),
      );
    });
  });

  group('encodeParameterValueToParts', () {
    test('sends a single value as one part with explode: true', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.scalar('order 17'),
          'reference',
          explode: true,
        ),
        [(name: 'reference', value: 'order 17')],
      );
    });

    test('sends a single value as one part with explode: false', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.scalar('order|17'),
          'reference',
          explode: false,
          delimiter: '|',
        ),
        [(name: 'reference', value: 'order|17')],
      );
    });

    test('sends each item of a list as a part with explode: true', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.array(['ada', 'grace']),
          'names',
          explode: true,
        ),
        [(name: 'names', value: 'ada'), (name: 'names', value: 'grace')],
      );
    });

    test('sends each item of a pipe-delimited list with explode: true', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.array(['ada', 'grace']),
          'names',
          explode: true,
          delimiter: '|',
        ),
        [(name: 'names', value: 'ada'), (name: 'names', value: 'grace')],
      );
    });

    test('joins a list with commas by default', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.array(['ada', 'grace']),
          'names',
          explode: false,
        ),
        [(name: 'names', value: 'ada,grace')],
      );
    });

    test('joins a list with the delimiter', () {
      expect(
        encodeParameterValueToParts(
          const PropertyValue.array(['ada', 'grace']),
          'names',
          explode: false,
          delimiter: '|',
        ),
        [(name: 'names', value: 'ada|grace')],
      );
    });

    test('sends each property of an object as a part with explode: true', () {
      expect(
        encodeParameterValueToParts(
          const ObjectParameterValue({
            'env': PropertyValue.scalar('prod'),
            'team': PropertyValue.scalar('core'),
          }),
          'owner',
          explode: true,
        ),
        [(name: 'env', value: 'prod'), (name: 'team', value: 'core')],
      );
    });

    test('joins the properties of an object with the delimiter', () {
      expect(
        encodeParameterValueToParts(
          const ObjectParameterValue({
            'env': PropertyValue.scalar('prod'),
            'team': PropertyValue.scalar('core'),
          }),
          'owner',
          explode: false,
          delimiter: ' ',
        ),
        [(name: 'owner', value: 'env prod team core')],
      );
    });

    test('rejects a delimited object with explode: true', () {
      expect(
        () => encodeParameterValueToParts(
          const ObjectParameterValue({'env': PropertyValue.scalar('prod')}),
          'owner',
          explode: true,
          delimiter: '|',
        ),
        throwsA(
          isA<EncodingException>().having(
            (exception) => exception.message,
            'message',
            'Objects cannot be joined with "|" when explode is true '
                '(property: owner).',
          ),
        ),
      );
    });

    test('sends nothing for null', () {
      expect(
        encodeParameterValueToParts(null, 'reference', explode: true),
        isEmpty,
      );
    });
  });
}
