import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  CompositionApi buildApi(String responseBody) {
    return CompositionApi(
      CustomServer(
        baseUrl: baseUrl,
        serverConfig: testServerConfig(
          headers: {'X-Response-Body': responseBody},
        ),
      ),
    );
  }

  Future<OneOfDoubleOrString> decodeDoubleOrString(String responseBody) async {
    final api = buildApi(responseBody);
    final result = await api.echoOneOfDoubleOrString(
      body: const OneOfDoubleOrStringString(''),
    );
    return requireSuccess(result).value;
  }

  Future<OneOfDoubleOrNull?> decodeDoubleOrNull(String responseBody) async {
    final api = buildApi(responseBody);
    final result = await api.echoOneOfDoubleOrNull(
      body: const $RawOneOfDoubleOrNullDouble(0),
    );
    return requireSuccess(result).value;
  }

  group('OneOfDoubleOrString [double, string]', () {
    test('integer 7 decodes to the double variant as 7.0', () async {
      expect(
        await decodeDoubleOrString('7'),
        const OneOfDoubleOrStringDouble(7),
      );
    });

    test('fractional double 7.5 decodes to the double variant', () async {
      expect(
        await decodeDoubleOrString('7.5'),
        const OneOfDoubleOrStringDouble(7.5),
      );
    });

    test('string "seven" decodes to the string variant', () async {
      expect(
        await decodeDoubleOrString('"seven"'),
        const OneOfDoubleOrStringString('seven'),
      );
    });
  });

  group('OneOfDoubleOrNull [double, null]', () {
    test('integer 7 decodes to the double variant as 7.0', () async {
      expect(
        await decodeDoubleOrNull('7'),
        const $RawOneOfDoubleOrNullDouble(7),
      );
    });

    test('fractional double 7.5 decodes to the double variant', () async {
      expect(
        await decodeDoubleOrNull('7.5'),
        const $RawOneOfDoubleOrNullDouble(7.5),
      );
    });

    test('null decodes to null', () async {
      expect(await decodeDoubleOrNull('null'), isNull);
    });
  });
}
