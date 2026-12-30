import 'package:collection/collection.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  final equality = DeepCollectionEquality(
    TupleEquality(
      (value) => switch (value) {
        (final e0, final e1) => [e0, e1],
        (final e0, rest: final rest) => [e0, rest],
        _ => null,
      },
    ),
  );

  test('records with equal lists are equal and share a hash', () {
    final first = ('a', rest: [1, 2]);
    final second = ('a', rest: [1, 2]);

    expect(equality.equals(first, second), isTrue);
    expect(equality.hash(first), equality.hash(second));
  });

  test('records with different lists are not equal', () {
    expect(equality.equals(('a', rest: [1, 2]), ('a', rest: [2, 1])), isFalse);
  });

  test('records nested in records, lists and maps are compared by value', () {
    final first = {
      'k': [
        (1, ('a', [1])),
      ],
    };
    final second = {
      'k': [
        (1, ('a', [1])),
      ],
    };
    final different = {
      'k': [
        (1, ('a', [2])),
      ],
    };

    expect(equality.equals(first, second), isTrue);
    expect(equality.hash(first), equality.hash(second));
    expect(equality.equals(first, different), isFalse);
  });

  test('a set with this equality finds a record with an equal list', () {
    final records = EqualitySet<Object?>(equality)..add(('a', rest: [1, 2]));

    expect(records.contains(('a', rest: [1, 2])), isTrue);
    expect(records.contains(('a', rest: [2, 1])), isFalse);
  });

  test('null equals only null', () {
    expect(equality.equals(null, null), isTrue);
    expect(equality.equals(null, ('a', rest: [1])), isFalse);
  });

  test('values that are not records are compared with ==', () {
    expect(equality.equals('a', 'a'), isTrue);
    expect(equality.equals('a', 'b'), isFalse);
    expect(equality.hash('a'), equality.hash('a'));
  });
}
