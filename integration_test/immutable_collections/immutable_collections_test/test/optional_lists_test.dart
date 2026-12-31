import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('optional lists decode from a simple value', () {
    final lists = OptionalLists.fromSimple(
      'strings=a,integers=1,integers=2,numbers=1.5,booleans=true,'
      'dates=2024-01-31,enums=red,enums=blue',
      explode: true,
    );

    expect(lists.strings, ['a'].lock);
    expect(lists.integers, [1, 2].lock);
    expect(lists.numbers, [1.5].lock);
    expect(lists.booleans, [true].lock);
    expect(lists.dates, [Date(2024, 1, 31)].lock);
    expect(lists.enums?.map((e) => e.toJson()), ['red', 'blue']);
  });

  test('optional lists decode from a form value', () {
    final lists = OptionalLists.fromForm(
      'strings=a&integers=1&integers=2&numbers=1.5&booleans=true'
      '&dates=2024-01-31&enums=red&enums=blue',
      explode: true,
    );

    expect(lists.strings, ['a'].lock);
    expect(lists.integers, [1, 2].lock);
    expect(lists.numbers, [1.5].lock);
    expect(lists.booleans, [true].lock);
    expect(lists.dates, [Date(2024, 1, 31)].lock);
    expect(lists.enums?.map((e) => e.toJson()), ['red', 'blue']);
  });

  test('absent optional lists decode from a simple value as null', () {
    final lists = OptionalLists.fromSimple('strings=a', explode: true);

    expect(lists, OptionalLists(strings: ['a'].lock));
  });

  test('absent optional lists decode from a form value as null', () {
    final lists = OptionalLists.fromForm('strings=a', explode: true);

    expect(lists, OptionalLists(strings: ['a'].lock));
  });
}
