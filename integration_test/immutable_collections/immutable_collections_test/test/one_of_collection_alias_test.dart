import 'dart:convert';

import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';

void main() {
  test('immutable oneOf list retains JSON and value equality', () {
    final value = OneOfListAlias.fromJson(const ['first', 'second']);
    final equalValue = OneOfListAlias.fromJson(const ['first', 'second']);

    expect(value.toJson(), ['first', 'second']);
    expect(value, equalValue);
    expect(value.hashCode, equalValue.hashCode);
  });

  test('immutable oneOf list encodes in every parameter style', () {
    final value = OneOfListAlias.fromJson(const ['first', 'second']);

    expect(value.toSimple(explode: false, allowEmpty: true), 'first,second');
    expect(
      value
          .toForm('p', explode: false, allowEmpty: true, textEncoding: utf8)
          .single
          .value,
      'first,second',
    );
    expect(value.toLabel(explode: false, allowEmpty: true), '.first,second');
    expect(
      value.toMatrix('p', explode: false, allowEmpty: true),
      ';p=first,second',
    );
  });

  test('immutable oneOf list decodes from simple and form values', () {
    final value = OneOfListAlias.fromJson(const ['first', 'second']);

    expect(OneOfListAlias.fromSimple('first,second', explode: false), value);
    expect(OneOfListAlias.fromForm('first,second', explode: false), value);
  });
}
