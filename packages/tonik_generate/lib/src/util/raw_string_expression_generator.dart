import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';

/// Avoids divergent wire strings between parameter encoders.
Expression buildRawStringExpression(
  Expression receiver,
  Model model, {
  bool isNullable = false,
}) {
  Expression call(String method) =>
      (isNullable
              ? receiver.nullSafeProperty(method)
              : receiver.property(method))
          .call([]);

  return switch (model) {
    StringModel() => receiver,
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    BooleanModel() ||
    UriModel() ||
    DateModel() => call('toString'),
    DecimalModel() => call('toPlainString'),
    DateTimeModel() => call('toTimeZonedIso8601String'),
    // String enums must precede the catch-all, which also matches them.
    EnumModel<String>() => call('toJson'),
    EnumModel() => call('toJson').property('toString').call([]),
    Base64Model() => call('toBase64String'),
    BinaryModel() => call('toBytes').property('decodeToString').call([]),
    AliasModel(:final model) => buildRawStringExpression(
      receiver,
      model,
      isNullable: isNullable,
    ),
    _ => throw UnsupportedError(
      'buildRawStringExpression does not support ${model.runtimeType}',
    ),
  };
}
