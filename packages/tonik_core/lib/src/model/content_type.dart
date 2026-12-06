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

/// Only json or text; generators treat every non-json value as text.
typedef ContentSerialization = ({
  ContentType contentType,
  TextEncoding textEncoding,
});
