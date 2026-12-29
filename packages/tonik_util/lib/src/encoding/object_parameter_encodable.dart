import 'dart:convert';

import 'package:tonik_util/src/encoding/encodable.dart';
import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/form_field_encoding.dart';
import 'package:tonik_util/src/encoding/json_deep_object_encoder.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';
import 'package:tonik_util/src/encoding/property_value.dart';
import 'package:tonik_util/src/encoding/property_value_form_encoder.dart';
import 'package:tonik_util/src/encoding/property_value_style_encoders.dart';

/// Shared parameter encoding for object models with typed property values.
///
/// Subclasses supply their property values and JSON representation. Each
/// encoding call obtains its property map through [parameterProperties],
/// except [toDeepObject], which encodes [toJson] to support nested values.
///
/// [parameterProperties] and [uriEncode] throw an [EncodingException] unless
/// the subclass overrides them. The message uses the type name the subclass
/// passes in, so it stays readable in obfuscated builds.
abstract class const ObjectParameterEncodable(final String _typeName)
    implements ParameterEncodable, UriEncodable {
  /// Creates the base for a model whose type name appears in error messages.
  this;

  /// Returns raw property values for the requested empty-value policy.
  Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) =>
      throw EncodingException(
        'parameterProperties not supported for $_typeName',
      );

  @override
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
  }) => throw EncodingException(
    'Cannot uriEncode $_typeName: complex types cannot be URI-encoded',
  );

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) =>
      parameterProperties(allowEmpty: allowEmpty)
          .toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal);

  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) => parameterProperties(allowEmpty: allowEmpty).toForm(
    paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    useQueryComponent: useQueryComponent,
    allowReserved: allowReserved,
    fieldEncodings: fieldEncodings,
    textEncoding: textEncoding,
  );

  @override
  String toLabel({required bool explode, required bool allowEmpty}) =>
      parameterProperties(allowEmpty: allowEmpty)
          .toLabel(explode: explode, allowEmpty: allowEmpty);

  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) =>
      parameterProperties(allowEmpty: allowEmpty)
          .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);

  @override
  List<ParameterEntry> toDeepObject(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    bool allowReserved = false,
  }) => encodeJsonToDeepObject(
    toJson(),
    paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    allowReserved: allowReserved,
  );

  @override
  List<ParameterEntry> toPipeDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) => parameterProperties(allowEmpty: allowEmpty).toPipeDelimited(
    paramName,
    allowEmpty: allowEmpty,
    allowReserved: allowReserved,
  );

  @override
  List<ParameterEntry> toSpaceDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
  }) => parameterProperties(allowEmpty: allowEmpty).toSpaceDelimited(
    paramName,
    allowEmpty: allowEmpty,
    allowReserved: allowReserved,
  );
}
