import 'dart:convert';

/// Encodes [json] as JSON text that is a valid HTTP header field-value.
///
/// DEL and non-ASCII code units are escaped as `\uXXXX`, which keeps the
/// same JSON value while making the result pure ASCII.
String encodeJsonHeaderValue(Object? json) {
  final encoded = jsonEncode(json);
  final buffer = StringBuffer();
  for (final unit in encoded.codeUnits) {
    if (unit >= 0x7f) {
      buffer.write('\\u${unit.toRadixString(16).padLeft(4, '0')}');
    } else {
      buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}
