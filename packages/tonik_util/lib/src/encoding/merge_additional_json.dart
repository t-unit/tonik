import 'package:tonik_util/src/encoding/merge_json_object.dart';

/// Adds the JSON of an allOf member that also holds the keys of other members.
///
/// When [target] already has a key, objects are merged and the value in
/// [target] wins. A key in [memberKeys] that [target] does not have was
/// cleared in its own member, so it is left out.
void mergeAdditionalJson(
  Map<String, Object?> target,
  Map<String, Object?> source, {
  required Set<String> memberKeys,
}) {
  for (final MapEntry(:key, :value) in source.entries) {
    if (target.containsKey(key)) {
      final own = target[key];
      if (own is Map<String, Object?> && value is Map<String, Object?>) {
        final merged = Map<String, Object?>.of(value);
        mergeJsonObject(merged, own);
        target[key] = merged;
      }
    } else if (!memberKeys.contains(key)) {
      target[key] = value;
    }
  }
}
