import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';

/// Produces `paramName[key1]=value1&paramName[key2]=value2`, with nested
/// objects and arrays as further brackets. Per OpenAPI, deepObject style is
/// query-only; primitives and enums emit code that throws at runtime.
BuiltExpression buildToDeepObjectQueryParameterCode(
  String parameterName,
  QueryParameterObject parameter, {
  required bool explode,
  required NameManager nameManager,
  required String package,
  required InlineHelperContext helperContext,
  bool allowReserved = false,
  bool useImmutableCollections = false,
}) {
  final model = parameter.model;
  final rawName = parameter.rawName;
  final namedArguments = {
    'explode': literalBool(explode),
    'allowEmpty': literalBool(parameter.allowEmptyValue),
    if (allowReserved) 'allowReserved': literalBool(true),
  };

  BuiltExpression encodeAny(BuiltExpression value) => BuiltExpression(
    body: refer(
      'encodeAnyToDeepObject',
      'package:tonik_util/tonik_util.dart',
    ).call([value.unsafeRawBody, specLiteralString(rawName)], namedArguments),
    inlineFunctions: value.inlineFunctions,
  );

  if (model is AnyModel) {
    return encodeAny(BuiltExpression.simple(refer(parameterName)));
  }

  // Collections are plain Dart values without a toDeepObject method.
  if (model.resolved case ListModel() || MapModel() || TupleModel()) {
    return encodeAny(
      buildToJsonQueryParameterExpression(
        parameterName,
        parameter,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextProperty: rawName,
        receiverIsPromotedNonNull: true,
        useImmutableCollections: useImmutableCollections,
      ),
    );
  }

  if (_isValidDeepObjectModel(model)) {
    return BuiltExpression.simple(
      refer(parameterName)
          .property('toDeepObject')
          .call([specLiteralString(rawName)], namedArguments),
    );
  }

  return BuiltExpression.simple(
    refer('EncodingException', 'package:tonik_util/tonik_util.dart').call([
      specLiteralString(
        'deepObject encoding only supports object types. '
        'Parameter "$rawName" is not supported.',
      ),
    ]).thrown,
  );
}

bool _isValidDeepObjectModel(Model model) => switch (model) {
  ClassModel() => true,
  AllOfModel() => true,
  OneOfModel() => true,
  AnyOfModel() => true,
  AliasModel() => _isValidDeepObjectModel(model.resolved),
  _ => false,
};
