import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  test('an allOf of two tuples decodes the same array into both', () {
    final range = PositiveRange.fromJson(const [1, 5]);

    expect(range.range, (1, 5));
    expect(range.positiveRangeModel, (1, 5));
    expect(range.toJson(), [1, 5]);
  });

  test('an allOf of two tuples decodes a shorter array', () {
    final range = PositiveRange.fromJson(const [1]);

    expect(range.range, (1, null));
    expect(range.positiveRangeModel, (1, null));
    expect(range.toJson(), [1]);
  });

  test('an allOf of two tuples rejects a value that is not an array', () {
    expect(
      () => PositiveRange.fromJson('1,5'),
      throwsA(isA<InvalidTypeException>()),
    );
  });

  test('an allOf of nullable and recursive tuples decodes all members', () {
    final range = CombinedRange.fromJson(const [1, 5]);

    expect(range.range, (1, 5));
    expect(range.halfOpenRange, (1, 5));
    expect(range.nullableRange, (1, 5));
    expect(range.nestedRange, (1, 5, null));
    expect(range.toJson(), [1, 5]);
  });

  test('an allOf with a tuple that is not nullable rejects null', () {
    expect(
      () => CombinedRange.fromJson(null),
      throwsA(isA<InvalidTypeException>()),
    );
  });
}
