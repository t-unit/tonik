import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/form_entries_expression_builder.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';

BuiltStatements buildToFormQueryParameterCode(
  String parameterName,
  QueryParameterObject parameter, {
  bool explode = false,
  bool allowEmpty = true,
  bool allowReserved = false,
  bool useImmutableCollections = false,
}) => BuiltStatements.simple(
  _buildToFormQueryParameterCode(
    parameterName,
    parameter,
    explode: explode,
    allowEmpty: allowEmpty,
    allowReserved: allowReserved,
    useImmutableCollections: useImmutableCollections,
  ),
);

List<Code> _buildToFormQueryParameterCode(
  String parameterName,
  QueryParameterObject parameter, {
  required bool explode,
  required bool allowEmpty,
  required bool allowReserved,
  required bool useImmutableCollections,
}) {
  final model = parameter.model;
  final rawName = parameter.rawName;

  final unsupported = formEntriesUnsupportedReason(model);
  if (unsupported != null) {
    return [generateEncodingExceptionExpression(unsupported).statement];
  }

  if (model is MapModel) {
    final conversion = buildMapPropertyValueConversion(
      refer(parameterName),
      model,
      isNullable: false,
      context: rawName,
      useImmutableCollections: useImmutableCollections,
    );
    if (conversion case UnsupportedMapPropertyValueConversion(:final reason)) {
      return [
        generateEncodingExceptionExpression(
          '$reason for form query parameter $rawName',
          raw: true,
        ).statement,
      ];
    }
  }

  if (isAnyModelFormValue(model)) {
    final entries =
        refer(
          'encodeAnyToFormEntries',
          'package:tonik_util/tonik_util.dart',
        ).call(
          [refer(parameterName)],
          {
            'name': specLiteralString(rawName),
            'explode': literalBool(explode),
            'allowEmpty': literalBool(allowEmpty),
            'textEncoding': refer('utf8', 'dart:convert'),
            if (allowReserved) 'allowReserved': literalBool(true),
          },
        );
    return [
      refer(r'_$entries').property('addAll').call([entries]).statement,
    ];
  }

  final value = buildFormEntriesValueExpression(
    refer(parameterName),
    model,
    paramName: specLiteralString(rawName),
    explode: literalBool(explode),
    allowEmpty: literalBool(allowEmpty),
    textEncoding: refer('utf8', 'dart:convert'),
    allowReserved: allowReserved,
    mapContext: rawName,
    useImmutableCollections: useImmutableCollections,
  );

  if (value == null) {
    return [
      generateEncodingExceptionExpression(
        'Unsupported model type for form query encoding.',
      ).statement,
    ];
  }

  return [
    refer(r'_$entries').property('addAll').call([value]).statement,
  ];
}
