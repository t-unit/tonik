import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';

/// For lists of non-string primitives, enums, or composite types
/// (OneOf, AnyOf), items are first mapped to their URI-encoded string
/// representation before calling `toLabel` on the resulting `List<String>`.
BuiltExpression buildToLabelPathParameterExpression(
  String parameterName,
  PathParameterObject parameter, {
  required bool explode,
  bool isNullChecked = false,
  bool useImmutableCollections = false,
}) => BuiltExpression.simple(
  _buildToLabelPathParameterExpression(
    parameterName,
    parameter,
    explode: literalBool(explode),
    isNullChecked: isNullChecked,
    useImmutableCollections: useImmutableCollections,
  ),
);

Expression _buildToLabelPathParameterExpression(
  String parameterName,
  PathParameterObject parameter, {
  required Expression explode,
  required bool isNullChecked,
  required bool useImmutableCollections,
}) {
  final allowEmpty = literalBool(parameter.allowEmptyValue);
  final isNullable = parameter.model.isEffectivelyNullable;
  final valueRef = isNullable && !isNullChecked
      ? refer(parameterName).nullChecked
      : refer(parameterName);

  final model = parameter.model.resolved;

  if (model is NeverModel) {
    return generateEncodingExceptionExpression(
      'Cannot encode NeverModel - this type does not permit any value.',
    );
  }

  if (model is AnyModel) {
    return refer(
      'encodeAnyToLabel',
      'package:tonik_util/tonik_util.dart',
    ).call([valueRef], {'explode': explode, 'allowEmpty': allowEmpty});
  }

  if (model case final TupleModel tuple) {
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

    Expression nullGuard(Expression encoded) => isContentNullable
        ? refer('e')
              .equalTo(literalNull)
              .conditional(literalString(''), encoded)
        : encoded;

    if (contentModel is NeverModel) {
      return generateEncodingExceptionExpression(
        'Cannot encode List<NeverModel> - this type does not permit any value.',
      );
    }

    if (contentModel is StringModel && !isContentNullable) {
      final list = useImmutableCollections
          ? valueRef.property('unlock')
          : valueRef;
      return list.property('toLabel').call([], {
        'explode': explode,
        'allowEmpty': allowEmpty,
      });
    }

    if (contentModel is Base64Model || contentModel is EncodedTextModel) {
      return valueRef
          .property('map')
          .call([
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
          ])
          .property('toList')
          .call([])
          .property('toLabel')
          .call([], {'explode': explode, 'allowEmpty': allowEmpty});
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
        useImmutableCollections: useImmutableCollections,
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
                ..body = nullGuard(
                  converted.property('toLabel').call([], {
                    'explode': explode,
                    'allowEmpty': allowEmpty,
                  }),
                ).code,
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

    final item = useImmutableCollections && contentModel is ListModel
        ? refer('e').property('unlock')
        : refer('e');

    return valueRef
        .property('map')
        .call([
          Method(
            (b) => b
              ..requiredParameters.add(Parameter((b) => b..name = 'e'))
              ..body = nullGuard(
                item.property('uriEncode').call([], {
                  'allowEmpty': allowEmpty,
                  'textEncoding': refer('utf8', 'dart:convert'),
                }),
              ).code,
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

  if (model is Base64Model || model is EncodedTextModel) {
    return buildRawStringExpression(valueRef, model).property('toLabel').call(
      [],
      {'explode': explode, 'allowEmpty': allowEmpty},
    );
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
      useImmutableCollections: useImmutableCollections,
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
