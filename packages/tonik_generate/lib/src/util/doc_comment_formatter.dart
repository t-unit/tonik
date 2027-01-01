import 'package:tonik_generate/src/util/spec_literal_string.dart';

/// Removes characters that are unsafe in a doc comment.
///
/// Dart treats a lone CR as a line terminator, so any CR surviving into a
/// doc-comment line lets the rest of the text escape the `///` prefix.
/// The analyzer warns about [textDirectionCharacters].
String sanitizeDocText(String text) =>
    text.replaceAll('\r', '').replaceAll(textDirectionCharacters, '');

/// Formats a single string as a doc comment.
///
/// If the string is multiline, each line will be prefixed with '/// '.
/// Returns an empty list if the input is null or empty.
List<String> formatDocComment(String? text) {
  if (text == null) return [];
  final normalized = sanitizeDocText(text);
  if (normalized.isEmpty) return [];

  return normalized.split('\n').map((line) => '/// $line').toList();
}

/// Formats a string as a doc comment with a prefix on the first line.
///
/// The [prefix] is prepended to the first line only. If the text is
/// multiline, continuation lines get the `/// ` prefix without [prefix].
/// Returns an empty list if [text] is null or empty.
List<String> formatDocCommentWithPrefix(String prefix, String? text) {
  if (text == null) return [];
  final normalized = sanitizeDocText(text);
  if (normalized.isEmpty) return [];
  return formatDocComment('$prefix$normalized');
}

/// Formats a list of strings as doc comments.
///
/// Each string in the list is processed with [formatDocComment],
/// and the results are flattened into a single list.
/// Null and empty strings are filtered out.
/// Returns an empty list if the input is null or empty.
List<String> formatDocComments(List<String?>? texts) {
  if (texts == null || texts.isEmpty) {
    return [];
  }

  final result = <String>[];

  for (final text in texts) {
    if (text != null && text.isNotEmpty) {
      result.addAll(formatDocComment(text));
    }
  }

  return result;
}
