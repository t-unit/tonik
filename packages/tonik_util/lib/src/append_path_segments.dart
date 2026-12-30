import 'package:tonik_util/src/encoding/encoding_exception.dart';

/// Appends [segments] to [basePath], separated by slashes.
///
/// Throws an [EncodingException] when a segment is `.` or `..`. [Uri] removes
/// such segments, which would send the request to a different path.
String appendPathSegments(String basePath, List<String> segments) {
  for (final segment in segments) {
    if (segment == '.' || segment == '..') {
      throw EncodingException(
        'The path segment "$segment" would send the request to a different '
        'path.',
      );
    }
  }
  final base = basePath.endsWith('/')
      ? basePath.substring(0, basePath.length - 1)
      : basePath;
  return '$base/${segments.join('/')}';
}
