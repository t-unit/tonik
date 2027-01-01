import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

ApiDocument _import(Map<String, dynamic> schemas) => Importer().import({
  'openapi': '3.1.0',
  'info': {'title': 'Contacts', 'version': '1.0.0'},
  'paths': <String, dynamic>{},
  'components': {'schemas': schemas},
});

void main() {
  test('anyOf branches take the properties they require from the object', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'required': ['name'],
        'properties': {
          'name': {'type': 'string'},
          'note': {'type': 'string'},
          'email': {'type': 'string'},
          'phone': {'type': 'integer'},
        },
        'anyOf': [
          {
            'required': ['email'],
          },
          {
            'required': ['phone'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    expect(contact.name, 'Contact');

    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.map((p) => (p.name, p.isRequired)), [
      ('name', true),
      ('note', false),
    ]);

    final union = contact.models.whereType<AnyOfModel>().single;
    expect(union.isNullable, isFalse);
    expect(union.models, hasLength(2));

    final email = union.models.first.model as ClassModel;
    expect(email.properties.single.name, 'email');
    expect(email.properties.single.isRequired, isTrue);
    expect(email.properties.single.model, isA<StringModel>());

    final phone = union.models.last.model as ClassModel;
    expect(phone.properties.single.name, 'phone');
    expect(phone.properties.single.isRequired, isTrue);
    expect(phone.properties.single.model, isA<IntegerModel>());
  });

  test('oneOf branches take the properties they require from the object', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'required': ['name'],
        'properties': {
          'name': {'type': 'string'},
          'note': {'type': 'string'},
          'email': {'type': 'string'},
          'phone': {'type': 'integer'},
        },
        'oneOf': [
          {
            'required': ['email'],
          },
          {
            'required': ['phone'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    expect(contact.name, 'Contact');

    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.map((p) => (p.name, p.isRequired)), [
      ('name', true),
      ('note', false),
    ]);

    final union = contact.models.whereType<OneOfModel>().single;
    expect(union.models, hasLength(2));

    final email = union.models.first.model as ClassModel;
    expect(email.properties.single.name, 'email');
    expect(email.properties.single.isRequired, isTrue);
    expect(email.properties.single.model, isA<StringModel>());

    final phone = union.models.last.model as ClassModel;
    expect(phone.properties.single.name, 'phone');
    expect(phone.properties.single.isRequired, isTrue);
    expect(phone.properties.single.model, isA<IntegerModel>());
  });

  test('an inline object moves its properties into the branches', () {
    final api = _import({
      'Holder': {
        'type': 'object',
        'properties': {
          'contact': {
            'type': 'object',
            'properties': {
              'name': {'type': 'string'},
              'email': {'type': 'string'},
            },
            'anyOf': [
              {
                'required': ['email'],
              },
            ],
          },
        },
      },
    });

    final holder = api.models.whereType<ClassModel>().singleWhere(
      (model) => model.name == 'Holder',
    );
    final contact = holder.properties.single.model as AllOfModel;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test('a moved property keeps its annotations', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'email': {
            'type': ['string', 'null'],
            'description': 'Where to write to.',
            'deprecated': true,
            'writeOnly': true,
            'x-dart-name': 'mailAddress',
          },
        },
        'anyOf': [
          {
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.single.model as ClassModel;
    final property = email.properties.single;
    expect(property.isNullable, isTrue);
    expect(property.description, 'Where to write to.');
    expect(property.isDeprecated, isTrue);
    expect(property.isWriteOnly, isTrue);
    expect(property.nameOverride, 'mailAddress');
  });

  test('a default does not stand in for a property that a branch requires', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'language': {'type': 'string', 'default': 'en'},
        },
        'anyOf': [
          {
            'required': ['language'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final union = contact.models.whereType<AnyOfModel>().single;
    final language = union.models.single.model as ClassModel;
    expect(language.properties.single.isRequired, isTrue);
    expect(language.properties.single.effectiveDefaultValue, isNull);
  });

  test('a branch keeps its description', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'description': 'Reached by mail.',
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
    expect(email.description, 'Reached by mail.');
  });

  test('the union replaces the object when every property has moved', () {
    final api = _import({
      'Reviewers': {
        'type': 'object',
        'properties': {
          'users': {'type': 'string'},
          'teams': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['users'],
          },
          {
            'required': ['teams'],
          },
        ],
      },
    });

    final reviewers = api.models.whereType<AnyOfModel>().single;
    expect(reviewers.name, 'Reviewers');
    final users = reviewers.models.first.model as ClassModel;
    expect(users.properties.single.name, 'users');
    final teams = reviewers.models.last.model as ClassModel;
    expect(teams.properties.single.name, 'teams');
  });

  test('a branch has only the properties that it requires', () {
    final api = _import({
      'ProjectItem': {
        'type': 'object',
        'required': ['type'],
        'properties': {
          'type': {'type': 'string'},
          'id': {'type': 'integer'},
          'owner': {'type': 'string'},
          'repo': {'type': 'string'},
          'number': {'type': 'integer'},
        },
        'oneOf': [
          {
            'required': ['id'],
          },
          {
            'required': ['owner', 'repo', 'number'],
          },
        ],
      },
    });

    final item = api.models.whereType<AllOfModel>().single;
    final object = item.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'type');

    final union = item.models.whereType<OneOfModel>().single;
    final byId = union.models.first.model as ClassModel;
    expect(byId.properties.map((p) => (p.name, p.isRequired)), [('id', true)]);
    final byNumber = union.models.last.model as ClassModel;
    expect(byNumber.properties.map((p) => (p.name, p.isRequired)), [
      ('owner', true),
      ('repo', true),
      ('number', true),
    ]);
  });

  test('branches that share a property share its type', () {
    final api = _import({
      'Alert': {
        'type': 'object',
        'properties': {
          'id': {'type': 'integer'},
          'state': {
            'type': 'string',
            'enum': ['open', 'closed'],
          },
          'assignee': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['state', 'assignee'],
          },
          {
            'required': ['state'],
          },
        ],
      },
    });

    final alert = api.models.whereType<AllOfModel>().single;
    final union = alert.models.whereType<AnyOfModel>().single;
    final both = union.models.first.model as ClassModel;
    expect(both.properties.map((p) => (p.name, p.isRequired)), [
      ('state', true),
      ('assignee', true),
    ]);
    final stateOnly = union.models.last.model as ClassModel;
    expect(stateOnly.properties.single.name, 'state');
    expect(
      stateOnly.properties.single.model,
      same(both.properties.first.model),
    );
    expect(api.models.whereType<EnumModel<String>>(), hasLength(1));
  });

  test('a required name that is not declared accepts any value', () {
    final api = _import({
      'Page': {
        'type': 'object',
        'properties': {
          'title': {'type': 'string'},
          'domain': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['domain'],
          },
          {
            'required': ['public'],
          },
        ],
      },
    });

    final page = api.models.whereType<AllOfModel>().single;
    final union = page.models.whereType<AnyOfModel>().single;
    final public = union.models.last.model as ClassModel;
    expect(public.properties.single.name, 'public');
    expect(public.properties.single.isRequired, isTrue);
    expect(public.properties.single.model, isA<AnyModel>());
  });

  test('a union in allOf takes its properties from an inline member', () {
    final api = _import({
      'Route': {
        'type': 'object',
        'allOf': [
          {
            'anyOf': [
              {
                'required': ['breakout'],
              },
              {
                'required': ['priority'],
              },
            ],
          },
          {
            'type': 'object',
            'properties': {
              'label': {'type': 'string'},
              'breakout': {'type': 'boolean'},
              'priority': {'type': 'integer'},
            },
          },
        ],
      },
    });

    final route = api.models.whereType<AllOfModel>().single;
    final union = route.models.first as AnyOfModel;
    final breakout = union.models.first.model as ClassModel;
    expect(breakout.properties.single.name, 'breakout');
    expect(breakout.properties.single.isRequired, isTrue);
    expect(breakout.properties.single.model, isA<BooleanModel>());
    final priority = union.models.last.model as ClassModel;
    expect(priority.properties.single.name, 'priority');
    expect(priority.properties.single.isRequired, isTrue);
    expect(priority.properties.single.model, isA<IntegerModel>());
    final options = route.models.last as ClassModel;
    expect(options.properties.single.name, 'label');
  });

  test('a union in allOf leaves a shared member as it is', () {
    final api = _import({
      'Options': {
        'type': 'object',
        'properties': {
          'breakout': {'type': 'boolean'},
          'priority': {'type': 'integer'},
        },
      },
      'Route': {
        'type': 'object',
        'allOf': [
          {
            'anyOf': [
              {
                'required': ['breakout'],
              },
              {
                'required': ['priority'],
              },
            ],
          },
          {r'$ref': '#/components/schemas/Options'},
        ],
      },
    });

    final route = api.models.whereType<AllOfModel>().single;
    final union = route.models.first as AnyOfModel;
    expect(union.models.first.model, isA<AnyModel>());
    expect(union.models.last.model, isA<AnyModel>());
    final options = route.models.last as ClassModel;
    expect(options.name, 'Options');
    expect(options.properties.map((p) => p.name), ['breakout', 'priority']);
  });

  test('a union in allOf replaces a member that has no other property', () {
    final api = _import({
      'Route': {
        'type': 'object',
        'allOf': [
          {
            'type': 'object',
            'properties': {
              'label': {'type': 'string'},
            },
          },
          {
            'anyOf': [
              {
                'required': ['priority'],
              },
            ],
          },
          {
            'type': 'object',
            'properties': {
              'priority': {'type': 'integer'},
            },
          },
        ],
      },
    });

    final route = api.models.whereType<AllOfModel>().single;
    expect(route.models, hasLength(2));
    final label = route.models.first as ClassModel;
    expect(label.properties.single.name, 'label');
    final union = route.models.last as AnyOfModel;
    final priority = union.models.single.model as ClassModel;
    expect(priority.properties.single.name, 'priority');
  });

  test(r'properties next to $ref move into the branches', () {
    final api = _import({
      'Base': {
        'type': 'object',
        'properties': {
          'id': {'type': 'integer'},
        },
      },
      'Contact': {
        r'$ref': '#/components/schemas/Base',
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models[1] as ClassModel;
    expect(object.properties.single.name, 'name');
    final union = contact.models.last as AnyOfModel;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test(r'branches stay untyped when the $ref target may declare the name', () {
    final api = _import({
      'Base': {
        'type': 'object',
        'properties': {
          'id': {'type': 'integer'},
        },
      },
      'Contact': {
        r'$ref': '#/components/schemas/Base',
        'properties': {
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['email'],
          },
          {
            'required': ['id'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models[1] as ClassModel;
    expect(object.properties.single.name, 'email');
    final union = contact.models.last as AnyOfModel;
    expect(union.models.first.model, isA<AnyModel>());
    expect(union.models.last.model, isA<AnyModel>());
  });

  test('the object keeps what only an ignored anyOf requires', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'oneOf': [
          {
            'required': ['email'],
          },
        ],
        'anyOf': [
          {
            'required': ['name'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    final union = contact.models.whereType<OneOfModel>().single;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test('a normal object branch stays as it is', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['email'],
          },
          {
            'type': 'object',
            'required': ['street'],
            'properties': {
              'street': {'type': 'string'},
              'city': {'type': 'string'},
            },
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.first.model as ClassModel;
    expect(email.properties.single.name, 'email');
    final address = union.models.last.model as ClassModel;
    expect(address.properties.map((p) => (p.name, p.isRequired)), [
      ('street', true),
      ('city', false),
    ]);
  });

  test('the object gives up its properties next to a normal branch', () {
    final api = _import({
      'Issue': {
        'type': 'object',
        'properties': {
          'title': {'type': 'string'},
          'owner': {'type': 'string'},
          'repo': {'type': 'string'},
        },
        'oneOf': [
          {
            'required': ['owner', 'repo'],
          },
          {
            'type': 'object',
            'required': ['topic'],
            'properties': {
              'topic': {'type': 'string'},
            },
          },
        ],
      },
    });

    final issue = api.models.whereType<AllOfModel>().single;
    final object = issue.models.whereType<ClassModel>().single;
    expect(object.properties.map((p) => (p.name, p.isRequired)), [
      ('title', false),
    ]);
    final union = issue.models.whereType<OneOfModel>().single;
    final repository = union.models.first.model as ClassModel;
    expect(repository.properties.map((p) => (p.name, p.isRequired)), [
      ('owner', true),
      ('repo', true),
    ]);
    final topic = union.models.last.model as ClassModel;
    expect(topic.properties.single.name, 'topic');
  });

  test('a property that the object requires stays in the object', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'required': ['name'],
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
          'phone': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['name', 'email'],
          },
          {
            'required': ['phone'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    expect(object.properties.single.isRequired, isTrue);
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.first.model as ClassModel;
    expect(email.properties.single.name, 'email');
    final phone = union.models.last.model as ClassModel;
    expect(phone.properties.single.name, 'phone');
  });

  test('a branch has no properties when the object requires all of them', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'required': ['name'],
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['name'],
          },
          {
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    final union = contact.models.whereType<AnyOfModel>().single;
    final name = union.models.first.model as ClassModel;
    expect(name.properties, isEmpty);
    final email = union.models.last.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test('the object keeps its map of additional properties', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'email': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
        'anyOf': [
          {
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties, isEmpty);
    final policy =
        object.additionalPropertiesPolicy as AllowedAdditionalProperties;
    expect(policy.origin, AdditionalPropertiesOrigin.explicit);
    expect(policy.valueModel, isA<IntegerModel>());
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test('the map of the object leaves out the names of every branch', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
        'anyOf': [
          {
            'required': ['email'],
          },
          {
            'required': ['public'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties.single.name, 'name');
    expect(object.unionKeys, {'email', 'public'});
  });

  test('the object keeps its pattern properties', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'x-mail': {'type': 'string'},
        },
        'patternProperties': {
          '^x-': {'type': 'integer'},
        },
        'anyOf': [
          {
            'required': ['x-mail'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final object = contact.models.whereType<ClassModel>().single;
    expect(object.properties, isEmpty);
    expect(object.patternProperties.single.pattern, '^x-');
    final union = contact.models.whereType<AnyOfModel>().single;
    final mail = union.models.single.model as ClassModel;
    expect(mail.properties.single.name, 'x-mail');
  });

  test('a nullable object stays nullable', () {
    final api = _import({
      'Contact': {
        'type': ['object', 'null'],
        'properties': {
          'name': {'type': 'string'},
          'email': {'type': 'string'},
        },
        'anyOf': [
          {
            'required': ['email'],
          },
        ],
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    expect(contact.isNullable, isTrue);
    final union = contact.models.whereType<AnyOfModel>().single;
    final email = union.models.single.model as ClassModel;
    expect(email.properties.single.name, 'email');
  });

  test('a reference to a moved property still resolves', () {
    final api = _import({
      'Contact': {
        'type': 'object',
        'properties': {
          'name': {'type': 'string'},
          'address': {
            'type': 'object',
            'properties': {
              'street': {'type': 'string'},
            },
          },
        },
        'anyOf': [
          {
            'required': ['address'],
          },
        ],
      },
      'Shipment': {
        'type': 'object',
        'properties': {
          'target': {
            r'$ref': '#/components/schemas/Contact/properties/address',
          },
        },
      },
    });

    final contact = api.models.whereType<AllOfModel>().single;
    final union = contact.models.whereType<AnyOfModel>().single;
    final branch = union.models.single.model as ClassModel;
    final address = branch.properties.single.model as ClassModel;
    expect(address.properties.single.name, 'street');
    final shipment = api.models.whereType<ClassModel>().singleWhere(
      (model) => model.name == 'Shipment',
    );
    expect(shipment.properties.single.model, same(address));
  });
}
