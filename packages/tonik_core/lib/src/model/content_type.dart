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

/// A parameter or header's `content` media type; the parser only produces
/// json or text.
typedef ContentSerialization = ({
  ContentType contentType,
  TextEncoding textEncoding,
});
