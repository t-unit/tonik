import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  group('NullableRefMemberHolder', () {
    test('fromJson decodes an explicit null value to null', () {
      final holder = NullableRefMemberHolder.fromJson(const {'value': null});

      expect(holder.value, isNull);
    });

    test('json roundtrip preserves an explicit null value', () {
      final holder = NullableRefMemberHolder.fromJson(const {'value': null});

      expect(holder.toJson(), {'value': null});
    });

    test('json roundtrip preserves an integer value', () {
      final holder = NullableRefMemberHolder.fromJson(const {'value': 7});

      expect(holder.toJson(), {'value': 7});
    });

    test('json roundtrip preserves a string value', () {
      final holder = NullableRefMemberHolder.fromJson(const {'value': 'seven'});

      expect(holder.toJson(), {'value': 'seven'});
    });
  });
}
