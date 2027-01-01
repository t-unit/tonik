import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('oneOf with an inline always-empty list decodes an empty value', () {
    final value = OneOfInlineEmptyList.fromSimple('', explode: false);

    expect(value, const OneOfInlineEmptyListList(IListConst([])));
    expect(value.toJson(), isEmpty);
  });

  test('oneOf with an inline always-empty list decodes a string', () {
    expect(
      OneOfInlineEmptyList.fromSimple('admin', explode: false),
      const OneOfInlineEmptyListString('admin'),
    );
  });

  test('oneOf with a named always-empty list decodes an empty value', () {
    final value = OneOfNamedEmptyList.fromSimple('', explode: false);

    expect(value, const OneOfNamedEmptyListEmptyList(IListConst([])));
    expect(value.toJson(), isEmpty);
  });

  test('oneOf with a named always-empty list decodes a string', () {
    expect(
      OneOfNamedEmptyList.fromSimple('admin', explode: false),
      const OneOfNamedEmptyListString('admin'),
    );
  });

  test('anyOf with an inline always-empty list decodes an empty value', () {
    final value = AnyOfInlineEmptyList.fromSimple('', explode: false);

    expect(value.iList, const IListConst<Never>([]));
    expect(value.int, isNull);
  });

  test('anyOf with an inline always-empty list decodes an integer', () {
    final value = AnyOfInlineEmptyList.fromSimple('7', explode: false);

    expect(value.iList, isNull);
    expect(value.int, 7);
  });

  test('anyOf with a named always-empty list decodes an empty value', () {
    final value = AnyOfNamedEmptyList.fromSimple('', explode: false);

    expect(value.emptyList, const IListConst<Never>([]));
    expect(value.int, isNull);
  });

  test('anyOf with a named always-empty list decodes an integer', () {
    final value = AnyOfNamedEmptyList.fromSimple('7', explode: false);

    expect(value.emptyList, isNull);
    expect(value.int, 7);
  });

  test('allOf with an inline always-empty list decodes an empty value', () {
    final value = AllOfInlineEmptyList.fromSimple('', explode: false);

    expect(value.iList, const IListConst<Never>([]));
    expect(value.stringValues, const IListConst<String>([]));
  });

  test('allOf with an inline always-empty list rejects an item', () {
    expect(
      () => AllOfInlineEmptyList.fromSimple('admin', explode: false),
      throwsA(isA<SimpleDecodingException>()),
    );
  });

  test('allOf with a named always-empty list decodes an empty value', () {
    final value = AllOfNamedEmptyList.fromSimple('', explode: false);

    expect(value.emptyList, const IListConst<Never>([]));
    expect(value.stringValues, const IListConst<String>([]));
  });

  test('allOf with a named always-empty list rejects an item', () {
    expect(
      () => AllOfNamedEmptyList.fromSimple('admin', explode: false),
      throwsA(isA<SimpleDecodingException>()),
    );
  });
}
