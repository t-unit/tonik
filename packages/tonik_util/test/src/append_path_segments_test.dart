import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('segments are appended to the base path', () {
    expect(appendPathSegments('/v1', ['users', '42']), '/v1/users/42');
  });

  test('trailing slash of the base path is not doubled', () {
    expect(appendPathSegments('/v1/', ['users', '42']), '/v1/users/42');
  });

  test('empty segments are kept', () {
    expect(appendPathSegments('/v1', ['a', '', 'b', '']), '/v1/a//b/');
  });

  test('no segments leave a trailing slash', () {
    expect(appendPathSegments('/v1', []), '/v1/');
  });

  test('segments that only contain or start with dots are kept', () {
    expect(appendPathSegments('', ['...', '.a', '..b']), '/.../.a/..b');
  });

  test('single dot segment throws', () {
    expect(
      () => appendPathSegments('/v1', ['users', '.', 'x']),
      throwsA(
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'The path segment "." would send the request to a different path.',
        ),
      ),
    );
  });

  test('double dot segment throws', () {
    expect(
      () => appendPathSegments('/v1', ['users', '..', 'x']),
      throwsA(
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'The path segment ".." would send the request to a different path.',
        ),
      ),
    );
  });
}
