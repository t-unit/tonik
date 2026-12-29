import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('root-relative URL replaces the path of the base URL', () {
    expect(
      resolveServerUrl('/b', baseUrl: 'https://example.com/api'),
      'https://example.com/b',
    );
  });

  test('document-relative URL resolves against the base path', () {
    expect(
      resolveServerUrl('../b', baseUrl: 'https://example.com/api/v1/'),
      'https://example.com/api/b',
    );
  });

  test('network-relative URL keeps the scheme of the base URL', () {
    expect(
      resolveServerUrl('//other.example.com/b', baseUrl: 'https://example.com'),
      'https://other.example.com/b',
    );
  });

  test('absolute URL stays unchanged', () {
    expect(
      resolveServerUrl(
        'http://localhost:3000/b',
        baseUrl: 'https://example.com/api',
      ),
      'http://localhost:3000/b',
    );
  });

  test('malformed URL stays unchanged', () {
    expect(
      resolveServerUrl('http://[invalid', baseUrl: 'https://example.com'),
      'http://[invalid',
    );
  });

  test('malformed base URL replaces a relative URL', () {
    expect(
      resolveServerUrl('/b', baseUrl: 'http://[invalid'),
      'http://[invalid',
    );
  });
}
