import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('anyOf writes an unset boolean tag as a boolean and roundtrips', () {
    const result = SyncResultAnyOf(
      syncSuccess: SyncSuccess(url: 'https://a.example/1'),
    );

    final json = result.toJson();

    expect(json, {'success': true, 'url': 'https://a.example/1'});
    expect(
      SyncResultAnyOf.fromJson(json).syncSuccess,
      const SyncSuccess(success: true, url: 'https://a.example/1'),
    );
  });
}
