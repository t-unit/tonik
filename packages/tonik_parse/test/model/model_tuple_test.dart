import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  Map<String, dynamic> spec(Map<String, dynamic> schemas) => {
    'openapi': '3.1.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {'schemas': schemas},
  };

  TupleModel tupleNamed(ApiDocument api, String name) =>
      api.models.whereType<TupleModel>().firstWhere((m) => m.name == name);

  Matcher element({
    required Matcher model,
    required bool isNullable,
    required bool isRequired,
  }) => isA<TupleElement>()
      .having((e) => e.model, 'model', model)
      .having((e) => e.isNullable, 'isNullable', isNullable)
      .having((e) => e.isRequired, 'isRequired', isRequired);

  group('named tuple', () {
    test('prefixItems with minItems covering every position', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 2,
            'maxItems': 2,
          },
        }),
      );

      final model = tupleNamed(api, 'Pair');
      expect(model.elements, [
        element(
          model: isA<IntegerModel>(),
          isNullable: false,
          isRequired: true,
        ),
        element(model: isA<StringModel>(), isNullable: false, isRequired: true),
      ]);
      expect(model.rest, isNull);
      expect(model.isRestNullable, isFalse);
      expect(model.rejectsExtraItems, isFalse);
      expect(model.isNullable, isFalse);
      expect(model.isReadOnly, isFalse);
      expect(model.isWriteOnly, isFalse);
      expect(model.nameOverride, isNull);
      expect(api.models.whereType<ListModel>(), isEmpty);
    });

    test('without minItems every position is optional', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
          },
        }),
      );

      expect(tupleNamed(api, 'Pair').elements, [
        element(
          model: isA<IntegerModel>(),
          isNullable: false,
          isRequired: false,
        ),
        element(
          model: isA<StringModel>(),
          isNullable: false,
          isRequired: false,
        ),
      ]);
    });

    test('positions past minItems are optional', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 1,
          },
        }),
      );

      expect(tupleNamed(api, 'Pair').elements, [
        element(
          model: isA<IntegerModel>(),
          isNullable: false,
          isRequired: true,
        ),
        element(
          model: isA<StringModel>(),
          isNullable: false,
          isRequired: false,
        ),
      ]);
    });

    test('items schema becomes the rest model', () {
      final api = Importer().import(
        spec({
          'Measurement': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 2,
            'items': {'type': 'number'},
          },
        }),
      );

      final model = tupleNamed(api, 'Measurement');
      expect(model.elements, hasLength(2));
      expect(model.rest, isA<NumberModel>());
      expect(model.isRestNullable, isFalse);
      expect(model.rejectsExtraItems, isFalse);
    });

    test('nullable items schema marks the rest as nullable', () {
      final api = Importer().import(
        spec({
          'Measurement': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
            ],
            'minItems': 1,
            'items': {
              'type': ['number', 'null'],
            },
          },
        }),
      );

      final model = tupleNamed(api, 'Measurement');
      expect(model.rest, isA<NumberModel>());
      expect(model.isRestNullable, isTrue);
    });

    test('items false rejects extra items and has no rest', () {
      final api = Importer().import(
        spec({
          'Closed': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 2,
            'items': false,
          },
        }),
      );

      final model = tupleNamed(api, 'Closed');
      expect(model.elements, hasLength(2));
      expect(model.rest, isNull);
      expect(model.rejectsExtraItems, isTrue);
    });

    test('nullable element schema marks the position as nullable', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {
                'type': ['string', 'null'],
              },
            ],
            'minItems': 2,
          },
        }),
      );

      expect(tupleNamed(api, 'Pair').elements, [
        element(
          model: isA<IntegerModel>(),
          isNullable: false,
          isRequired: true,
        ),
        element(model: isA<StringModel>(), isNullable: true, isRequired: true),
      ]);
    });

    test('type array with null makes the tuple nullable', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': ['array', 'null'],
            'prefixItems': [
              {'type': 'integer'},
            ],
            'minItems': 1,
          },
        }),
      );

      expect(tupleNamed(api, 'Pair').isNullable, isTrue);
    });

    test('reads readOnly, writeOnly and examples', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 2,
            'readOnly': true,
            'examples': [
              [1, 'a'],
            ],
          },
        }),
      );

      final model = tupleNamed(api, 'Pair');
      expect(model.isReadOnly, isTrue);
      expect(model.isWriteOnly, isFalse);
      expect(model.examples, hasLength(1));
      expect((model.examples.single as DataExample).value, [1, 'a']);
    });

    test('element referencing a named class resolves to that class', () {
      final api = Importer().import(
        spec({
          'User': {
            'type': 'object',
            'properties': {
              'id': {'type': 'integer'},
            },
          },
          'Entry': {
            'type': 'array',
            'prefixItems': [
              {'type': 'string'},
              {r'$ref': '#/components/schemas/User'},
            ],
            'minItems': 2,
          },
        }),
      );

      final user = api.models.whereType<ClassModel>().single;
      final model = tupleNamed(api, 'Entry');
      expect(model.elements[1].model, same(user));
    });

    test('recursive tuple references itself', () {
      final api = Importer().import(
        spec({
          'Node': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {r'$ref': '#/components/schemas/Node'},
            ],
            'minItems': 1,
          },
        }),
      );

      final model = tupleNamed(api, 'Node');
      expect(model.elements[0].model, isA<IntegerModel>());
      expect(model.elements[1].model, same(model));
      expect(model.elements[1].isRequired, isFalse);
      expect(api.models.whereType<TupleModel>(), hasLength(1));
    });

    test('property referencing a named tuple resolves to it', () {
      final api = Importer().import(
        spec({
          'Pair': {
            'type': 'array',
            'prefixItems': [
              {'type': 'integer'},
              {'type': 'string'},
            ],
            'minItems': 2,
          },
          'Holder': {
            'type': 'object',
            'properties': {
              'pair': {r'$ref': '#/components/schemas/Pair'},
            },
          },
        }),
      );

      final pair = tupleNamed(api, 'Pair');
      final holder = api.models.whereType<ClassModel>().single;
      expect(holder.properties.single.model, same(pair));
    });
  });

  group('inline tuple', () {
    test('property with prefixItems becomes an unnamed tuple', () {
      final api = Importer().import(
        spec({
          'Holder': {
            'type': 'object',
            'properties': {
              'pair': {
                'type': 'array',
                'prefixItems': [
                  {'type': 'boolean'},
                  {'type': 'string', 'format': 'date-time'},
                ],
                'minItems': 1,
                'items': {'type': 'integer'},
              },
            },
          },
        }),
      );

      final holder = api.models.whereType<ClassModel>().single;
      final model = holder.properties.single.model;
      expect(model, isA<TupleModel>());
      final tuple = model as TupleModel;
      expect(tuple.name, isNull);
      expect(tuple.elements, [
        element(
          model: isA<BooleanModel>(),
          isNullable: false,
          isRequired: true,
        ),
        element(
          model: isA<DateTimeModel>(),
          isNullable: false,
          isRequired: false,
        ),
      ]);
      expect(tuple.rest, isA<IntegerModel>());
      expect(api.models.whereType<ListModel>(), isEmpty);
    });

    test('array items with prefixItems becomes a list of tuples', () {
      final api = Importer().import(
        spec({
          'Pairs': {
            'type': 'array',
            'items': {
              'type': 'array',
              'prefixItems': [
                {'type': 'integer'},
                {'type': 'string'},
              ],
              'minItems': 2,
              'items': false,
            },
          },
        }),
      );

      final list = api.models.whereType<ListModel>().single;
      expect(list.content, isA<TupleModel>());
      final tuple = list.content as TupleModel;
      expect(tuple.name, isNull);
      expect(tuple.elements, hasLength(2));
      expect(tuple.rejectsExtraItems, isTrue);
    });

    test('tuple inside oneOf is a tuple member', () {
      final api = Importer().import(
        spec({
          'Value': {
            'oneOf': [
              {'type': 'string'},
              {
                'type': 'array',
                'prefixItems': [
                  {'type': 'integer'},
                  {'type': 'integer'},
                ],
                'minItems': 2,
              },
            ],
          },
        }),
      );

      final oneOf = api.models.whereType<OneOfModel>().single;
      final members = oneOf.models.map((m) => m.model).toList();
      expect(members[0], isA<StringModel>());
      expect(members[1], isA<TupleModel>());
    });
  });

  group('typeless prefixItems', () {
    test('named schema with prefixItems and no type is AnyModel', () {
      final api = Importer().import(
        spec({
          'Loose': {
            'prefixItems': [
              {'type': 'integer'},
            ],
          },
        }),
      );

      final alias = api.models.whereType<AliasModel>().single;
      expect(alias.name, 'Loose');
      expect(alias.model, isA<AnyModel>());
      expect(api.models.whereType<TupleModel>(), isEmpty);
    });

    test('inline schema with prefixItems and no type is AnyModel', () {
      final api = Importer().import(
        spec({
          'Holder': {
            'type': 'object',
            'properties': {
              'loose': {
                'prefixItems': [
                  {'type': 'integer'},
                ],
                'items': {'type': 'string'},
              },
            },
          },
        }),
      );

      final holder = api.models.whereType<ClassModel>().single;
      expect(holder.properties.single.model, isA<AnyModel>());
      expect(api.models.whereType<TupleModel>(), isEmpty);
    });
  });

  test('plain array without prefixItems stays a ListModel', () {
    final api = Importer().import(
      spec({
        'Numbers': {
          'type': 'array',
          'items': {'type': 'integer'},
          'minItems': 2,
        },
      }),
    );

    expect(api.models.whereType<ListModel>().single.name, 'Numbers');
    expect(api.models.whereType<TupleModel>(), isEmpty);
  });
}
