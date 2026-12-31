import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('immutable allOf object lists round-trip through JSON', () {
    const json = [
      {'sku': 'first'},
      {'sku': 'second'},
    ];

    expect(AllOfObjectLists.fromJson(json).toJson(), json);
  });

  test('immutable allOf object lists throw when decoded from a form value', () {
    expect(
      () => AllOfObjectLists.fromForm('first,second', explode: false),
      throwsA(isA<FormDecodingException>()),
    );
  });

  test('immutable allOf nested lists round-trip through JSON', () {
    const json = [
      ['a', 'b'],
      ['c'],
    ];

    expect(AllOfNestedLists.fromJson(json).toJson(), json);
  });

  test('immutable allOf nested lists throw when decoded from a form value', () {
    expect(
      () => AllOfNestedLists.fromForm('a,b', explode: false),
      throwsA(isA<FormDecodingException>()),
    );
  });
}
