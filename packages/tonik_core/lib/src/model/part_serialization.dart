import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// How one property of a multipart body is sent.
///
/// A `contentType` is the value of the part's `Content-Type` header.
@immutable
sealed class const PartSerialization();

/// One part with the value as JSON.
final class const JsonPart({required final String contentType})
    extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is JsonPart && contentType == other.contentType;

  @override
  int get hashCode => Object.hash(JsonPart, contentType);

  @override
  String toString() => 'JsonPart(contentType: $contentType)';
}

/// One part with the value as text.
final class const TextPart({
  /// Null when the document gives an array or tuple a style, and so no content
  /// type for its items.
  required final String? contentType,
}) extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is TextPart && contentType == other.contentType;

  @override
  int get hashCode => Object.hash(TextPart, contentType);

  @override
  String toString() => 'TextPart(contentType: $contentType)';
}

/// One part with an object or map, such as `env=prod&team=core`.
final class const UrlEncodedPart({required final String contentType})
    extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is UrlEncodedPart && contentType == other.contentType;

  @override
  int get hashCode => Object.hash(UrlEncodedPart, contentType);

  @override
  String toString() => 'UrlEncodedPart(contentType: $contentType)';
}

/// One part with a file name.
final class const FilePart({required final String contentType})
    extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is FilePart && contentType == other.contentType;

  @override
  int get hashCode => Object.hash(FilePart, contentType);

  @override
  String toString() => 'FilePart(contentType: $contentType)';
}

/// An object, map or union with a style: one part per property when [explode]
/// is true, otherwise one part with everything joined by [delimiter].
final class const StyledPart({
  required final bool explode,
  required final String delimiter,
}) extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is StyledPart &&
      explode == other.explode &&
      delimiter == other.delimiter;

  @override
  int get hashCode => Object.hash(StyledPart, explode, delimiter);

  @override
  String toString() => 'StyledPart(explode: $explode, delimiter: $delimiter)';
}

/// One part per nested value, such as `address[city]`.
final class const DeepObjectPart() extends PartSerialization {
  @override
  bool operator ==(Object other) => other is DeepObjectPart;

  @override
  int get hashCode => (DeepObjectPart).hashCode;

  @override
  String toString() => 'DeepObjectPart()';
}

/// One part per array item.
final class const RepeatedPart({required final PartSerialization item})
    extends PartSerialization {
  @override
  bool operator ==(Object other) => other is RepeatedPart && item == other.item;

  @override
  int get hashCode => Object.hash(RepeatedPart, item);

  @override
  String toString() => 'RepeatedPart(item: $item)';
}

/// One part with all array items, such as `a,b`.
final class const JoinedPart({required final String delimiter})
    extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is JoinedPart && delimiter == other.delimiter;

  @override
  int get hashCode => Object.hash(JoinedPart, delimiter);

  @override
  String toString() => 'JoinedPart(delimiter: $delimiter)';
}

/// One part per tuple position and rest item.
final class const TuplePart({
  required final List<PartSerialization> elements,
  required final PartSerialization? rest,
}) extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is TuplePart &&
      const ListEquality<PartSerialization>().equals(
        elements,
        other.elements,
      ) &&
      rest == other.rest;

  @override
  int get hashCode => Object.hash(TuplePart, Object.hashAll(elements), rest);

  @override
  String toString() => 'TuplePart(elements: $elements, rest: $rest)';
}

/// The value cannot be sent. Generated code throws [reason].
final class const UnsupportedPart({required final String reason})
    extends PartSerialization {
  @override
  bool operator ==(Object other) =>
      other is UnsupportedPart && reason == other.reason;

  @override
  int get hashCode => Object.hash(UnsupportedPart, reason);

  @override
  String toString() => 'UnsupportedPart(reason: $reason)';
}
