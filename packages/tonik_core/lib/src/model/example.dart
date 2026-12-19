import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
sealed class const Example({
  required final String? name,
  required final String? summary,
  required final String? description,
}) {
  /// The example as it looks on the wire, such as a form-encoded body.
  String? get serializedValue;
}

/// An example with a data value, and optionally its wire form.
@immutable
class const DataExample({
  required super.name,
  required super.summary,
  required super.description,
  required final Object? value,
  @override required final String? serializedValue,
}) extends Example {
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DataExample) return false;
    return name == other.name &&
        summary == other.summary &&
        description == other.description &&
        serializedValue == other.serializedValue &&
        const DeepCollectionEquality().equals(value, other.value);
  }

  @override
  int get hashCode => Object.hash(
    name,
    summary,
    description,
    serializedValue,
    const DeepCollectionEquality().hash(value),
  );

  @override
  String toString() =>
      'DataExample(name: $name, summary: $summary, '
      'description: $description, value: $value, '
      'serializedValue: $serializedValue)';
}

/// An example given only in its wire form.
@immutable
class const SerializedExample({
  required super.name,
  required super.summary,
  required super.description,
  @override required final String serializedValue,
}) extends Example {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SerializedExample &&
          name == other.name &&
          summary == other.summary &&
          description == other.description &&
          serializedValue == other.serializedValue;

  @override
  int get hashCode => Object.hash(name, summary, description, serializedValue);

  @override
  String toString() =>
      'SerializedExample(name: $name, summary: $summary, '
      'description: $description, serializedValue: $serializedValue)';
}
