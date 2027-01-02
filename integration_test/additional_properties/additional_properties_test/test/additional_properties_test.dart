// Test file uses many map literals passed to fromJson/constructors.
// ignore_for_file: prefer_const_literals_to_create_immutables

import 'dart:convert';

import 'package:additional_properties_api/additional_properties_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  // -------------------------------------------------------------------
  // 1. Pure maps (typedefs)
  // -------------------------------------------------------------------

  group('StringMap (pure map typedef)', () {
    test('is a typedef for Map<String, String>', () {
      const map = <String, String>{'a': 'hello', 'b': 'world'};
      expect(map, isA<StringMap>());
      expect(map['a'], 'hello');
    });
  });

  group('IntegerMap (pure map typedef)', () {
    test('is a typedef for Map<String, int>', () {
      const map = <String, int>{'count': 1, 'total': 42};
      expect(map, isA<IntegerMap>());
      expect(map['count'], 1);
    });
  });

  group('UntypedMap (pure map typedef)', () {
    test('is a typedef for Map<String, Object?>', () {
      const map = <String, Object?>{'key': 'value', 'num': 42, 'nil': null};
      expect(map, isA<UntypedMap>());
    });
  });

  group('ObjectValueMap (pure map typedef)', () {
    test('is a typedef for Map<String, Address>', () {
      final map = <String, Address>{
        'home': const Address(street: '123 Main', city: 'Springfield'),
      };
      expect(map, isA<ObjectValueMap>());
    });
  });

  group('NestedMap (pure map typedef)', () {
    test('is a typedef for Map<String, Map<String, String>>', () {
      const map = <String, Map<String, String>>{
        'section': {'key': 'value'},
      };
      expect(map, isA<NestedMap>());
    });
  });

  group('NumberMap (pure map typedef)', () {
    test('is a typedef for Map<String, num>', () {
      const map = <String, num>{'score': 9.5, 'count': 3};
      expect(map, isA<NumberMap>());
      expect(map['score'], 9.5);
    });
  });

  group('BooleanMap (pure map typedef)', () {
    test('is a typedef for Map<String, bool>', () {
      const map = <String, bool>{'active': true, 'deleted': false};
      expect(map, isA<BooleanMap>());
      expect(map['active'], isTrue);
    });
  });

  group('ArrayValueMap (pure map typedef)', () {
    test('is a typedef for Map<String, List<String>>', () {
      const map = <String, List<String>>{
        'tags': ['a', 'b'],
        'roles': ['admin'],
      };
      expect(map, isA<ArrayValueMap>());
      expect(map['tags'], ['a', 'b']);
    });
  });

  group('EnumValueMap (pure map typedef)', () {
    test('is a typedef for Map<String, EnumValueMapModel>', () {
      const map = <String, EnumValueMapModel>{
        'priority': EnumValueMapModel.high,
        'severity': EnumValueMapModel.low,
      };
      expect(map, isA<EnumValueMap>());
      expect(map['priority'], EnumValueMapModel.high);
    });

    test('enum values are correct', () {
      expect(EnumValueMapModel.values, hasLength(3));
      expect(
        EnumValueMapModel.values.map((e) => e.toJson()),
        containsAll(['low', 'medium', 'high']),
      );
    });
  });

  // -------------------------------------------------------------------
  // 2. additionalProperties: false (no-op)
  // -------------------------------------------------------------------

  group('StrictObject (additionalProperties: false)', () {
    test('has no map field', () {
      const obj = StrictObject(id: 1, name: 'test');
      expect(obj.id, 1);
      expect(obj.name, 'test');
      // No additionalProperties field exists — verified by compilation.
    });

    test('json roundtrip', () {
      const obj = StrictObject(id: 1, name: 'test');
      final json = obj.toJson();
      final decoded = StrictObject.fromJson(json);
      expect(decoded, obj);
    });
  });

  // -------------------------------------------------------------------
  // 3. Mixed: named properties + additionalProperties: true
  // -------------------------------------------------------------------

  group('MixedUntyped', () {
    test('constructor with additional properties', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: <String, Object?>{'extra': 'value', 'count': 42},
      );
      expect(obj.id, 1);
      expect(obj.name, 'test');
      expect(obj.additionalProperties, {'extra': 'value', 'count': 42});
    });

    test('defaults to empty map', () {
      const obj = MixedUntyped(id: 1, name: 'test');
      expect(obj.additionalProperties, isEmpty);
    });

    test('toJson spreads additional properties', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'extra': 'value'},
      );
      expect(obj.toJson(), {'id': 1, 'name': 'test', 'extra': 'value'});
    });

    test('fromJson collects unknown keys', () {
      final obj = MixedUntyped.fromJson({
        'id': 1,
        'name': 'test',
        'extra': 'value',
        'count': 42,
      });
      expect(obj.id, 1);
      expect(obj.name, 'test');
      expect(obj.additionalProperties, {'extra': 'value', 'count': 42});
    });

    test('json roundtrip preserves additional properties', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'extra': 'hello'},
      );
      final json = obj.toJson();
      final decoded = MixedUntyped.fromJson(json);
      expect(decoded, obj);
    });

    test('json roundtrip with no additional properties', () {
      const obj = MixedUntyped(id: 1, name: 'test');
      final json = obj.toJson();
      final decoded = MixedUntyped.fromJson(json);
      expect(decoded, obj);
    });

    test('equality considers additional properties', () {
      const a = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      const b = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      const c = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'other'},
      );
      expect(a, b);
      expect(a, isNot(c));
    });

    test('hashCode considers additional properties', () {
      const a = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      const b = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      expect(a.hashCode, b.hashCode);
    });

    test('copyWith preserves additional properties', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      final copy = obj.copyWith(name: 'updated');
      expect(copy.name, 'updated');
      expect(copy.additionalProperties, {'k': 'v'});
    });

    test('copyWith can replace additional properties', () {
      const obj = MixedUntyped(
        id: 1,
        name: 'test',
        additionalProperties: {'k': 'v'},
      );
      final copy = obj.copyWith(additionalProperties: {'new': 'value'});
      expect(copy.additionalProperties, {'new': 'value'});
    });
  });

  // -------------------------------------------------------------------
  // 4. Mixed: named properties + typed additionalProperties
  // -------------------------------------------------------------------

  group('MixedTypedString', () {
    test('toJson spreads typed string AP', () {
      const obj = MixedTypedString(
        id: 1,
        label: 'test',
        additionalProperties: {'tag': 'important'},
      );
      expect(obj.toJson(), {'id': 1, 'label': 'test', 'tag': 'important'});
    });

    test('fromJson decodes typed string AP', () {
      final obj = MixedTypedString.fromJson({
        'id': 1,
        'label': 'test',
        'tag': 'important',
        'category': 'docs',
      });
      expect(obj.additionalProperties, {
        'tag': 'important',
        'category': 'docs',
      });
    });

    test('json roundtrip', () {
      const obj = MixedTypedString(id: 1, additionalProperties: {'x': 'y'});
      final json = obj.toJson();
      final decoded = MixedTypedString.fromJson(json);
      expect(decoded, obj);
    });

    test('fromSimple captures string AP', () {
      final obj = MixedTypedString.fromSimple(
        'id=1,label=hi,extra=val',
        explode: true,
      );
      expect(obj.id, 1);
      expect(obj.label, 'hi');
      expect(obj.additionalProperties, {'extra': 'val'});
    });

    test('fromForm captures string AP', () {
      final obj = MixedTypedString.fromForm(
        'id=1&label=hi&extra=val',
        explode: true,
      );
      expect(obj.id, 1);
      expect(obj.label, 'hi');
      expect(obj.additionalProperties, {'extra': 'val'});
    });
  });

  // -------------------------------------------------------------------
  // 5. Mixed: named properties + complex ($ref) additionalProperties
  // -------------------------------------------------------------------

  group('MixedTypedObject', () {
    test('toJson encodes complex AP values via toJson', () {
      const obj = MixedTypedObject(
        primaryAddress: Address(street: '1 Main', city: 'NYC'),
        additionalProperties: {'work': Address(street: '2 Office', city: 'LA')},
      );
      final json = obj.toJson()! as Map<String, Object?>;
      expect(json['primaryAddress'], {'street': '1 Main', 'city': 'NYC'});
      expect(json['work'], {'street': '2 Office', 'city': 'LA'});
    });

    test('fromJson decodes complex AP values', () {
      final obj = MixedTypedObject.fromJson({
        'primaryAddress': {'street': '1 Main', 'city': 'NYC'},
        'work': {'street': '2 Office', 'city': 'LA'},
      });
      expect(
        obj.additionalProperties['work'],
        const Address(street: '2 Office', city: 'LA'),
      );
    });

    test('json roundtrip', () {
      const obj = MixedTypedObject(
        primaryAddress: Address(street: '1 Main', city: 'NYC'),
        additionalProperties: {'work': Address(street: '2 Office', city: 'LA')},
      );
      final json = obj.toJson();
      final decoded = MixedTypedObject.fromJson(json);
      expect(decoded, obj);
    });
  });

  // -------------------------------------------------------------------
  // 6. Field name collision
  // -------------------------------------------------------------------

  group('CollisionModel', () {
    test('property named additionalProperties coexists with AP map', () {
      const obj = CollisionModel(
        additionalProperties: 'prop-value',
        name: 'test',
        additionalProperties2: {'extra': 42},
      );
      // The named property
      expect(obj.additionalProperties, 'prop-value');
      // The generated AP map field
      expect(obj.additionalProperties2, {'extra': 42});
    });

    test('toJson includes both', () {
      const obj = CollisionModel(
        additionalProperties: 'prop-value',
        additionalProperties2: {'score': 99},
      );
      expect(obj.toJson(), {'additionalProperties': 'prop-value', 'score': 99});
    });

    test('fromJson separates named vs additional', () {
      final obj = CollisionModel.fromJson({
        'additionalProperties': 'prop-value',
        'name': 'test',
        'score': 99,
      });
      expect(obj.additionalProperties, 'prop-value');
      expect(obj.name, 'test');
      expect(obj.additionalProperties2, {'score': 99});
    });

    test('json roundtrip', () {
      const obj = CollisionModel(
        additionalProperties: 'prop-value',
        additionalProperties2: {'score': 99},
      );
      final json = obj.toJson();
      final decoded = CollisionModel.fromJson(json);
      expect(decoded, obj);
    });
  });

  // -------------------------------------------------------------------
  // 7. AllOf with additionalProperties
  // -------------------------------------------------------------------

  group('ExtendedPerson (allOf + AP)', () {
    test('fromJson collects the keys of all members and unknown keys', () {
      final obj = ExtendedPerson.fromJson({
        'firstName': 'John',
        'lastName': 'Doe',
        'email': 'john@example.com',
        'nickname': 'JD',
      });
      expect(obj.extendedPersonModel.additionalProperties, {
        'firstName': 'John',
        'lastName': 'Doe',
        'email': 'john@example.com',
        'nickname': 'JD',
      });
    });

    test('toJson includes additional properties', () {
      final obj = ExtendedPerson.fromJson({
        'firstName': 'John',
        'lastName': 'Doe',
        'email': 'john@example.com',
        'nickname': 'JD',
      });
      final json = obj.toJson()! as Map<String, Object?>;
      expect(json['nickname'], 'JD');
      expect(json['firstName'], 'John');
    });

    test('toJson sends a changed value from the member', () {
      final obj = ExtendedPerson.fromJson({
        'firstName': 'John',
        'lastName': 'Doe',
      });

      final changed = obj.copyWith(
        person: const Person(firstName: 'Jane', lastName: 'Doe'),
      );

      expect(changed.toJson(), {'firstName': 'Jane', 'lastName': 'Doe'});
    });

    test('toSimple sends a changed value from the member', () {
      final obj = ExtendedPerson.fromJson({
        'firstName': 'John',
        'lastName': 'Doe',
      });

      final changed = obj.copyWith(
        person: const Person(firstName: 'Jane', lastName: 'Doe'),
      );

      expect(
        changed.toSimple(explode: true, allowEmpty: true),
        'firstName=Jane,lastName=Doe',
      );
    });
  });

  group('ExtendedProfile (object in a member and AP)', () {
    const json = {
      'label': 'main',
      'details': {'name': 'Ada', 'note': 'old', 'level': 3},
      'other': {'level': 4},
    };

    test('fromJson keeps the fields that only additionalProperties has', () {
      final profile = ExtendedProfile.fromJson(json);

      expect(profile.profile.details, const Details(name: 'Ada', note: 'old'));
      expect(profile.extendedProfileModel.label, 'main');
      expect(profile.extendedProfileModel.additionalProperties, {
        'details': const ExtraDetails(level: 3, note: 'old'),
        'other': const ExtraDetails(level: 4),
      });
    });

    test('toJson sends the fields of both objects', () {
      expect(ExtendedProfile.fromJson(json).toJson(), json);
    });

    test('toJson prefers the value of the member', () {
      final profile = ExtendedProfile.fromJson(json);

      final changed = profile.copyWith(
        profile: const Profile(
          details: Details(name: 'Bob', note: 'new'),
        ),
      );

      expect(changed.toJson(), {
        'label': 'main',
        'details': {'name': 'Bob', 'note': 'new', 'level': 3},
        'other': {'level': 4},
      });
    });

    test('toJson does not send a property that was cleared in the member', () {
      final profile = ExtendedProfile.fromJson(json);

      final cleared = profile.copyWith(profile: const Profile());

      expect(cleared.toJson(), {
        'label': 'main',
        'other': {'level': 4},
      });
    });

    test('fromJson accepts a missing property of the member', () {
      final profile = ExtendedProfile.fromJson(const {'label': 'main'});

      expect(profile.profile.details, isNull);
      expect(profile.extendedProfileModel.additionalProperties, isEmpty);
    });
  });

  // -------------------------------------------------------------------
  // 8. Nested: property whose type has AP
  // -------------------------------------------------------------------

  group('Config (nested AP types)', () {
    test('json roundtrip with nested AP types', () {
      const config = Config(
        settings: MixedUntyped(
          id: 1,
          name: 'app',
          additionalProperties: {'debug': 'true'},
        ),
        metadata: {'version': '1.0', 'env': 'prod'},
      );
      final json = config.toJson();
      final decoded = Config.fromJson(json);
      expect(decoded, config);
    });
  });

  // -------------------------------------------------------------------
  // 9. Bug: List<Uri> fromJson
  //    Generated code uses decodeJsonList<Uri>() which calls
  //    whereType<Uri>() on String elements. Since JSON arrays contain
  //    strings (not Uri objects), this always fails.
  // -------------------------------------------------------------------

  group('UriListHolder (List<Uri> JSON roundtrip)', () {
    test('toJson encodes Uri list as string list', () {
      final obj = UriListHolder(
        links: [
          Uri.parse('https://example.com'),
          Uri.parse('https://dart.dev/guides'),
        ],
      );
      expect(obj.toJson(), {
        'links': ['https://example.com', 'https://dart.dev/guides'],
      });
    });

    test('fromJson decodes string list back to Uri list', () {
      final obj = UriListHolder.fromJson({
        'links': ['https://example.com', 'https://dart.dev/guides'],
      });
      expect(obj.links, [
        Uri.parse('https://example.com'),
        Uri.parse('https://dart.dev/guides'),
      ]);
    });

    test('json roundtrip', () {
      final obj = UriListHolder(
        links: [
          Uri.parse('https://example.com'),
          Uri.parse('https://dart.dev/guides'),
        ],
      );
      final json = obj.toJson();
      final decoded = UriListHolder.fromJson(json);
      expect(decoded, obj);
    });
  });

  // -------------------------------------------------------------------
  // 10. Bug: List<Map<String, Address>> fromJson
  //     Generated code uses decodeJsonList<Map<String, Address>>()
  //     which fails because JSON maps are Map<String, dynamic>, not
  //     Map<String, Address>. Inner values are never decoded.
  // -------------------------------------------------------------------

  group('AddressMapListHolder (List<Map<String, Address>> JSON roundtrip)', () {
    test('toJson encodes list of address maps', () {
      const obj = AddressMapListHolder(
        departments: [
          {'main': Address(street: '1 Main', city: 'NYC')},
          {'branch': Address(street: '2 Oak', city: 'LA')},
        ],
      );
      expect(obj.toJson(), {
        'departments': [
          {
            'main': {'street': '1 Main', 'city': 'NYC'},
          },
          {
            'branch': {'street': '2 Oak', 'city': 'LA'},
          },
        ],
      });
    });

    test('fromJson decodes list of address maps', () {
      final obj = AddressMapListHolder.fromJson({
        'departments': [
          {
            'main': {'street': '1 Main', 'city': 'NYC'},
          },
          {
            'branch': {'street': '2 Oak', 'city': 'LA'},
          },
        ],
      });
      expect(obj.departments, hasLength(2));
      expect(
        obj.departments[0]['main'],
        const Address(street: '1 Main', city: 'NYC'),
      );
      expect(
        obj.departments[1]['branch'],
        const Address(street: '2 Oak', city: 'LA'),
      );
    });

    test('json roundtrip', () {
      const obj = AddressMapListHolder(
        departments: [
          {'main': Address(street: '1 Main', city: 'NYC')},
        ],
      );
      final json = obj.toJson();
      final decoded = AddressMapListHolder.fromJson(json);
      expect(decoded, obj);
    });
  });

  test('parameterProperties sends an empty value for null in a list of untyped '
      'items', () {
    const obj = MixedUntypedListAp(
      id: 1,
      additionalProperties: {
        'extra': [null, 2, 'a', true],
      },
    );

    final properties = obj.parameterProperties();
    expect((properties['extra']! as ArrayPropertyValue).values, [
      '',
      '2',
      'a',
      'true',
    ]);
  });

  // -------------------------------------------------------------------
  // 11. Runtime errors: invalid encodings
  // -------------------------------------------------------------------

  group('MixedComplexAp - runtime encoding errors', () {
    test('toJson works (JSON encoding always valid)', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(obj.toJson, returnsNormally);
    });

    test('parameterProperties throws when AP is non-empty', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(
        () => obj.parameterProperties(),
        throwsA(isA<EncodingException>()),
      );
    });

    test('parameterProperties succeeds when AP is empty', () {
      const obj = MixedComplexAp(id: 1);
      expect(() => obj.parameterProperties(), returnsNormally);
    });

    test('toSimple throws when AP is non-empty', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(
        () => obj.toSimple(explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toForm throws when AP is non-empty', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(
        () => obj.toForm(
          'p',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toLabel throws when AP is non-empty', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(
        () => obj.toLabel(explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toMatrix throws when AP is non-empty', () {
      const obj = MixedComplexAp(
        id: 1,
        additionalProperties: {'home': Address(street: '1 Main', city: 'NYC')},
      );
      expect(
        () => obj.toMatrix('p', explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  group('ClassWithMapProperty - runtime encoding errors', () {
    test('toJson works', () {
      const obj = ClassWithMapProperty(id: 1, metadata: {'key': 'value'});
      expect(obj.toJson, returnsNormally);
    });

    test('parameterProperties throws (complex property)', () {
      const obj = ClassWithMapProperty(id: 1, metadata: {'key': 'value'});
      expect(
        () => obj.parameterProperties(),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toSimple throws (complex property)', () {
      const obj = ClassWithMapProperty(id: 1, metadata: {'key': 'value'});
      expect(
        () => obj.toSimple(explode: true, allowEmpty: true),
        throwsA(isA<EncodingException>()),
      );
    });

    test('toForm throws (complex property)', () {
      const obj = ClassWithMapProperty(id: 1, metadata: {'key': 'value'});
      expect(
        () => obj.toForm(
          'p',
          explode: true,
          allowEmpty: true,
          textEncoding: utf8,
        ),
        throwsA(isA<EncodingException>()),
      );
    });
  });

  // -------------------------------------------------------------------
  // 10. MixedNullableValues: nullable AP value type
  // -------------------------------------------------------------------

  group('MixedNullableValues (nullable string AP values)', () {
    test('fromJson decodes null AP values without throwing', () {
      // The schema declares additionalProperties:
      //   {type: string, nullable: true}
      // so fromJson must accept null values in AP entries and not throw.
      // This test guards against regressions where the generated code
      // used a non-nullable string decoder and threw InvalidTypeException.
      final obj = MixedNullableValues.fromJson({
        'name': 'test',
        'extra': null,
        'tag': 'ok',
      });
      expect(obj.name, 'test');
      expect(obj.additionalProperties['extra'], isNull);
      expect(obj.additionalProperties['tag'], 'ok');
    });

    test('fromJson with only null AP values', () {
      // All AP values are null — must not throw.
      final obj = MixedNullableValues.fromJson({
        'name': 'test',
        'a': null,
        'b': null,
      });
      expect(obj.additionalProperties['a'], isNull);
      expect(obj.additionalProperties['b'], isNull);
    });

    test('fromJson with no AP entries', () {
      final obj = MixedNullableValues.fromJson({'name': 'test'});
      expect(obj.additionalProperties, isEmpty);
    });
  });
}
