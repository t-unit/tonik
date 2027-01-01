import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  test('resolves a response example from another operation', () {
    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders/latest': {
          'get': {
            'operationId': 'getLatestOrder',
            'responses': {
              '200': {
                'description': 'The latest order',
                'content': {
                  'application/json': {
                    'schema': {'type': 'string'},
                    'examples': {
                      'paid': {'summary': 'A paid order', 'value': 'paid'},
                    },
                  },
                },
              },
            },
          },
        },
        '/orders/first': {
          'get': {
            'operationId': 'getFirstOrder',
            'responses': {
              '200': {
                'description': 'The first order',
                'content': {
                  'application/json': {
                    'schema': {'type': 'string'},
                    'examples': {
                      'settled': {
                        r'$ref':
                            '#/paths/~1orders~1latest/get/responses/200'
                            '/content/application~1json/examples/paid',
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    });

    final operation = document.operations.singleWhere(
      (operation) => operation.operationId == 'getFirstOrder',
    );
    final response = operation.responses.values.single.resolved;
    expect(response.bodies.single.examples, const [
      DataExample(
        name: 'settled',
        summary: 'A paid order',
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
  });

  test('resolves a request body example from another operation', () {
    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders': {
          'post': {
            'operationId': 'createOrder',
            'requestBody': {
              'content': {
                'application/json': {
                  'schema': {'type': 'string'},
                  'examples': {
                    'paid': {'value': 'paid'},
                  },
                },
              },
            },
            'responses': {
              '204': {'description': 'Created'},
            },
          },
        },
        '/drafts': {
          'post': {
            'operationId': 'createDraft',
            'requestBody': {
              'content': {
                'application/json': {
                  'schema': {'type': 'string'},
                  'examples': {
                    'paid': {
                      r'$ref':
                          '#/paths/~1orders/post/requestBody'
                          '/content/application~1json/examples/paid',
                    },
                  },
                },
              },
            },
            'responses': {
              '204': {'description': 'Created'},
            },
          },
        },
      },
    });

    final operation = document.operations.singleWhere(
      (operation) => operation.operationId == 'createDraft',
    );
    expect(operation.requestBody!.resolvedContent.single.examples, const [
      DataExample(
        name: 'paid',
        summary: null,
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
  });

  test('resolves a parameter example from another operation', () {
    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders': {
          'get': {
            'operationId': 'listOrders',
            'parameters': [
              {
                'name': 'status',
                'in': 'query',
                'schema': {'type': 'string'},
                'examples': {
                  'paid': {'value': 'paid'},
                },
              },
            ],
            'responses': {
              '204': {'description': 'Nothing'},
            },
          },
        },
        '/drafts': {
          'get': {
            'operationId': 'listDrafts',
            'parameters': [
              {
                'name': 'status',
                'in': 'query',
                'schema': {'type': 'string'},
                'examples': {
                  'paid': {
                    r'$ref': '#/paths/~1orders/get/parameters/0/examples/paid',
                  },
                },
              },
            ],
            'responses': {
              '204': {'description': 'Nothing'},
            },
          },
        },
      },
    });

    final operation = document.operations.singleWhere(
      (operation) => operation.operationId == 'listDrafts',
    );
    final parameter = operation.queryParameters.single.resolve();
    expect(parameter.examples, const [
      DataExample(
        name: 'paid',
        summary: null,
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
  });

  test('resolves a response header example from another operation', () {
    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders': {
          'get': {
            'operationId': 'listOrders',
            'responses': {
              '204': {
                'description': 'Nothing',
                'headers': {
                  'X-Status': {
                    'schema': {'type': 'string'},
                    'examples': {
                      'paid': {'value': 'paid'},
                    },
                  },
                },
              },
            },
          },
        },
        '/drafts': {
          'get': {
            'operationId': 'listDrafts',
            'responses': {
              '204': {
                'description': 'Nothing',
                'headers': {
                  'X-Status': {
                    'schema': {'type': 'string'},
                    'examples': {
                      'paid': {
                        r'$ref':
                            '#/paths/~1orders/get/responses/204'
                            '/headers/X-Status/examples/paid',
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    });

    final operation = document.operations.singleWhere(
      (operation) => operation.operationId == 'listDrafts',
    );
    final response = operation.responses.values.single.resolved;
    final header = response.headers.values.single.resolve(name: 'status');
    expect(header.examples, const [
      DataExample(
        name: 'paid',
        summary: null,
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
  });

  test('follows a path example that references a component example', () {
    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders': {
          'get': {
            'operationId': 'listOrders',
            'parameters': [
              {
                'name': 'status',
                'in': 'query',
                'schema': {'type': 'string'},
                'examples': {
                  'paid': {r'$ref': '#/components/examples/Paid'},
                },
              },
              {
                'name': 'previousStatus',
                'in': 'query',
                'schema': {'type': 'string'},
                'examples': {
                  'paid': {
                    r'$ref': '#/paths/~1orders/get/parameters/0/examples/paid',
                  },
                },
              },
            ],
            'responses': {
              '204': {'description': 'Nothing'},
            },
          },
        },
      },
      'components': {
        'examples': {
          'Paid': {'value': 'paid'},
        },
      },
    });

    final parameter = document.operations.single.queryParameters
        .map((parameter) => parameter.resolve())
        .singleWhere((parameter) => parameter.rawName == 'previousStatus');
    expect(parameter.examples, const [
      DataExample(
        name: 'paid',
        summary: null,
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
  });

  test('skips a reference to a plain value and keeps the other examples', () {
    final logs = <LogRecord>[];
    final subscription = Logger.root.onRecord
        .where((record) => record.loggerName == 'ExampleImporter')
        .listen(logs.add);
    addTearDown(subscription.cancel);

    final document = Importer().import({
      'openapi': '3.0.3',
      'info': {'title': 'Orders', 'version': '1'},
      'paths': {
        '/orders': {
          'get': {
            'operationId': 'listOrders',
            'parameters': [
              {
                'name': 'status',
                'in': 'query',
                'schema': {'type': 'string'},
                'examples': {
                  'paid': {'value': 'paid'},
                  'plain': {
                    r'$ref':
                        '#/paths/~1orders/get/parameters/0/examples/paid/value',
                  },
                },
              },
            ],
            'responses': {
              '204': {'description': 'Nothing'},
            },
          },
        },
      },
    });

    final parameter = document.operations.single.queryParameters.single
        .resolve();
    expect(parameter.examples, const [
      DataExample(
        name: 'paid',
        summary: null,
        description: null,
        value: 'paid',
        serializedValue: null,
      ),
    ]);
    expect(logs.single.level, Level.WARNING);
    expect(
      logs.single.message,
      'Skipping example reference '
      '#/paths/~1orders/get/parameters/0/examples/paid/value - '
      'the target is not an Example Object.',
    );
  });

  test('throws when the referenced operation has no such example', () {
    expect(
      () => Importer().import({
        'openapi': '3.0.3',
        'info': {'title': 'Orders', 'version': '1'},
        'paths': {
          '/orders': {
            'get': {
              'operationId': 'listOrders',
              'parameters': [
                {
                  'name': 'status',
                  'in': 'query',
                  'schema': {'type': 'string'},
                  'examples': {
                    'paid': {
                      r'$ref':
                          '#/paths/~1orders/get/parameters/0/examples/missing',
                    },
                  },
                },
              ],
              'responses': {
                '204': {'description': 'Nothing'},
              },
            },
          },
        },
      }),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          'Reference #/paths/~1orders/get/parameters/0/examples/missing '
              'not found',
        ),
      ),
    );
  });

  test('throws when examples of two operations reference each other', () {
    expect(
      () => Importer().import({
        'openapi': '3.0.3',
        'info': {'title': 'Orders', 'version': '1'},
        'paths': {
          '/orders': {
            'get': {
              'operationId': 'listOrders',
              'parameters': [
                {
                  'name': 'status',
                  'in': 'query',
                  'schema': {'type': 'string'},
                  'examples': {
                    'paid': {
                      r'$ref':
                          '#/paths/~1drafts/get/parameters/0/examples/paid',
                    },
                  },
                },
              ],
              'responses': {
                '204': {'description': 'Nothing'},
              },
            },
          },
          '/drafts': {
            'get': {
              'operationId': 'listDrafts',
              'parameters': [
                {
                  'name': 'status',
                  'in': 'query',
                  'schema': {'type': 'string'},
                  'examples': {
                    'paid': {
                      r'$ref':
                          '#/paths/~1orders/get/parameters/0/examples/paid',
                    },
                  },
                },
              ],
              'responses': {
                '204': {'description': 'Nothing'},
              },
            },
          },
        },
      }),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          startsWith('Cyclic example reference:'),
        ),
      ),
    );
  });
}
