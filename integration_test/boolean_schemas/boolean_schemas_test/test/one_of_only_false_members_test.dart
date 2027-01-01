import 'package:boolean_schemas_api/boolean_schemas_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('oneOf whose members permit no value', () {
    test('a single member rejects every JSON value', () {
      expect(
        () => SinglePayout.fromJson(const <String, Object?>{}),
        throwsA(isA<JsonDecodingException>()),
      );
    });

    test('two members reject every JSON value', () {
      expect(
        () => EitherPayout.fromJson(const <String, Object?>{}),
        throwsA(isA<JsonDecodingException>()),
      );
    });

    test('a known discriminator value is still rejected', () {
      expect(
        () => DiscriminatedPayout.fromJson(const {'kind': 'CheckPayout'}),
        throwsA(isA<JsonDecodingException>()),
      );
    });

    test('a nullable oneOf round-trips null', () {
      final settings = PayoutSettings.fromJson(const {'payout': null});

      expect(settings.payout, isNull);
      expect(settings.toJson(), {'payout': null});
    });

    test('a nullable oneOf rejects every other JSON value', () {
      expect(
        () => PayoutSettings.fromJson(const {'payout': 'check'}),
        throwsA(isA<JsonDecodingException>()),
      );
    });
  });
}
