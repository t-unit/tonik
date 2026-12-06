import 'dart:convert';

import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('StringEnumEncodable', () {
    test('toJson returns the raw value', () {
      expect(Color.lightBlue.toJson(), 'light blue/x');
    });

    test('currentEncodingShape is simple', () {
      expect(Color.lightBlue.currentEncodingShape, EncodingShape.simple);
    });

    test('toSimple encodes the raw value', () {
      expect(
        Color.lightBlue.toSimple(explode: false, allowEmpty: true),
        'light%20blue%2Fx',
      );
    });

    test('toSimple keeps the raw value as is when literal', () {
      expect(
        Color.lightBlue.toSimple(
          explode: false,
          allowEmpty: true,
          literal: true,
        ),
        'light blue/x',
      );
    });

    test('toForm passes query component and reserved options on', () {
      expect(
        Color.lightBlue.toForm(
          'color',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
          useQueryComponent: true,
          allowReserved: true,
        ),
        [(name: 'color', value: 'light+blue/x')],
      );
    });

    test('toLabel encodes the raw value', () {
      expect(
        Color.lightBlue.toLabel(explode: false, allowEmpty: true),
        '.light%20blue%2Fx',
      );
    });

    test('toMatrix encodes the raw value', () {
      expect(
        Color.lightBlue.toMatrix('color', explode: false, allowEmpty: true),
        ';color=light%20blue%2Fx',
      );
    });

    test('uriEncode passes query component and reserved options on', () {
      expect(
        Color.lightBlue.uriEncode(
          allowEmpty: true,
          textEncoding: utf8,
          useQueryComponent: true,
          allowReserved: true,
        ),
        'light+blue/x',
      );
    });

    test('every encoding throws for the unknown fallback value', () {
      expect(Color.unknown.toJson, throwsA(isA<EncodingException>()));
      expect(
        () => Color.unknown.toSimple(explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Color.unknown.toForm(
          'color',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Color.unknown.toLabel(explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Color.unknown.toMatrix('color', explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Color.unknown.uriEncode(allowEmpty: true, textEncoding: utf8),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  group('IntEnumEncodable', () {
    test('toJson returns the raw value', () {
      expect(Level.high.toJson(), 42);
    });

    test('currentEncodingShape is simple', () {
      expect(Level.high.currentEncodingShape, EncodingShape.simple);
    });

    test('toSimple encodes the raw value', () {
      expect(Level.high.toSimple(explode: false, allowEmpty: true), '42');
    });

    test('toForm encodes the raw value', () {
      expect(
        Level.high.toForm(
          'level',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        [(name: 'level', value: '42')],
      );
    });

    test('toLabel encodes the raw value', () {
      expect(Level.high.toLabel(explode: false, allowEmpty: true), '.42');
    });

    test('toMatrix encodes the raw value', () {
      expect(
        Level.high.toMatrix('level', explode: false, allowEmpty: true),
        ';level=42',
      );
    });

    test('uriEncode encodes the raw value', () {
      expect(Level.high.uriEncode(allowEmpty: true, textEncoding: utf8), '42');
    });

    test('every encoding throws for the unknown fallback value', () {
      expect(Level.unknown.toJson, throwsA(isA<EncodingException>()));
      expect(
        () => Level.unknown.toSimple(explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Level.unknown.toForm(
          'level',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Level.unknown.toLabel(explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Level.unknown.toMatrix('level', explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(
        () => Level.unknown.uriEncode(allowEmpty: true, textEncoding: utf8),
        throwsA(isA<EncodingException>()),
      );
    });
  });
}

enum Color(final String _rawValue) with StringEnumEncodable {
  lightBlue('light blue/x'),
  unknown('unknown');

  @override
  String get $rawValue {
    if (this == Color.unknown) {
      throw const EncodingException('Cannot encode unknown enum value');
    }
    return _rawValue;
  }
}

enum Level(final int _rawValue) with IntEnumEncodable {
  high(42),
  unknown(-1);

  @override
  int get $rawValue {
    if (this == Level.unknown) {
      throw const EncodingException('Cannot encode unknown enum value');
    }
    return _rawValue;
  }
}
