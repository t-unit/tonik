import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  const okResponses = {
    '200': {'description': 'OK'},
  };

  Map<String, dynamic> specWith(
    Map<String, dynamic> pathItem, {
    Map<String, dynamic> components = const {},
  }) => {
    'openapi': '3.2.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': {'/files': pathItem},
    'components': components,
  };

  test('imports additional operations alongside fixed methods', () {
    final api = Importer().import(
      specWith({
        'get': {'operationId': 'listFiles', 'responses': okResponses},
        'additionalOperations': {
          'COPY': {'operationId': 'copyFiles', 'responses': okResponses},
          'MOVE': {'operationId': 'moveFiles', 'responses': okResponses},
        },
      }),
    );

    expect(
      api.operations.map((o) => (o.operationId, o.method, o.path)).toSet(),
      {
        ('listFiles', HttpMethod.get, '/files'),
        ('copyFiles', const HttpMethod('COPY'), '/files'),
        ('moveFiles', const HttpMethod('MOVE'), '/files'),
      },
    );
  });

  test('keeps the capitalization of the method', () {
    final api = Importer().import(
      specWith({
        'additionalOperations': {
          'Copy': {'operationId': 'copyFiles', 'responses': okResponses},
        },
      }),
    );

    expect(api.operations.single.method, const HttpMethod('Copy'));
  });

  test('imports a standard method listed as an additional operation', () {
    final api = Importer().import(
      specWith({
        'additionalOperations': {
          'POST': {'operationId': 'createFile', 'responses': okResponses},
        },
      }),
    );

    expect(api.operations.single.operationId, 'createFile');
    expect(api.operations.single.method, HttpMethod.post);
  });

  test('uses the lowercase method in the context for naming', () {
    final api = Importer().import(
      specWith({
        'additionalOperations': {
          'COPY': {'responses': okResponses},
        },
      }),
    );

    expect(api.operations.single.context.path, ['paths', 'files', 'copy']);
  });

  test('applies path item parameters to additional operations', () {
    final api = Importer().import(
      specWith({
        'parameters': [
          {
            'name': 'Destination',
            'in': 'header',
            'required': false,
            'schema': {'type': 'string'},
          },
          {
            'name': 'dryRun',
            'in': 'query',
            'schema': {'type': 'boolean'},
          },
        ],
        'additionalOperations': {
          'COPY': {
            'operationId': 'copyFiles',
            'parameters': [
              {
                'name': 'Destination',
                'in': 'header',
                'required': true,
                'schema': {'type': 'string'},
              },
            ],
            'responses': okResponses,
          },
        },
      }),
    );

    final operation = api.operations.single;
    final header = operation.headers.single.resolve();
    expect(header.rawName, 'Destination');
    expect(header.isRequired, isTrue);
    expect(operation.queryParameters.single.resolve().rawName, 'dryRun');
  });

  test(r'resolves a schema $ref into an additional operation', () {
    final api = Importer().import(
      specWith(
        {
          'additionalOperations': {
            'COPY': {
              'operationId': 'copyFiles',
              'responses': {
                '200': {
                  'description': 'OK',
                  'content': {
                    'application/json': {
                      'schema': {
                        'type': 'object',
                        'properties': {
                          'id': {'type': 'integer'},
                        },
                      },
                    },
                  },
                },
              },
            },
          },
        },
        components: {
          'schemas': {
            'CopyResult': {
              r'$ref': '#/paths/~1files/additionalOperations/COPY/responses/200/content/application~1json/schema',
            },
          },
        },
      ),
    );

    final result = api.models.whereType<AliasModel>().single;
    final body =
        api.operations.single.responses.values.single.resolved.bodies.single;
    expect(body.model, same(result.resolved));
  });
}
