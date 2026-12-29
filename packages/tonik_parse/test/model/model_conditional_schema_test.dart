import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

ApiDocument import(Map<String, Object?> schemas) => Importer().import({
  'openapi': '3.1.0',
  'info': {'title': 'Test', 'version': '1.0.0'},
  'paths': <String, dynamic>{},
  'components': {'schemas': schemas},
});

Model importItem(Map<String, Object?> schemas) =>
    import(schemas).models
        .singleWhere((model) => model is NamedModel && model.name == 'Item');

void main() {
  group('fields', () {
    test('come from the schema itself, then and else, in this order', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'required': ['method'],
          'properties': {
            'method': {'type': 'string'},
          },
          'if': {
            'properties': {
              'method': {'const': 'card'},
            },
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'else': {
            'properties': {
              'bankCode': {'type': 'integer'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), [
        'method',
        'cardNumber',
        'bankCode',
      ]);
      expect(model.properties.map((p) => p.isRequired), [true, false, false]);
      expect(model.properties[1].model, isA<StringModel>());
      expect(model.properties[2].model, isA<IntegerModel>());
    });

    test('are added when there is only a then branch', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method', 'cardNumber']);
    });

    test('are added when there is only an else branch', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'if': {
            'required': ['method'],
          },
          'else': {
            'properties': {
              'iban': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method', 'iban']);
    });

    test('stay optional when the branch requires them', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'required': ['cardNumber'],
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'cardNumber');
      expect(model.properties.single.isRequired, isFalse);
    });

    test('are required when the schema itself requires them', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'required': ['cardNumber'],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'cardNumber');
      expect(model.properties.single.isRequired, isTrue);
    });

    test('keep the type of the schema itself over the type of a branch', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'amount': {'type': 'integer'},
          },
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'amount': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'amount');
      expect(model.properties.single.model, isA<IntegerModel>());
    });

    test('are not created for properties that only if declares', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'properties': {
              'method': {'type': 'string'},
            },
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber']);
    });

    test('are not created for then and else without if', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'else': {
            'properties': {
              'iban': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method']);
    });

    test('keep the annotations of the branch property', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {
                'type': ['string', 'null'],
                'description': 'The number on the card.',
                'deprecated': true,
                'writeOnly': true,
                'x-dart-name': 'number',
              },
            },
          },
        },
      }) as ClassModel;

      final property = model.properties.single;
      expect(property.isNullable, isTrue);
      expect(property.description, 'The number on the card.');
      expect(property.isDeprecated, isTrue);
      expect(property.isWriteOnly, isTrue);
      expect(property.nameOverride, 'number');
    });
  });

  group('a default in a branch', () {
    test('is ignored when it is inline', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'currency': {'type': 'string', 'default': 'EUR'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'currency');
      expect(model.properties.single.effectiveDefaultValue, isNull);
    });

    test('is ignored when it comes from a referenced schema', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'currency': {r'$ref': '#/components/schemas/Currency'},
            },
          },
        },
        'Currency': {
          'type': 'string',
          'enum': ['EUR', 'USD'],
          'default': 'EUR',
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'currency');
      expect(model.properties.single.effectiveDefaultValue, isNull);
    });
  });

  group('a branch', () {
    test('can be a reference', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {r'$ref': '#/components/schemas/Card'},
        },
        'Card': {
          'type': 'object',
          'required': ['cardNumber'],
          'properties': {
            'cardNumber': {'type': 'string'},
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'cardNumber');
      expect(model.properties.single.isRequired, isFalse);
    });

    test('can be composed with allOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'allOf': [
              {r'$ref': '#/components/schemas/Card'},
              {
                'properties': {
                  'holder': {'type': 'string'},
                },
              },
            ],
          },
        },
        'Card': {
          'type': 'object',
          'properties': {
            'cardNumber': {'type': 'string'},
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber', 'holder']);
    });

    test('can contain another condition', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['card'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'else': {
            'if': {
              'required': ['bank'],
            },
            'then': {
              'properties': {
                'iban': {'type': 'string'},
              },
            },
            'else': {
              'properties': {
                'voucher': {'type': 'string'},
              },
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), [
        'cardNumber',
        'iban',
        'voucher',
      ]);
    });

    test('ignores its oneOf, anyOf and patternProperties', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
            'oneOf': [
              {
                'properties': {
                  'cvc': {'type': 'string'},
                },
              },
            ],
            'anyOf': [
              {
                'properties': {
                  'pin': {'type': 'string'},
                },
              },
            ],
            'patternProperties': {
              '^x-': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber']);
      expect(model.patternProperties, isEmpty);
    });

    test('can refer back to its own schema', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {r'$ref': '#/components/schemas/Item'},
          'else': {
            'properties': {
              'iban': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['iban']);
    });

    test('can have a property of its own schema', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'parent': {r'$ref': '#/components/schemas/Item'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'parent');
      expect(model.properties.single.model, same(model));
    });

    test('has properties that other schemas can reference', () {
      final model = importItem({
        'Item': {
          r'$ref': '#/components/schemas/Payment/then/properties/cardNumber',
        },
        'Payment': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'integer'},
            },
          },
        },
      }) as AliasModel;

      expect(model.resolved, isA<IntegerModel>());
    });
  });

  group('a property in then and else', () {
    test('is one field when both have the same type', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'type': 'string', 'minLength': 3},
            },
          },
          'else': {
            'properties': {
              'reference': {'type': 'string', 'maxLength': 9},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'reference');
      expect(model.properties.single.model, isA<StringModel>());
    });

    test('is one field when both have the same reference', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'address': {r'$ref': '#/components/schemas/Address'},
            },
          },
          'else': {
            'properties': {
              'address': {r'$ref': '#/components/schemas/Address'},
            },
          },
        },
        'Address': {
          'type': 'object',
          'properties': {
            'city': {'type': 'string'},
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'address');
      expect((model.properties.single.model as ClassModel).name, 'Address');
    });

    test('uses the else type when then has no type', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'minLength': 3},
            },
          },
          'else': {
            'properties': {
              'reference': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.model, isA<StringModel>());
    });

    test('uses the then type when else forbids it', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'type': 'string'},
            },
          },
          'else': {
            'properties': {'reference': false},
          },
        },
      }) as ClassModel;

      expect(model.properties.single.model, isA<StringModel>());
    });

    test('is not a field when both forbid it', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {'reference': false},
          },
          'else': {
            'properties': {'reference': false},
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method']);
    });

    test('is an anyOf when only one of them can be null', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'type': 'string'},
            },
          },
          'else': {
            'properties': {
              'reference': {
                'type': ['string', 'null'],
              },
            },
          },
        },
      }) as ClassModel;

      expect(
        model.properties.single.model,
        isA<AnyOfModel>().having(
          (m) => m.isEffectivelyNullable,
          'isEffectivelyNullable',
          isTrue,
        ),
      );
    });

    test('is one field when a condition in a branch leads back to it', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'child': {
                'if': {
                  'required': ['method'],
                },
                'then': {r'$ref': '#/components/schemas/Item'},
              },
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['child']);
    });

    test('uses the then type when else allows any value', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'type': 'string'},
            },
          },
          'else': {
            'properties': {'reference': true},
          },
        },
      }) as ClassModel;

      expect(model.properties.single.model, isA<StringModel>());
    });

    test('is an anyOf when the types differ', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'reference': {'type': 'string'},
            },
          },
          'else': {
            'properties': {
              'reference': {'type': 'integer'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'reference');
      final anyOf = model.properties.single.model as AnyOfModel;
      expect(anyOf.models.map((m) => m.model), [
        isA<StringModel>(),
        isA<IntegerModel>(),
      ]);
    });

    test('is an anyOf when the formats differ', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'due': {'type': 'string', 'format': 'date'},
            },
          },
          'else': {
            'properties': {
              'due': {'type': 'string', 'format': 'date-time'},
            },
          },
        },
      }) as ClassModel;

      final anyOf = model.properties.single.model as AnyOfModel;
      expect(anyOf.models.map((m) => m.model), [
        isA<DateModel>(),
        isA<DateTimeModel>(),
      ]);
    });
  });

  group('a schema with a condition', () {
    test('is a class when it has no type', () {
      final model = importItem({
        'Item': {
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber']);
    });

    test('stays a map when its branches declare no properties', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'required': ['cardNumber'],
          },
        },
      });

      expect(model, isA<MapModel>());
    });

    test('is a class when it is an inline property', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'payment': {
              'type': 'object',
              'if': {
                'required': ['method'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          },
        },
      }) as ClassModel;

      final payment = model.properties.single.model as ClassModel;
      expect(payment.properties.map((p) => p.name), ['cardNumber']);
    });

    test('keeps its additional properties next to branch fields', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'additionalProperties': {'type': 'integer'},
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber']);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<IntegerModel>());
    });

    test('keeps its branch fields when it can be null', () {
      final model = importItem({
        'Item': {
          'type': ['object', 'null'],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as ClassModel;

      expect(model.isNullable, isTrue);
      expect(model.properties.map((p) => p.name), ['cardNumber']);
    });

    test('keeps its branch fields when it can also be a string', () {
      final model = importItem({
        'Item': {
          'type': ['object', 'string'],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as OneOfModel;

      final object = model.models.first.model as ClassModel;
      expect(object.properties.map((p) => p.name), ['cardNumber']);
      expect(model.models.last.model, isA<StringModel>());
    });

    test(r'keeps its branch fields next to $ref', () {
      final model = importItem({
        'Item': {
          r'$ref': '#/components/schemas/Base',
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      });

      final members = (model.resolved as AllOfModel).models.cast<ClassModel>();
      expect(members.first.name, 'Base');
      expect(members.last.properties.map((p) => p.name), ['cardNumber']);
    });

    test('keeps its branch fields next to allOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {r'$ref': '#/components/schemas/Base'},
          ],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      final members = model.models.cast<ClassModel>();
      expect(members.map((m) => m.properties.single.name), [
        'id',
        'cardNumber',
      ]);
    });

    test('keeps its branch fields next to oneOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'oneOf': [
            {r'$ref': '#/components/schemas/Base'},
          ],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      expect(model.models.first, isA<OneOfModel>());
      final siblings = model.models.last as ClassModel;
      expect(siblings.properties.map((p) => p.name), ['cardNumber']);
    });

    test('keeps its branch fields next to anyOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'anyOf': [
            {r'$ref': '#/components/schemas/Base'},
          ],
          'if': {
            'required': ['method'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      final siblings = model.models.first as ClassModel;
      expect(siblings.properties.map((p) => p.name), ['cardNumber']);
      expect(model.models.last, isA<AnyOfModel>());
    });
  });

  group('conditions in allOf', () {
    test('add their fields to the class itself', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'iban': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), [
        'method',
        'cardNumber',
        'iban',
      ]);
      expect(model.properties.map((p) => p.isRequired), [false, false, false]);
    });

    test('add their fields when the schema has no type', () {
      final model = importItem({
        'Item': {
          'properties': {
            'method': {'type': 'string'},
          },
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method', 'cardNumber']);
    });

    test('are a class when the schema has no properties of its own', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber']);
    });

    test('add no fields when their branches declare no properties', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'required': ['method'],
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'method');
      expect(model.properties.single.isRequired, isFalse);
    });

    test('add their fields after those of a condition next to allOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'if': {
            'required': ['card'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'allOf': [
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'iban': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['cardNumber', 'iban']);
    });

    test('share one field for a property with the same type', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'reference': {'type': 'string'},
                },
              },
            },
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'reference': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'reference');
      expect(model.properties.single.model, isA<StringModel>());
    });

    test('share an anyOf field for a property with different types', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'reference': {'type': 'string'},
                },
              },
            },
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'reference': {'type': 'integer'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'reference');
      final anyOf = model.properties.single.model as AnyOfModel;
      expect(anyOf.models.map((m) => m.model), [
        isA<StringModel>(),
        isA<IntegerModel>(),
      ]);
    });

    test('require the properties that they require outside of a branch', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'allOf': [
            {
              'type': 'object',
              'description': 'Card payments.',
              'required': ['method'],
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['method', 'cardNumber']);
      expect(model.properties.map((p) => p.isRequired), [true, false]);
    });

    test('keep the object type that only they declare', () {
      final model = importItem({
        'Item': {
          'allOf': [
            {
              'type': 'object',
              'if': {
                'required': ['card'],
              },
              'then': {
                'required': ['method'],
              },
            },
          ],
        },
      }) as AllOfModel;

      expect(model.models.single, isA<MapModel>());
    });

    test('keep the scalar type of the schema', () {
      final model = importItem({
        'Item': {
          'type': 'string',
          'allOf': [
            {
              'if': {'minLength': 3},
              'then': {'pattern': '^a'},
            },
          ],
        },
      });

      expect(model.resolved, isA<StringModel>());
    });

    test('can lead back to their own schema', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {r'$ref': '#/components/schemas/Item'},
              'else': {
                'properties': {
                  'parent': {r'$ref': '#/components/schemas/Item'},
                },
              },
            },
          ],
        },
      }) as ClassModel;

      expect(model.properties.single.name, 'parent');
      expect(model.properties.single.model, same(model));
    });

    test('are one class next to a referenced schema', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {r'$ref': '#/components/schemas/Base'},
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'iban': {'type': 'string'},
                },
              },
            },
          ],
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      final members = model.models.cast<ClassModel>();
      expect(members, hasLength(2));
      expect(members.first.name, 'Base');
      expect(members.last.properties.map((p) => p.name), [
        'cardNumber',
        'iban',
      ]);
    });

    test('are one class next to a referenced schema without a type', () {
      final model = importItem({
        'Item': {
          'allOf': [
            {r'$ref': '#/components/schemas/Base'},
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
        'Base': {
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      final members = model.models.cast<ClassModel>();
      expect(members, hasLength(2));
      expect(members.first.name, 'Base');
      expect(members.last.properties.map((p) => p.name), ['cardNumber']);
    });

    test(r'are one class next to $ref', () {
      final model = importItem({
        'Item': {
          r'$ref': '#/components/schemas/Base',
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
            {
              'if': {
                'required': ['bank'],
              },
              'then': {
                'properties': {
                  'iban': {'type': 'string'},
                },
              },
            },
          ],
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      });

      final members = (model.resolved as AllOfModel).models.cast<ClassModel>();
      expect(members, hasLength(2));
      expect(members.first.name, 'Base');
      expect(members.last.properties.map((p) => p.name), [
        'cardNumber',
        'iban',
      ]);
    });

    test('are one class next to oneOf', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'oneOf': [
            {r'$ref': '#/components/schemas/Base'},
          ],
          'allOf': [
            {
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
        'Base': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
        },
      }) as AllOfModel;

      expect(model.models.first, isA<OneOfModel>());
      final siblings = model.models.last as ClassModel;
      expect(siblings.properties.map((p) => p.name), ['cardNumber']);
    });

    test('stay a member of their own when they are referenced', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'properties': {
            'method': {'type': 'string'},
          },
          'allOf': [
            {r'$ref': '#/components/schemas/CardRule'},
          ],
        },
        'CardRule': {
          'if': {
            'required': ['card'],
          },
          'then': {
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      }) as AllOfModel;

      final members = model.models.cast<ClassModel>();
      expect(members.first.name, 'CardRule');
      expect(members.first.properties.map((p) => p.name), ['cardNumber']);
      expect(members.last.properties.map((p) => p.name), ['method']);
    });

    test('stay in their member when it has properties of its own', () {
      final model = importItem({
        'Item': {
          'type': 'object',
          'allOf': [
            {
              'type': 'object',
              'properties': {
                'holder': {'type': 'string'},
              },
              'if': {
                'required': ['card'],
              },
              'then': {
                'properties': {
                  'cardNumber': {'type': 'string'},
                },
              },
            },
          ],
        },
      }) as AllOfModel;

      final member = model.models.single as ClassModel;
      expect(member.properties.map((p) => p.name), ['holder', 'cardNumber']);
    });
  });
}
