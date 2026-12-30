import 'dart:convert';

import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';

void main() {
  test('immutable allOf list retains JSON and value equality', () {
    final value = AllOfListAlias.fromJson(const ['first', 'second']);
    final equalValue = AllOfListAlias.fromJson(const ['first', 'second']);

    expect(value.toJson(), ['first', 'second']);
    expect(value, equalValue);
    expect(value.hashCode, equalValue.hashCode);
  });

  test('immutable allOf list encodes in every parameter style', () {
    final value = AllOfListAlias.fromJson(const ['first', 'second']);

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

  test('immutable allOf list decodes from simple and form values', () {
    final value = AllOfListAlias.fromJson(const ['first', 'second']);

    expect(AllOfListAlias.fromSimple('first,second', explode: false), value);
    expect(AllOfListAlias.fromForm('first,second', explode: false), value);
  });
}
