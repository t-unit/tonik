import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  test('named oneOf inherits nullability from a referenced type array', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'RefOrText': {
            'oneOf': [
              {r'$ref': '#/components/schemas/NullOrInt'},
              {'type': 'string'},
            ],
          },
          'NullOrInt': {
            'type': ['integer', 'null'],
          },
        },
      },
    });

    final model = api.models.whereType<OneOfModel>().single;
    expect(model.isNullable, isTrue);
    expect(model.models, hasLength(2));
  });

  test('named oneOf inherits nullability from a referenced nullable', () {
    final api = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'NullOrInt': {'type': 'integer', 'nullable': true},
          'RefOrText': {
            'oneOf': [
              {r'$ref': '#/components/schemas/NullOrInt'},
              {'type': 'string'},
            ],
          },
        },
      },
    });

    final model = api.models.whereType<OneOfModel>().single;
    expect(model.isNullable, isTrue);
    expect(model.models, hasLength(2));
  });

  test('inline oneOf property inherits nullability from a referenced '
      'type array', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'NullOrInt': {
            'type': ['integer', 'null'],
          },
          'Holder': {
            'type': 'object',
            'required': ['value'],
            'properties': {
              'value': {
                'oneOf': [
                  {r'$ref': '#/components/schemas/NullOrInt'},
                  {'type': 'string'},
                ],
              },
            },
          },
        },
      },
    });

    final holder = api.models.whereType<ClassModel>().single;
    final property = holder.properties.single;
    final model = property.model as OneOfModel;
    expect(property.isRequired, isTrue);
    expect(model.isNullable, isTrue);
    expect(model.models, hasLength(2));
  });

  test('oneOf with two null-accepting members stays non-nullable', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {
        'schemas': {
          'NullOrInt': {
            'type': ['integer', 'null'],
          },
          'NullOrText': {
            'type': ['string', 'null'],
          },
          'Ambiguous': {
            'oneOf': [
              {r'$ref': '#/components/schemas/NullOrInt'},
              {r'$ref': '#/components/schemas/NullOrText'},
            ],
          },
        },
      },
    });

    final model = api.models.whereType<OneOfModel>().single;
    expect(model.isNullable, isFalse);
    expect(model.models, hasLength(2));
  });
}
