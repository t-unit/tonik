import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';

/// For lists of non-string primitives, enums, or composite types
/// (OneOf, AnyOf), items are first mapped to their URI-encoded string
/// representation before calling `toLabel` on the resulting `List<String>`.
BuiltExpression buildToLabelPathParameterExpression(
  String parameterName,
  PathParameterObject parameter, {
  required bool explode,
  bool isNullChecked = false,
}) => BuiltExpression.simple(
  _buildToLabelPathParameterExpression(
    parameterName,
    parameter,
    explode: literalBool(explode),
    isNullChecked: isNullChecked,
  ),
);

Expression _buildToLabelPathParameterExpression(
  String parameterName,
  PathParameterObject parameter, {
  required Expression explode,
  required bool isNullChecked,
}) {
  final allowEmpty = literalBool(parameter.allowEmptyValue);
  final isNullable = parameter.model.isEffectivelyNullable;
  final valueRef = isNullable && !isNullChecked
      ? refer(parameterName).nullChecked
      : refer(parameterName);

  final model = parameter.model;

  if (model.resolved is AnyModel) {
    return refer(
      'encodeAnyToLabel',
      'package:tonik_util/tonik_util.dart',
    ).call([valueRef], {'explode': explode, 'allowEmpty': allowEmpty});
  }

  if (model.resolved case final TupleModel tuple) {
    final strings = buildTupleStringsExpression(
      valueRef,
      tuple,
      context: parameter.rawName,
    );
    if (strings == null) {
      return generateEncodingExceptionExpression(
        'Tuples with complex positions cannot be label-encoded',
      );
    }
    return strings.property('toLabel').call([], {
      'explode': explode,
      'allowEmpty': allowEmpty,
    });
  }

  if (model is ListModel) {
    final content = model.content;
    final contentModel = content.resolved;
    final isContentNullable =
        model.isContentNullable || content.isEffectivelyNullable;

    if (contentModel is StringModel && !isContentNullable) {
      return valueRef.property('toLabel').call([], {
        'explode': explode,
        'allowEmpty': allowEmpty,
      });
    }

    if (contentModel is StringModel) {
      return valueRef
          .property('map')
          .call([
            Method(
              (b) => b
                ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                ..body = refer('e')
                    .equalTo(literalNull)
                    .conditional(
                      literalString(''),
                      refer('e').property('uriEncode').call([], {
                        'allowEmpty': allowEmpty,
                        'textEncoding': refer('utf8', 'dart:convert'),
                      }),
                    )
                    .code,
            ).closure,
          ])
          .property('toList')
          .call([])
          .property('toLabel')
          .call([], {
            'explode': explode,
            'allowEmpty': allowEmpty,
            'alreadyEncoded': literalTrue,
          });
    }

    if (contentModel is Base64Model) {
      return valueRef
          .property('map')
          .call([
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
          ])
          .property('toList')
          .call([])
          .property('toLabel')
          .call([], {
            'explode': explode,
            'allowEmpty': allowEmpty,
            'alreadyEncoded': literalTrue,
          });
    }

    if (contentModel is BinaryModel) {
      return generateEncodingExceptionExpression(
        'Binary data cannot be label-encoded',
      );
    }

    if (contentModel is MapModel) {
      final conversion = buildMapPropertyValueConversion(
        refer('e'),
        contentModel,
        isNullable: false,
        context: contentModel.name ?? 'map parameter value',
      );
      if (conversion is UnsupportedMapPropertyValueConversion) {
        return generateEncodingExceptionExpression(
          'Label encoding does not support arrays of maps with complex values',
        );
      }
      final converted =
          (conversion as SupportedMapPropertyValueConversion).expression;

      return valueRef
          .property('map')
          .call([
            Method(
              (b) => b
                ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                ..body = converted.property('toLabel').call([], {
                  'explode': explode,
                  'allowEmpty': allowEmpty,
                }).code,
            ).closure,
          ])
          .property('toList')
          .call([])
          .property('toLabel')
          .call([], {
            'explode': explode,
            'allowEmpty': allowEmpty,
            'alreadyEncoded': literalTrue,
          });
    }

    if (contentModel is ClassModel || contentModel is TupleModel) {
      return generateEncodingExceptionExpression(
        'Label encoding does not support arrays of complex types',
      );
    }

    // For AnyModel, AnyOfModel, OneOfModel, AllOfModel content,
    // use encodeAnyToUri since Object? doesn't have uriEncode method
    if (contentModel is AnyModel ||
        contentModel is AnyOfModel ||
        contentModel is OneOfModel ||
        contentModel is AllOfModel) {
      return valueRef
          .property('map')
          .call([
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
          ])
          .property('toList')
          .call([])
          .property('toLabel')
          .call([], {
            'explode': explode,
            'allowEmpty': allowEmpty,
            'alreadyEncoded': literalTrue,
          });
    }

    return valueRef
        .property('map')
        .call([
          Method(
            (b) => b
              ..requiredParameters.add(Parameter((b) => b..name = 'e'))
              ..body = refer('e').property('uriEncode').call([], {
                'allowEmpty': allowEmpty,
                'textEncoding': refer('utf8', 'dart:convert'),
              }).code,
          ).closure,
        ])
        .property('toList')
        .call([])
        .property('toLabel')
        .call([], {
          'explode': explode,
          'allowEmpty': allowEmpty,
          'alreadyEncoded': literalTrue,
        });
  }

  if (model is Base64Model) {
    return valueRef
        .property('toBase64String')
        .call([])
        .property('toLabel')
        .call([], {'explode': explode, 'allowEmpty': allowEmpty});
  }

  if (model is BinaryModel) {
    return generateEncodingExceptionExpression(
      'Binary data cannot be label-encoded',
    );
  }

  if (model is MapModel) {
    final conversion = buildMapPropertyValueConversion(
      valueRef,
      model,
      isNullable: false,
      context: model.name ?? 'map parameter value',
    );
    return switch (conversion) {
      SupportedMapPropertyValueConversion(:final expression) =>
        expression.property('toLabel').call([], {
          'explode': explode,
          'allowEmpty': allowEmpty,
        }),
      UnsupportedMapPropertyValueConversion() =>
        generateEncodingExceptionExpression(
          'Map with complex value types cannot be label-encoded.',
        ),
    };
  }

  return valueRef.property('toLabel').call([], {
    'explode': explode,
    'allowEmpty': allowEmpty,
  });
}
