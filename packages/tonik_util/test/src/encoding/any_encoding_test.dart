import 'dart:convert';

import 'package:big_decimal/big_decimal.dart';
import 'package:test/test.dart';
import 'package:tonik_util/src/date.dart';
import 'package:tonik_util/src/encoding/any_encoding.dart';
import 'package:tonik_util/src/encoding/encodable.dart';
import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/form_field_encoding.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';

/// A test class implementing ParameterEncodable.
class const TestEncodableModel({
  required final String name,
  required final int value,
}) implements ParameterEncodable {
  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) {
    if (explode) {
      return ';name=$name;value=$value';
    }
    return ';$paramName=name,$name,value,$value';
  }

  @override
  String toLabel({required bool explode, required bool allowEmpty}) {
    if (explode) {
      return '.name=$name.value=$value';
    }
    return '.name.$name.value.$value';
  }

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) {
    final suffix = literal ? '!literal' : '';
    if (explode) {
      return 'name=$name$suffix,value=$value';
    }
    return 'name,$name$suffix,value,$value';
  }

  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) {
    if (explode) {
      return [
        (name: 'name', value: name),
        (name: 'value', value: value.toString()),
      ];
    }
    return [(name: paramName, value: 'name,$name,value,$value')];
  }

  @override
  List<ParameterEntry> toDeepObject(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    bool allowReserved = false,
  }) => [
    (name: '$paramName[name]', value: name),
    (name: '$paramName[value]', value: value.toString()),
  ];

  @override
  List<ParameterEntry> toPipeDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) => [(name: paramName, value: 'name|$name|value|$value')];

  @override
  List<ParameterEntry> toSpaceDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) => [(name: paramName, value: 'name%20$name%20value%20$value')];

  @override
  Object? toJson() => {'name': name, 'value': value};
}

/// A test enum implementing UriEncodable (simulating a generated enum).
enum TestUriEncodableEnum(final String rawValue) implements UriEncodable {
  value1('one'),
  value2('two'),
  valueWithSpace('has space');

  @override
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
  }) {
    if (allowReserved) {
      return '$rawValue!reserved';
    }
    return useQueryComponent
        ? Uri.encodeQueryComponent(rawValue)
        : Uri.encodeComponent(rawValue);
  }
}

/// A ParameterEncodable stub whose `toForm` actually branches on
/// `useQueryComponent`. Used to verify the flag is forwarded by
/// `encodeAnyToForm` instead of being silently dropped.
class const QueryComponentAwareEncodable(final String rawValue)
    implements ParameterEncodable {
  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) {
    if (allowReserved) {
      return [(name: paramName, value: '$rawValue!reserved')];
    }
    return [
      (
        name: paramName,
        value: useQueryComponent
            ? Uri.encodeQueryComponent(rawValue)
            : Uri.encodeComponent(rawValue),
      ),
    ];
  }

  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) => throw UnimplementedError();

  @override
  String toLabel({required bool explode, required bool allowEmpty}) =>
      throw UnimplementedError();

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) => throw UnimplementedError();

  @override
  List<ParameterEntry> toDeepObject(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    bool allowReserved = false,
  }) {
    if (allowReserved) {
      return [(name: '$paramName[k]', value: '$rawValue!reserved')];
    }
    throw UnimplementedError();
  }

  @override
  List<ParameterEntry> toPipeDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) {
    if (allowReserved) {
      return [(name: paramName, value: '$rawValue!reserved')];
    }
    throw UnimplementedError();
  }

  @override
  List<ParameterEntry> toSpaceDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) {
    if (allowReserved) {
      return [(name: paramName, value: '$rawValue!reserved')];
    }
    throw UnimplementedError();
  }

  @override
  Object? toJson() => throw UnimplementedError();
}

void main() {
  group('encodeAnyToMatrix', () {
    group('ParameterEncodable', () {
      test('encodes with explode=true', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToMatrix(model, 'obj', explode: true, allowEmpty: false),
          ';name=test;value=42',
        );
      });

      test('encodes with explode=false', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToMatrix(model, 'obj', explode: false, allowEmpty: false),
          ';obj=name,test,value,42',
        );
      });
    });

    group('String', () {
      test('encodes string with allowEmpty=true', () {
        expect(
          encodeAnyToMatrix(
            'hello world',
            'name',
            explode: true,
            allowEmpty: true,
          ),
          ';name=hello%20world',
        );
      });

      test('encodes string with allowEmpty=false', () {
        expect(
          encodeAnyToMatrix(
            'hello world',
            'name',
            explode: false,
            allowEmpty: false,
          ),
          ';name=hello%20world',
        );
      });

      test('encodes special characters', () {
        expect(
          encodeAnyToMatrix(
            'hello & world',
            'name',
            explode: true,
            allowEmpty: true,
          ),
          ';name=hello%20%26%20world',
        );
      });
    });

    group('int', () {
      test('encodes positive int', () {
        expect(
          encodeAnyToMatrix(42, 'count', explode: true, allowEmpty: true),
          ';count=42',
        );
      });

      test('encodes zero', () {
        expect(
          encodeAnyToMatrix(0, 'count', explode: true, allowEmpty: true),
          ';count=0',
        );
      });

      test('encodes negative int', () {
        expect(
          encodeAnyToMatrix(-42, 'count', explode: true, allowEmpty: true),
          ';count=-42',
        );
      });
    });

    group('double', () {
      test('encodes positive double', () {
        expect(
          encodeAnyToMatrix(3.14, 'pi', explode: true, allowEmpty: true),
          ';pi=3.14',
        );
      });

      test('encodes zero double', () {
        expect(
          encodeAnyToMatrix(0.0, 'value', explode: true, allowEmpty: true),
          ';value=0.0',
        );
      });

      test('encodes negative double', () {
        expect(
          encodeAnyToMatrix(-3.14, 'pi', explode: true, allowEmpty: true),
          ';pi=-3.14',
        );
      });
    });

    group('bool', () {
      test('encodes true', () {
        expect(
          encodeAnyToMatrix(true, 'flag', explode: true, allowEmpty: true),
          ';flag=true',
        );
      });

      test('encodes false', () {
        expect(
          encodeAnyToMatrix(false, 'flag', explode: true, allowEmpty: true),
          ';flag=false',
        );
      });
    });

    group('DateTime', () {
      test('encodes DateTime', () {
        final dateTime = DateTime.utc(2023, 12, 25, 10, 30, 45);
        final result = encodeAnyToMatrix(
          dateTime,
          'date',
          explode: true,
          allowEmpty: true,
        );
        expect(result, startsWith(';date='));
        expect(result, contains('2023-12-25T10%3A30%3A45'));
      });
    });

    group('Uri', () {
      test('encodes Uri', () {
        final uri = Uri.parse('https://example.com/path');
        expect(
          encodeAnyToMatrix(uri, 'url', explode: true, allowEmpty: true),
          ';url=https%3A%2F%2Fexample.com%2Fpath',
        );
      });
    });

    group('BigDecimal', () {
      test('encodes BigDecimal', () {
        final decimal = BigDecimal.parse('123.456');
        expect(
          encodeAnyToMatrix(decimal, 'amount', explode: true, allowEmpty: true),
          ';amount=123.456',
        );
      });

      test('encodes zero BigDecimal', () {
        expect(
          encodeAnyToMatrix(
            BigDecimal.zero,
            'amount',
            explode: true,
            allowEmpty: true,
          ),
          ';amount=0',
        );
      });
    });

    group('null handling', () {
      test('encodes null with allowEmpty=true', () {
        expect(
          encodeAnyToMatrix(null, 'param', explode: false, allowEmpty: true),
          ';param',
        );
      });

      test('encodes null with allowEmpty=false', () {
        expect(
          encodeAnyToMatrix(null, 'param', explode: false, allowEmpty: false),
          '',
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToMatrix(
            Object(),
            'param',
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for List (not directly supported)', () {
        expect(
          () => encodeAnyToMatrix(
            ['a', 'b'],
            'param',
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });

  group('encodeAnyToLabel', () {
    group('ParameterEncodable', () {
      test('encodes with explode=true', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToLabel(model, explode: true, allowEmpty: false),
          '.name=test.value=42',
        );
      });

      test('encodes with explode=false', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToLabel(model, explode: false, allowEmpty: false),
          '.name.test.value.42',
        );
      });
    });

    group('String', () {
      test('encodes String value', () {
        expect(
          encodeAnyToLabel('blue', explode: false, allowEmpty: true),
          '.blue',
        );
      });

      test('encodes String value with special characters', () {
        expect(
          encodeAnyToLabel('John Doe', explode: false, allowEmpty: true),
          '.John%20Doe',
        );
      });
    });

    group('int', () {
      test('encodes int value', () {
        expect(encodeAnyToLabel(25, explode: false, allowEmpty: true), '.25');
      });
    });

    group('double', () {
      test('encodes double value', () {
        expect(
          encodeAnyToLabel(19.99, explode: false, allowEmpty: true),
          '.19.99',
        );
      });
    });

    group('bool', () {
      test('encodes true', () {
        expect(
          encodeAnyToLabel(true, explode: false, allowEmpty: true),
          '.true',
        );
      });

      test('encodes false', () {
        expect(
          encodeAnyToLabel(false, explode: false, allowEmpty: true),
          '.false',
        );
      });
    });

    group('DateTime', () {
      test('encodes DateTime value', () {
        final dateTime = DateTime.utc(2023, 1, 15, 10, 30, 45);
        expect(
          encodeAnyToLabel(dateTime, explode: false, allowEmpty: true),
          '.2023-01-15T10%3A30%3A45.000Z',
        );
      });
    });

    group('Uri', () {
      test('encodes Uri value', () {
        final uri = Uri.parse('https://example.com/api/v1');
        expect(
          encodeAnyToLabel(uri, explode: false, allowEmpty: true),
          '.https%3A%2F%2Fexample.com%2Fapi%2Fv1',
        );
      });
    });

    group('BigDecimal', () {
      test('encodes BigDecimal value', () {
        final decimal = BigDecimal.parse('123.456');
        expect(
          encodeAnyToLabel(decimal, explode: false, allowEmpty: true),
          '.123.456',
        );
      });
    });

    group('null handling', () {
      test('encodes null with allowEmpty=true', () {
        expect(encodeAnyToLabel(null, explode: false, allowEmpty: true), '.');
      });

      test('encodes null with allowEmpty=false', () {
        expect(encodeAnyToLabel(null, explode: false, allowEmpty: false), '');
      });
    });

    group('RFC 3986 reserved character encoding', () {
      test('encodes colon (:) properly', () {
        expect(
          encodeAnyToLabel(
            'http://example.com',
            explode: false,
            allowEmpty: true,
          ),
          '.http%3A%2F%2Fexample.com',
        );
      });

      test('encodes ampersand (&) properly', () {
        expect(
          encodeAnyToLabel(
            'Johnson & Johnson',
            explode: false,
            allowEmpty: true,
          ),
          '.Johnson%20%26%20Johnson',
        );
      });

      test('properly encodes non-ASCII characters (café)', () {
        expect(
          encodeAnyToLabel('café', explode: false, allowEmpty: true),
          '.caf%C3%A9',
        );
      });

      test('properly encodes emoji', () {
        expect(
          encodeAnyToLabel('👍', explode: false, allowEmpty: true),
          '.%F0%9F%91%8D',
        );
      });

      test('properly encodes Chinese characters', () {
        expect(
          encodeAnyToLabel('你好', explode: false, allowEmpty: true),
          '.%E4%BD%A0%E5%A5%BD',
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToLabel(Object(), explode: false, allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });

  group('encodeAnyToSimple', () {
    group('ParameterEncodable', () {
      test('encodes with explode=true', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToSimple(model, explode: true, allowEmpty: false),
          'name=test,value=42',
        );
      });

      test('encodes with explode=false', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToSimple(model, explode: false, allowEmpty: false),
          'name,test,value,42',
        );
      });
    });

    group('String', () {
      test('encodes string value', () {
        expect(
          encodeAnyToSimple('blue', explode: false, allowEmpty: true),
          'blue',
        );
      });

      test('encodes string with special characters', () {
        expect(
          encodeAnyToSimple('John Doe', explode: false, allowEmpty: true),
          'John%20Doe',
        );
      });
    });

    group('int', () {
      test('encodes int value', () {
        expect(encodeAnyToSimple(42, explode: false, allowEmpty: true), '42');
      });

      test('encodes negative int', () {
        expect(
          encodeAnyToSimple(-123, explode: true, allowEmpty: true),
          '-123',
        );
      });
    });

    group('double', () {
      test('encodes double values', () {
        expect(
          encodeAnyToSimple(3.14, explode: false, allowEmpty: true),
          '3.14',
        );
      });

      test('encodes negative double', () {
        expect(
          encodeAnyToSimple(-2.5, explode: true, allowEmpty: true),
          '-2.5',
        );
      });
    });

    group('bool', () {
      test('encodes true', () {
        expect(
          encodeAnyToSimple(true, explode: false, allowEmpty: true),
          'true',
        );
      });

      test('encodes false', () {
        expect(
          encodeAnyToSimple(false, explode: true, allowEmpty: true),
          'false',
        );
      });
    });

    group('DateTime', () {
      test('encodes DateTime', () {
        final dateTime = DateTime.utc(2023, 12, 25, 10, 30, 45);
        final encoded = encodeAnyToSimple(
          dateTime,
          explode: false,
          allowEmpty: true,
        );
        expect(encoded, contains('2023-12-25T10%3A30%3A45'));
      });
    });

    group('Uri', () {
      test('encodes HTTPS Uri', () {
        final uri = Uri.parse('https://example.com/path?query=value');
        expect(
          encodeAnyToSimple(uri, explode: false, allowEmpty: true),
          'https%3A%2F%2Fexample.com%2Fpath%3Fquery%3Dvalue',
        );
      });

      test('encodes Uri with special characters', () {
        final uri = Uri.parse(
          'https://example.com/path with spaces?key=value&other=data',
        );
        expect(
          encodeAnyToSimple(uri, explode: false, allowEmpty: true),
          'https%3A%2F%2Fexample.com%2Fpath%2520with%2520spaces'
          '%3Fkey%3Dvalue%26other%3Ddata',
        );
      });
    });

    group('BigDecimal', () {
      test('encodes BigDecimal', () {
        final decimal = BigDecimal.parse('123.456789');
        expect(
          encodeAnyToSimple(decimal, explode: false, allowEmpty: true),
          '123.456789',
        );
      });
    });

    group('null handling', () {
      test('encodes null with allowEmpty=true', () {
        expect(encodeAnyToSimple(null, explode: false, allowEmpty: true), '');
      });

      test('throws for null with allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(null, explode: false, allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('List<dynamic>', () {
      test('encodes a primitive list as comma-separated values', () {
        expect(
          encodeAnyToSimple(
            <dynamic>[1, 2, 3],
            explode: false,
            allowEmpty: true,
          ),
          '1,2,3',
        );
      });

      test('explode=true still produces comma-separated values', () {
        // Per RFC 6570 simple-style, list items use a single comma separator
        // regardless of explode (the multi-instance form does not apply).
        expect(
          encodeAnyToSimple(
            <dynamic>[1, 2, 3],
            explode: true,
            allowEmpty: true,
          ),
          '1,2,3',
        );
      });

      test('encodes mixed-type list', () {
        expect(
          encodeAnyToSimple(
            <dynamic>['a', 1, true],
            explode: false,
            allowEmpty: true,
          ),
          'a,1,true',
        );
      });

      test('URL-encodes string elements', () {
        expect(
          encodeAnyToSimple(
            <dynamic>['hello world', 'foo&bar'],
            explode: false,
            allowEmpty: true,
          ),
          'hello%20world,foo%26bar',
        );
      });

      test('encodes empty list with allowEmpty=true', () {
        expect(
          encodeAnyToSimple(<dynamic>[], explode: false, allowEmpty: true),
          '',
        );
      });

      test('throws for empty list with allowEmpty=false', () {
        expect(
          () =>
              encodeAnyToSimple(<dynamic>[], explode: false, allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes nested list of maps recursively', () {
        expect(
          encodeAnyToSimple(
            <dynamic>[
              <String, dynamic>{'a': 1},
              <String, dynamic>{'b': 2},
            ],
            explode: false,
            allowEmpty: true,
          ),
          'a,1,b,2',
        );
      });
    });

    group('Map<String, dynamic>', () {
      test('encodes map with explode=false as k1,v1,k2,v2', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'key': 'value', 'count': 5},
            explode: false,
            allowEmpty: true,
          ),
          'key,value,count,5',
        );
      });

      test('encodes map with explode=true as k1=v1,k2=v2', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'key': 'value', 'count': 5},
            explode: true,
            allowEmpty: true,
          ),
          'key=value,count=5',
        );
      });

      test('URL-encodes string values', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'q': 'hello world'},
            explode: false,
            allowEmpty: true,
          ),
          'q,hello%20world',
        );
      });

      test('encodes empty map with allowEmpty=true', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{},
            explode: false,
            allowEmpty: true,
          ),
          '',
        );
      });

      test('throws for empty map with allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(
            <String, dynamic>{},
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes map of lists recursively', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{
              'tags': <dynamic>['a', 'b'],
            },
            explode: false,
            allowEmpty: true,
          ),
          'tags,a,b',
        );
      });

      test('encodes map of map with explode=false (true nesting)', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{
              'outer': <String, dynamic>{'inner': 'v'},
            },
            explode: false,
            allowEmpty: true,
          ),
          'outer,inner,v',
        );
      });

      test('encodes map of map with explode=true (true nesting)', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{
              'outer': <String, dynamic>{'inner': 'v'},
            },
            explode: true,
            allowEmpty: true,
          ),
          'outer=inner=v',
        );
      });

      test('encodes map with null inner value when allowEmpty=true', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'key': null},
            explode: false,
            allowEmpty: true,
          ),
          'key,',
        );
      });
    });

    group('null inner element with allowEmpty=true', () {
      test('encodes list with leading null when allowEmpty=true', () {
        expect(
          encodeAnyToSimple(
            <dynamic>[null, 'a'],
            explode: false,
            allowEmpty: true,
          ),
          ',a',
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToSimple(Object(), explode: false, allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for Map<dynamic, dynamic> (type guard requires '
          'Map<String, dynamic>)', () {
        expect(
          () => encodeAnyToSimple(
            <dynamic, dynamic>{'a': 1},
            explode: false,
            allowEmpty: true,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('encodes Map<String, int> (covariant Map<String, dynamic>)', () {
        expect(
          encodeAnyToSimple(
            <String, int>{'a': 1},
            explode: false,
            allowEmpty: true,
          ),
          'a,1',
        );
      });
    });

    group('recursive allowEmpty propagation', () {
      // The caller's allowEmpty must apply at every depth. An inner empty
      // list / map / null inside a non-empty outer container must throw when
      // the caller asked for no empty values.
      test('throws for non-empty map with empty inner list and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(
            <String, dynamic>{'key': <dynamic>[]},
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty list with empty inner list and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(
            <dynamic>[<dynamic>[]],
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty map with empty inner map and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(
            <String, dynamic>{'key': <String, dynamic>{}},
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty map with null inner value and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToSimple(
            <String, dynamic>{'key': null},
            explode: false,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes non-empty map with empty inner list when '
          'allowEmpty=true', () {
        // The bifurcation check: same shape, opposite flag must succeed.
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'key': <dynamic>[]},
            explode: false,
            allowEmpty: true,
          ),
          'key,',
        );
      });

      test('encodes non-empty list with empty inner list when '
          'allowEmpty=true', () {
        expect(
          encodeAnyToSimple(
            <dynamic>[<dynamic>[]],
            explode: false,
            allowEmpty: true,
          ),
          '',
        );
      });
    });

    group('literal', () {
      test('forwards literal to the ParameterEncodable branch', () {
        const model = TestEncodableModel(name: 'has space', value: 42);
        expect(
          encodeAnyToSimple(
            model,
            explode: false,
            allowEmpty: false,
            literal: true,
          ),
          'name,has space!literal,value,42',
        );
      });

      test('forwards literal to a primitive string branch', () {
        expect(
          encodeAnyToSimple(
            'a/b c%2Fd',
            explode: false,
            allowEmpty: true,
            literal: true,
          ),
          'a/b c%2Fd',
        );
      });

      test('emits map keys and values literally with explode=false', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'q p': 'a/b', 'e%2Fc': 'x y'},
            explode: false,
            allowEmpty: true,
            literal: true,
          ),
          'q p,a/b,e%2Fc,x y',
        );
      });

      test('emits map keys and values literally with explode=true', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{'q p': 'a/b', 'e%2Fc': 'x y'},
            explode: true,
            allowEmpty: true,
            literal: true,
          ),
          'q p=a/b,e%2Fc=x y',
        );
      });

      test('emits list elements literally', () {
        expect(
          encodeAnyToSimple(
            <dynamic>['hello world', 'a/b', 'c%2Fd'],
            explode: false,
            allowEmpty: true,
            literal: true,
          ),
          'hello world,a/b,c%2Fd',
        );
      });

      test('emits nested map and list values literally including percent, '
          'slash, space, and comma', () {
        expect(
          encodeAnyToSimple(
            <String, dynamic>{
              'tags': <dynamic>['a%2Fb', 'c d'],
              'path': 'x/y%2Fz',
            },
            explode: false,
            allowEmpty: true,
            literal: true,
          ),
          'tags,a%2Fb,c d,path,x/y%2Fz',
        );
      });

      test(
        'default literal=false remains byte-identical for nested map/list',
        () {
          expect(
            encodeAnyToSimple(
              <String, dynamic>{
                'tags': <dynamic>['a%2Fb', 'c d'],
                'path': 'x/y%2Fz',
              },
              explode: false,
              allowEmpty: true,
            ),
            'tags,a%252Fb,c%20d,path,x%2Fy%252Fz',
          );
        },
      );
    });
  });

  group('encodeAnyToForm', () {
    group('ParameterEncodable', () {
      test('encodes with explode=true', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToForm(
            model,
            explode: true,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          'name=test&value=42',
        );
      });

      test('encodes with explode=false', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(
          encodeAnyToForm(
            model,
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          'name,test,value,42',
        );
      });

      test('forwards useQueryComponent to ParameterEncodable.toForm', () {
        const model = QueryComponentAwareEncodable('hello world');

        final withoutQuery = encodeAnyToForm(
          model,
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        );
        final withQuery = encodeAnyToForm(
          model,
          explode: false,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: utf8,
        );

        expect(withoutQuery, 'hello%20world');
        expect(withQuery, 'hello+world');
        expect(withoutQuery == withQuery, isFalse);
      });

      test('forwards allowReserved to ParameterEncodable.toForm', () {
        const model = QueryComponentAwareEncodable('value');

        expect(
          encodeAnyToForm(
            model,
            explode: false,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'value!reserved',
        );
      });

      test('renders bare value for empty-name entry with explode=true', () {
        const model = QueryComponentAwareEncodable('hello world');

        expect(
          encodeAnyToForm(
            model,
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%20world',
        );
      });
    });

    group('String', () {
      test('encodes string values with URL encoding', () {
        expect(
          encodeAnyToForm(
            'hello world',
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%20world',
        );
      });

      test('encodes special characters', () {
        expect(
          encodeAnyToForm(
            'key=value&other=data',
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'key%3Dvalue%26other%3Ddata',
        );
      });

      test('encodes plus sign', () {
        expect(
          encodeAnyToForm(
            'hello+world',
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%2Bworld',
        );
      });

      test('encodes nested form values with the selected charset', () {
        expect(
          encodeAnyToForm(
            {
              'clé': ['café'],
            },
            explode: true,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: latin1,
          ),
          'cl%E9=caf%E9',
        );
      });
    });

    group('int', () {
      test('encodes integer values', () {
        expect(
          encodeAnyToForm(
            42,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '42',
        );
        expect(
          encodeAnyToForm(
            -123,
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '-123',
        );
        expect(
          encodeAnyToForm(
            0,
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          '0',
        );
      });
    });

    group('double', () {
      test('encodes double values', () {
        expect(
          encodeAnyToForm(
            3.14,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '3.14',
        );
        expect(
          encodeAnyToForm(
            -2.5,
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '-2.5',
        );
        expect(
          encodeAnyToForm(
            0.0,
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          '0.0',
        );
      });
    });

    group('bool', () {
      test('encodes boolean values', () {
        expect(
          encodeAnyToForm(
            true,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'true',
        );
        expect(
          encodeAnyToForm(
            false,
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'false',
        );
      });
    });

    group('DateTime', () {
      test('encodes DateTime as URL-encoded ISO string', () {
        final dateTime = DateTime.utc(2023, 12, 25, 10, 30, 45);
        final encoded = encodeAnyToForm(
          dateTime,
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        );
        expect(encoded, contains('2023-12-25T10%3A30%3A45'));
        expect(encoded, contains('Z'));
      });
    });

    group('Uri', () {
      test('encodes Uri values with URL encoding', () {
        final uri = Uri.parse('https://example.com/path?query=value');
        expect(
          encodeAnyToForm(
            uri,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'https%3A%2F%2Fexample.com%2Fpath%3Fquery%3Dvalue',
        );
      });
    });

    group('BigDecimal', () {
      test('encodes BigDecimal values', () {
        final decimal = BigDecimal.parse('123.456789');
        expect(
          encodeAnyToForm(
            decimal,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '123.456789',
        );
      });

      test('handles zero and negative values', () {
        expect(
          encodeAnyToForm(
            BigDecimal.zero,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '0',
        );
        expect(
          encodeAnyToForm(
            BigDecimal.parse('-42.5'),
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '-42.5',
        );
      });
    });

    group('null handling', () {
      test('encodes null with allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            null,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '',
        );
      });

      test('throws for null with allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            null,
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('List<dynamic>', () {
      test('encodes a primitive list as comma-separated values', () {
        expect(
          encodeAnyToForm(
            <dynamic>[1, 2, 3],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '1,2,3',
        );
      });

      test('explode=true still produces comma-separated values', () {
        // The explode=true repeated-key form is handled at the parameter
        // encoder layer; this helper returns a single string.
        expect(
          encodeAnyToForm(
            <dynamic>[1, 2, 3],
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '1,2,3',
        );
      });

      test('URL-encodes string elements with %20 by default', () {
        expect(
          encodeAnyToForm(
            <dynamic>['hello world', 'foo&bar'],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%20world,foo%26bar',
        );
      });

      test('uses + for spaces with useQueryComponent=true', () {
        expect(
          encodeAnyToForm(
            <dynamic>['hello world'],
            explode: false,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'hello+world',
        );
      });

      test('uses %20 for spaces by default on list elements', () {
        expect(
          encodeAnyToForm(
            <dynamic>['hello world'],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%20world',
        );
      });

      test('encodes empty list with allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            <dynamic>[],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '',
        );
      });

      test('throws for empty list with allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <dynamic>[],
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes nested list of maps recursively', () {
        expect(
          encodeAnyToForm(
            <dynamic>[
              <String, dynamic>{'a': 1},
              <String, dynamic>{'b': 2},
            ],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'a,1,b,2',
        );
      });
    });

    group('Map<String, dynamic>', () {
      test('encodes map with explode=false as k1,v1,k2,v2', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'key': 'value', 'count': 5},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'key,value,count,5',
        );
      });

      test('encodes map with explode=true as k1=v1&k2=v2', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'key': 'value', 'count': 5},
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'key=value&count=5',
        );
      });

      test('URL-encodes string values with %20 by default', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'q': 'hello world'},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'q,hello%20world',
        );
      });

      test('explode=false percent-encodes reserved-char keys, commas stay '
          'literal', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'first name': 'Jane', 'a,b': 'v1', 'c&d': 'v2'},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'first%20name,Jane,a%2Cb,v1,c%26d,v2',
        );
      });

      test('uses + for spaces with useQueryComponent=true', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'q': 'hello world'},
            explode: true,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'q=hello+world',
        );
      });

      test('uses %20 for spaces by default on map values', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'q': 'hello world'},
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'q=hello%20world',
        );
      });

      test('encodes empty map with allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '',
        );
      });

      test('throws for empty map with allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <String, dynamic>{},
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes map of lists recursively', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{
              'tags': <dynamic>['a', 'b'],
            },
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'tags,a,b',
        );
      });

      test('encodes map of map with explode=false (true nesting)', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{
              'outer': <String, dynamic>{'inner': 'v'},
            },
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'outer,inner,v',
        );
      });

      test('encodes map of map with explode=true (true nesting)', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{
              'outer': <String, dynamic>{'inner': 'v'},
            },
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'outer=inner=v',
        );
      });

      test('encodes map with null inner value when allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'key': null},
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'key=',
        );
      });
    });

    group('null inner element with allowEmpty=true', () {
      test('encodes list with leading null when allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            <dynamic>[null, 'a'],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          ',a',
        );
      });
    });

    group('useQueryComponent recursion', () {
      test('threads + into list elements inside a map value', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{
              'q': <dynamic>['hello world', 'foo bar'],
            },
            explode: false,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'q,hello+world,foo+bar',
        );
      });

      test('uses %20 for list elements inside a map value by default', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{
              'q': <dynamic>['hello world', 'foo bar'],
            },
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'q,hello%20world,foo%20bar',
        );
      });

      test('threads + into map values inside a list', () {
        expect(
          encodeAnyToForm(
            <dynamic>[
              <String, dynamic>{'q': 'hello world'},
            ],
            explode: false,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'q,hello+world',
        );
      });

      test('uses %20 for map values inside a list by default', () {
        expect(
          encodeAnyToForm(
            <dynamic>[
              <String, dynamic>{'q': 'hello world'},
            ],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'q,hello%20world',
        );
      });

      test('threads + into map keys', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'has space': 'v'},
            explode: true,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'has+space=v',
        );
      });

      test('uses %20 for map keys by default', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'has space': 'v'},
            explode: true,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'has%20space=v',
        );
      });

      test('threads + into ParameterEncodable elements inside a list', () {
        expect(
          encodeAnyToForm(
            <dynamic>[const QueryComponentAwareEncodable('hello world')],
            explode: false,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'hello+world',
        );
      });

      test(
        'uses %20 for ParameterEncodable elements inside a list by default',
        () {
          expect(
            encodeAnyToForm(
              <dynamic>[const QueryComponentAwareEncodable('hello world')],
              explode: false,
              allowEmpty: true,
              textEncoding: utf8,
            ),
            'hello%20world',
          );
        },
      );
    });

    group('useQueryComponent on primitives', () {
      test('uses + for spaces with useQueryComponent=true on String', () {
        expect(
          encodeAnyToForm(
            'hello world',
            explode: false,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'hello+world',
        );
      });

      test('uses %20 for spaces by default on String', () {
        expect(
          encodeAnyToForm(
            'hello world',
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'hello%20world',
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToForm(
            Object(),
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for Map<dynamic, dynamic> (type guard requires '
          'Map<String, dynamic>)', () {
        expect(
          () => encodeAnyToForm(
            <dynamic, dynamic>{'a': 1},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('encodes Map<String, int> (covariant Map<String, dynamic>)', () {
        expect(
          encodeAnyToForm(
            <String, int>{'a': 1},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'a,1',
        );
      });
    });

    group('recursive allowEmpty propagation', () {
      // The caller's allowEmpty must apply at every depth. An inner empty
      // list / map / null inside a non-empty outer container must throw when
      // the caller asked for no empty values.
      test('throws for non-empty map with empty inner list and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <String, dynamic>{'key': <dynamic>[]},
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty list with empty inner list and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <dynamic>[<dynamic>[]],
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty map with empty inner map and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <String, dynamic>{'key': <String, dynamic>{}},
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for non-empty map with null inner value and '
          'allowEmpty=false', () {
        expect(
          () => encodeAnyToForm(
            <String, dynamic>{'key': null},
            explode: false,
            allowEmpty: false,
            textEncoding: utf8,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('encodes non-empty map with empty inner list when '
          'allowEmpty=true', () {
        // The bifurcation check: same shape, opposite flag must succeed.
        expect(
          encodeAnyToForm(
            <String, dynamic>{'key': <dynamic>[]},
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'key,',
        );
      });

      test('encodes non-empty list with empty inner list when '
          'allowEmpty=true', () {
        expect(
          encodeAnyToForm(
            <dynamic>[<dynamic>[]],
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '',
        );
      });
    });

    group('allowReserved', () {
      test('honors allowReserved for String primitives', () {
        expect(
          encodeAnyToForm(
            'a&b=c:d',
            explode: false,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'a%26b%3Dc:d',
        );
      });

      test('honors allowReserved for Uri values', () {
        expect(
          encodeAnyToForm(
            Uri.parse('https://x/a?b=c&d=e'),
            explode: false,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'https://x/a?b%3Dc%26d%3De',
        );
      });

      test('DateTime value keeps : literal under allowReserved', () {
        final dateTime = DateTime.utc(2024, 1, 2, 12, 30, 45);
        expect(
          encodeAnyToForm(
            dateTime,
            explode: false,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          '2024-01-02T12:30:45.000Z',
        );
      });

      test('DateTime value encodes : as %3A by default', () {
        final dateTime = DateTime.utc(2024, 1, 2, 12, 30, 45);
        expect(
          encodeAnyToForm(
            dateTime,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          '2024-01-02T12%3A30%3A45.000Z',
        );
      });

      test('honors allowReserved for nested list primitives', () {
        expect(
          encodeAnyToForm(
            <dynamic>['a:b', 'c&d'],
            explode: false,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'a:b,c%26d',
        );
      });

      test('honors allowReserved for nested map primitives', () {
        expect(
          encodeAnyToForm(
            <String, dynamic>{'k': 'a&b:c'},
            explode: true,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'k=a%26b:c',
        );
      });

      test('default is byte-identical to Uri.encodeComponent for String', () {
        const value = 'a&b=c+d:e';
        expect(
          encodeAnyToForm(
            value,
            explode: false,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          Uri.encodeComponent(value),
        );
      });
    });
  });

  group('encodeAnyToFormEntries', () {
    test('exploded list repeats the declared name', () {
      expect(
        encodeAnyToFormEntries(
          ['a', 'b'],
          name: 'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: 'a'), (name: 'p', value: 'b')],
      );
    });

    test('exploded integer list remains an array', () {
      expect(
        encodeAnyToFormEntries(
          [1, 2],
          name: 'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: '1'), (name: 'p', value: '2')],
      );
    });

    test('exploded map uses property names', () {
      expect(
        encodeAnyToFormEntries(
          {'a': 1, 'b': 2},
          name: 'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'a', value: '1'), (name: 'b', value: '2')],
      );
    });

    test('non-exploded map retains one entry', () {
      expect(
        encodeAnyToFormEntries(
          {'a': 1, 'b': 2},
          name: 'p',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: 'a,1,b,2')],
      );
    });

    test('exploded model retains its entries', () {
      expect(
        encodeAnyToFormEntries(
          const TestEncodableModel(name: 'test', value: 42),
          name: 'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'name', value: 'test'), (name: 'value', value: '42')],
      );
    });

    test('non-exploded model receives the declared name', () {
      expect(
        encodeAnyToFormEntries(
          const TestEncodableModel(name: 'test', value: 42),
          name: 'p',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: 'name,test,value,42')],
      );
    });

    test('forwards query-component encoding to the model', () {
      expect(
        encodeAnyToFormEntries(
          const QueryComponentAwareEncodable('a b'),
          name: 'p',
          explode: true,
          allowEmpty: false,
          useQueryComponent: true,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: 'a+b')],
      );
    });

    test('forwards reserved-character handling to the model', () {
      expect(
        encodeAnyToFormEntries(
          const QueryComponentAwareEncodable('a/b'),
          name: 'p',
          explode: true,
          allowEmpty: false,
          allowReserved: true,
          textEncoding: utf8,
        ),
        const [(name: 'p', value: 'a/b!reserved')],
      );
    });

    test('exploded list encodes names and values once', () {
      expect(
        encodeAnyToFormEntries(
          ['a&b', 'c=d%'],
          name: 'p/q',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [
          (name: 'p%2Fq', value: 'a%26b'),
          (name: 'p%2Fq', value: 'c%3Dd%25'),
        ],
      );
    });

    test('exploded map keeps keys escaped and value flags', () {
      expect(
        encodeAnyToFormEntries(
          {'clé/a b': 'café/a b&c=d%'},
          name: 'p',
          explode: true,
          allowEmpty: false,
          allowReserved: true,
          useQueryComponent: true,
          textEncoding: latin1,
        ),
        const [(name: 'cl%E9%2Fa+b', value: 'caf%E9/a+b%26c%3Dd%25')],
      );
    });

    test('exploded list retains charset and reserved-character flags', () {
      expect(
        encodeAnyToFormEntries(
          ['café/a b'],
          name: 'clé/a b',
          explode: true,
          allowEmpty: false,
          allowReserved: true,
          useQueryComponent: true,
          textEncoding: latin1,
        ),
        const [(name: 'cl%E9%2Fa+b', value: 'caf%E9/a+b')],
      );
    });

    test('exploded list rejects a disallowed empty element', () {
      expect(
        () => encodeAnyToFormEntries(
          ['a', null],
          name: 'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        throwsA(isA<EmptyValueException>()),
      );
    });

    test('exploded map rejects an unsupported value', () {
      expect(
        () => encodeAnyToFormEntries(
          {'a': Object()},
          name: 'p',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
    });

    test('escapes the declared name while retaining reserved value chars', () {
      expect(
        encodeAnyToFormEntries(
          'a/b?c:d@e',
          name: 'filter/name',
          explode: false,
          allowEmpty: true,
          allowReserved: true,
          textEncoding: utf8,
        ),
        const [(name: 'filter%2Fname', value: 'a/b?c:d@e')],
      );
    });

    test('escapes declared name and value chars without allowReserved', () {
      expect(
        encodeAnyToFormEntries(
          'a/b?c:d@e',
          name: 'filter/name',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        const [(name: 'filter%2Fname', value: 'a%2Fb%3Fc%3Ad%40e')],
      );
    });

    test('retains declared name charset and query-component encoding', () {
      expect(
        encodeAnyToFormEntries(
          'café/a b',
          name: 'clé/a b',
          explode: false,
          allowEmpty: true,
          allowReserved: true,
          useQueryComponent: true,
          textEncoding: latin1,
        ),
        const [(name: 'cl%E9%2Fa+b', value: 'caf%E9/a+b')],
      );
    });

    test('empty list value yields no entries', () {
      expect(
        encodeAnyToFormEntries(
          <dynamic>[],
          name: 'anyValue',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
    });

    test('empty list value yields no entries when explode is true', () {
      expect(
        encodeAnyToFormEntries(
          <dynamic>[],
          name: 'anyValue',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
    });

    test('populated list value yields a single joined entry', () {
      expect(
        encodeAnyToFormEntries(
          <dynamic>['a', 'b', 'c'],
          name: 'anyValue',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'anyValue', value: 'a,b,c')],
      );
    });

    test('scalar value yields a single entry', () {
      expect(
        encodeAnyToFormEntries(
          'hello',
          name: 'anyValue',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const [(name: 'anyValue', value: 'hello')],
      );
    });

    test('empty map value yields no entries regardless of encoding flags', () {
      expect(
        encodeAnyToFormEntries(
          <String, dynamic>{},
          name: 'anyValue',
          explode: false,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
      expect(
        encodeAnyToFormEntries(
          <String, dynamic>{},
          name: 'anyValue',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
      expect(
        encodeAnyToFormEntries(
          <String, dynamic>{},
          name: 'anyValue',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
      expect(
        encodeAnyToFormEntries(
          <String, dynamic>{},
          name: 'anyValue',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        const <ParameterEntry>[],
      );
    });
  });

  group('encodeAnyToDeepObjectParts', () {
    test('returns one entry per nested scalar', () {
      const value = {
        'city': 'Berlin',
        'owner': {'name': 'Alice'},
        'lines': [
          {'street': 'Street 1'},
          {'street': 'Street 2'},
        ],
      };

      expect(encodeAnyToDeepObjectParts(value, 'address'), [
        (name: 'address[city]', value: 'Berlin'),
        (name: 'address[owner][name]', value: 'Alice'),
        (name: 'address[lines][0][street]', value: 'Street 1'),
        (name: 'address[lines][1][street]', value: 'Street 2'),
      ]);
    });

    test('uses the index for the items of a list', () {
      expect(encodeAnyToDeepObjectParts(const ['a', 'b'], 'tags'), [
        (name: 'tags[0]', value: 'a'),
        (name: 'tags[1]', value: 'b'),
      ]);
    });

    test('converts numbers, booleans and dates to text', () {
      final value = {'age': 30, 'active': true, 'day': Date(2026, 1, 2)};

      expect(encodeAnyToDeepObjectParts(value, 'profile'), [
        (name: 'profile[age]', value: '30'),
        (name: 'profile[active]', value: 'true'),
        (name: 'profile[day]', value: '2026-01-02'),
      ]);
    });

    test('keeps special characters in names and values', () {
      const value = {
        'k&x': {'ü/%20': 'Grüße a/b%20'},
      };

      expect(encodeAnyToDeepObjectParts(value, 'a&b'), [
        (name: 'a&b[k&x][ü/%20]', value: 'Grüße a/b%20'),
      ]);
    });

    test('leaves out null properties', () {
      const value = {'city': null, 'zip': '10115'};

      expect(encodeAnyToDeepObjectParts(value, 'address'), [
        (name: 'address[zip]', value: '10115'),
      ]);
    });

    test('sends a null list item as an empty string', () {
      expect(encodeAnyToDeepObjectParts(const ['a', null, 'c'], 'tags'), [
        (name: 'tags[0]', value: 'a'),
        (name: 'tags[1]', value: ''),
        (name: 'tags[2]', value: 'c'),
      ]);
    });

    test('leaves out empty nested lists and objects', () {
      const value = {
        'city': 'Berlin',
        'lines': <String>[],
        'owner': <String, Object?>{},
      };

      expect(encodeAnyToDeepObjectParts(value, 'address'), [
        (name: 'address[city]', value: 'Berlin'),
      ]);
    });

    test('returns no entries for an empty list', () {
      expect(encodeAnyToDeepObjectParts(const <String>[], 'tags'), isEmpty);
    });

    test('returns no entries for null', () {
      expect(encodeAnyToDeepObjectParts(null, 'tags'), isEmpty);
    });

    test('rejects a scalar', () {
      expect(
        () => encodeAnyToDeepObjectParts('a', 'tags'),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  group('encodeAnyToDeepObject', () {
    group('ParameterEncodable', () {
      test('encodes ParameterEncodable instance', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        final result = encodeAnyToDeepObject(
          model,
          'obj',
          explode: true,
          allowEmpty: false,
        );
        expect(result, hasLength(2));
        expect(result[0], (name: 'obj[name]', value: 'test'));
        expect(result[1], (name: 'obj[value]', value: '42'));
      });

      test('forwards allowReserved to ParameterEncodable.toDeepObject', () {
        const model = QueryComponentAwareEncodable('value');
        final result = encodeAnyToDeepObject(
          model,
          'obj',
          explode: true,
          allowEmpty: true,
          allowReserved: true,
        );
        expect(result, [(name: 'obj[k]', value: 'value!reserved')]);
      });
    });

    group('Map<String, String>', () {
      test('encodes a simple map with paramName prefix', () {
        final result = encodeAnyToDeepObject(
          {'color': 'red', 'size': 'large'},
          'filter',
          explode: true,
          allowEmpty: true,
        );

        expect(result, hasLength(2));
        expect(result, contains((name: 'filter[color]', value: 'red')));
        expect(result, contains((name: 'filter[size]', value: 'large')));
      });

      test('URL-encodes keys with special characters', () {
        final result = encodeAnyToDeepObject(
          {'first name': 'John', 'email@address': 'test'},
          'params',
          explode: true,
          allowEmpty: true,
        );

        expect(result, hasLength(2));
        expect(result, contains((name: 'params[first%20name]', value: 'John')));
        expect(
          result,
          contains((name: 'params[email%40address]', value: 'test')),
        );
      });

      test('URL-encodes values with special characters', () {
        final result = encodeAnyToDeepObject(
          {
            'name': 'John Doe',
            'email': 'test@example.com',
            'url': 'https://example.com/path?query=value',
          },
          'params',
          explode: true,
          allowEmpty: true,
        );

        expect(result, hasLength(3));
        expect(result, contains((name: 'params[name]', value: 'John%20Doe')));
        expect(
          result,
          contains((name: 'params[email]', value: 'test%40example.com')),
        );
        expect(
          result,
          contains((
            name: 'params[url]',
            value: 'https%3A%2F%2Fexample.com%2Fpath%3Fquery%3Dvalue',
          )),
        );
      });

      test('handles unicode characters', () {
        final result = encodeAnyToDeepObject(
          {'name': 'José', 'city': 'São Paulo'},
          'person',
          explode: true,
          allowEmpty: true,
        );

        expect(result, hasLength(2));
        expect(result, contains((name: 'person[name]', value: 'Jos%C3%A9')));
        expect(
          result,
          contains((name: 'person[city]', value: 'S%C3%A3o%20Paulo')),
        );
      });

      test('handles emoji in values', () {
        final result = encodeAnyToDeepObject(
          {'message': 'Hello 😀'},
          'data',
          explode: true,
          allowEmpty: true,
        );

        expect(result, [
          (name: 'data[message]', value: 'Hello%20%F0%9F%98%80'),
        ]);
      });

      test('handles empty map when allowEmpty=true', () {
        final result = encodeAnyToDeepObject(
          <String, String>{},
          'filter',
          explode: true,
          allowEmpty: true,
        );

        expect(result, isEmpty);
      });

      test('handles keys with square brackets', () {
        final result = encodeAnyToDeepObject(
          {'key[0]': 'value'},
          'params',
          explode: true,
          allowEmpty: true,
        );

        expect(result, [(name: 'params[key%5B0%5D]', value: 'value')]);
      });

      test('handles keys with equals signs', () {
        final result = encodeAnyToDeepObject(
          {'key=name': 'value'},
          'params',
          explode: true,
          allowEmpty: true,
        );

        expect(result, [(name: 'params[key%3Dname]', value: 'value')]);
      });

      test('handles keys with ampersands', () {
        final result = encodeAnyToDeepObject(
          {'key&name': 'value'},
          'params',
          explode: true,
          allowEmpty: true,
        );

        expect(result, [(name: 'params[key%26name]', value: 'value')]);
      });
    });

    group('nested values', () {
      test('encodes nested maps and lists', () {
        final result = encodeAnyToDeepObject(
          <String, Object?>{
            'status': 'open',
            'owner': {'team': 'x'},
            'tags': ['a', 'b'],
          },
          'filter',
          explode: true,
          allowEmpty: false,
        );

        expect(result, [
          (name: 'filter[status]', value: 'open'),
          (name: 'filter[owner][team]', value: 'x'),
          (name: 'filter[tags][0]', value: 'a'),
          (name: 'filter[tags][1]', value: 'b'),
        ]);
      });

      test('encodes a list as the parameter itself', () {
        final result = encodeAnyToDeepObject(
          ['owner', 'balance'],
          'expand',
          explode: true,
          allowEmpty: false,
        );

        expect(result, [
          (name: 'expand[0]', value: 'owner'),
          (name: 'expand[1]', value: 'balance'),
        ]);
      });

      test('encodes dates inside a map', () {
        final result = encodeAnyToDeepObject(
          <String, Object?>{'at': DateTime.utc(2026, 1, 2)},
          'filter',
          explode: true,
          allowEmpty: false,
        );

        expect(result, [
          (name: 'filter[at]', value: '2026-01-02T00%3A00%3A00.000Z'),
        ]);
      });

      test('throws for an empty list when allowEmpty=false', () {
        expect(
          () => encodeAnyToDeepObject(
            <Object?>[],
            'expand',
            explode: true,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for a nested map when explode=false', () {
        expect(
          () => encodeAnyToDeepObject(
            <String, Object?>{
              'owner': {'team': 'x'},
            },
            'filter',
            explode: false,
            allowEmpty: false,
          ),
          throwsA(
            isA<EncodingException>().having(
              (error) => error.message,
              'message',
              'deepObject style requires explode=true',
            ),
          ),
        );
      });
    });

    group('null handling', () {
      test('encodes null with allowEmpty=true', () {
        expect(
          encodeAnyToDeepObject(null, 'obj', explode: true, allowEmpty: true),
          isEmpty,
        );
      });

      test('throws for null with allowEmpty=false', () {
        expect(
          () => encodeAnyToDeepObject(
            null,
            'obj',
            explode: true,
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('unsupported types', () {
      test('throws for primitive types (String)', () {
        expect(
          () => encodeAnyToDeepObject(
            'hello',
            'obj',
            explode: true,
            allowEmpty: false,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for primitive types (int)', () {
        expect(
          () => encodeAnyToDeepObject(
            42,
            'obj',
            explode: true,
            allowEmpty: false,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for unsupported object type', () {
        expect(
          () => encodeAnyToDeepObject(
            Object(),
            'obj',
            explode: true,
            allowEmpty: false,
          ),
          throwsA(isA<EncodingException>()),
        );
      });
    });

    group('allowReserved', () {
      test('honors allowReserved for Map values, keys stay encoded', () {
        final result = encodeAnyToDeepObject(
          {'a&b': 'c&d:e'},
          'p',
          explode: true,
          allowEmpty: true,
          allowReserved: true,
        );

        expect(result, [(name: 'p[a%26b]', value: 'c%26d:e')]);
      });

      test(
        'default Map value encoding is byte-identical to encodeComponent',
        () {
          const value = 'a&b=c+d:e';
          expect(
            encodeAnyToDeepObject(
              {'q': value},
              'p',
              explode: true,
              allowEmpty: true,
            ),
            [(name: 'p[q]', value: Uri.encodeComponent(value))],
          );
        },
      );
    });
  });

  group('encodeAnyToPipeDelimited', () {
    group('ParameterEncodable', () {
      test('delegates to the value toPipeDelimited', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        final result = encodeAnyToPipeDelimited(
          model,
          'obj',
          allowEmpty: false,
        );
        expect(result, [(name: 'obj', value: 'name|test|value|42')]);
      });

      test('forwards allowReserved to the value toPipeDelimited', () {
        const model = QueryComponentAwareEncodable('value');
        final result = encodeAnyToPipeDelimited(
          model,
          'obj',
          allowEmpty: true,
          allowReserved: true,
        );
        expect(result, [(name: 'obj', value: 'value!reserved')]);
      });
    });

    group('Map<String, String>', () {
      test('flattens a map into a single pipe-joined entry', () {
        final result = encodeAnyToPipeDelimited(
          {'color': 'red', 'size': 'large'},
          'filter',
          allowEmpty: true,
        );
        expect(result, [(name: 'filter', value: 'color|red|size|large')]);
      });

      test('omits an empty map when allowEmpty=true', () {
        final result = encodeAnyToPipeDelimited(
          <String, String>{},
          'filter',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });
    });

    group('List<dynamic>', () {
      test('joins string elements with a literal pipe', () {
        final result = encodeAnyToPipeDelimited(
          ['blue', 'black', 'brown'],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: 'blue|black|brown')]);
      });

      test('joins numeric elements with a literal pipe', () {
        final result = encodeAnyToPipeDelimited(
          [1, 2, 3],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: '1|2|3')]);
      });

      test('uri-encodes elements while keeping the pipe delimiter literal', () {
        final result = encodeAnyToPipeDelimited(
          ['a b', 'c'],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: 'a%20b|c')]);
      });

      test('omits an empty list when allowEmpty=true', () {
        final result = encodeAnyToPipeDelimited(
          <dynamic>[],
          'p',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an empty list when allowEmpty=false', () {
        expect(
          () => encodeAnyToPipeDelimited(<dynamic>[], 'p', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for a nested list element', () {
        expect(
          () => encodeAnyToPipeDelimited(
            [
              [1, 2],
            ],
            'p',
            allowEmpty: true,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('preserves leading, middle, and trailing null slots', () {
        final result = encodeAnyToPipeDelimited(
          [null, 'a', null, 'b', null],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: '|a||b|')]);
      });

      test('preserves an empty-string item', () {
        final result = encodeAnyToPipeDelimited(
          ['', 'blue'],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: '|blue')]);
      });

      test('preserves an all-null list when allowEmpty=true', () {
        final result = encodeAnyToPipeDelimited([null], 'p', allowEmpty: true);
        expect(result, [(name: 'p', value: '')]);
      });

      test('throws for a null item among non-empty values', () {
        expect(
          () => encodeAnyToPipeDelimited(
            ['a', null, 'b'],
            'p',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for an all-null list when allowEmpty=false', () {
        expect(
          () => encodeAnyToPipeDelimited([null], 'p', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('Map<String, dynamic>', () {
      test('flattens numeric values into a pipe-joined entry', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{'R': 100, 'G': 200, 'B': 150},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'R|100|G|200|B|150')]);
      });

      test('uri-encodes values while keeping the pipe delimiter literal', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{'note': 'a b'},
          'q',
          allowEmpty: true,
        );
        expect(result, [(name: 'q', value: 'note|a%20b')]);
      });

      test('omits an empty map when allowEmpty=true', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{},
          'color',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an empty map when allowEmpty=false', () {
        expect(
          () => encodeAnyToPipeDelimited(
            <String, dynamic>{},
            'color',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for a nested list value', () {
        expect(
          () => encodeAnyToPipeDelimited(
            <String, dynamic>{
              'x': [1, 2],
            },
            'color',
            allowEmpty: true,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('omits a null member while keeping the rest', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{'R': null, 'G': 200},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'G|200')]);
      });

      test('preserves an empty-string member', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{'x': ''},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'x|')]);
      });

      test('omits an all-null map when allowEmpty=true', () {
        final result = encodeAnyToPipeDelimited(
          <String, dynamic>{'R': null},
          'color',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an all-null map when allowEmpty=false', () {
        expect(
          () => encodeAnyToPipeDelimited(
            <String, dynamic>{'R': null},
            'color',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('null handling', () {
      test('encodes null as empty when allowEmpty=true', () {
        expect(
          encodeAnyToPipeDelimited(null, 'obj', allowEmpty: true),
          isEmpty,
        );
      });

      test('throws for null when allowEmpty=false', () {
        expect(
          () => encodeAnyToPipeDelimited(null, 'obj', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('unsupported types', () {
      test('throws for a String value', () {
        expect(
          () => encodeAnyToPipeDelimited('hello', 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for an int value', () {
        expect(
          () => encodeAnyToPipeDelimited(42, 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for an unsupported object type', () {
        expect(
          () => encodeAnyToPipeDelimited(Object(), 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });

  group('encodeAnyToSpaceDelimited', () {
    group('ParameterEncodable', () {
      test('delegates to the value toSpaceDelimited', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        final result = encodeAnyToSpaceDelimited(
          model,
          'obj',
          allowEmpty: false,
        );
        expect(result, [(name: 'obj', value: 'name%20test%20value%2042')]);
      });

      test('forwards allowReserved to the value toSpaceDelimited', () {
        const model = QueryComponentAwareEncodable('value');
        final result = encodeAnyToSpaceDelimited(
          model,
          'obj',
          allowEmpty: true,
          allowReserved: true,
        );
        expect(result, [(name: 'obj', value: 'value!reserved')]);
      });
    });

    group('Map<String, String>', () {
      test('flattens a map into a single %20-joined entry', () {
        final result = encodeAnyToSpaceDelimited(
          {'color': 'red', 'size': 'large'},
          'filter',
          allowEmpty: true,
        );
        expect(result, [(name: 'filter', value: 'color%20red%20size%20large')]);
      });

      test('omits an empty map when allowEmpty=true', () {
        final result = encodeAnyToSpaceDelimited(
          <String, String>{},
          'filter',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });
    });

    group('List<dynamic>', () {
      test('joins string elements with a pre-escaped %20', () {
        final result = encodeAnyToSpaceDelimited(
          ['blue', 'black', 'brown'],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: 'blue%20black%20brown')]);
      });

      test('omits an empty list when allowEmpty=true', () {
        final result = encodeAnyToSpaceDelimited(
          <dynamic>[],
          'p',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an empty list when allowEmpty=false', () {
        expect(
          () => encodeAnyToSpaceDelimited(<dynamic>[], 'p', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for a nested list element', () {
        expect(
          () => encodeAnyToSpaceDelimited(
            [
              [1, 2],
            ],
            'p',
            allowEmpty: true,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('preserves leading, middle, and trailing null slots', () {
        final result = encodeAnyToSpaceDelimited(
          [null, 'a', null, 'b', null],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: '%20a%20%20b%20')]);
      });

      test('preserves an empty-string item', () {
        final result = encodeAnyToSpaceDelimited(
          ['', 'blue'],
          'p',
          allowEmpty: true,
        );
        expect(result, [(name: 'p', value: '%20blue')]);
      });

      test('preserves an all-null list when allowEmpty=true', () {
        final result = encodeAnyToSpaceDelimited([null], 'p', allowEmpty: true);
        expect(result, [(name: 'p', value: '')]);
      });

      test('throws for a null item among non-empty values', () {
        expect(
          () => encodeAnyToSpaceDelimited(
            ['a', null, 'b'],
            'p',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for an all-null list when allowEmpty=false', () {
        expect(
          () => encodeAnyToSpaceDelimited([null], 'p', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('Map<String, dynamic>', () {
      test('flattens numeric values into a %20-joined entry', () {
        final result = encodeAnyToSpaceDelimited(
          <String, dynamic>{'R': 100, 'G': 200, 'B': 150},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'R%20100%20G%20200%20B%20150')]);
      });

      test('omits an empty map when allowEmpty=true', () {
        final result = encodeAnyToSpaceDelimited(
          <String, dynamic>{},
          'color',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an empty map when allowEmpty=false', () {
        expect(
          () => encodeAnyToSpaceDelimited(
            <String, dynamic>{},
            'color',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });

      test('throws for a nested map value', () {
        expect(
          () => encodeAnyToSpaceDelimited(
            <String, dynamic>{
              'x': <String, dynamic>{'y': 1},
            },
            'color',
            allowEmpty: true,
          ),
          throwsA(isA<EncodingException>()),
        );
      });

      test('omits a null member while keeping the rest', () {
        final result = encodeAnyToSpaceDelimited(
          <String, dynamic>{'R': null, 'G': 200},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'G%20200')]);
      });

      test('preserves an empty-string member', () {
        final result = encodeAnyToSpaceDelimited(
          <String, dynamic>{'x': ''},
          'color',
          allowEmpty: true,
        );
        expect(result, [(name: 'color', value: 'x%20')]);
      });

      test('omits an all-null map when allowEmpty=true', () {
        final result = encodeAnyToSpaceDelimited(
          <String, dynamic>{'R': null},
          'color',
          allowEmpty: true,
        );
        expect(result, isEmpty);
      });

      test('throws for an all-null map when allowEmpty=false', () {
        expect(
          () => encodeAnyToSpaceDelimited(
            <String, dynamic>{'R': null},
            'color',
            allowEmpty: false,
          ),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('null handling', () {
      test('encodes null as empty when allowEmpty=true', () {
        expect(
          encodeAnyToSpaceDelimited(null, 'obj', allowEmpty: true),
          isEmpty,
        );
      });

      test('throws for null when allowEmpty=false', () {
        expect(
          () => encodeAnyToSpaceDelimited(null, 'obj', allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('unsupported types', () {
      test('throws for a String value', () {
        expect(
          () => encodeAnyToSpaceDelimited('hello', 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for an int value', () {
        expect(
          () => encodeAnyToSpaceDelimited(42, 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for an unsupported object type', () {
        expect(
          () => encodeAnyToSpaceDelimited(Object(), 'obj', allowEmpty: false),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });

  group('encodeAnyToText', () {
    test('returns a string without quotes', () {
      expect(encodeAnyToText('order-17'), 'order-17');
    });

    test('returns a date-time as ISO 8601 without quotes', () {
      expect(
        encodeAnyToText(DateTime.utc(2027, 1, 2)),
        '2027-01-02T00:00:00.000Z',
      );
    });

    test('returns a number as text', () {
      expect(encodeAnyToText(5), '5');
    });

    test('returns an object as JSON', () {
      expect(encodeAnyToText({'env': 'prod'}), '{"env":"prod"}');
    });

    test('returns a list as JSON', () {
      expect(encodeAnyToText(['a', 1]), '["a",1]');
    });

    test('returns null as JSON', () {
      expect(encodeAnyToText(null), 'null');
    });

    test('rejects an unsupported type', () {
      expect(
        () => encodeAnyToText(Object()),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  group('encodeAnyToJson', () {
    group('JsonEncodable', () {
      test('encodes JsonEncodable instance', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        expect(encodeAnyToJson(model), {'name': 'test', 'value': 42});
      });
    });

    group('JSON primitives pass-through', () {
      test('passes through null', () {
        expect(encodeAnyToJson(null), isNull);
      });

      test('passes through String', () {
        expect(encodeAnyToJson('hello'), 'hello');
      });

      test('passes through int', () {
        expect(encodeAnyToJson(42), 42);
      });

      test('passes through double', () {
        expect(encodeAnyToJson(3.14), 3.14);
      });

      test('passes through bool', () {
        expect(encodeAnyToJson(true), true);
        expect(encodeAnyToJson(false), false);
      });
    });

    group('DateTime', () {
      test('converts DateTime to ISO8601 string', () {
        final dt = DateTime.utc(2024, 1, 15, 10, 30);
        expect(encodeAnyToJson(dt), '2024-01-15T10:30:00.000Z');
      });
    });

    group('recursive encoding', () {
      test('recursively encodes List', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        final list = [1, 'hello', model];
        expect(encodeAnyToJson(list), [
          1,
          'hello',
          {'name': 'test', 'value': 42},
        ]);
      });

      test('recursively encodes nested Lists', () {
        final nested = [
          [1, 2],
          [3, 4],
        ];
        expect(encodeAnyToJson(nested), [
          [1, 2],
          [3, 4],
        ]);
      });

      test('recursively encodes Map', () {
        const model = TestEncodableModel(name: 'test', value: 42);
        final map = {'num': 1, 'str': 'hello', 'obj': model};
        expect(encodeAnyToJson(map), {
          'num': 1,
          'str': 'hello',
          'obj': {'name': 'test', 'value': 42},
        });
      });

      test('recursively encodes nested Maps', () {
        final nested = {
          'outer': {'inner': 'value'},
        };
        expect(encodeAnyToJson(nested), {
          'outer': {'inner': 'value'},
        });
      });

      test('recursively encodes mixed nested structures', () {
        const model = TestEncodableModel(name: 'nested', value: 99);
        final complex = {
          'items': [
            {'id': 1},
            model,
          ],
          'metadata': {'count': 2},
        };
        expect(encodeAnyToJson(complex), {
          'items': [
            {'id': 1},
            {'name': 'nested', 'value': 99},
          ],
          'metadata': {'count': 2},
        });
      });

      test('handles DateTime in nested structures', () {
        final dt = DateTime.utc(2024, 1, 15, 10, 30);
        final map = {
          'timestamp': dt,
          'items': [dt],
        };
        expect(encodeAnyToJson(map), {
          'timestamp': '2024-01-15T10:30:00.000Z',
          'items': ['2024-01-15T10:30:00.000Z'],
        });
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToJson(Object()),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for unsupported type in List', () {
        expect(
          () => encodeAnyToJson([Object()]),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for unsupported type in Map value', () {
        expect(
          () => encodeAnyToJson({'key': Object()}),
          throwsA(isA<EncodingException>()),
        );
      });
    });

    group('map key validation', () {
      test('throws EncodingException for map with non-string keys', () {
        expect(
          () => encodeAnyToJson({1: 'a'}),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws EncodingException for nested map with non-string keys', () {
        expect(
          () => encodeAnyToJson({
            'outer': {2: 'b'},
          }),
          throwsA(isA<EncodingException>()),
        );
      });

      test(
        'throws EncodingException for non-string keys in a map inside a list',
        () {
          expect(
            () => encodeAnyToJson([
              {true: 'c'},
            ]),
            throwsA(isA<EncodingException>()),
          );
        },
      );
    });
  });

  group('encodeAnyToUri', () {
    group('UriEncodable', () {
      test('encodes simple enum value', () {
        expect(
          encodeAnyToUri(
            TestUriEncodableEnum.value1,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'one',
        );
      });

      test('encodes enum value with special characters', () {
        expect(
          encodeAnyToUri(
            TestUriEncodableEnum.valueWithSpace,
            allowEmpty: true,
            textEncoding: utf8,
          ),
          'has%20space',
        );
      });

      test('encodes with useQueryComponent=true', () {
        expect(
          encodeAnyToUri(
            TestUriEncodableEnum.valueWithSpace,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'has+space',
        );
      });

      test('forwards allowReserved to UriEncodable.uriEncode', () {
        expect(
          encodeAnyToUri(
            TestUriEncodableEnum.value1,
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'one!reserved',
        );
      });
    });

    group('String', () {
      test('encodes simple string', () {
        expect(
          encodeAnyToUri('hello', allowEmpty: true, textEncoding: utf8),
          'hello',
        );
      });

      test('encodes string with spaces', () {
        expect(
          encodeAnyToUri('hello world', allowEmpty: true, textEncoding: utf8),
          'hello%20world',
        );
      });

      test('encodes special characters', () {
        expect(
          encodeAnyToUri('hello & world', allowEmpty: true, textEncoding: utf8),
          'hello%20%26%20world',
        );
      });

      test('encodes empty string with allowEmpty=true', () {
        expect(encodeAnyToUri('', allowEmpty: true, textEncoding: utf8), '');
      });

      test('encodes empty string as empty with allowEmpty=false', () {
        expect(encodeAnyToUri('', allowEmpty: false, textEncoding: utf8), '');
      });

      test('uses query component encoding when requested', () {
        expect(
          encodeAnyToUri(
            'hello world',
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          'hello+world',
        );
      });

      test('keeps reserved chars literal and encodes delimiters under '
          'allowReserved', () {
        expect(
          encodeAnyToUri(
            'a/b:c&d=e+f',
            allowEmpty: true,
            allowReserved: true,
            textEncoding: utf8,
          ),
          'a/b:c%26d%3De%2Bf',
        );
      });
    });

    group('int', () {
      test('encodes positive int', () {
        expect(encodeAnyToUri(42, allowEmpty: true, textEncoding: utf8), '42');
      });

      test('encodes zero', () {
        expect(encodeAnyToUri(0, allowEmpty: true, textEncoding: utf8), '0');
      });

      test('encodes negative int', () {
        expect(
          encodeAnyToUri(-42, allowEmpty: true, textEncoding: utf8),
          '-42',
        );
      });
    });

    group('double', () {
      test('encodes positive double', () {
        expect(
          encodeAnyToUri(3.14, allowEmpty: true, textEncoding: utf8),
          '3.14',
        );
      });

      test('encodes negative double', () {
        expect(
          encodeAnyToUri(-3.14, allowEmpty: true, textEncoding: utf8),
          '-3.14',
        );
      });
    });

    group('bool', () {
      test('encodes true', () {
        expect(
          encodeAnyToUri(true, allowEmpty: true, textEncoding: utf8),
          'true',
        );
      });

      test('encodes false', () {
        expect(
          encodeAnyToUri(false, allowEmpty: true, textEncoding: utf8),
          'false',
        );
      });
    });

    group('DateTime', () {
      test('encodes UTC DateTime', () {
        final dt = DateTime.utc(2024, 1, 15, 10, 30);
        expect(
          encodeAnyToUri(dt, allowEmpty: true, textEncoding: utf8),
          '2024-01-15T10%3A30%3A00.000Z',
        );
      });

      test('encodes with query component', () {
        final dt = DateTime.utc(2024, 1, 15, 10, 30);
        expect(
          encodeAnyToUri(
            dt,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          ),
          '2024-01-15T10%3A30%3A00.000Z',
        );
      });
    });

    group('Uri', () {
      test('encodes Uri', () {
        final uri = Uri.parse('https://example.com/path?query=value');
        expect(
          encodeAnyToUri(uri, allowEmpty: true, textEncoding: utf8),
          'https%3A%2F%2Fexample.com%2Fpath%3Fquery%3Dvalue',
        );
      });
    });

    group('BigDecimal', () {
      test('encodes BigDecimal', () {
        final bd = BigDecimal.parse('123.456');
        expect(
          encodeAnyToUri(bd, allowEmpty: true, textEncoding: utf8),
          '123.456',
        );
      });
    });

    group('null', () {
      test('returns empty string with allowEmpty=true', () {
        expect(encodeAnyToUri(null, allowEmpty: true, textEncoding: utf8), '');
      });

      test('throws with allowEmpty=false', () {
        expect(
          () => encodeAnyToUri(null, allowEmpty: false, textEncoding: utf8),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyToUri(Object(), allowEmpty: true, textEncoding: utf8),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for List (not directly supported)', () {
        expect(
          () =>
              encodeAnyToUri(['a', 'b'], allowEmpty: true, textEncoding: utf8),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });

  group('encodeAnyValueToString', () {
    group('String', () {
      test('returns string as-is', () {
        expect(encodeAnyValueToString('hello', allowEmpty: true), 'hello');
      });

      test('returns empty string', () {
        expect(encodeAnyValueToString('', allowEmpty: true), '');
      });
    });

    group('int', () {
      test('converts int to string', () {
        expect(encodeAnyValueToString(42, allowEmpty: true), '42');
      });

      test('converts negative int', () {
        expect(encodeAnyValueToString(-7, allowEmpty: true), '-7');
      });
    });

    group('double', () {
      test('converts double to string', () {
        expect(encodeAnyValueToString(3.14, allowEmpty: true), '3.14');
      });
    });

    group('bool', () {
      test('converts true', () {
        expect(encodeAnyValueToString(true, allowEmpty: true), 'true');
      });

      test('converts false', () {
        expect(encodeAnyValueToString(false, allowEmpty: true), 'false');
      });
    });

    group('DateTime', () {
      test('converts DateTime to ISO8601 with timezone', () {
        final dt = DateTime.utc(2024, 1, 15, 10, 30);
        expect(
          encodeAnyValueToString(dt, allowEmpty: true),
          '2024-01-15T10:30:00.000Z',
        );
      });
    });

    group('Date', () {
      test('converts Date to string', () {
        final date = Date(2024, 1, 15);
        expect(encodeAnyValueToString(date, allowEmpty: true), '2024-01-15');
      });
    });

    group('Uri', () {
      test('converts Uri to string', () {
        final uri = Uri.parse('https://example.com');
        expect(
          encodeAnyValueToString(uri, allowEmpty: true),
          'https://example.com',
        );
      });
    });

    group('BigDecimal', () {
      test('converts BigDecimal to string', () {
        final bd = BigDecimal.parse('123.456');
        expect(encodeAnyValueToString(bd, allowEmpty: true), '123.456');
      });
    });

    group('null handling', () {
      test('returns empty string for null with allowEmpty=true', () {
        expect(encodeAnyValueToString(null, allowEmpty: true), '');
      });

      test('throws EmptyValueException for null with allowEmpty=false', () {
        expect(
          () => encodeAnyValueToString(null, allowEmpty: false),
          throwsA(isA<EmptyValueException>()),
        );
      });
    });

    group('unsupported types', () {
      test('throws for unsupported type', () {
        expect(
          () => encodeAnyValueToString(Object(), allowEmpty: true),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for List', () {
        expect(
          () => encodeAnyValueToString([1, 2, 3], allowEmpty: true),
          throwsA(isA<EncodingException>()),
        );
      });

      test('throws for Map', () {
        expect(
          () => encodeAnyValueToString({'a': 'b'}, allowEmpty: true),
          throwsA(isA<EncodingException>()),
        );
      });
    });
  });
}
