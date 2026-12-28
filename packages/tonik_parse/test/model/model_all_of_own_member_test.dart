import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  AllOfModel importItem(Map<String, Object?> schema) =>
      Importer()
              .import({
                'openapi': '3.1.0',
                'info': {'title': 'Test', 'version': '1.0.0'},
                'paths': <String, dynamic>{},
                'components': {
                  'schemas': {
                    'Base': {
                      'type': 'object',
                      'properties': {
                        'id': {'type': 'string'},
                      },
                    },
                    'Item': schema,
                  },
                },
              })
              .models
              .singleWhere(
                (model) => model is NamedModel && model.name == 'Item',
              )
          as AllOfModel;

  test('properties next to allOf are the own member', () {
    final model = importItem({
      'type': 'object',
      'allOf': [
        {r'$ref': '#/components/schemas/Base'},
      ],
      'properties': {
        'label': {'type': 'string'},
      },
    });

    expect(model.ownMember, same(model.models.last));
    expect(model.ownMember?.properties.single.name, 'label');
  });

  test('patternProperties next to allOf are the own member', () {
    final model = importItem({
      'type': 'object',
      'allOf': [
        {r'$ref': '#/components/schemas/Base'},
      ],
      'patternProperties': {
        '^x-': {'type': 'string'},
      },
    });

    expect(model.ownMember, same(model.models.last));
    expect(model.ownMember?.patternProperties.single.pattern, '^x-');
  });

  test('an inline allOf entry is not the own member', () {
    final model = importItem({
      'allOf': [
        {r'$ref': '#/components/schemas/Base'},
        {
          'type': 'object',
          'properties': {
            'label': {'type': 'string'},
          },
        },
      ],
    });

    expect(model.models, hasLength(2));
    expect(model.ownMember, isNull);
  });
}
