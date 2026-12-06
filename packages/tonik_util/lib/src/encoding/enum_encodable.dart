import 'dart:convert';

import 'package:tonik_util/src/encoding/encodable.dart';
import 'package:tonik_util/src/encoding/form_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/form_field_encoding.dart';
import 'package:tonik_util/src/encoding/label_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/matrix_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';
import 'package:tonik_util/src/encoding/simple_encoder_extensions.dart';
import 'package:tonik_util/src/encoding/uri_encoder_extensions.dart';
import 'package:tonik_util/src/encoding_shape.dart';

/// Encodes a generated enum with `String` values through its [$rawValue].
mixin StringEnumEncodable
    implements
        MatrixEncodable,
        LabelEncodable,
        SimpleEncodable,
        FormEncodable,
        JsonEncodable,
        UriEncodable {
  /// The value sent on the wire.
  ///
  /// An enum's unknown fallback value throws an `EncodingException` here, so
  /// every encoding method below throws for it too.
  String get $rawValue;

  /// Enum values always encode as a single scalar.
  EncodingShape get currentEncodingShape => EncodingShape.simple;

  @override
  String toJson() => $rawValue;

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) => $rawValue.toSimple(
    explode: explode,
    allowEmpty: allowEmpty,
    literal: literal,
  );

  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) => $rawValue.toForm(
    paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    useQueryComponent: useQueryComponent,
    allowReserved: allowReserved,
    textEncoding: textEncoding,
  );

  @override
  String toLabel({required bool explode, required bool allowEmpty}) =>
      $rawValue.toLabel(explode: explode, allowEmpty: allowEmpty);

  @override
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
  }) => $rawValue.uriEncode(
    allowEmpty: allowEmpty,
    textEncoding: textEncoding,
    useQueryComponent: useQueryComponent,
    allowReserved: allowReserved,
  );

  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) => $rawValue.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
}

/// Encodes a generated enum with `int` values through its [$rawValue].
mixin IntEnumEncodable
    implements
        MatrixEncodable,
        LabelEncodable,
        SimpleEncodable,
        FormEncodable,
        JsonEncodable,
        UriEncodable {
  /// The value sent on the wire.
  ///
  /// An enum's unknown fallback value throws an `EncodingException` here, so
  /// every encoding method below throws for it too.
  int get $rawValue;

  /// Enum values always encode as a single scalar.
  EncodingShape get currentEncodingShape => EncodingShape.simple;

  @override
  int toJson() => $rawValue;

  @override
  String toSimple({
    required bool explode,
    required bool allowEmpty,
    bool literal = false,
  }) => $rawValue.toSimple(
    explode: explode,
    allowEmpty: allowEmpty,
    literal: literal,
  );

  @override
  List<ParameterEntry> toForm(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
    Map<String, FormFieldEncoding> fieldEncodings = const {},
  }) => $rawValue.toForm(
    paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    useQueryComponent: useQueryComponent,
    allowReserved: allowReserved,
    textEncoding: textEncoding,
  );

  @override
  String toLabel({required bool explode, required bool allowEmpty}) =>
      $rawValue.toLabel(explode: explode, allowEmpty: allowEmpty);

  @override
  String uriEncode({
    required bool allowEmpty,
    required Encoding textEncoding,
    bool useQueryComponent = false,
    bool allowReserved = false,
  }) => $rawValue.uriEncode(
    allowEmpty: allowEmpty,
    textEncoding: textEncoding,
    useQueryComponent: useQueryComponent,
    allowReserved: allowReserved,
  );

  @override
  String toMatrix(
    String paramName, {
    required bool explode,
    required bool allowEmpty,
  }) => $rawValue.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
}
