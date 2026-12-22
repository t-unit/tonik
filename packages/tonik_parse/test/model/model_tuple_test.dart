import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  ApiDocument import(
    Map<String, Object?> schemas, {
    Map<String, Object?> paths = const {},
  }) => Importer().import({
    'openapi': '3.1.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': paths,
    'components': {'schemas': schemas},
  });

  TupleModel importTuple(Map<String, Object?> schema) =>
      import({'Pair': schema}).models.whereType<TupleModel>().single;

  Matcher isPosition(
    TypeMatcher<Model> model, {
    bool isRequired = true,
    bool isNullable = false,
  }) => isA<TupleElement>()
      .having((e) => e.model, 'model', model)
      .having((e) => e.isRequired, 'isRequired', isRequired)
      .having((e) => e.isNullable, 'isNullable', isNullable);

  const integerAndString = [
    {'type': 'integer'},
    {'type': 'string'},
  ];

  group('positions', () {
    test('are required when minItems covers them', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
        'minItems': 2,
        'maxItems': 2,
      });

      expect(tuple.name, 'Pair');
      expect(tuple.isNullable, isFalse);
      expect(tuple.elements, [
        isPosition(isA<IntegerModel>()),
        isPosition(isA<StringModel>()),
      ]);
      expect(tuple.rest, isNull);
      expect(tuple.rejectsExtraItems, isFalse);
    });

    test('are optional without minItems', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
      });

      expect(tuple.elements, [
        isPosition(isA<IntegerModel>(), isRequired: false),
        isPosition(isA<StringModel>(), isRequired: false),
      ]);
    });

    test('are optional from minItems on', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
        'minItems': 1,
      });

      expect(tuple.elements, [
        isPosition(isA<IntegerModel>()),
        isPosition(isA<StringModel>(), isRequired: false),
      ]);
    });

    test('are nullable when their schema allows null', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': [
          {
            'type': ['array', 'null'],
            'items': {'type': 'string'},
          },
          {'type': 'integer'},
        ],
        'minItems': 2,
      });

      expect(tuple.elements, [
        isPosition(isA<ListModel>(), isNullable: true),
        isPosition(isA<IntegerModel>()),
      ]);
    });
  });

  group('items after the positions', () {
    test('become the rest model when items is a schema', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
        'items': {
          'type': ['number', 'null'],
        },
      });

      expect(tuple.rest, isA<NumberModel>());
      expect(tuple.isRestNullable, isTrue);
      expect(tuple.rejectsExtraItems, isFalse);
    });

    test('are rejected when items is false', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
        'items': false,
      });

      expect(tuple.rest, isNull);
      expect(tuple.rejectsExtraItems, isTrue);
    });

    test('are ignored when items is true', () {
      final tuple = importTuple({
        'type': 'array',
        'prefixItems': integerAndString,
        'items': true,
      });

      expect(tuple.rest, isNull);
      expect(tuple.rejectsExtraItems, isFalse);
    });
  });

  group('schemas that are not tuples', () {
    test('an empty prefixItems keeps the list of items', () {
      final models = import({
        'Tags': {
          'type': 'array',
          'prefixItems': <Object?>[],
          'items': {'type': 'string'},
        },
      }).models;

      expect(models.whereType<TupleModel>(), isEmpty);
      expect(models.whereType<ListModel>().single.content, isA<StringModel>());
    });

    test('prefixItems without a type accepts any value, with and without '
        'items', () {
      final models = import({
        'Bare': {'prefixItems': integerAndString},
        'WithItems': {
          'prefixItems': integerAndString,
          'items': {'type': 'string'},
        },
      }).models;

      expect(models.whereType<TupleModel>(), isEmpty);
      expect(models.whereType<AliasModel>().map((alias) => alias.model), [
        isA<AnyModel>(),
        isA<AnyModel>(),
      ]);
    });
  });

  test('a type array with null makes the tuple nullable', () {
    final tuple = importTuple({
      'type': ['array', 'null'],
      'prefixItems': integerAndString,
      'minItems': 2,
    });

    expect(tuple.isNullable, isTrue);
    expect(tuple.elements, hasLength(2));
  });

  test('a type array with another type keeps the tuple as a oneOf member', () {
    final models = import({
      'PairOrText': {
        'type': ['array', 'string'],
        'prefixItems': integerAndString,
        'minItems': 1,
      },
    }).models;

    final oneOf = models.whereType<OneOfModel>().single;
    expect(oneOf.models.map((member) => member.model), [
      isA<TupleModel>().having((tuple) => tuple.elements, 'elements', [
        isPosition(isA<IntegerModel>()),
        isPosition(isA<StringModel>(), isRequired: false),
      ]),
      isA<StringModel>(),
    ]);
  });

  test('keeps the examples of a tuple schema', () {
    final tuple = importTuple({
      'type': 'array',
      'prefixItems': integerAndString,
      'examples': [
        [1, 'a'],
      ],
    });

    expect(tuple.examples, [
      const DataExample(
        name: null,
        summary: null,
        description: null,
        value: [1, 'a'],
        serializedValue: null,
      ),
    ]);
  });

  group('inline tuples are registered so that they get a typedef', () {
    const inlineTuple = {
      'type': 'array',
      'prefixItems': integerAndString,
      'minItems': 2,
    };

    test('as a property', () {
      final models = import({
        'Place': {
          'type': 'object',
          'properties': {'position': inlineTuple},
        },
      }).models;

      final place = models.whereType<ClassModel>().single;
      final position = place.properties.single.model as TupleModel;
      expect(position.name, isNull);
      expect(models, contains(position));
    });

    test('as a list item, a map value, a position and a rest item', () {
      final models = import({
        'ListOfPairs': {'type': 'array', 'items': inlineTuple},
        'MapOfPairs': {'type': 'object', 'additionalProperties': inlineTuple},
        'Nested': {
          'type': 'array',
          'prefixItems': [inlineTuple],
          'items': inlineTuple,
        },
      }).models;

      final nested = models.whereType<TupleModel>().singleWhere(
        (tuple) => tuple.name == 'Nested',
      );
      final inline = [
        models.whereType<ListModel>().single.content,
        models.whereType<MapModel>().single.valueModel,
        nested.elements.single.model,
        nested.rest,
      ];
      expect(inline, everyElement(isA<TupleModel>()));
      expect(models, containsAll(inline));
    });

    test('as a response body', () {
      final api = import(
        const {},
        paths: {
          '/pair': {
            'get': {
              'operationId': 'getPair',
              'responses': {
                '200': {
                  'description': 'OK',
                  'content': {
                    'application/json': {'schema': inlineTuple},
                  },
                },
              },
            },
          },
        },
      );

      final body = api
          .operations
          .single
          .responses
          .values
          .single
          .resolved
          .bodies
          .single
          .model;
      expect(body, isA<TupleModel>());
      expect(api.models, contains(body));
    });
  });

  group('references', () {
    test('to a named tuple share one model', () {
      final models = import({
        'Route': {
          'type': 'object',
          'properties': {
            'start': {r'$ref': '#/components/schemas/Pair'},
            'end': {r'$ref': '#/components/schemas/Pair'},
          },
        },
        'Pair': {'type': 'array', 'prefixItems': integerAndString},
      }).models;

      final pair = models.whereType<TupleModel>().single;
      final route = models.whereType<ClassModel>().single;
      expect(route.properties.map((property) => property.model), [
        same(pair),
        same(pair),
      ]);
    });

    test('inside prefixItems and items resolve', () {
      final models = import({
        'Entry': {
          'type': 'array',
          'prefixItems': [
            {r'$ref': '#/components/schemas/Pet'},
          ],
          'items': {r'$ref': '#/components/schemas/Pet'},
        },
        'Pet': {
          'type': 'object',
          'properties': {
            'id': {'type': 'integer'},
          },
        },
      }).models;

      final pet = models.whereType<ClassModel>().single;
      final entry = models.whereType<TupleModel>().single;
      expect(entry.elements.single.model, same(pet));
      expect(entry.rest, same(pet));
    });

    test('into a position resolve to the model of that position', () {
      final models = import({
        'Entry': {
          'type': 'array',
          'prefixItems': [
            {
              'type': 'object',
              'properties': {
                'id': {'type': 'integer'},
              },
            },
          ],
        },
        'Owner': {
          'type': 'object',
          'properties': {
            'pet': {r'$ref': '#/components/schemas/Entry/prefixItems/0'},
          },
        },
      }).models;

      final entry = models.whereType<TupleModel>().single;
      final owner = models.whereType<ClassModel>().singleWhere(
        (model) => model.name == 'Owner',
      );
      expect(
        owner.properties.single.model.resolved,
        same(entry.elements.single.model.resolved),
      );
    });

    test('to the tuple itself keep one recursive model', () {
      final models = import({
        'Node': {
          'type': 'array',
          'prefixItems': [
            {'type': 'integer'},
            {
              'type': 'array',
              'items': {r'$ref': '#/components/schemas/Node'},
            },
          ],
        },
      }).models;

      final node = models.whereType<TupleModel>().single;
      final children = node.elements.last.model as ListModel;
      expect(children.content.resolved, same(node));
    });
  });
}
