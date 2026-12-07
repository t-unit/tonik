import 'package:collection/collection.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  const fileContent = {
    'openapi': '3.0.4',
    'info': {'title': 'Query Parameter Encoding API', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {
      'parameters': {
        'colorForm': {
          'name': 'colorForm',
          'in': 'query',
          'style': 'form',
          'explode': false,
          'schema': {'type': 'string'},
        },
        'colorSpaceDelimited': {
          'name': 'colorSpaceDelimited',
          'in': 'query',
          'style': 'spaceDelimited',
          'explode': false,
          'schema': {
            'type': 'array',
            'items': {'type': 'string'},
          },
        },
        'colorPipeDelimited': {
          'name': 'colorPipeDelimited',
          'in': 'query',
          'deprecated': true,
          'required': true,
          'style': 'pipeDelimited',
          'explode': false,
          'schema': {
            'type': 'array',
            'items': {'type': 'string'},
          },
        },
        'colorDeepObject': {
          'name': 'colorDeepObject',
          'in': 'query',
          'style': 'deepObject',
          'explode': true,
          'schema': {
            'type': 'object',
            'properties': {
              'r': {'type': 'string'},
              'g': {'type': 'string'},
              'b': {'type': 'string'},
            },
          },
        },
        'colorNullable': {
          'name': 'colorNullable',
          'in': 'query',
          'required': true,
          'schema': {'type': 'string', 'nullable': true},
        },
        'colorSchema': {
          'name': 'colorSchema',
          'in': 'query',
          'schema': {r'$ref': '#/components/schemas/Color'},
        },
        'colorReference': {r'$ref': '#/components/parameters/colorSchema'},
      },
      'schemas': {
        'Color': {
          'type': 'object',
          'properties': {
            'r': {'type': 'string'},
            'b': {'type': 'string'},
          },
        },
      },
    },
  };
  final api = Importer().import(fileContent);
  final queryParameters = api.queryParameters;

  test('imports form style query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorForm');

    expect(parameter.rawName, 'colorForm');
    expect(parameter.description, isNull);
    expect(parameter.isRequired, isFalse);
    expect(parameter.isDeprecated, isFalse);
    expect(parameter.allowEmptyValue, isFalse);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.form,
        explode: false,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<StringModel>());
  });

  test('imports nullable inline query parameter as nullable model', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorNullable');

    expect(parameter.model.isEffectivelyNullable, isTrue);
    expect(parameter.model.resolved, isA<StringModel>());
  });

  test('imports space delimited style query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorSpaceDelimited');

    expect(parameter.rawName, 'colorSpaceDelimited');
    expect(parameter.description, isNull);
    expect(parameter.isRequired, isFalse);
    expect(parameter.isDeprecated, isFalse);
    expect(parameter.allowEmptyValue, isFalse);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.spaceDelimited,
        explode: false,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<ListModel>());
  });

  test('imports pipe delimited style query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorPipeDelimited');

    expect(parameter.rawName, 'colorPipeDelimited');
    expect(parameter.description, isNull);
    expect(parameter.isRequired, isTrue);
    expect(parameter.isDeprecated, isTrue);
    expect(parameter.allowEmptyValue, isFalse);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.pipeDelimited,
        explode: false,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<ListModel>());
  });

  test('imports deep object style query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorDeepObject');

    expect(parameter.rawName, 'colorDeepObject');
    expect(parameter.description, isNull);
    expect(parameter.isRequired, isFalse);
    expect(parameter.isDeprecated, isFalse);
    expect(parameter.allowEmptyValue, isFalse);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.deepObject,
        explode: true,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<ClassModel>());

    final classModel = parameter.model as ClassModel;
    expect(classModel.properties.length, 3);
    expect(
      classModel.properties.firstWhere((p) => p.name == 'r').model,
      isA<StringModel>(),
    );
    expect(
      classModel.properties.firstWhere((p) => p.name == 'g').model,
      isA<StringModel>(),
    );
    expect(
      classModel.properties.firstWhere((p) => p.name == 'b').model,
      isA<StringModel>(),
    );
  });

  test('imports schema style query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorSchema');

    expect(parameter.rawName, 'colorSchema');
    expect(parameter.description, isNull);
    expect(parameter.isRequired, isFalse);
    expect(parameter.isDeprecated, isFalse);
    expect(parameter.allowEmptyValue, isFalse);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.form,
        explode: true,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<ClassModel>());

    final classModel = parameter.model as ClassModel;
    expect(classModel.properties.length, 2);
    expect(
      classModel.properties.firstWhere((p) => p.name == 'r').model,
      isA<StringModel>(),
    );
    expect(
      classModel.properties.firstWhere((p) => p.name == 'b').model,
      isA<StringModel>(),
    );

    expect(api.models, contains(classModel));
  });

  test('imports reference query parameter', () {
    final parameter = queryParameters
        .whereType<QueryParameterAlias>()
        .firstWhere((p) => p.name == 'colorReference');

    final reference = queryParameters
        .whereType<QueryParameterObject>()
        .firstWhere((p) => p.name == 'colorSchema');

    expect(parameter.parameter, reference);
  });

  test('does not import header references as query parameters', () {
    final parameter = queryParameters
        .whereType<QueryParameterAlias>()
        .firstWhereOrNull((p) => p.name == 'headerReference');

    expect(parameter, isNull);
  });

  group('default explode values', () {
    test('form style defaults to explode true', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'formParam': {
              'name': 'formParam',
              'in': 'query',
              'style': 'form',
              'schema': {'type': 'string'},
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'formParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
      );
    });

    test('form style with explicit explode false', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'formParam': {
              'name': 'formParam',
              'in': 'query',
              'style': 'form',
              'explode': false,
              'schema': {'type': 'string'},
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'formParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('spaceDelimited style defaults to explode false', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'spaceParam': {
              'name': 'spaceParam',
              'in': 'query',
              'style': 'spaceDelimited',
              'schema': {
                'type': 'array',
                'items': {'type': 'string'},
              },
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'spaceParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('pipeDelimited style defaults to explode false', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'pipeParam': {
              'name': 'pipeParam',
              'in': 'query',
              'style': 'pipeDelimited',
              'schema': {
                'type': 'array',
                'items': {'type': 'string'},
              },
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'pipeParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('deepObject style defaults to explode false', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'deepParam': {
              'name': 'deepParam',
              'in': 'query',
              'style': 'deepObject',
              'schema': {
                'type': 'object',
                'properties': {
                  'key': {'type': 'string'},
                },
              },
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'deepParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.deepObject,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('no style specified defaults to form with explode true', () {
      const fileContent = {
        'openapi': '3.0.4',
        'info': {'title': 'Test API', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'parameters': {
            'defaultParam': {
              'name': 'defaultParam',
              'in': 'query',
              'schema': {'type': 'string'},
            },
          },
        },
      };
      final api = Importer().import(fileContent);
      final parameter = api.queryParameters
          .whereType<QueryParameterObject>()
          .firstWhere((p) => p.name == 'defaultParam');

      expect(
        parameter.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
      );
    });
  });
}
