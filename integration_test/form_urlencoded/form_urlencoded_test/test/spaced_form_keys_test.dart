import 'dart:convert';

import 'package:form_urlencoded_api/form_urlencoded_api.dart';
import 'package:test/test.dart';

void main() {
  test('exploded form reads plus in a property name as a space', () {
    final form = SpacedKeyForm.fromForm('first+name=Ada', explode: true);

    expect(form.firstName, 'Ada');
    expect(form.additionalProperties, isEmpty);
  });

  test('non-exploded form reads plus in a property name as a space', () {
    final form = SpacedKeyForm.fromForm('first+name,Ada', explode: false);

    expect(form.firstName, 'Ada');
    expect(form.additionalProperties, isEmpty);
  });

  test('exploded form keeps plus and encoded plus keys apart', () {
    final form = SpacedKeyForm.fromForm(
      'x-team+name=v&x-team%2Bname=w',
      explode: true,
    );

    expect(form.additionalProperties, {'x-team name': 'v', 'x-team+name': 'w'});
  });

  test('non-exploded form keeps plus and encoded plus keys apart', () {
    final form = SpacedKeyForm.fromForm(
      'x-team+name,v,x-team%2Bname,w',
      explode: false,
    );

    expect(form.additionalProperties, {'x-team name': 'v', 'x-team+name': 'w'});
  });

  test('keys with spaces and plus signs survive a form round trip', () {
    const form = SpacedKeyForm(
      firstName: 'Ada',
      additionalProperties: {'x-team name': 'v', 'x-team+name': 'w'},
    );

    final entries = form.toForm(
      'body',
      explode: true,
      allowEmpty: true,
      textEncoding: utf8,
      useQueryComponent: true,
    );
    final encoded = entries.map((e) => '${e.name}=${e.value}').join('&');

    expect(encoded, 'first+name=Ada&x-team+name=v&x-team%2Bname=w');
    expect(SpacedKeyForm.fromForm(encoded, explode: true), form);
  });

  test('oneOf finds a discriminator whose name contains a space', () {
    expect(
      SpacedKeyPet.fromForm('pet+kind=dog', explode: true),
      const SpacedKeyPetSpacedKeyDog(SpacedKeyDog(petKind: 'dog')),
    );
  });

  test('simple style keeps plus in keys literal', () {
    final form = SpacedKeyForm.fromSimple('first+name=Ada', explode: true);

    expect(form.firstName, isNull);
    expect(form.additionalProperties, {'first+name': 'Ada'});
  });

  test('headers keep plus in keys literal', () {
    final form = SpacedKeyForm.fromSimple(
      'first+name=Ada',
      explode: true,
      isHeader: true,
    );

    expect(form.firstName, isNull);
    expect(form.additionalProperties, {'first+name': 'Ada'});
  });
}
