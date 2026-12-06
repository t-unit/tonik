import 'dart:convert';

import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('encodeJsonHeaderValue', () {
    test('leaves pure-ASCII JSON identical to jsonEncode', () {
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
      expect(encoded, jsonEncode(value));
      expect(jsonDecode(encoded), value);
    });

    test('escapes non-ASCII characters as lowercase unicode escapes', () {
      final value = {'name': 'Zoë'};

      final encoded = encodeJsonHeaderValue(value);

      expect(encoded, r'{"name":"Zo\u00eb"}');
      expect(jsonDecode(encoded), value);
    });

    test('escapes astral characters as surrogate-pair escapes', () {
      const value = '😀';

      final encoded = encodeJsonHeaderValue(value);

      expect(encoded, r'"\ud83d\ude00"');
      expect(jsonDecode(encoded), value);
    });

    test('escapes DEL', () {
      const value = 'a\u007fb';

      final encoded = encodeJsonHeaderValue(value);

      expect(encoded, r'"a\u007fb"');
      expect(jsonDecode(encoded), value);
    });

    test('encodes null as the JSON null literal', () {
      expect(encodeJsonHeaderValue(null), 'null');
    });
  });
}
