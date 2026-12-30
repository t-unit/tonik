import 'package:path_encoding_api/path_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late CustomServer server;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    server = CustomServer(
      baseUrl: 'http://localhost:${imposterServer.port}/v1',
      serverConfig: testServerConfig(),
    );
  });

  void expectEncodingError(Object? response, String message) {
    expect(response, isTonikError);
    final error = response! as TonikError;
    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having((e) => e.message, 'message', message),
    );
  }

  group('label style', () {
    test('empty list returns an encoding error', () async {
      final response = await LabelApi(server).testLabelArrayString(values: []);

      expectEncodingError(
        response,
        'The path segment "." would send the request to a different path.',
      );
    });

    test('empty exploded list returns an encoding error', () async {
      final response = await LabelApi(server)
          .testLabelArrayStringExplode(values: []);

      expectEncodingError(
        response,
        'The path segment "." would send the request to a different path.',
      );
    });

    test(
      'exploded list of two empty strings returns an encoding error',
      () async {
        final response = await LabelApi(server)
            .testLabelArrayStringExplode(values: ['', '']);

        expectEncodingError(
          response,
          'The path segment ".." would send the request to a different path.',
        );
      },
    );

    test('list with a single null returns an encoding error', () async {
      final response = await LabelApi(server)
          .testLabelArrayNullableString(values: [null]);

      expectEncodingError(
        response,
        'The path segment "." would send the request to a different path.',
      );
    });

    test('empty string returns an encoding error', () async {
      final response = await LabelApi(server)
          .testLabelPrimitiveString(value: '');

      expectEncodingError(
        response,
        'The path segment "." would send the request to a different path.',
      );
    });

    test('single dot returns an encoding error', () async {
      final response = await LabelApi(server)
          .testLabelPrimitiveString(value: '.');

      expectEncodingError(
        response,
        'The path segment ".." would send the request to a different path.',
      );
    });

    test(
      'single dot before another segment returns an encoding error',
      () async {
        final response = await LabelApi(server)
            .testLabelCombined(stringValue: '.', intValue: 1);

        expectEncodingError(
          response,
          'The path segment ".." would send the request to a different path.',
        );
      },
    );

    test('empty list next to a literal suffix is sent', () async {
      final response = await LabelApi(server)
          .testLabelLiteralSuffix(labels: []);

      expect(response, isTonikSuccess);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/reports/..json');
    });

    test(
      'exploded list of three empty strings is sent as three dots',
      () async {
        final response = await LabelApi(server)
            .testLabelArrayStringExplode(values: ['', '', '']);

        expect(response, isTonikSuccess);
        final request = await imposterServer.takeRequest();
        expect(request.uri.path, '/v1/label/array/string/explode/...');
      },
    );
  });

  group('simple style', () {
    test('single dot returns an encoding error', () async {
      final response = await SimpleApi(server).testEmptyPathSegment(id: '.');

      expectEncodingError(
        response,
        'The path segment "." would send the request to a different path.',
      );
    });

    test('two dots return an encoding error', () async {
      final response = await SimpleApi(server).testEmptyPathSegment(id: '..');

      expectEncodingError(
        response,
        'The path segment ".." would send the request to a different path.',
      );
    });
  });
}
