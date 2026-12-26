import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  Server buildServer(String url, {Map<String, String> defaults = const {}}) =>
      Server(
        url: url,
        name: null,
        description: null,
        variables: [
          for (final MapEntry(:key, :value) in defaults.entries)
            ServerVariable(
              name: key,
              defaultValue: value,
              enumValues: null,
              description: null,
            ),
        ],
      );

  group('defaultUrl', () {
    test('keeps a URL without variables', () {
      expect(
        buildServer('https://api.example.com/v1').defaultUrl,
        'https://api.example.com/v1',
      );
    });

    test('replaces every variable with its default value', () {
      final server = buildServer(
        'https://{region}.example.com/{version}',
        defaults: {'region': 'eu', 'version': 'v2'},
      );

      expect(server.defaultUrl, 'https://eu.example.com/v2');
    });
  });

  group('isRelative', () {
    test('is false for a URL with a scheme', () {
      expect(buildServer('https://api.example.com').isRelative, isFalse);
    });

    test('is false when a variable provides the scheme', () {
      final server = buildServer(
        '{scheme}://api.example.com',
        defaults: {'scheme': 'https'},
      );

      expect(server.isRelative, isFalse);
    });

    test('is true for root, document and network relative URLs', () {
      expect(buildServer('/v1').isRelative, isTrue);
      expect(buildServer('../v1').isRelative, isTrue);
      expect(buildServer('//api.example.com/v1').isRelative, isTrue);
    });
  });
}
