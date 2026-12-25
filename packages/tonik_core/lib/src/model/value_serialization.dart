import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';

sealed class const QueryParameterSerialization();

sealed class const PathParameterSerialization();

sealed class const CookieParameterSerialization();

sealed class const RequestHeaderSerialization();

sealed class const ResponseHeaderSerialization();

@immutable
final class const QueryParameterStyle({
  required final QueryParameterEncoding encoding,
  required final bool explode,
  required final bool allowReserved,
}) extends QueryParameterSerialization {
  @override
  bool operator ==(Object other) =>
      other is QueryParameterStyle &&
      encoding == other.encoding &&
      explode == other.explode &&
      allowReserved == other.allowReserved;

  @override
  int get hashCode => Object.hash(encoding, explode, allowReserved);

  @override
  String toString() =>
      'QueryParameterStyle(encoding: $encoding, explode: $explode, '
      'allowReserved: $allowReserved)';
}

/// Content that forms the entire query string, so the name is never sent.
@immutable
final class const QuerystringContent({
  required final ContentSerialization content,
}) extends QueryParameterSerialization {
  @override
  bool operator ==(Object other) =>
      other is QuerystringContent && content == other.content;

  @override
  int get hashCode => Object.hash(QuerystringContent, content);

  @override
  String toString() => 'QuerystringContent(content: $content)';
}

@immutable
final class const PathParameterStyle({
  required final PathParameterEncoding encoding,
  required final bool explode,
}) extends PathParameterSerialization {
  @override
  bool operator ==(Object other) =>
      other is PathParameterStyle &&
      encoding == other.encoding &&
      explode == other.explode;

  @override
  int get hashCode => Object.hash(encoding, explode);

  @override
  String toString() =>
      'PathParameterStyle(encoding: $encoding, explode: $explode)';
}

@immutable
final class const CookieParameterStyle({
  required final CookieParameterEncoding encoding,
  required final bool explode,
}) extends CookieParameterSerialization {
  @override
  bool operator ==(Object other) =>
      other is CookieParameterStyle &&
      encoding == other.encoding &&
      explode == other.explode;

  @override
  int get hashCode => Object.hash(encoding, explode);

  @override
  String toString() =>
      'CookieParameterStyle(encoding: $encoding, explode: $explode)';
}

@immutable
final class const RequestHeaderStyle({
  required final HeaderParameterEncoding encoding,
  required final bool explode,
}) extends RequestHeaderSerialization {
  @override
  bool operator ==(Object other) =>
      other is RequestHeaderStyle &&
      encoding == other.encoding &&
      explode == other.explode;

  @override
  int get hashCode => Object.hash(encoding, explode);

  @override
  String toString() =>
      'RequestHeaderStyle(encoding: $encoding, explode: $explode)';
}

@immutable
final class const ResponseHeaderStyle({
  required final ResponseHeaderEncoding encoding,
  required final bool explode,
}) extends ResponseHeaderSerialization {
  @override
  bool operator ==(Object other) =>
      other is ResponseHeaderStyle &&
      encoding == other.encoding &&
      explode == other.explode;

  @override
  int get hashCode => Object.hash(encoding, explode);

  @override
  String toString() =>
      'ResponseHeaderStyle(encoding: $encoding, explode: $explode)';
}

/// Json, text or form; generators treat bytes and multipart as text.
@immutable
final class const ContentSerialization({
  required final ContentType contentType,
  required final TextEncoding textEncoding,

  /// Per-property encoding for form content. The generator matches entries
  /// to the model's properties by name.
  required final Map<Property, FieldEncoding>? formEncoding,
}) implements
    QueryParameterSerialization,
    PathParameterSerialization,
    CookieParameterSerialization,
    RequestHeaderSerialization,
    ResponseHeaderSerialization {
  static const _formEncodingEquality = MapEquality<Property, FieldEncoding>();

  @override
  bool operator ==(Object other) =>
      other is ContentSerialization &&
      contentType == other.contentType &&
      textEncoding == other.textEncoding &&
      _formEncodingEquality.equals(formEncoding, other.formEncoding);

  @override
  int get hashCode => Object.hash(
    contentType,
    textEncoding,
    _formEncodingEquality.hash(formEncoding),
  );

  @override
  String toString() =>
      'ContentSerialization(contentType: $contentType, '
      'textEncoding: $textEncoding, formEncoding: $formEncoding)';
}
