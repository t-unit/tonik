import 'dart:convert';

import 'package:tonik_util/src/encoding/form_field_encoding.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';

/// Marker interface for types that support matrix-style encoding
/// (RFC 6570 Section 3.2.7).
abstract interface class MatrixEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using matrix style parameter encoding.
  ///
  /// The [paramName] is the parameter name used in the path.
  /// When [explode] is true, object properties become separate parameters.
  /// When [allowEmpty] is false, empty values throw an exception.
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  });
}

/// Marker interface for types that support label-style encoding
/// (RFC 6570 Section 3.2.5).
abstract interface class LabelEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using label style parameter encoding.
  ///
  /// When [explode] is true, object properties become key=value pairs.
  /// When [allowEmpty] is false, empty values throw an exception.
  String toLabel({required bool explode, required bool allowEmpty});
}

/// Marker interface for types that support simple-style encoding
/// (RFC 6570 Section 3.2.2).
abstract interface class SimpleEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using simple style parameter encoding.
  ///
  /// When [explode] is true, object properties become key=value pairs.
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [literal] is true, the value is sent without URI encoding (HTTP
  /// header field-values); encode-only — `fromSimple` does not reverse it.
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  });
}

/// Marker interface for types that support form-style encoding
/// (RFC 6570 Section 3.2.8).
abstract interface class FormEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using form style parameter encoding, yielding a list
  /// of `name=value` entries named [paramName] that the caller joins.
  ///
  /// When [explode] is true, object properties and list items become separate
  /// entries; when false the whole value collapses into one entry.
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [useQueryComponent] is true, uses '+' for spaces
  /// (application/x-www-form-urlencoded encoding).
  /// When [allowReserved] is true, reserved characters in encoded data,
  /// including object property names and values, are kept literal except the
  /// form delimiters `& = +`.
  /// [fieldEncodings], keyed by raw property name, lets individual object
  /// properties override [allowReserved]; other encoders ignore it.
  /// [textEncoding] selects the bytes used for percent encoding.
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  });
}

/// Marker interface for types that support deep object encoding.
abstract interface class DeepObjectEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using deepObject style parameter encoding.
  ///
  /// The [paramName] is the base parameter name used for nested keys.
  /// The [explode] parameter must be true; deepObject style always explodes.
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [allowReserved] is true, reserved characters in values are kept
  /// literal except the form delimiters `& = +`; keys stay encoded.
  ///
  /// Returns one entry per scalar:
  /// - object properties are named `paramName[key]`
  /// - array items are named `paramName[key][0]`
  /// - deeper values add one bracket per level
  List<ParameterEntry> toDeepObject(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    bool allowReserved = false,
  });
}

/// Marker interface for types that support pipe-delimited object encoding.
abstract interface class PipeDelimitedEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using pipeDelimited style parameter encoding.
  ///
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [allowReserved] is true, reserved characters in keys and values are
  /// kept literal; the `|` delimiter is unaffected.
  List<ParameterEntry> toPipeDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  });
}

/// Marker interface for types that support space-delimited object encoding.
abstract interface class SpaceDelimitedEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Encodes this value using spaceDelimited style parameter encoding.
  ///
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [allowReserved] is true, reserved characters in keys and values are
  /// kept literal; the `%20` delimiter is unaffected.
  List<ParameterEntry> toSpaceDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  });
}

/// Marker interface for types that support JSON encoding.
abstract interface class JsonEncodable() {
  /// Base constructor for implementing types.
  this;

  /// Converts this value to a JSON-compatible representation.
  ///
  /// Returns a value that can be serialized to JSON:
  /// - For primitives: the primitive value
  /// - For objects: a [Map] with string keys
  /// - For arrays: a [List]
  Object? toJson();
}

/// Marker interface for types that support URI encoding.
///
/// `literal` is intentionally omitted here: it is only passed on
/// statically-typed receivers, never through this marker type.
abstract interface class UriEncodable() {
  /// Base constructor for implementing types.
  this;

  /// URI encodes this value.
  ///
  /// When [allowEmpty] is false, empty values throw an exception.
  /// When [useQueryComponent] is true, uses '+' for spaces
  /// (application/x-www-form-urlencoded encoding).
  /// When [allowReserved] is true, reserved characters are kept literal except
  /// the form delimiters `& = +`.
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent,
    bool allowReserved,
  });
}

/// Combined interface for types that support all standard parameter
/// encoding styles.
abstract interface class ParameterEncodable()
    implements
        MatrixEncodable,
        LabelEncodable,
        SimpleEncodable,
        FormEncodable,
        DeepObjectEncodable,
        PipeDelimitedEncodable,
        SpaceDelimitedEncodable,
        JsonEncodable {
  /// Base constructor for implementing types.
  this;
}
