import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';

/// Invisible characters that can make source code look different from what it
/// does. The analyzer warns about them in strings and comments.
final textDirectionCharacters = RegExp(r'[\u202A-\u202E\u2066-\u2069]');

/// Generates a string literal [Expression] for a value from an OpenAPI spec.
///
/// Prefers raw strings to prevent `$` from being interpreted as Dart
/// interpolation. Values containing `\n` or `\r` use escaped non-raw strings
/// because Dart discards a leading whitespace-only line in multiline literals.
/// Escaping also avoids literal carriage-return bytes in generated source.
/// Values containing [textDirectionCharacters] are escaped too.
///
/// Quoting strategy for values that need no escaping:
/// - No single quotes → `r'value'`
/// - Has `'` but no `"` → `r"value"`
/// - No `"""`, and doesn't end with `"` → `r"""value"""`
/// - Otherwise → `'escaped value'` (non-raw)
Expression specLiteralString(String value) =>
    CodeExpression(Code(specLiteralStringCode(value)));

/// Generates a string literal for [method], such as `'GET'`.
///
/// Names with special characters are escaped like any other spec value.
Expression httpMethodLiteral(HttpMethod method) =>
    RegExp(r'^[\w-]+$').hasMatch(method.name)
    ? literalString(method.name)
    : specLiteralString(method.name);

/// Returns a string literal source code snippet for [value].
///
/// Same quoting logic as [specLiteralString] but returns a plain [String]
/// that can be embedded directly in [Code] templates. Prefers raw strings
/// but falls back to an escaped non-raw string for edge cases.
///
/// Values containing `\n`, `\r`, or [textDirectionCharacters] use escaped
/// strings to preserve every character, including a leading whitespace-only
/// line.
String specLiteralStringCode(String value) {
  final needsEscaping =
      value.contains('\n') ||
      value.contains('\r') ||
      value.contains(textDirectionCharacters);

  if (!needsEscaping) {
    if (!value.contains("'")) {
      return "r'$value'";
    }
    if (!value.contains('"')) {
      return 'r"$value"';
    }
    if (!value.contains('"""') && !value.endsWith('"')) {
      return 'r"""$value"""';
    }
  }

  final escaped = _escapeForSingleQuotedDartString(value);
  return "'$escaped'";
}

String _escapeForSingleQuotedDartString(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll("'", r"\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\n', r'\n')
    .replaceAll('\r', r'\r')
    .replaceAllMapped(
      textDirectionCharacters,
      (match) =>
          '\\u${match[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}',
    );
