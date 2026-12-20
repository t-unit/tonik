import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('encodeJsonTuple', () {
    test('keeps every value when all positions are present', () {
      expect(encodeJsonTuple([1, 'a'], minItems: 0), [1, 'a']);
    });

    test('drops trailing nulls at optional positions', () {
      expect(encodeJsonTuple([1, null], minItems: 0), [1]);
      expect(encodeJsonTuple([null, null], minItems: 0), isEmpty);
    });

    test('keeps required positions even when null', () {
      expect(encodeJsonTuple([1, null], minItems: 2, nullablePositions: {1}), [
        1,
        null,
      ]);
    });

    test('drops trailing nulls only past minItems', () {
      expect(
        encodeJsonTuple(
          [null, null, null],
          minItems: 1,
          nullablePositions: {0},
        ),
        [null],
      );
    });

    test('drops trailing nulls at nullable optional positions', () {
      expect(encodeJsonTuple([1, null], minItems: 0, nullablePositions: {1}), [
        1,
      ]);
    });

    test('throws for a null optional position followed by a value', () {
      expect(
        () => encodeJsonTuple([null, 'a'], minItems: 0),
        throwsA(isA<EncodingException>()),
      );
    });

    test('names the context and position in the error', () {
      expect(
        () => encodeJsonTuple([1, null, 'a'], minItems: 1, context: 'Pair'),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            allOf(contains('Pair'), contains('1')),
          ),
        ),
      );
    });

    test('keeps a null in a nullable position followed by a value', () {
      expect(
        encodeJsonTuple([null, 'a'], minItems: 0, nullablePositions: {0}),
        [null, 'a'],
      );
    });

    test('appends rest after the prefix', () {
      expect(encodeJsonTuple([1, 'a'], minItems: 1, rest: [2.5, 3]), [
        1,
        'a',
        2.5,
        3,
      ]);
    });

    test('rest items make every prefix null non-trailing', () {
      expect(
        () => encodeJsonTuple([1, null], minItems: 1, rest: [2.5]),
        throwsA(isA<EncodingException>()),
      );
      expect(
        encodeJsonTuple(
          [1, null],
          minItems: 1,
          nullablePositions: {1},
          rest: [2.5],
        ),
        [1, null, 2.5],
      );
    });

    test('returns a new list', () {
      final prefix = <Object?>[1, null];
      final result = encodeJsonTuple(prefix, minItems: 0);
      expect(prefix, [1, null]);
      expect(identical(result, prefix), isFalse);
    });
  });
}
