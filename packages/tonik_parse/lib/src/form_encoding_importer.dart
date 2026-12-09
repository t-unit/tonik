import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/model/encoding.dart';
import 'package:tonik_parse/src/model/serialization_style.dart';

/// Imports the `encoding` block of form-urlencoded content.
///
/// Unmatched keys and read-only properties are dropped: the former have no
/// field to describe, the latter are never sent. No per-property content-type
/// default is applied, unlike the multipart path.
Map<core.Property, core.FieldEncoding> importFormEncoding(
  Map<String, Encoding> encodingMap,
  core.Model model, {
  required Logger log,
}) {
  final propertiesByName = _collectFormProperties(model);

  if (propertiesByName == null && encodingMap.isNotEmpty) {
    log.warning(
      'Form-urlencoded content has a non-object schema '
      '(${model.resolved.runtimeType}). Its encoding block '
      '(${encodingMap.keys.join(', ')}) has no fields to describe and '
      'is ignored.',
    );
  }

  final result = <core.Property, core.FieldEncoding>{};
  for (final entry in encodingMap.entries) {
    final encoding = entry.value;
    final property = propertiesByName?[entry.key];

    if (propertiesByName != null && property == null) {
      log.warning(
        'Encoding key "${entry.key}" does not match any property '
        'on the form-urlencoded schema. Ignoring.',
      );
      continue;
    }

    if (property == null || property.isReadOnly) continue;

    result[property] = core.FieldEncoding(
      style: mapEncodingStyle(encoding.style),
      explode: encoding.explode,
      allowReserved: encoding.allowReserved ?? false,
    );
  }
  return result;
}

core.EncodingStyle? mapEncodingStyle(SerializationStyle? style) {
  if (style == null) return null;
  return switch (style) {
    SerializationStyle.form => core.EncodingStyle.form,
    SerializationStyle.spaceDelimited => core.EncodingStyle.spaceDelimited,
    SerializationStyle.pipeDelimited => core.EncodingStyle.pipeDelimited,
    SerializationStyle.deepObject => core.EncodingStyle.deepObject,
    _ => null,
  };
}

/// Maps raw spec property names to their [core.Property] for a form schema.
/// Resolves through alias chains and unions the properties of an `allOf`'s
/// members so composite schemas expose the same names the shared object path
/// emits. Returns null when the schema exposes no named fields.
Map<String, core.Property>? _collectFormProperties(core.Model model) {
  switch (model.resolved) {
    case final core.ClassModel resolved:
      return {for (final p in resolved.properties) p.name: p};
    case final core.AllOfModel resolved:
      final byName = <String, core.Property>{};
      for (final member in resolved.models) {
        final memberProperties = _collectFormProperties(member);
        if (memberProperties != null) byName.addAll(memberProperties);
      }
      return byName.isEmpty ? null : byName;
    default:
      return null;
  }
}
