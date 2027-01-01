import 'dart:convert';

import 'package:tonik_util/src/encoding/encodable.dart';
import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/form_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/form_field_encoding.dart';
import 'package:tonik_util/src/encoding/json_deep_object_encoder.dart';
import 'package:tonik_util/src/encoding/label_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/matrix_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';
import 'package:tonik_util/src/encoding/pipe_delimited_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/property_value.dart';
import 'package:tonik_util/src/encoding/property_value_form_encoder.dart';
import 'package:tonik_util/src/encoding/property_value_style_encoders.dart';
import 'package:tonik_util/src/encoding/simple_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/space_delimited_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/uri_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/uri_value_encoder.dart';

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

/// Shared parameter encoding for `oneOf`, `anyOf`, and `allOf` models.
///
/// Subclasses only supply [toParameterValue]. Every style encodes that value.
abstract class const CompositeParameterEncodable(super._typeName)
    extends ObjectParameterEncodable {
  /// Creates the base for a model whose type name appears in error messages.
  this;

  /// The raw value to send, or `null` when there is nothing to send.
  ParameterValue? toParameterValue({bool allowEmpty = true});

  @override
  Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) =>
      switch (toParameterValue(allowEmpty: allowEmpty)) {
        null => {},
        ObjectParameterValue(:final properties) => properties,
        PropertyValue() => super.parameterProperties(allowEmpty: allowEmpty),
      };

  @override
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    null => '',
    ScalarPropertyValue(:final value) => value.uriEncode(
      allowEmpty: allowEmpty,
      textEncoding: textEncoding,
      useQueryComponent: useQueryComponent,
      allowReserved: allowReserved,
    ),
    ArrayPropertyValue() || ObjectParameterValue() => super.uriEncode(
      allowEmpty: allowEmpty,
      textEncoding: textEncoding,
    ),
  };

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    null => '',
    ScalarPropertyValue(:final value) => value.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    ),
    ArrayPropertyValue(:final values) => values.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    ),
    ObjectParameterValue(:final properties) => properties.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    ),
  };

  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    null => const [],
    ScalarPropertyValue(:final value) => value.toForm(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      textEncoding: textEncoding,
      useQueryComponent: useQueryComponent,
      allowReserved: allowReserved,
    ),
    ArrayPropertyValue(:final values) => values.toForm(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      textEncoding: textEncoding,
      useQueryComponent: useQueryComponent,
      allowReserved: allowReserved,
    ),
    ObjectParameterValue(:final properties) => properties.toForm(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      textEncoding: textEncoding,
      useQueryComponent: useQueryComponent,
      allowReserved: allowReserved,
      fieldEncodings: fieldEncodings,
    ),
  };

  @override
  String toLabel({required bool explode, required bool allowEmpty}) =>
      switch (toParameterValue(allowEmpty: allowEmpty)) {
        null => '',
        ScalarPropertyValue(:final value) => value.toLabel(
          explode: explode,
          allowEmpty: allowEmpty,
        ),
        ArrayPropertyValue(:final values) => values.toLabel(
          explode: explode,
          allowEmpty: allowEmpty,
        ),
        ObjectParameterValue(:final properties) => properties.toLabel(
          explode: explode,
          allowEmpty: allowEmpty,
        ),
      };

  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    null => '',
    ScalarPropertyValue(:final value) => value.toMatrix(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
    ),
    ArrayPropertyValue(:final values) => values.toMatrix(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
    ),
    ObjectParameterValue(:final properties) => properties.toMatrix(
      paramName,
      explode: explode,
      allowEmpty: allowEmpty,
    ),
  };

  @override
  List<ParameterEntry> toPipeDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
    bool explode = false,
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    ArrayPropertyValue(:final values) => [
      for (final value in values.toPipeDelimited(
        explode: explode,
        allowEmpty: allowEmpty,
        allowReserved: allowReserved,
      ))
        (name: encodeUriComponent(paramName), value: value),
    ],
    ObjectParameterValue() when explode => throw EncodingException(
      '$_typeName: pipeDelimited encoding of objects with explode: true is '
      'not defined by the specification',
    ),
    _ => super.toPipeDelimited(
      paramName,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    ),
  };

  @override
  List<ParameterEntry> toSpaceDelimited(
    String paramName, {
    required bool allowEmpty,
    bool allowReserved = false,
    bool explode = false,
  }) => switch (toParameterValue(allowEmpty: allowEmpty)) {
    ArrayPropertyValue(:final values) => [
      for (final value in values.toSpaceDelimited(
        explode: explode,
        allowEmpty: allowEmpty,
        allowReserved: allowReserved,
      ))
        (name: encodeUriComponent(paramName), value: value),
    ],
    ObjectParameterValue() when explode => throw EncodingException(
      '$_typeName: spaceDelimited encoding of objects with explode: true is '
      'not defined by the specification',
    ),
    _ => super.toSpaceDelimited(
      paramName,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    ),
  };
}
