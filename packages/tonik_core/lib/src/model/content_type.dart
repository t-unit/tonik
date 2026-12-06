import 'package:tonik_core/src/model/text_encoding.dart';

sealed class const ContentTypeMapping();

enum ContentType() implements ContentTypeMapping {
  json,
  text,
  bytes,
  form,
  multipart,
}

enum StreamingContentType() implements ContentTypeMapping {
  ndjson,
  jsonLines,
  jsonSequence,
  sse,
}

/// Serializes a parameter or header value as a media type instead of by
/// style, as declared through the OpenAPI `content` field. The parser only
/// produces json or text content types.
typedef ContentSerialization = ({
  ContentType contentType,
  String rawContentType,
  TextEncoding textEncoding,
});
