import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  ItemsApi buildApi(RawRequestServer server) => ItemsApi(
    CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
  );

  test('a form response body decodes into a named immutable list', () async {
    final server = await RawRequestServer.start(
      responseStatusCode: 200,
      responseHeaders: {'content-type': 'application/x-www-form-urlencoded'},
      responseBody: utf8.encode('read,write+all'),
    );

    final response = await buildApi(server).getFormListBody();

    expect(requireSuccess(response).value, ['read', 'write all'].lock);
  });

  test('form response headers decode into named immutable lists', () async {
    final server = await RawRequestServer.start(
      responseHeaders: {'X-Labels': 'red,dark+blue', 'X-Quantities': '1,2'},
    );

    final response = await buildApi(server).getFormListHeaders();

    final value = requireSuccess(response).value;
    expect(value.xLabels, ['red', 'dark blue'].lock);
    expect(value.xQuantities, [1, 2].lock);
  });

  test('an omitted optional form response header decodes as null', () async {
    final server = await RawRequestServer.start(
      responseHeaders: {'X-Labels': 'red'},
    );

    final response = await buildApi(server).getFormListHeaders();

    final value = requireSuccess(response).value;
    expect(value.xLabels, ['red'].lock);
    expect(value.xQuantities, isNull);
  });
}
