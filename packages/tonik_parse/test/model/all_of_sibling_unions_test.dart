import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  test('allOf imports a sibling oneOf as a member', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'oneOf': [
              {r'$ref': '#/components/schemas/Card'},
              {r'$ref': '#/components/schemas/Bank'},
            ],
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'Bank': {
            'type': 'object',
            'properties': {
              'iban': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    expect(payment.name, 'Payment');
    expect(payment.models, hasLength(2));
    expect(payment.models.whereType<ClassModel>().single.name, 'Order');
    final union = payment.models.whereType<OneOfModel>().single;
    expect(union.name, isNull);
    expect(union.models, hasLength(2));
    expect((union.models.first.model as ClassModel).name, 'Card');
    expect((union.models.last.model as ClassModel).name, 'Bank');
    expect(api.models, contains(union));
  });

  test('allOf imports a sibling anyOf as a member', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'anyOf': [
              {r'$ref': '#/components/schemas/Card'},
              {r'$ref': '#/components/schemas/Bank'},
            ],
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'Bank': {
            'type': 'object',
            'properties': {
              'iban': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    expect(payment.name, 'Payment');
    expect(payment.models, hasLength(2));
    expect(payment.models.whereType<ClassModel>().single.name, 'Order');
    final union = payment.models.whereType<AnyOfModel>().single;
    expect(union.name, isNull);
    expect(union.models, hasLength(2));
    expect((union.models.first.model as ClassModel).name, 'Card');
    expect((union.models.last.model as ClassModel).name, 'Bank');
    expect(api.models, contains(union));
  });

  test('allOf imports sibling oneOf and anyOf as separate members', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'oneOf': [
              {r'$ref': '#/components/schemas/Card'},
            ],
            'anyOf': [
              {r'$ref': '#/components/schemas/Delivery'},
            ],
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
          'Delivery': {
            'type': 'object',
            'properties': {
              'address': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    expect(payment.models, hasLength(3));
    expect(payment.models.whereType<ClassModel>().single.name, 'Order');
    final oneOf = payment.models.whereType<OneOfModel>().single;
    expect((oneOf.models.single.model as ClassModel).name, 'Card');
    final anyOf = payment.models.whereType<AnyOfModel>().single;
    expect((anyOf.models.single.model as ClassModel).name, 'Delivery');
  });

  test('allOf imports a sibling oneOf together with sibling properties', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'type': 'object',
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'oneOf': [
              {r'$ref': '#/components/schemas/Card'},
            ],
            'properties': {
              'note': {'type': 'string'},
            },
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    expect(payment.models, hasLength(3));
    final classes = payment.models.whereType<ClassModel>();
    expect(classes, hasLength(2));
    expect(classes.first.name, 'Order');
    expect(classes.last.name, isNull);
    expect(classes.last.properties.single.name, 'note');
    final union = payment.models.whereType<OneOfModel>().single;
    expect((union.models.single.model as ClassModel).name, 'Card');
  });

  test('a discriminator next to allOf applies to the sibling oneOf', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'oneOf': [
              {r'$ref': '#/components/schemas/Card'},
              {r'$ref': '#/components/schemas/Bank'},
            ],
            'discriminator': {
              'propertyName': 'method',
              'mapping': {
                'card': '#/components/schemas/Card',
                'bank': '#/components/schemas/Bank',
              },
            },
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'required': ['method'],
            'properties': {
              'method': {'type': 'string'},
            },
          },
          'Bank': {
            'type': 'object',
            'required': ['method'],
            'properties': {
              'method': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    final union = payment.models.whereType<OneOfModel>().single;
    expect(union.discriminator, 'method');
    expect(union.models.first.discriminatorValue, 'card');
    expect(union.models.last.discriminatorValue, 'bank');
  });

  test('nullable allOf passes nullability to the sibling oneOf', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Payment': {
            'nullable': true,
            'allOf': [
              {r'$ref': '#/components/schemas/Order'},
            ],
            'oneOf': [
              {r'$ref': '#/components/schemas/Card'},
            ],
          },
          'Order': {
            'type': 'object',
            'nullable': true,
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'nullable': true,
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      },
    });

    final payment = api.models.whereType<AllOfModel>().single;
    expect(payment.isNullable, isTrue);
    final union = payment.models.whereType<OneOfModel>().single;
    expect(union.isNullable, isTrue);
  });

  test('inline allOf imports a sibling oneOf as a member', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Payments', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Invoice': {
            'type': 'object',
            'properties': {
              'payment': {
                'allOf': [
                  {r'$ref': '#/components/schemas/Order'},
                ],
                'oneOf': [
                  {r'$ref': '#/components/schemas/Card'},
                ],
              },
            },
          },
          'Order': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Card': {
            'type': 'object',
            'properties': {
              'cardNumber': {'type': 'string'},
            },
          },
        },
      },
    });

    final invoice = api.models.whereType<ClassModel>().singleWhere(
      (model) => model.name == 'Invoice',
    );
    final payment = invoice.properties.single.model as AllOfModel;
    expect(payment.models, hasLength(2));
    expect(payment.models.whereType<ClassModel>().single.name, 'Order');
    final union = payment.models.whereType<OneOfModel>().single;
    expect((union.models.single.model as ClassModel).name, 'Card');
  });

  test(
    'a sibling oneOf is omitted when a later alternative extends the allOf',
    () {
      final api = Importer().import({
        'openapi': '3.0.3',
        'info': {'title': 'Payments', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'schemas': {
            'Payment': {
              'allOf': [
                {r'$ref': '#/components/schemas/Order'},
              ],
              'oneOf': [
                {r'$ref': '#/components/schemas/Card'},
                {r'$ref': '#/components/schemas/Bank'},
              ],
            },
            'Card': {
              'allOf': [
                {r'$ref': '#/components/schemas/Payment'},
                {
                  'type': 'object',
                  'properties': {
                    'cardNumber': {'type': 'string'},
                  },
                },
              ],
            },
            'Order': {
              'type': 'object',
              'properties': {
                'id': {'type': 'string'},
              },
            },
            'Bank': {
              'type': 'object',
              'properties': {
                'iban': {'type': 'string'},
              },
            },
          },
        },
      });

      final payment = api.models.whereType<AllOfModel>().singleWhere(
        (model) => model.name == 'Payment',
      );
      expect((payment.models.single as ClassModel).name, 'Order');
      final card = api.models.whereType<AllOfModel>().singleWhere(
        (model) => model.name == 'Card',
      );
      expect(card.models, hasLength(2));
      expect(card.models.first, same(payment));
    },
  );

  test(
    'a sibling oneOf is omitted when an earlier alternative extends the allOf',
    () {
      final api = Importer().import({
        'openapi': '3.0.3',
        'info': {'title': 'Payments', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'schemas': {
            'Card': {
              'allOf': [
                {r'$ref': '#/components/schemas/Payment'},
                {
                  'type': 'object',
                  'properties': {
                    'cardNumber': {'type': 'string'},
                  },
                },
              ],
            },
            'Payment': {
              'allOf': [
                {r'$ref': '#/components/schemas/Order'},
              ],
              'oneOf': [
                {r'$ref': '#/components/schemas/Card'},
                {r'$ref': '#/components/schemas/Bank'},
              ],
            },
            'Order': {
              'type': 'object',
              'properties': {
                'id': {'type': 'string'},
              },
            },
            'Bank': {
              'type': 'object',
              'properties': {
                'iban': {'type': 'string'},
              },
            },
          },
        },
      });

      final payment = api.models.whereType<AllOfModel>().singleWhere(
        (model) => model.name == 'Payment',
      );
      expect((payment.models.single as ClassModel).name, 'Order');
      final card = api.models.whereType<AllOfModel>().singleWhere(
        (model) => model.name == 'Card',
      );
      expect(card.models, hasLength(2));
      expect(card.models.first, same(payment));
    },
  );

  test('branches of a sibling union declare the properties they require', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Contacts', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Contact': {
            'allOf': [
              {r'$ref': '#/components/schemas/Details'},
            ],
            'oneOf': [
              {
                'required': ['email'],
              },
              {
                'required': ['age'],
              },
            ],
          },
          'Details': {
            'type': 'object',
            'properties': {
              'email': {'type': 'string'},
              'age': {'type': 'integer'},
            },
          },
        },
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    expect(contact.models, hasLength(2));
    expect((contact.models.first as ClassModel).name, 'Details');
    final union = contact.models.last as OneOfModel;
    final email = union.models.first.model as ClassModel;
    expect(email.properties.single.name, 'email');
    expect(email.properties.single.isRequired, isTrue);
    expect(email.properties.single.model, isA<StringModel>());
    final age = union.models.last.model as ClassModel;
    expect(age.properties.single.name, 'age');
    expect(age.properties.single.isRequired, isTrue);
    expect(age.properties.single.model, isA<IntegerModel>());
  });

  test('a default of an inline allOf member does not stand in for a property '
      'that a sibling union requires', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Contacts', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Contact': {
            'allOf': [
              {
                'type': 'object',
                'properties': {
                  'email': {'type': 'string', 'default': 'none'},
                },
              },
            ],
            'anyOf': [
              {
                'required': ['email'],
              },
            ],
          },
        },
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final details = contact.models.first as ClassModel;
    expect(details.properties.single, isA<BranchProperty>());
  });

  test('a sibling union without declared properties adds no member', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Contacts', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Contact': {
            'allOf': [
              {r'$ref': '#/components/schemas/Details'},
            ],
            'oneOf': [
              {
                'required': ['email'],
              },
              {
                'required': ['phone'],
              },
            ],
          },
          'Details': {'type': 'object'},
        },
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    expect(contact.models, hasLength(1));
  });
}
