import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  test('oneOf accepts the schema name of a mapped member', () {
    final api = Importer().import(_petSpec);
    final pet = api.models.whereType<OneOfModel>().singleWhere(
      (model) => model.name == 'PetOne',
    );

    expect(pet.models.map((model) => model.discriminatorValue), ['Cat', 'dog']);
    expect(pet.discriminatorAliases, {'Dog': 'dog'});
  });

  test('anyOf accepts the schema name of a mapped member', () {
    final api = Importer().import(_petSpec);
    final pet = api.models.whereType<AnyOfModel>().singleWhere(
      (model) => model.name == 'PetAny',
    );

    expect(pet.models.map((model) => model.discriminatorValue), ['Cat', 'dog']);
    expect(pet.discriminatorAliases, {'Dog': 'dog'});
  });

  test('inline oneOf accepts the schema name of a mapped member', () {
    final api = Importer().import(_petSpec);
    final envelope = api.models.whereType<ClassModel>().singleWhere(
      (model) => model.name == 'Envelope',
    );
    final pet =
        envelope.properties
                .singleWhere((property) => property.name == 'one')
                .model
            as OneOfModel;

    expect(pet.models.map((model) => model.discriminatorValue), ['Cat', 'dog']);
    expect(pet.discriminatorAliases, {'Dog': 'dog'});
  });

  test('inline anyOf accepts the schema name of a mapped member', () {
    final api = Importer().import(_petSpec);
    final envelope = api.models.whereType<ClassModel>().singleWhere(
      (model) => model.name == 'Envelope',
    );
    final pet =
        envelope.properties
                .singleWhere((property) => property.name == 'any')
                .model
            as AnyOfModel;

    expect(pet.models.map((model) => model.discriminatorValue), ['Cat', 'dog']);
    expect(pet.discriminatorAliases, {'Dog': 'dog'});
  });

  test('mapping key wins over the schema name it equals', () {
    final api = Importer().import(_petSpec);
    final pet = api.models.whereType<OneOfModel>().singleWhere(
      (model) => model.name == 'SwappedPet',
    );

    expect(pet.models.map((model) => model.discriminatorValue), ['dog', 'Dog']);
    expect(pet.discriminatorAliases, {'Cat': 'Dog'});
  });

  test('mapping target outside the union adds no schema name', () {
    final api = Importer().import(_petSpec);
    final pet = api.models.whereType<OneOfModel>().singleWhere(
      (model) => model.name == 'PetWithUnusedMapping',
    );

    expect(pet.models.map((model) => model.discriminatorValue), ['Cat', 'dog']);
    expect(pet.discriminatorAliases, {'Dog': 'dog'});
  });

  test('const value of another member wins over the schema name', () {
    final api = Importer().import(_petSpec);
    final pet = api.models.whereType<OneOfModel>().singleWhere(
      (model) => model.name == 'PetWithConst',
    );

    expect(pet.models.map((model) => model.discriminatorValue), ['dog', 'Dog']);
    expect(pet.discriminatorAliases, isEmpty);
  });
}

const Map<String, dynamic> _petSpec = {
  'openapi': '3.1.0',
  'info': {'title': 'Test API', 'version': '1.0.0'},
  'paths': <String, dynamic>{},
  'components': {
    'schemas': {
      'Cat': {
        'type': 'object',
        'properties': {
          'petType': {'type': 'string'},
        },
      },
      'Dog': {
        'type': 'object',
        'properties': {
          'petType': {'type': 'string'},
          'breed': {'type': 'string'},
        },
      },
      'Bird': {
        'type': 'object',
        'properties': {
          'petType': {'type': 'string'},
        },
      },
      'Puppy': {
        'type': 'object',
        'properties': {
          'petType': {'const': 'Dog'},
        },
      },
      'PetOne': {
        'oneOf': [
          {r'$ref': '#/components/schemas/Cat'},
          {r'$ref': '#/components/schemas/Dog'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {'dog': '#/components/schemas/Dog'},
        },
      },
      'PetAny': {
        'anyOf': [
          {r'$ref': '#/components/schemas/Cat'},
          {r'$ref': '#/components/schemas/Dog'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {'dog': '#/components/schemas/Dog'},
        },
      },
      'Envelope': {
        'type': 'object',
        'properties': {
          'one': {
            'oneOf': [
              {r'$ref': '#/components/schemas/Cat'},
              {r'$ref': '#/components/schemas/Dog'},
            ],
            'discriminator': {
              'propertyName': 'petType',
              'mapping': {'dog': '#/components/schemas/Dog'},
            },
          },
          'any': {
            'anyOf': [
              {r'$ref': '#/components/schemas/Cat'},
              {r'$ref': '#/components/schemas/Dog'},
            ],
            'discriminator': {
              'propertyName': 'petType',
              'mapping': {'dog': '#/components/schemas/Dog'},
            },
          },
        },
      },
      'SwappedPet': {
        'oneOf': [
          {r'$ref': '#/components/schemas/Dog'},
          {r'$ref': '#/components/schemas/Cat'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {
            'dog': '#/components/schemas/Dog',
            'Dog': '#/components/schemas/Cat',
          },
        },
      },
      'PetWithUnusedMapping': {
        'oneOf': [
          {r'$ref': '#/components/schemas/Cat'},
          {r'$ref': '#/components/schemas/Dog'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {
            'dog': '#/components/schemas/Dog',
            'bird': '#/components/schemas/Bird',
          },
        },
      },
      'PetWithConst': {
        'oneOf': [
          {r'$ref': '#/components/schemas/Dog'},
          {r'$ref': '#/components/schemas/Puppy'},
        ],
        'discriminator': {
          'propertyName': 'petType',
          'mapping': {'dog': '#/components/schemas/Dog'},
        },
      },
    },
  },
};
