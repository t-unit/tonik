import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  test('infers discriminator values from const properties of referenced '
      'oneOf and anyOf members', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Dog': {
            'type': 'object',
            'properties': {
              'petType': {'const': 'dog'},
              'bark': {'type': 'boolean'},
            },
          },
          'Cat': {
            'type': 'object',
            'properties': {
              'petType': {'const': 'cat'},
              'meow': {'type': 'string'},
            },
          },
          'PetOne': {
            'oneOf': [
              {r'$ref': '#/components/schemas/Dog'},
              {r'$ref': '#/components/schemas/Cat'},
            ],
            'discriminator': {'propertyName': 'petType'},
          },
          'PetAny': {
            'anyOf': [
              {r'$ref': '#/components/schemas/Dog'},
              {r'$ref': '#/components/schemas/Cat'},
            ],
            'discriminator': {'propertyName': 'petType'},
          },
        },
      },
    });

    final one = api.models.whereType<OneOfModel>().single;
    final any = api.models.whereType<AnyOfModel>().single;
    expect(one.models.map((model) => model.discriminatorValue), ['dog', 'cat']);
    expect(any.models.map((model) => model.discriminatorValue), ['dog', 'cat']);
  });

  test('infers discriminator values from const properties of inline '
      'oneOf and anyOf members', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'PetOne': {
            'oneOf': [
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'dog'},
                  'bark': {'type': 'boolean'},
                },
              },
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'cat'},
                  'meow': {'type': 'string'},
                },
              },
            ],
            'discriminator': {'propertyName': 'petType'},
          },
          'PetAny': {
            'anyOf': [
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'dog'},
                  'bark': {'type': 'boolean'},
                },
              },
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'cat'},
                  'meow': {'type': 'string'},
                },
              },
            ],
            'discriminator': {'propertyName': 'petType'},
          },
        },
      },
    });

    final one = api.models.whereType<OneOfModel>().single;
    final any = api.models.whereType<AnyOfModel>().single;
    expect(one.models.map((model) => model.discriminatorValue), ['dog', 'cat']);
    expect(any.models.map((model) => model.discriminatorValue), ['dog', 'cat']);
  });

  test('infers discriminator values from const properties of members '
      'inheriting the discriminator through allOf', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Pet': {
            'type': 'object',
            'properties': {
              'petType': {'type': 'string'},
            },
            'discriminator': {'propertyName': 'petType'},
          },
          'Dog': {
            'allOf': [
              {r'$ref': '#/components/schemas/Pet'},
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'dog'},
                  'bark': {'type': 'boolean'},
                },
              },
            ],
          },
          'Cat': {
            'allOf': [
              {r'$ref': '#/components/schemas/Pet'},
              {
                'type': 'object',
                'properties': {
                  'petType': {'const': 'cat'},
                  'meow': {'type': 'string'},
                },
              },
            ],
          },
          'PetOne': {
            'oneOf': [
              {r'$ref': '#/components/schemas/Dog'},
              {r'$ref': '#/components/schemas/Cat'},
            ],
          },
        },
      },
    });

    final one = api.models.whereType<OneOfModel>().single;
    expect(one.models.map((model) => model.discriminatorValue), ['dog', 'cat']);
  });

  test('explicit discriminator mapping takes precedence over const '
      'discriminator property', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'Dog': {
            'type': 'object',
            'properties': {
              'petType': {'const': 'dog'},
            },
          },
          'Pet': {
            'oneOf': [
              {r'$ref': '#/components/schemas/Dog'},
            ],
            'discriminator': {
              'propertyName': 'petType',
              'mapping': {'canine': '#/components/schemas/Dog'},
            },
          },
        },
      },
    });

    final pet = api.models.whereType<OneOfModel>().single;
    expect(pet.models.single.discriminatorValue, 'canine');
  });

  test('const discriminator property matching a mapping key of another '
      'member yields no discriminator value', () {
    final api = Importer().import(_duplicateConstMappingKeySpec);

    final pet = api.models.whereType<OneOfModel>().single;
    expect(pet.models.map((model) => model.discriminatorValue), [null, 'cat']);
  });

  test('warns once when a const discriminator value is dropped because it '
      'is a mapping key of another member', () {
    final logs = <LogRecord>[];
    final sub = Logger.root.onRecord.listen(logs.add);
    addTearDown(sub.cancel);

    Importer().import(_duplicateConstMappingKeySpec);

    expect(
      logs
          .where((record) => record.level == Level.WARNING)
          .map((record) => record.message)
          .where((message) => message.startsWith('Discriminator value')),
      [
        '''Discriminator value cat of #/components/schemas/Dog in components/schemas/Pet is already an explicit petType mapping key for another member. The member gets no discriminator value.''',
      ],
    );
  });
}

const Map<String, dynamic> _duplicateConstMappingKeySpec = {
  'openapi': '3.1.0',
  'info': {'title': 'Test API', 'version': '1.0.0'},
  'paths': <String, dynamic>{},
  'components': {
    'schemas': {
      'Dog': {
        'type': 'object',
        'properties': {
          'petType': {'const': 'cat'},
        },
      },
      'Cat': {
        'type': 'object',
        'properties': {
          'petType': {'const': 'cat'},
        },
      },
      'Pet': {
        'oneOf': [
          {r'$ref': '#/components/schemas/Dog'},
          {r'$ref': '#/components/schemas/Cat'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {'cat': '#/components/schemas/Cat'},
        },
      },
    },
  },
};
