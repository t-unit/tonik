import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  const rootServer = {'url': 'https://api.example.com'};
  const pathServer = {'url': 'https://files.example.com'};
  const operationServer = {'url': 'https://upload.example.com'};

  List<Server> importServers({
    List<Map<String, Object?>>? root,
    List<Map<String, Object?>>? path,
    List<Map<String, Object?>>? operation,
  }) {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'servers': ?root,
      'paths': {
        '/files': {
          'servers': ?path,
          'post': {
            'operationId': 'uploadFile',
            'servers': ?operation,
            'responses': {
              '200': {'description': 'Success'},
            },
          },
        },
      },
    });
    return api.operations.single.servers;
  }

  const importedPathServer = Server(
    url: 'https://files.example.com',
    name: null,
    description: null,
    variables: [],
  );
  const importedOperationServer = Server(
    url: 'https://upload.example.com',
    name: null,
    description: null,
    variables: [],
  );

  test('operation without overrides has no servers', () {
    expect(importServers(root: [rootServer]), isEmpty);
  });

  test('path servers replace root servers', () {
    expect(importServers(root: [rootServer], path: [pathServer]), [
      importedPathServer,
    ]);
  });

  test('operation servers replace root servers', () {
    expect(importServers(root: [rootServer], operation: [operationServer]), [
      importedOperationServer,
    ]);
  });

  test('operation servers replace path servers', () {
    expect(
      importServers(
        root: [rootServer],
        path: [pathServer],
        operation: [operationServer],
      ),
      [importedOperationServer],
    );
  });

  test('overrides apply without root servers', () {
    expect(importServers(operation: [operationServer]), [
      importedOperationServer,
    ]);
  });

  test('empty operation servers fall back to path servers', () {
    expect(
      importServers(root: [rootServer], path: [pathServer], operation: []),
      [importedPathServer],
    );
  });

  test('empty path servers fall back to root servers', () {
    expect(importServers(root: [rootServer], path: []), isEmpty);
  });

  test('path servers identical to root servers are not an override', () {
    expect(importServers(root: [rootServer], path: [rootServer]), isEmpty);
  });

  test('operation servers identical to root servers undo a path override', () {
    expect(
      importServers(
        root: [rootServer],
        path: [pathServer],
        operation: [rootServer],
      ),
      isEmpty,
    );
  });

  test('part of the root servers is an override', () {
    expect(
      importServers(
        root: [rootServer, operationServer],
        operation: [operationServer],
      ),
      [importedOperationServer],
    );
  });

  test('keeps server order, name, description and variables', () {
    expect(
      importServers(
        root: [rootServer],
        operation: [
          {
            'url': 'https://{region}.example.com',
            'name': 'Regional',
            'description': 'Regional upload server',
            'variables': {
              'region': {
                'default': 'us',
                'enum': ['us', 'eu'],
                'description': 'Upload region',
              },
            },
          },
          pathServer,
        ],
      ),
      const [
        Server(
          url: 'https://{region}.example.com',
          name: 'Regional',
          description: 'Regional upload server',
          variables: [
            ServerVariable(
              name: 'region',
              defaultValue: 'us',
              enumValues: ['us', 'eu'],
              description: 'Upload region',
            ),
          ],
        ),
        importedPathServer,
      ],
    );
  });

  test('uses the servers of a referenced path item', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'servers': [rootServer],
      'paths': {
        '/files': {r'$ref': '#/components/pathItems/Files'},
      },
      'components': {
        'pathItems': {
          'Files': {
            'servers': [pathServer],
            'get': {
              'operationId': 'listFiles',
              'responses': {
                '200': {'description': 'Success'},
              },
            },
          },
        },
      },
    });

    expect(api.operations.single.servers, [importedPathServer]);
  });

  test('overrides are not added to the API servers', () {
    final api = Importer().import({
      'openapi': '3.1.0',
      'info': {'title': 'Test API', 'version': '1.0.0'},
      'servers': [rootServer],
      'paths': {
        '/files': {
          'servers': [pathServer],
          'get': {
            'operationId': 'listFiles',
            'servers': [operationServer],
            'responses': {
              '200': {'description': 'Success'},
            },
          },
        },
      },
    });

    expect(api.servers.map((server) => server.url), [
      'https://api.example.com',
    ]);
  });
}
