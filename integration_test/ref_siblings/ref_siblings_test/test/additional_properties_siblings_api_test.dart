import 'dart:convert';

import 'package:ref_siblings_api/ref_siblings_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late AdditionalPropertiesSiblingsApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = AdditionalPropertiesSiblingsApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '200'}),
      ),
    );
  });

  test('named schema keeps additional properties', () async {
    final response = await api.createLabeledEntity(
      body: LabeledEntity.fromJson(const {'name': 'db', 'env': 'prod'}),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {'name': 'db', 'env': 'prod'});
    expect(success.value.toJson(), {'name': 'db', 'env': 'prod'});
  });

  test('inline property keeps additional properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'inline': {'name': 'db', 'env': 'prod'},
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'inline': {'name': 'db', 'env': 'prod'},
    });
    expect(success.value.toJson(), {
      'inline': {'name': 'db', 'env': 'prod'},
    });
  });

  test('array items keep additional properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'items': [
          {'name': 'db', 'env': 'prod'},
        ],
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'items': [
        {'name': 'db', 'env': 'prod'},
      ],
    });
    expect(success.value.toJson(), {
      'items': [
        {'name': 'db', 'env': 'prod'},
      ],
    });
  });

  test(r'$ref to the named schema keeps additional properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'labeled': {'name': 'db', 'env': 'prod'},
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'labeled': {'name': 'db', 'env': 'prod'},
    });
    expect(success.value.toJson(), {
      'labeled': {'name': 'db', 'env': 'prod'},
    });
  });

  test('untyped additional properties keep their JSON values', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'open': {
          'name': 'db',
          'replicas': 3,
          'zones': ['a', 'b'],
        },
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'open': {
        'name': 'db',
        'replicas': 3,
        'zones': ['a', 'b'],
      },
    });
    expect(success.value.toJson(), {
      'open': {
        'name': 'db',
        'replicas': 3,
        'zones': ['a', 'b'],
      },
    });
  });

  test('closed entity keeps its declared properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'closed': {'name': 'db'},
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'closed': {'name': 'db'},
    });
    expect(success.value.toJson(), {
      'closed': {'name': 'db'},
    });
  });

  test('nullable target keeps null and additional properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'maybes': [
          null,
          {'name': 'db', 'env': 'prod'},
        ],
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'maybes': [
        null,
        {'name': 'db', 'env': 'prod'},
      ],
    });
    expect(success.value.toJson(), {
      'maybes': [
        null,
        {'name': 'db', 'env': 'prod'},
      ],
    });
  });

  test('target with its own map keeps additional properties', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'tagged': {'name': 'db', 'env': 'prod'},
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'tagged': {'name': 'db', 'env': 'prod'},
    });
    expect(success.value.toJson(), {
      'tagged': {'name': 'db', 'env': 'prod'},
    });
  });

  test('array target keeps its values', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {
        'codes': ['db', 'cache'],
      }),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'codes': ['db', 'cache'],
    });
    expect(success.value.toJson(), {
      'codes': ['db', 'cache'],
    });
  });

  test('union target keeps a string value', () async {
    final response = await api.createEntityCatalog(
      body: EntityCatalog.fromJson(const {'codeOrEntity': 'db'}),
    );

    final success = requireSuccess(response);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {'codeOrEntity': 'db'});
    expect(success.value.toJson(), {'codeOrEntity': 'db'});
  });
}
