import 'dart:convert';
import 'dart:io';

import 'package:query_parameters_api/query_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test(
    'query operation sends QUERY with its parameters and JSON body',
    () async {
      final requests = <(String, Uri, String)>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        requests.add((
          request.method,
          request.uri,
          await utf8.decoder.bind(request).join(),
        ));
        request.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write('"found"');
        await request.response.close();
      });
      final api = QueryApi(
        CustomServer(
          baseUrl: 'http://localhost:${server.port}/v1',
          serverConfig: testServerConfig(),
        ),
      );

      final response = await api.testQueryMethod(
        limit: 5,
        body: 'red shoes',
      );

      expect(requireSuccess(response).value, 'found');
      expect(requests, hasLength(1));
      expect(requests.single.$1, 'QUERY');
      expect(requests.single.$2.path, '/v1/search');
      expect(requests.single.$2.queryParameters, {'limit': '5'});
      expect(requests.single.$3, '"red shoes"');
    },
  );
}
