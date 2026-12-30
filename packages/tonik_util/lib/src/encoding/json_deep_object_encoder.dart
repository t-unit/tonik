import 'dart:convert';

import 'package:tonik_util/src/encoding/encoding_exception.dart';
import 'package:tonik_util/src/encoding/parameter_entry.dart';
import 'package:tonik_util/src/encoding/unknown_value_encoding.dart';
import 'package:tonik_util/src/encoding/uri_value_encoder.dart';

/// Encodes a JSON object or array as one deepObject entry per scalar.
///
/// `{'owner': {'team': 'x'}, 'tags': ['a']}` becomes
/// `filter[owner][team]=x` and `filter[tags][0]=a`.
///
/// Null properties are omitted. Null array items become empty strings.
/// With [raw], names and values are not percent-encoded.
List<ParameterEntry> encodeJsonToDeepObject(
  Object? json,
  String paramName, {
  required bool explode,
  required bool allowEmpty,
  required bool allowReserved,
  bool raw = false,
}) {
  if (!explode) {
    throw const EncodingException('deepObject style requires explode=true');
  }
  if (json != null && json is! Map<String, Object?> && json is! List<Object?>) {
    throw EncodingException(
      'Cannot encode ${json.runtimeType} to deepObject style. '
      'DeepObject only supports objects and arrays.',
    );
  }
  final entries = <ParameterEntry>[];

  String encodeName(String name) => raw ? name : encodeUriComponent(name);

  void addValue(String name, Object? value) {
    if (value is! Map<String, Object?> && value is! List<Object?>) {
      final text = value == null
          ? ''
          : encodeUnknownFlatScalar(value, context: name);
      entries.add((
        name: name,
        value: raw
            ? text
            : encodeUriValue(
                text,
                allowReserved: allowReserved,
                useQueryComponent: false,
                textEncoding: utf8,
              ),
      ));
      return;
    }

    final countBefore = entries.length;
    if (value is Map<String, Object?>) {
      for (final MapEntry(:key, :value) in value.entries) {
        if (value != null) addValue('$name[${encodeName(key)}]', value);
      }
    } else if (value is List<Object?>) {
      for (final (index, item) in value.indexed) {
        addValue('$name[$index]', item);
      }
    }
    if (entries.length == countBefore && !allowEmpty) {
      throw const EmptyValueException();
    }
  }

  addValue(encodeName(paramName), json ?? const <String, Object?>{});
  return entries;
}
