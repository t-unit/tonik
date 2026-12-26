import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  group('unquoted version numbers', () {
    test('imports a decimal info version as text', () {
      final api = Importer().import({
        'openapi': '3.1.0',
        'info': {'title': 'Test API', 'version': 1.5},
        'paths': <String, dynamic>{},
      });

      expect(api.version, '1.5');
    });

    test('imports a whole-number info version as text', () {
      final api = Importer().import({
        'openapi': '3.1.0',
        'info': {'title': 'Test API', 'version': 2},
        'paths': <String, dynamic>{},
      });

      expect(api.version, '2');
    });

    test('ignores reference descriptions when openapi is the number 3.0', () {
      final api = Importer().import(_documentWithParameterReference(3.0));

      final parameter = api.operations.single.queryParameters.single;
      expect((parameter as QueryParameterAlias).description, isNull);
    });

    test('keeps reference descriptions when openapi is the number 3.1', () {
      final api = Importer().import(_documentWithParameterReference(3.1));

      final parameter = api.operations.single.queryParameters.single;
      expect(
        (parameter as QueryParameterAlias).description,
        'Overridden description',
      );
    });
  });

  group('boolean required on a property', () {
    test('leaves the property optional', () {
      final model = _importPet({
        'type': 'object',
        'properties': {
          'name': {'type': 'string', 'required': true},
        },
      });

      final property = model.properties.single;
      expect(property.name, 'name');
      expect(property.model, isA<StringModel>());
      expect(property.isRequired, isFalse);
    });

    test('keeps the required list of the enclosing object', () {
      final model = _importPet({
        'type': 'object',
        'required': ['name'],
        'properties': {
          'name': {'type': 'string', 'required': false},
        },
      });

      expect(model.properties.single.isRequired, isTrue);
    });
  });

  test('imports a schema without examples when examples is a map', () {
    final model = _importPet({
      'type': 'object',
      'properties': {
        'name': {'type': 'string'},
      },
      'examples': {
        'cat': {
          'value': {'name': 'Tom'},
        },
      },
    });

    expect(model.properties.single.name, 'name');
    expect(model.examples, isEmpty);
  });
}

ClassModel _importPet(Map<String, dynamic> schema) {
  final api = Importer().import({
    'openapi': '3.1.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {
      'schemas': {'Pet': schema},
    },
  });
  return api.models.whereType<ClassModel>().single;
}

Map<String, dynamic> _documentWithParameterReference(Object openapi) => {
  'openapi': openapi,
  'info': {'title': 'Test API', 'version': '1.0.0'},
  'paths': {
    '/pets': {
      'get': {
        'operationId': 'listPets',
        'parameters': [
          {
            r'$ref': '#/components/parameters/Limit',
            'description': 'Overridden description',
          },
        ],
        'responses': {
          '204': {'description': 'Done'},
        },
      },
    },
  },
  'components': {
    'parameters': {
      'Limit': {
        'name': 'limit',
        'in': 'query',
        'schema': {'type': 'integer'},
      },
    },
  },
};
