import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';
import 'package:tonik_util/src/encoding/property_value.dart';
import 'package:tonik_util/src/encoding/property_value_style_encoders.dart';

/// Returns the plain text of a `oneOf`, `anyOf` or `allOf` [value].
///
/// Throws an [EncodingException] for objects and arrays. [context] names the
/// property in the message.
String encodeParameterValueToText(
  ParameterValue? value, {
  required String context,
}) => switch (value) {
  null => '',
  ScalarPropertyValue(:final value) => value,
  ArrayPropertyValue() || ObjectParameterValue() => throw EncodingException(
    'Objects and arrays cannot be sent as plain text (property: $context).',
  ),
};

/// Returns the multipart parts of a `oneOf`, `anyOf` or `allOf` [value].
///
/// Names and values are left unescaped.
List<ParameterEntry> encodeParameterValueToParts(
  ParameterValue? value,
  String name, {
  required bool explode,
  String delimiter = ',',
}) => switch (value) {
  null => const [],
  ScalarPropertyValue(:final value) => [(name: name, value: value)],
  ArrayPropertyValue(:final values) when explode => [
    for (final value in values) (name: name, value: value),
  ],
  ArrayPropertyValue(:final values) => [
    (name: name, value: values.join(delimiter)),
  ],
  ObjectParameterValue() when explode && delimiter != ',' =>
    throw EncodingException(
      'Objects cannot be joined with "$delimiter" when explode is true '
      '(property: $name).',
    ),
  ObjectParameterValue(:final properties) => properties.toRawStyleParts(
    name,
    explode: explode,
    delimiter: delimiter,
  ),
};
