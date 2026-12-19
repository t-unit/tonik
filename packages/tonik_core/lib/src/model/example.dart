import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
class const Example({
  required final String? name,
  required final String? summary,
  required final String? description,

  /// The example as it looks on the wire, such as a form-encoded body.
  required final String? serializedValue,

  /// Whether the example has a data value. When false, [value] is null
  /// and only [serializedValue] describes the example.
  required final bool hasValue,
  required final Object? value,
}) {
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Example) return false;
    return name == other.name &&
        summary == other.summary &&
        description == other.description &&
        serializedValue == other.serializedValue &&
        hasValue == other.hasValue &&
        const DeepCollectionEquality().equals(value, other.value);
  }

  @override
  int get hashCode => Object.hash(
    name,
    summary,
    description,
    serializedValue,
    hasValue,
    const DeepCollectionEquality().hash(value),
  );

  @override
  String toString() =>
      'Example(name: $name, summary: $summary, '
      'description: $description, serializedValue: $serializedValue, '
      'hasValue: $hasValue, value: $value)';
}
