import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_value_expression.dart';
import 'package:tonik_generate/src/util/form_entries_expression_builder.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_deep_object_query_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_delimited_query_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_form_query_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart';

/// Generator for creating query parameters method for operations.
class const QueryGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  /// Generates the query parameters method for the operation.
  Method generateQueryParametersMethod(
    Operation operation,
    List<({String normalizedName, QueryParameterObject parameter})>
    queryParameters,
  ) {
    final parameters = <Parameter>[];
    final body = <Code>[
      declareFinal(r'_$entries')
          .assign(
            literalList(
              [],
              refer('ParameterEntry', 'package:tonik_util/tonik_util.dart'),
            ),
          )
          .statement,
    ];
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    for (final queryParam in queryParameters) {
      final paramName = queryParam.normalizedName;
      final resolvedParam = queryParam.parameter;

      final parameterType = typeReference(
        resolvedParam.model,
        nameManager,
        package,
        isNullableOverride: !resolvedParam.isRequired,
        useImmutableCollections: useImmutableCollections,
      );

      parameters.add(
        Parameter(
          (b) => b
            ..name = paramName
            ..type = parameterType
            ..named = true
            ..required = resolvedParam.isRequired,
        ),
      );

      final List<Code> encodingCode;
      final bool guardNull;
      switch (resolvedParam.serialization) {
        case final QueryParameterStyle style:
          guardNull =
              !resolvedParam.isRequired ||
              isNullableParameterType(resolvedParam.model);
          encodingCode = _generateEncodingCode(
            paramName,
            resolvedParam,
            style,
            helperContext: helperContext,
            inlineHelpers: inlineHelpers,
          );
        case final ContentSerialization content ||
            QuerystringContent(:final content):
          final isEntireQuery =
              resolvedParam.serialization is QuerystringContent;
          guardNull = contentParameterGuardsNull(
            isRequired: resolvedParam.isRequired,
            model: resolvedParam.model,
            content: content,
          );
          final value = buildContentUriValueExpression(
            refer(paramName),
            resolvedParam.model,
            content,
            allowEmpty: resolvedParam.allowEmptyValue,
            nameManager: nameManager,
            package: package,
            helperContext: helperContext,
            contextClass: operation.operationId,
            contextProperty: resolvedParam.rawName,
            receiverIsPromotedNonNull: guardNull,
            isEntireQuery: isEntireQuery,
            useImmutableCollections: useImmutableCollections,
          );
          inlineHelpers.addAll(value.inlineFunctions);
          if (isEntireQuery) {
            encodingCode = _generateQuerystringCode(value);
            break;
          }
          final encodedName = resolvedParam.rawName.uriEncode(
            allowEmpty: true,
            textEncoding: utf8,
          );
          encodingCode = [
            refer(r'_$entries').property('add').call([
              literalRecord([], {
                'name': specLiteralString(encodedName),
                'value': value.unsafeRawBody,
              }),
            ]).statement,
          ];
      }
      _addCodeWithNullCheck(
        body,
        encodingCode,
        paramName,
        guardNull: guardNull,
      );
    }

    body.add(_generateReturnStatement());

    return Method(
      (b) => b
        ..name = '_queryParameters'
        ..returns = refer('String?', 'dart:core')
        ..optionalParameters.addAll(parameters)
        ..lambda = false
        ..body = Block.of([...spliceInlineHelpers(inlineHelpers), ...body]),
    );
  }

  // An entry with an empty name is written as its bare value.
  List<Code> _generateQuerystringCode(BuiltExpression value) => [
    declareFinal(r'_$querystring').assign(value.unsafeRawBody).statement,
    const Code(r'if (_$querystring.isNotEmpty) {'),
    refer(r'_$entries').property('add').call([
      literalRecord([], {
        'name': literalString(''),
        'value': refer(r'_$querystring'),
      }),
    ]).statement,
    const Code('}'),
  ];

  List<Code> _generateEncodingCode(
    String paramName,
    QueryParameterObject resolvedParam,
    QueryParameterStyle style, {
    required InlineHelperContext helperContext,
    required List<InlineHelper> inlineHelpers,
  }) {
    final QueryParameterStyle(:encoding, :explode, :allowReserved) = style;
    switch (encoding) {
      case QueryParameterEncoding.form:
        return buildToFormQueryParameterCode(
          paramName,
          resolvedParam,
          explode: explode,
          allowEmpty: resolvedParam.allowEmptyValue,
          allowReserved: allowReserved,
          useImmutableCollections: useImmutableCollections,
        ).statements;
      case QueryParameterEncoding.spaceDelimited ||
          QueryParameterEncoding.pipeDelimited:
        return buildToDelimitedQueryParameterCode(
          paramName,
          resolvedParam,
          encoding: encoding,
          explode: explode,
          allowEmpty: resolvedParam.allowEmptyValue,
          allowReserved: allowReserved,
          useImmutableCollections: useImmutableCollections,
        ).statements;
      case QueryParameterEncoding.deepObject:
        final entries = buildToDeepObjectQueryParameterCode(
          paramName,
          resolvedParam,
          explode: explode,
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          allowReserved: allowReserved,
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(entries.inlineFunctions);
        return [
          Block.of([
            const Code(r'_$entries.addAll('),
            entries.unsafeRawBody.code,
            const Code(');'),
          ]),
        ];
    }
  }

  void _addCodeWithNullCheck(
    List<Code> body,
    List<Code> code,
    String paramName, {
    required bool guardNull,
  }) {
    if (guardNull) {
      body.add(
        Block.of([Code('if ($paramName != null) {'), ...code, const Code('}')]),
      );
    } else {
      body.addAll(code);
    }
  }

  Code _generateReturnStatement() => Block.of([
    const Code(r'if (_$entries.isEmpty) {'),
    const Code('  return null;'),
    const Code('}'),
    refer(r'_$entries')
        .property('map')
        .call([formEntryToWireString()])
        .property('join')
        .call([literalString('&')])
        .returned
        .statement,
  ]);
}
