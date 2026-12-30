import 'package:meta/meta.dart';

/// The raw (unescaped) value of a parameter: text, a list, or an object.
sealed class const ParameterValue() {
  /// Base constructor for the value subclasses.
  this;
}

/// A [ParameterValue] holding the properties of an object.
@immutable
final class const ObjectParameterValue(
  /// The raw (unescaped) property values.
  final Map<String, PropertyValue> properties,
) extends ParameterValue {
  /// Creates an object value.
  this;
}

/// A style-neutral property value carrying whether it originated as a single
/// scalar or as an array, so the distinction survives until encode time.
///
/// A plain `Map<String, List<String>>` cannot tell `scalar('x')` from
/// `array(['x'])`, and an array's element boundaries must be preserved so an
/// encoder can choose between repeated keys and a comma-joined value.
sealed class const PropertyValue() extends ParameterValue {
  /// Base constructor for the value subclasses.
  this;

  /// A single raw (unescaped) value.
  const factory scalar(String value) = ScalarPropertyValue;

  /// Raw (unescaped) array elements whose boundaries survive until encode time.
  const factory array(List<String> values) = ArrayPropertyValue;
}

/// A [PropertyValue] holding a single raw value.
@immutable
final class const ScalarPropertyValue(
  /// The raw (unescaped) value.
  final String value,
) extends PropertyValue {
  /// Creates a scalar value.
  this;
}

/// A [PropertyValue] holding raw array elements.
@immutable
final class const ArrayPropertyValue(
  /// The raw (unescaped) elements.
  final List<String> values,
) extends PropertyValue {
  /// Creates an array value.
  this;
}
