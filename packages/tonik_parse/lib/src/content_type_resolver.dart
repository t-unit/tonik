import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;

core.ContentType resolveContentType(
  String mediaType, {
  required Map<String, core.ContentTypeMapping> contentTypes,
  required Logger log,
}) => switch (resolveContentTypeMapping(
  mediaType,
  contentTypes: contentTypes,
  log: log,
)) {
  final core.ContentType contentType => contentType,
  core.StreamingContentType() => core.ContentType.bytes,
};

({core.TextEncoding encoding, String wireContentType}) resolveTextEncoding(
  String rawContentType, {
  required bool applicable,
}) {
  if (!applicable) {
    return (encoding: core.TextEncoding.utf8, wireContentType: rawContentType);
  }

  final match = _charsetPattern.firstMatch(rawContentType);
  final charset = match?.group(3)?.toLowerCase();
  final encoding = switch (charset) {
    null || 'utf-8' || 'utf8' => core.TextEncoding.utf8,
    'iso-8859-1' || 'latin1' => core.TextEncoding.latin1,
    'us-ascii' || 'ascii' => core.TextEncoding.ascii,
    _ => null,
  };
  if (encoding != null) {
    return (encoding: encoding, wireContentType: rawContentType);
  }

  final quote = match!.group(2) == '"' ? '"' : '';
  final wireContentType = rawContentType.replaceRange(
    match.start,
    match.end,
    '${match.group(1)}${quote}utf-8$quote',
  );
  return (encoding: core.TextEncoding.utf8, wireContentType: wireContentType);
}

final _charsetPattern = RegExp(
  r'((?:^|;)\s*charset\s*=\s*)("?)([^";\s]+)("?)',
  caseSensitive: false,
);

core.ContentTypeMapping resolveContentTypeMapping(
  String mediaType, {
  required Map<String, core.ContentTypeMapping> contentTypes,
  required Logger log,
}) {
  final lowerMediaType = mediaType.toLowerCase().split(';').first.trim();

  // Overrides may target either the raw media type or its parameter-stripped
  // form.
  if (contentTypes.containsKey(mediaType)) {
    return contentTypes[mediaType]!;
  }
  if (contentTypes.containsKey(lowerMediaType)) {
    return contentTypes[lowerMediaType]!;
  }
  switch (lowerMediaType) {
    case 'application/x-ndjson':
      return core.StreamingContentType.ndjson;
    case 'application/jsonl':
      return core.StreamingContentType.jsonLines;
    case 'application/json-seq':
      return core.StreamingContentType.jsonSequence;
    case 'text/event-stream':
      return core.StreamingContentType.sse;
    case 'application/json':
      return core.ContentType.json;
    case 'text/plain':
      return core.ContentType.text;
    case 'application/octet-stream':
      return core.ContentType.bytes;
    case 'application/x-www-form-urlencoded':
      return core.ContentType.form;
    case 'multipart/form-data':
      return core.ContentType.multipart;
    // "+json" suffix types like vnd.api+json or problem+json carry a JSON
    // payload despite not being literally application/json.
    case final type when type.endsWith('+json'):
      return core.ContentType.json;
    default:
      log.warning(
        'Unknown content type "$mediaType", defaulting to bytes. '
        'Configure explicit content type in tonik.yaml if needed.',
      );
      return core.ContentType.bytes;
  }
}
