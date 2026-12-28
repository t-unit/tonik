import 'package:tonik_util/src/encoding/merge_json_object.dart';

/// Adds the additional properties in [source] to the JSON of the allOf members
/// in [target].
///
/// When both have a key, objects are merged and the value in [target] wins.
/// A key that a member defines but does not send was cleared, so it is left
/// out.
void mergeAdditionalJson(
  Map<String, Object?> target,
  Map<String, Object?> source, {
  required bool Function(String key) isMemberKey,
}) {
  for (final MapEntry(:key, :value) in source.entries) {
    if (target.containsKey(key)) {
      final own = target[key];
      if (own is Map<String, Object?> && value is Map<String, Object?>) {
        final merged = Map<String, Object?>.of(value);
        mergeJsonObject(merged, own);
        target[key] = merged;
      }
    } else if (!isMemberKey(key)) {
      target[key] = value;
    }
  }
}
