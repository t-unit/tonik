import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  ApiDocument importSchemas(Map<String, Object?> schemas) => Importer().import({
    'openapi': '3.1.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {'schemas': schemas},
  });

  Model modelNamed(ApiDocument api, String name) => api.models
      .whereType<NamedModel>()
      .singleWhere((model) => model.name == name);

  Matcher isMapOf<T extends Model>() => isA<AllowedAdditionalProperties>()
      .having((policy) => policy.valueModel, 'value model', isA<T>())
      .having(
        (policy) => policy.origin,
        'origin',
        AdditionalPropertiesOrigin.explicit,
      );

  const resource = {
    'type': 'object',
    'required': ['name'],
    'properties': {
      'name': {'type': 'string'},
    },
  };

  const labeledResource = {
    r'$ref': '#/components/schemas/Resource',
    'additionalProperties': {'type': 'string'},
  };

  group(r'$ref + additionalProperties to an object', () {
    test('named schema combines the referenced class and a map class', () {
      final api = importSchemas({
        'Resource': resource,
        'LabeledResource': labeledResource,
      });

      final labeled = modelNamed(api, 'LabeledResource') as AllOfModel;
      expect(labeled.isNullable, isFalse);
      expect(labeled.models, hasLength(2));
      expect(labeled.models.first, same(modelNamed(api, 'Resource')));
      final map = labeled.models.last as ClassModel;
      expect(map.name, isNull);
      expect(map.properties, isEmpty);
      expect(map.additionalPropertiesPolicy, isMapOf<StringModel>());
      expect(api.models, contains(map));
    });

    test('inline property combines the referenced class and a map class', () {
      final api = importSchemas({
        'Resource': resource,
        'Holder': {
          'type': 'object',
          'properties': {'resource': labeledResource},
        },
      });

      final holder = modelNamed(api, 'Holder') as ClassModel;
      final labeled = holder.properties.single.model as AllOfModel;
      expect(labeled.models, hasLength(2));
      expect(labeled.models.first, same(modelNamed(api, 'Resource')));
      final map = labeled.models.last as ClassModel;
      expect(map.properties, isEmpty);
      expect(map.additionalPropertiesPolicy, isMapOf<StringModel>());
    });

    test('array items combine the referenced class and a map class', () {
      final api = importSchemas({
        'Resource': resource,
        'Resources': {'type': 'array', 'items': labeledResource},
      });

      final resources = modelNamed(api, 'Resources') as ListModel;
      final labeled = resources.content as AllOfModel;
      expect(labeled.models, hasLength(2));
      expect(labeled.models.first, same(modelNamed(api, 'Resource')));
      final map = labeled.models.last as ClassModel;
      expect(map.properties, isEmpty);
      expect(map.additionalPropertiesPolicy, isMapOf<StringModel>());
    });

    test(r'second $ref resolves to the combined model', () {
      final api = importSchemas({
        'Primary': {r'$ref': '#/components/schemas/LabeledResource'},
        'Resource': resource,
        'LabeledResource': labeledResource,
      });

      final primary = modelNamed(api, 'Primary') as AliasModel;
      expect(primary.resolved, isA<AllOfModel>());
      expect(primary.resolved, same(modelNamed(api, 'LabeledResource')));
    });

    test('true allows untyped additional properties', () {
      final api = importSchemas({
        'Resource': resource,
        'OpenResource': {
          r'$ref': '#/components/schemas/Resource',
          'additionalProperties': true,
        },
      });

      final open = modelNamed(api, 'OpenResource') as AllOfModel;
      expect(open.models, hasLength(2));
      expect(open.models.first, same(modelNamed(api, 'Resource')));
      final map = open.models.last as ClassModel;
      expect(map.additionalPropertiesPolicy, isMapOf<AnyModel>());
    });

    test('false stays an alias', () {
      final api = importSchemas({
        'Resource': resource,
        'ClosedResource': {
          r'$ref': '#/components/schemas/Resource',
          'additionalProperties': false,
        },
      });

      final closed = modelNamed(api, 'ClosedResource') as AliasModel;
      expect(closed.model, same(modelNamed(api, 'Resource')));
    });

    test('combined model is nullable when the target is nullable', () {
      final api = importSchemas({
        'MaybeResource': {
          'type': ['object', 'null'],
          'properties': {
            'name': {'type': 'string'},
          },
        },
        'MaybeLabeledResource': {
          r'$ref': '#/components/schemas/MaybeResource',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'MaybeLabeledResource') as AllOfModel;
      expect(labeled.isNullable, isTrue);
      expect(labeled.models, hasLength(2));
      expect(labeled.models.first, same(modelNamed(api, 'MaybeResource')));
    });

    test('typeless object target does not make the model nullable', () {
      final api = importSchemas({
        'TypelessResource': {
          'properties': {
            'name': {'type': 'string'},
          },
        },
        'LabeledResource': {
          r'$ref': '#/components/schemas/TypelessResource',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledResource') as AllOfModel;
      expect(labeled.isNullable, isFalse);
      expect(labeled.models, hasLength(2));
    });

    test('allOf target combines the referenced model and a map class', () {
      final api = importSchemas({
        'Resource': resource,
        'ComposedResource': {
          'allOf': [
            {r'$ref': '#/components/schemas/Resource'},
          ],
        },
        'LabeledResource': {
          r'$ref': '#/components/schemas/ComposedResource',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledResource') as AllOfModel;
      expect(labeled.models, hasLength(2));
      expect(labeled.models.first, same(modelNamed(api, 'ComposedResource')));
      final map = labeled.models.last as ClassModel;
      expect(map.additionalPropertiesPolicy, isMapOf<StringModel>());
    });

    test('target with its own map keeps both maps', () {
      final api = importSchemas({
        'CountedResource': {
          'type': 'object',
          'properties': {
            'name': {'type': 'string'},
          },
          'additionalProperties': true,
        },
        'LabeledResource': {
          r'$ref': '#/components/schemas/CountedResource',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledResource') as AllOfModel;
      expect(labeled.models, hasLength(2));
      final target = labeled.models.first as ClassModel;
      expect(target.name, 'CountedResource');
      expect(target.additionalPropertiesPolicy, isMapOf<AnyModel>());
      final map = labeled.models.last as ClassModel;
      expect(map.additionalPropertiesPolicy, isMapOf<StringModel>());
    });
  });

  group(r'$ref + additionalProperties to a target that is not an object', () {
    test('string target stays an alias', () {
      final api = importSchemas({
        'Text': {'type': 'string'},
        'LabeledText': {
          r'$ref': '#/components/schemas/Text',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledText') as AliasModel;
      expect(labeled.resolved, isA<StringModel>());
    });

    test('array target stays an alias', () {
      final api = importSchemas({
        'Texts': {
          'type': 'array',
          'items': {'type': 'string'},
        },
        'LabeledTexts': {
          r'$ref': '#/components/schemas/Texts',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledTexts') as AliasModel;
      expect(labeled.resolved, isA<ListModel>());
    });

    test('union of string and object stays an alias', () {
      final api = importSchemas({
        'Resource': resource,
        'TextOrResource': {
          'oneOf': [
            {'type': 'string'},
            {r'$ref': '#/components/schemas/Resource'},
          ],
        },
        'LabeledTextOrResource': {
          r'$ref': '#/components/schemas/TextOrResource',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledTextOrResource') as AliasModel;
      expect(labeled.resolved, isA<OneOfModel>());
    });

    test('type array of string and object stays an alias', () {
      final api = importSchemas({
        'TextOrObject': {
          'type': ['string', 'object'],
        },
        'LabeledTextOrObject': {
          r'$ref': '#/components/schemas/TextOrObject',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledTextOrObject') as AliasModel;
      expect(labeled.resolved, isA<OneOfModel>());
    });

    test('empty schema target stays an alias', () {
      final api = importSchemas({
        'Anything': <String, Object?>{},
        'LabeledAnything': {
          r'$ref': '#/components/schemas/Anything',
          'additionalProperties': {'type': 'string'},
        },
      });

      final labeled = modelNamed(api, 'LabeledAnything') as AliasModel;
      expect(labeled.resolved, isA<AnyModel>());
    });
  });
}
