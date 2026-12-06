import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('decodeJsonHeaderValue', () {
    test('decodes a JSON object', () {
      expect(
        decodeJsonHeaderValue('{"a":"x,y","n":1}', context: 'X-Filter'),
        {'a': 'x,y', 'n': 1},
      );
    });

    test('decodes the JSON null literal as null', () {
      expect(decodeJsonHeaderValue('null', context: 'X-Filter'), isNull);
    });

    test('throws ResponseDecodingException naming the header and error offset '
        'for malformed JSON', () {
      expect(
        () => decodeJsonHeaderValue('{"a":x}', context: 'X-Filter'),
        throwsA(
          isA<ResponseDecodingException>().having(
            (e) => e.message,
            'message',
            '''Invalid JSON in response header X-Filter: Unexpected character at offset 5''',
          ),
        ),
      );
    });

    test('throws ResponseDecodingException for an empty value', () {
      expect(
        () => decodeJsonHeaderValue('', context: 'X-Filter'),
        throwsA(
          isA<ResponseDecodingException>().having(
            (e) => e.message,
            'message',
            '''Invalid JSON in response header X-Filter: Unexpected end of input at offset 0''',
          ),
        ),
      );
    });
  });
}
