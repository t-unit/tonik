import 'dart:convert';

import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

import 'form_value_helper.dart';

void main() {
  const annotation = AnnotationColorLabels({'color': 'blue'});

  test('map variant sends its discriminator as JSON', () {
    expect(annotation.toJson(), {'color': 'blue', 'kind': 'labels'});
  });

  test('map variant sends its discriminator in form style', () {
    final entries = annotation.toForm(
      'p',
      explode: true,
      allowEmpty: true,
      textEncoding: utf8,
    );

    expect(formValue(entries, 'p'), 'color=blue&kind=labels');
  });

  test('map variant sends its discriminator in simple style', () {
    expect(
      annotation.toSimple(explode: true, allowEmpty: true),
      'color=blue,kind=labels',
    );
  });

  test('map variant sends its discriminator in label style', () {
    expect(
      annotation.toLabel(explode: true, allowEmpty: true),
      '.color=blue.kind=labels',
    );
  });

  test('map variant sends its discriminator in matrix style', () {
    expect(
      annotation.toMatrix('p', explode: true, allowEmpty: true),
      ';color=blue;kind=labels',
    );
  });
}
