import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/property_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

const _tonikUtilUrl = 'package:tonik_util/tonik_util.dart';

/// Builds the `toParameterValue` method of a composite model.
Method buildToParameterValueMethod(Code body) => Method(
  (b) => b
    ..annotations.add(refer('override', 'dart:core'))
    ..name = 'toParameterValue'
    ..returns = TypeReference(
      (b) => b
        ..symbol = 'ParameterValue'
        ..url = _tonikUtilUrl
        ..isNullable = true,
    )
    ..optionalParameters.addAll(buildParameterPropertiesParameters())
    ..lambda = true
    ..body = body,
);

/// `ObjectParameterValue(<properties>)`.
Expression objectParameterValue(Expression properties) =>
    refer('ObjectParameterValue', _tonikUtilUrl).call([properties]);

/// Builds the `ParameterValue` of a composite member [value].
///
/// Only a nested composite may be null, which [isNullable] tells.
/// Returns `null` when [model] cannot be sent as a parameter.
Expression? buildParameterValueExpression(
  Expression value,
  Model model, {
  required String context,
  required bool useImmutableCollections,
  bool isNullable = false,
}) {
  final resolved = model.resolved;
  switch (resolved) {
    case AnyModel():
      return null;
    case ClassModel():
      return objectParameterValue(
        value.property('parameterProperties').call([], {
          'allowEmpty': refer('allowEmpty'),
        }),
      );
    case CompositeModel():
      return (isNullable
              ? value.nullSafeProperty('toParameterValue')
              : value.property('toParameterValue'))
          .call([], {'allowEmpty': refer('allowEmpty')});
    case MapModel():
      final conversion = buildMapPropertyValueConversion(
        value,
        resolved,
        isNullable: false,
        context: context,
        useImmutableCollections: useImmutableCollections,
      );
      return switch (conversion) {
        SupportedMapPropertyValueConversion(:final expression) =>
          objectParameterValue(expression),
        UnsupportedMapPropertyValueConversion() => null,
      };
    case ListModel(:final content):
      final item = content.resolved;
      if (!resolved.hasSimpleContent ||
          item is NeverModel ||
          (item is BinaryModel && item is! EncodedTextModel)) {
        return null;
      }
      return propertyValueArray(
        buildRawStringListExpression(
          value,
          content,
          isContentNullable:
              resolved.isContentNullable || content.isEffectivelyNullable,
          useImmutableCollections: useImmutableCollections,
        ),
      );
    default:
      return switch (buildFlatEncodePlan(
        value,
        resolved,
        context: context,
        useImmutableCollections: useImmutableCollections,
      )) {
        FlatScalarEncodePlan(:final value) => propertyValueScalar(value),
        FlatArrayEncodePlan(:final values) => propertyValueArray(values),
        UnsupportedFlatEncodePlan() => null,
      };
  }
}

/// Throws for a member that [buildParameterValueExpression] cannot send.
Expression buildUnsupportedParameterValueExpression(
  Model model, {
  required String className,
}) {
  final member = switch (model.resolved) {
    AnyModel() => 'values of any type',
    NeverModel() => 'a member that allows no value',
    BinaryModel() => 'binary data',
    ListModel() => 'lists with complex content',
    MapModel() => 'maps with complex values',
    TupleModel() => 'tuples with complex positions',
    final resolved => throw ArgumentError.value(
      resolved,
      'model',
      'has a parameter value',
    ),
  };
  return generateEncodingExceptionExpression(
    'Cannot encode $className: $member cannot be sent as a parameter.',
    raw: true,
  );
}
