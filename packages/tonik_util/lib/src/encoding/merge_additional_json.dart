import 'package:tonik_util/src/encoding/merge_json_object.dart';

/// Adds the additional properties in [source] to [target] in place.
///
/// A shared key belongs to a property of [target] as well. Its objects are
/// merged, and [target] wins for fields that both have. A shared key is left
/// out when [target] has no object for it, for example because the property
/// was cleared.
void mergeAdditionalJson(
  Map<String, Object?> target,
  Map<String, Object?> source, {
  required bool Function(String key) isShared,
}) {
  for (final MapEntry(:key, :value) in source.entries) {
    if (!isShared(key)) {
      target[key] = value;
      continue;
    }
    final own = target[key];
    if (own is Map<String, Object?> && value is Map<String, Object?>) {
      final merged = Map<String, Object?>.of(value);
      mergeJsonObject(merged, own);
      target[key] = merged;
    }
  }
}
