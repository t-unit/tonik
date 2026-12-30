import 'package:collection/collection.dart';
import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/property_value.dart';

/// Merges the values of the `anyOf` members that are set.
///
/// Each member comes with its discriminator value, if it has one. The first
/// one is sent as [discriminator] unless a member already sends that property.
ParameterValue? mergeAnyOfValues(
  List<(ParameterValue?, String?)> members, {
  required String typeName,
  String? discriminator,
}) {
  final values = members.map((member) => member.$1).nonNulls.toList();
  final objects = values.whereType<ObjectParameterValue>().toList();
  if (objects.isEmpty) {
    return values.firstOrNull;
  }
  if (objects.length != values.length) {
    throw EncodingException(
      'Ambiguous anyOf encoding for $typeName: '
      'mixing simple and complex values',
    );
  }

  final properties = {for (final object in objects) ...object.properties};
  final discriminatorValue = members
      .where((member) => member.$1 != null)
      .map((member) => member.$2)
      .nonNulls
      .firstOrNull;
  if (discriminator != null && discriminatorValue != null) {
    properties.putIfAbsent(
      discriminator,
      () => PropertyValue.scalar(discriminatorValue),
    );
  }
  return ObjectParameterValue(properties);
}

/// Merges the values of all `allOf` members. Later properties win.
///
/// Returns `null` when every member is `null`.
ParameterValue? mergeAllOfValues(
  List<ParameterValue?> members, {
  required String typeName,
}) {
  final values = members.nonNulls.toList();
  final first = values.firstOrNull;
  switch (first) {
    case null:
      return null;
    case ObjectParameterValue()
        when values.every((value) => value is ObjectParameterValue):
      return ObjectParameterValue({
        for (final object in values.whereType<ObjectParameterValue>())
          ...object.properties,
      });
    case ScalarPropertyValue()
        when values.every((value) => value is ScalarPropertyValue):
      return first;
    case ArrayPropertyValue(values: final expected)
        when values.every((value) => value is ArrayPropertyValue):
      if (values.whereType<ArrayPropertyValue>().any(
        (array) => !const ListEquality<String>().equals(array.values, expected),
      )) {
        throw EncodingException(
          'Inconsistent allOf encoding for $typeName: '
          'all values must encode to the same result',
        );
      }
      return first;
    default:
      throw EncodingException(
        'Cannot encode $typeName: '
        'mixing simple and complex values is not supported',
      );
  }
}

/// Adds a `oneOf` discriminator to object values.
extension ParameterValueDiscriminator on ParameterValue {
  /// Returns an object with [name] set to [value]. Text and lists stay as is.
  ParameterValue withDiscriminator(String name, String value) => switch (this) {
    ObjectParameterValue(:final properties) => ObjectParameterValue({
      ...properties,
      name: PropertyValue.scalar(value),
    }),
    final PropertyValue property => property,
  };
}
