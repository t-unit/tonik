import 'package:tonik_core/src/model/model.dart';

/// The type of every object key that matches [pattern].
class PatternProperty({
  required final String pattern,

  /// Whether [pattern] compiles in the unicode mode of [RegExp].
  required final bool isUnicode,
  required var Model model,

  /// Describes the values, not the map that holds them.
  required final bool isValueNullable,
  required final bool isReadOnly,
  required final bool isWriteOnly,
  required var String? nameOverride,
}) {
  @override
  String toString() =>
      'PatternProperty{pattern: $pattern, isUnicode: $isUnicode, '
      'model: ${model.runtimeType}, isValueNullable: $isValueNullable, '
      'isReadOnly: $isReadOnly, isWriteOnly: $isWriteOnly, '
      'nameOverride: $nameOverride}';
}
