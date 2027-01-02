import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';

BuiltExpression buildMatrixParameterExpression(
  Expression valueExpression,
  Model model, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  bool isNullable = false,
  bool useImmutableCollections = false,
}) => BuiltExpression.simple(
  _buildMatrixParameterExpression(
    valueExpression,
    model,
    paramName: paramName,
    explode: explode,
    allowEmpty: allowEmpty,
    isNullable: isNullable,
    useImmutableCollections: useImmutableCollections,
  ),
);

Expression _buildMatrixParameterExpression(
  Expression valueExpression,
  Model model, {
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  required bool useImmutableCollections,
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
      useImmutableCollections: useImmutableCollections,
      isContentNullable: m.isContentNullable || m.content.isEffectivelyNullable,
    ),
    AliasModel() => _buildMatrixParameterExpression(
      valueExpression,
      model.model,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
      useImmutableCollections: useImmutableCollections,
    ),
    AnyModel() => _buildAnyModelMatrixExpression(
      valueExpression,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
    ),
    Base64Model() || EncodedTextModel() =>
      buildRawStringExpression(valueExpression, model, isNullable: isNullable)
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
      useImmutableCollections: useImmutableCollections,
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
  required bool useImmutableCollections,
  bool isNullable = false,
  bool isContentNullable = false,
}) {
  Expression listProperty(String name) => isNullable
      ? valueExpression.nullSafeProperty(name)
      : valueExpression.property(name);

  final listPropertyAccess = useImmutableCollections
      ? listProperty('unlock').property('toMatrix')
      : listProperty('toMatrix');

  final listMapAccess = listProperty('map');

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
      useImmutableCollections: useImmutableCollections,
      isContentNullable: isContentNullable,
    ),
    AnyModel() || AllOfModel() || OneOfModel() || AnyOfModel() =>
      listMapAccess
          .call(
            [
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                  ..body = nullGuard(
                    refer(
                      'encodeAnyToUri',
                      'package:tonik_util/tonik_util.dart',
                    ).call(
                      [refer('e')],
                      {
                        'allowEmpty': allowEmpty,
                        'textEncoding': refer('utf8', 'dart:convert'),
                      },
                    ),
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
    Base64Model() || EncodedTextModel() =>
      listMapAccess
          .call(
            [
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                  ..body = isContentNullable
                      ? buildRawStringExpression(
                          refer('e'),
                          contentModel,
                          isNullable: true,
                        ).ifNullThen(literalString('')).code
                      : buildRawStringExpression(refer('e'), contentModel).code,
              ).closure,
            ],
            {},
            [refer('String', 'dart:core')],
          )
          .property('toList')
          .call([])
          .property('toMatrix')
          .call([paramName], {'explode': explode, 'allowEmpty': allowEmpty}),
    MapModel() => _buildListMapContentMatrixExpression(
      valueExpression,
      contentModel,
      nullGuard: nullGuard,
      paramName: paramName,
      explode: explode,
      allowEmpty: allowEmpty,
      isNullable: isNullable,
      useImmutableCollections: useImmutableCollections,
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
  required bool useImmutableCollections,
  bool isNullable = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    valueExpression,
    model,
    isNullable: isNullable,
    context: model.name ?? 'map parameter value',
    useImmutableCollections: useImmutableCollections,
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
  required Expression Function(Expression) nullGuard,
  required Expression paramName,
  required Expression explode,
  required Expression allowEmpty,
  required bool useImmutableCollections,
  bool isNullable = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    refer('e'),
    contentModel,
    isNullable: false,
    context: contentModel.name ?? 'map parameter value',
    useImmutableCollections: useImmutableCollections,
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
              ..body = nullGuard(
                converted
                    .property('toMatrix')
                    .call(
                      [paramName],
                      {'explode': explode, 'allowEmpty': allowEmpty},
                    ),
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
      );
}
