import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('oneOf decodes the member mapped to true from a JSON boolean', () {
    final result = UploadResult.fromJson(const {
      'success': true,
      'url': 'https://a.example/1',
    });

    expect(result, isA<UploadResultUploadSuccess>());
    expect(result.toJson(), {'success': true, 'url': 'https://a.example/1'});
  });

  test('oneOf decodes the member mapped to false from a JSON boolean', () {
    final result = UploadResult.fromJson(const {
      'success': false,
      'message': 'Too large',
    });

    expect(result, isA<UploadResultUploadFailure>());
    expect(result.toJson(), {'success': false, 'message': 'Too large'});
  });

  test('oneOf decodes the member mapped to true from a JSON string', () {
    final answer = ConsentAnswer.fromJson(const {
      'granted': 'true',
      'scope': 'email',
    });

    expect(answer, isA<ConsentAnswerConsentGranted>());
    expect(answer.toJson(), {'granted': 'true', 'scope': 'email'});
  });

  test('oneOf writes an unset boolean tag as a boolean and roundtrips', () {
    const result = SyncResultSyncSuccess(
      SyncSuccess(url: 'https://a.example/1'),
    );

    final json = result.toJson();

    expect(json, {'success': true, 'url': 'https://a.example/1'});
    expect(
      SyncResult.fromJson(json),
      const SyncResultSyncSuccess(
        SyncSuccess(success: true, url: 'https://a.example/1'),
      ),
    );
  });
}
