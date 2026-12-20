import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';

/// Avoids divergent wire strings between parameter encoders.
Expression buildRawStringExpression(Expression receiver, Model model) =>
    switch (model) {
      StringModel() => receiver,
      IntegerModel() ||
      DoubleModel() ||
      NumberModel() ||
      BooleanModel() ||
      UriModel() ||
      DateModel() => receiver.property('toString').call([]),
      DecimalModel() => receiver.property('toPlainString').call([]),
      DateTimeModel() => receiver.property('toTimeZonedIso8601String').call([]),
      // String enums must precede the catch-all, which also matches them.
      EnumModel<String>() => receiver.property('toJson').call([]),
      EnumModel() =>
        receiver.property('toJson').call([]).property('toString').call([]),
      Base64Model() => receiver.property('toBase64String').call([]),
      BinaryModel() =>
        receiver
            .property('toBytes')
            .call([])
            .property('decodeToString')
            .call([]),
      AliasModel(:final model) => buildRawStringExpression(receiver, model),
      _ => throw UnsupportedError(
        'buildRawStringExpression does not support ${model.runtimeType}',
      ),
    };
