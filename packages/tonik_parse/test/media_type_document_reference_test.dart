import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

ApiDocument _import(
  Map<String, Object?> components, {
  Map<String, Object?> extensions = const {},
}) => Importer().import({
  'openapi': '3.2.0',
  'info': {'title': 'Media', 'version': '1'},
  'paths': <String, dynamic>{},
  'components': components,
  ...extensions,
});

Model _bodyModel(ApiDocument document, String responseName) => document
    .responses
    .firstWhere((response) => response.name == responseName)
    .resolved
    .bodies
    .single
    .model;

const Map<String, Object?> _inlineObjectResponse = {
  'description': 'Source',
  'content': {
    'application/json': {
      'schema': {
        'type': 'object',
        'properties': {
          'color': {
            'type': 'string',
            'enum': ['red', 'green'],
          },
        },
      },
    },
  },
};

const Map<String, Object?> _aliasResponse = {
  'description': 'Alias',
  'content': {
    'application/json': {
      r'$ref': '#/components/responses/Source/content/application~1json',
    },
  },
};

void main() {
  test('request body reuses the media type of a response', () {
    final document = _import({
      'responses': {
        'Source': {
          'description': 'Source',
          'content': {
            'application/json': {
              'schema': {'type': 'integer'},
            },
          },
        },
      },
      'requestBodies': {
        'Body': {
          'content': {
            'application/json': {
              r'$ref':
                  '#/components/responses/Source/content/application~1json',
            },
          },
        },
      },
    });

    final body = document.requestBodies.single as RequestBodyObject;
    final content = body.content.single as ModelRequestContent;
    expect(content.contentType, ContentType.json);
    expect(content.model, isA<IntegerModel>());
  });

  test('parameter reuses the media type of a response', () {
    final document = _import({
      'responses': {
        'Source': {
          'description': 'Source',
          'content': {
            'application/json': {
              'schema': {'type': 'integer'},
            },
          },
        },
      },
      'parameters': {
        'Value': {
          'name': 'value',
          'in': 'query',
          'content': {
            'application/json': {
              r'$ref':
                  '#/components/responses/Source/content/application~1json',
            },
          },
        },
      },
    });

    final parameter = document.queryParameters.single as QueryParameterObject;
    expect(parameter.model, isA<IntegerModel>());
  });

  test('follows a chain through an extension and a reusable media type', () {
    final document = _import(
      {
        'mediaTypes': {
          'Alias': {r'$ref': '#/x-media/Alias'},
          'Items': {
            'itemSchema': {'type': 'integer'},
          },
        },
        'responses': {
          'Items': {
            'description': 'Items',
            'content': {
              'application/x-ndjson': {
                r'$ref': '#/components/mediaTypes/Alias',
              },
            },
          },
        },
      },
      extensions: {
        'x-media': {
          'Alias': {r'$ref': '#/components/mediaTypes/Items'},
        },
      },
    );

    final body = document.responses.single.resolved.bodies.single;
    expect(body.delivery, ResponseDelivery.ndjson);
    expect(body.model, isA<IntegerModel>());
  });

  test('throws when the referenced response has no such media type', () {
    expect(
      () => _import({
        'responses': {
          'Source': {'description': 'Source'},
          'Alias': _aliasResponse,
        },
      }),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('throws when response media types reference each other', () {
    expect(
      () => _import({
        'responses': {
          'First': {
            'description': 'First',
            'content': {
              'application/json': {
                r'$ref':
                    '#/components/responses/Second/content/application~1json',
              },
            },
          },
          'Second': {
            'description': 'Second',
            'content': {
              'application/json': {
                r'$ref':
                    '#/components/responses/First/content/application~1json',
              },
            },
          },
        },
      }),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          startsWith('Cyclic media type reference'),
        ),
      ),
    );
  });

  test('inline object is one model when its source is imported first', () {
    final document = _import({
      'responses': {'Source': _inlineObjectResponse, 'Alias': _aliasResponse},
    });

    expect(_bodyModel(document, 'Alias'), same(_bodyModel(document, 'Source')));
    expect(document.models.whereType<ClassModel>(), hasLength(1));
    expect(document.models.whereType<EnumModel<String>>(), hasLength(1));
  });

  test('inline object is one model when its reference is imported first', () {
    final document = _import({
      'responses': {'Alias': _aliasResponse, 'Source': _inlineObjectResponse},
    });

    expect(_bodyModel(document, 'Alias'), same(_bodyModel(document, 'Source')));
    expect(document.models.whereType<ClassModel>(), hasLength(1));
    expect(document.models.whereType<EnumModel<String>>(), hasLength(1));
  });
}
