import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('encodeJsonHeaderValue', () {
    test('leaves pure-ASCII JSON unescaped', () {
      final value = {
        'name': 'Ann',
        'tags': ['a', 'b'],
        'n': 1.5,
        'ok': true,
        'none': null,
      };

      final encoded = encodeJsonHeaderValue(value);

      expect(
        encoded,
        '{"name":"Ann","tags":["a","b"],"n":1.5,"ok":true,"none":null}',
      );
    });

    test('escapes non-ASCII characters as lowercase unicode escapes', () {
      expect(
        encodeJsonHeaderValue({'name': 'Zoë'}),
        r'{"name":"Zo\u00eb"}',
      );
    });

    test('escapes astral characters as surrogate-pair escapes', () {
      expect(encodeJsonHeaderValue('😀'), r'"\ud83d\ude00"');
    });

    test('escapes DEL', () {
      expect(encodeJsonHeaderValue('a\u007fb'), r'"a\u007fb"');
    });

    test('encodes null as the JSON null literal', () {
      expect(encodeJsonHeaderValue(null), 'null');
    });
  });
}
