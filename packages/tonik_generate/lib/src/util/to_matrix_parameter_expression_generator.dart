import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';

BuiltExpression buildMatrixParameterExpression(
  Expression valueExpression,
  Model model, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
}) => BuiltExpression.simple(
  _buildMatrixParameterExpression(
    valueExpression,
    model,
    paramName: paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    isNullable: isNullable,
  ),
);

Expression _buildMatrixParameterExpression(
  Expression valueExpression,
  Model model, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
}) {
  final propertyAccess = isNullable
      ? valueExpression.nullSafeProperty('toMatrix')
      : valueExpression.property('toMatrix');

  return switch (model) {
    StringModel() ||
    BooleanModel() ||
    DateTimeModel() ||
    DecimalModel() ||
    UriModel() ||
    DateModel() ||
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    EnumModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => propertyAccess.call(
      [paramName],
      {'explode': explode, 'allowEmpty': allowEmpty},
    ),
    final ListModel m => _buildListMatrixExpression(
      valueExpression,
      m.content,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
      isContentNullable: m.isContentNullable || m.content.isEffectivelyNullable,
    ),
    AliasModel() => _buildMatrixParameterExpression(
      valueExpression,
      model.model,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
    ),
    AnyModel() => _buildAnyModelMatrixExpression(
      valueExpression,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
    ),
    Base64Model() =>
      (isNullable
              ? valueExpression.nullSafeProperty('toBase64String')
              : valueExpression.property('toBase64String'))
          .call([])
          .property('toMatrix')
          .call([paramName], {'explode': explode, 'allowEmpty': allowEmpty}),
    BinaryModel() => generateEncodingExceptionExpression(
      'Binary data cannot be matrix-encoded',
    ),
    MapModel() => _buildMapMatrixExpression(
      valueExpression,
      model,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
    ),
    TupleModel() => switch (buildTupleStringsExpression(
      valueExpression,
      model,
      context: model.name ?? 'tuple parameter value',
    )) {
      final strings? =>
        strings
            .property('toMatrix')
            .call([paramName], {'explode': explode, 'allowEmpty': allowEmpty}),
      null => generateEncodingExceptionExpression(
        'Tuples with complex positions cannot be matrix-encoded',
      ),
    },
    _ => generateEncodingExceptionExpression(
      'Unsupported model type for matrix encoding.',
    ),
  };
}

/// Returns true if the matrix encoding expression for [model] uses the value
/// (i.e., does not unconditionally throw).
///
/// Used by OneOf/AnyOf generators to decide whether to destructure the variant.
bool matrixParameterExpressionUsesValue(Model model) => switch (model) {
  BinaryModel() => false,
  MapModel() => _mapMatrixUsesValue(model),
  ListModel(:final content) =>
    (model.isEffectivelyNullable && content.resolved is MapModel) ||
        _listMatrixContentUsesValue(content),
  _ => true,
};

bool _mapMatrixUsesValue(MapModel model) {
  final conversion = buildMapPropertyValueConversion(
    refer('_'),
    model,
    isNullable: false,
    context: model.name ?? 'map parameter value',
  );
  return conversion is SupportedMapPropertyValueConversion;
}

bool _listMatrixContentUsesValue(Model content) => switch (content) {
  ClassModel() || ListModel() || TupleModel() => false,
  MapModel() => _mapMatrixUsesValue(content),
  AliasModel(:final model) => _listMatrixContentUsesValue(model),
  _ => true,
};

Expression _buildAnyModelMatrixExpression(
  Expression valueExpression, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
}) => refer('encodeAnyToMatrix', 'package:tonik_util/tonik_util.dart').call(
  [valueExpression, paramName],
  {'explode': explode, 'allowEmpty': allowEmpty},
);

Expression _buildListMatrixExpression(
  Expression valueExpression,
  Model contentModel, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
  bool isContentNullable = false,
}) {
  final listPropertyAccess = isNullable
      ? valueExpression.nullSafeProperty('toMatrix')
      : valueExpression.property('toMatrix');

  final listMapAccess = isNullable
      ? valueExpression.nullSafeProperty('map')
      : valueExpression.property('map');

  // A null array element encodes to the empty string, coercing the element
  // type back to non-null `String` for the whole-list `toMatrix` extension.
  Expression nullGuard(Expression encoded) => isContentNullable
      ? refer('e').equalTo(literalNull).conditional(literalString(''), encoded)
      : encoded;

  return switch (contentModel) {
    StringModel() when !isContentNullable => listPropertyAccess.call(
      [paramName],
      {'explode': explode, 'allowEmpty': allowEmpty},
    ),
    StringModel() ||
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    BooleanModel() ||
    DateTimeModel() ||
    DecimalModel() ||
    UriModel() ||
    DateModel() ||
    EnumModel() =>
      listMapAccess
          .call(
            [
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                  ..body = nullGuard(
                    refer('e').property('uriEncode').call([], {
                      'allowEmpty': allowEmpty,
                      'textEncoding': refer('utf8', 'dart:convert'),
                    }),
                  ).code,
              ).closure,
            ],
            {},
            [refer('String', 'dart:core')],
          )
          .property('toList')
          .call([])
          .property('toMatrix')
          .call(
            [paramName],
            {
              'explode': explode,
              'allowEmpty': allowEmpty,
              'alreadyEncoded': literalTrue,
            },
          ),
    AliasModel() => _buildListMatrixExpression(
      valueExpression,
      contentModel.model,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
      isContentNullable: isContentNullable,
    ),
    AnyModel() || AllOfModel() || OneOfModel() || AnyOfModel() =>
      listMapAccess
          .call(
            [
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                  ..body =
                      refer(
                            'encodeAnyToUri',
                            'package:tonik_util/tonik_util.dart',
                          )
                          .call(
                            [refer('e')],
                            {
                              'allowEmpty': allowEmpty,
                              'textEncoding': refer('utf8', 'dart:convert'),
                            },
                          )
                          .code,
              ).closure,
            ],
            {},
            [refer('String', 'dart:core')],
          )
          .property('toList')
          .call([])
          .property('toMatrix')
          .call(
            [paramName],
            {
              'explode': explode,
              'allowEmpty': allowEmpty,
              'alreadyEncoded': literalTrue,
            },
          ),
    Base64Model() =>
      listMapAccess
          .call(
            [
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                  ..body = isContentNullable
                      ? refer('e')
                            .nullSafeProperty('toBase64String')
                            .call([])
                            .ifNullThen(literalString(''))
                            .code
                      : refer('e').property('toBase64String').call([]).code,
              ).closure,
            ],
            {},
            [refer('String', 'dart:core')],
          )
          .property('toList')
          .call([])
          .property('toMatrix')
          .call(
            [paramName],
            {
              'explode': explode,
              'allowEmpty': allowEmpty,
              'alreadyEncoded': literalTrue,
            },
          ),
    MapModel() => _buildListMapContentMatrixExpression(
      valueExpression,
      contentModel,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
    ),
    ClassModel() || ListModel() => generateEncodingExceptionExpression(
      'Lists with complex content cannot be matrix-encoded',
    ),
    BinaryModel() => generateEncodingExceptionExpression(
      'Binary data cannot be matrix-encoded',
    ),
    _ => generateEncodingExceptionExpression(
      'Unsupported list content type for matrix encoding.',
    ),
  };
}

Expression _buildMapMatrixExpression(
  Expression valueExpression,
  MapModel model, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    valueExpression,
    model,
    isNullable: isNullable,
    context: model.name ?? 'map parameter value',
  );
  return switch (conversion) {
    SupportedMapPropertyValueConversion(:final expression) =>
      (isNullable
              ? expression.nullSafeProperty('toMatrix')
              : expression.property('toMatrix'))
          .call([paramName], {'explode': explode, 'allowEmpty': allowEmpty}),
    UnsupportedMapPropertyValueConversion() =>
      generateEncodingExceptionExpression(
        'Map with complex value types cannot be matrix-encoded.',
      ),
  };
}

Expression _buildListMapContentMatrixExpression(
  Expression valueExpression,
  MapModel contentModel, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    refer('e'),
    contentModel,
    isNullable: false,
    context: contentModel.name ?? 'map parameter value',
  );
  if (conversion is UnsupportedMapPropertyValueConversion) {
    return generateEncodingExceptionExpression(
      'List of maps with complex value types cannot be matrix-encoded.',
    );
  }
  final converted =
      (conversion as SupportedMapPropertyValueConversion).expression;

  final listMapAccess = isNullable
      ? valueExpression.nullSafeProperty('map')
      : valueExpression.property('map');

  return listMapAccess
      .call(
        [
          Method(
            (b) => b
              ..requiredParameters.add(Parameter((b) => b..name = 'e'))
              ..body = converted
                  .property('toMatrix')
                  .call(
                    [paramName],
                    {'explode': explode, 'allowEmpty': allowEmpty},
                  )
                  .code,
          ).closure,
        ],
        {},
        [refer('String', 'dart:core')],
      )
      .property('toList')
      .call([])
      .property('toMatrix')
      .call(
        [paramName],
        {
          'explode': explode,
          'allowEmpty': allowEmpty,
          'alreadyEncoded': literalTrue,
        },
      );
}
