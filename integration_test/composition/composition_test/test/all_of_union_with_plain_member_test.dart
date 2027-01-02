import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('allOf of a string-or-object oneOf and a map', () {
    test('round-trips an object', () {
      final value = AllOfUnionWithMap.fromJson(const {
        'region': 'eu',
        'tier': 'gold',
      });

      expect(value.currentEncodingShape, EncodingShape.complex);
      expect(value.toJson(), {'region': 'eu', 'tier': 'gold'});
    });

    test('rejects a string next to the map', () {
      const value = AllOfUnionWithMap(
        regionChoice: RegionChoiceString('eu'),
        map: {'tier': 'gold'},
      );

      expect(value.currentEncodingShape, EncodingShape.mixed);
      expect(value.toJson, throwsA(isA<EncodingException>()));
    });
  });

  group('allOf of a string-or-object oneOf and a nullable map', () {
    test('encodes a string when the map is null', () {
      const value = AllOfUnionWithNullableMap(
        regionChoice: RegionChoiceString('eu'),
        nullableTextMap: null,
      );

      expect(value.currentEncodingShape, EncodingShape.simple);
      expect(value.toJson(), 'eu');
    });

    test('rejects a string when the map is set', () {
      const value = AllOfUnionWithNullableMap(
        regionChoice: RegionChoiceString('eu'),
        nullableTextMap: {'tier': 'gold'},
      );

      expect(value.currentEncodingShape, EncodingShape.mixed);
      expect(value.toJson, throwsA(isA<EncodingException>()));
    });
  });

  group('allOf of a string-or-list oneOf and a list', () {
    test('round-trips a list', () {
      final value = AllOfUnionWithList.fromJson(const ['blue', 'black']);

      expect(value.toJson(), ['blue', 'black']);
    });

    test('encodes a list as a simple parameter', () {
      final value = AllOfUnionWithList.fromJson(const ['blue', 'black']);

      expect(value.currentEncodingShape, EncodingShape.complex);
      expect(value.toSimple(explode: false, allowEmpty: true), 'blue,black');
    });

    test('rejects a string next to the list', () {
      final value = AllOfUnionWithList(
        allOfUnionTags: AllOfUnionTags.fromJson('blue'),
        list: const ['blue'],
      );

      expect(value.currentEncodingShape, EncodingShape.mixed);
      expect(
        () => value.toSimple(explode: false, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
      expect(value.toJson, throwsA(isA<EncodingException>()));
    });
  });

  group('allOf of a string-or-object oneOf and a string', () {
    test('round-trips a string', () {
      final value = AllOfUnionWithString.fromJson('eu');

      expect(value.currentEncodingShape, EncodingShape.simple);
      expect(value.toJson(), 'eu');
    });

    test('rejects an object next to the string', () {
      const value = AllOfUnionWithString(
        regionChoice: RegionChoiceClass(RegionChoiceModel(region: 'eu')),
        string: 'eu',
      );

      expect(value.currentEncodingShape, EncodingShape.mixed);
      expect(value.toJson, throwsA(isA<EncodingException>()));
    });
  });

  test('allOf of a string-or-object oneOf and an integer encodes a number as a '
      'simple parameter', () {
    const value = AllOfUnionWithInteger(
      regionChoice: RegionChoiceString('5'),
      int: 5,
    );

    expect(value.currentEncodingShape, EncodingShape.simple);
    expect(value.toSimple(explode: false, allowEmpty: true), '5');
  });
}
