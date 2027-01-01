import 'dart:convert';

import 'package:ref_siblings_api/ref_siblings_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}';
  });

  test(
    'an operation with examples from another operation sends and reads values',
    () async {
      final api = ReferencedExamplesApi(
        CustomServer(
          baseUrl: baseUrl,
          serverConfig: testServerConfig(headers: {'X-Response-Status': '200'}),
        ),
      );

      final response = await api.createExampleReferencing(
        status: 'paid',
        body: const Pet(name: 'Fluffy'),
      );

      final success = requireSuccess(response);
      expect(success.value.body, const Pet(name: 'Fluffy'));
      expect(success.value.xStatus, isNull);

      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.toString(),
        '$baseUrl/examples/referencing?status=paid',
      );
      expect(jsonDecode(recordedRequest.body!), {'name': 'Fluffy'});
    },
  );
}
