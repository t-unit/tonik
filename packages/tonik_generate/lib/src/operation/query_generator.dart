import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_uri_value_expression.dart';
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

      final content = resolvedParam.content;
      // JSON content has a literal for null, so a required nullable value is
      // sent rather than dropped.
      final guardNull =
          !resolvedParam.isRequired ||
          (content?.contentType != ContentType.json &&
              isNullableParameterType(resolvedParam.model));

      final List<Code> encodingCode;
      if (content == null) {
        encodingCode = _generateEncodingCode(paramName, resolvedParam);
      } else {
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
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(value.inlineFunctions);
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

  List<Code> _generateEncodingCode(
    String paramName,
    QueryParameterObject resolvedParam,
  ) {
    final encoding = resolvedParam.encoding;

    if (encoding == QueryParameterEncoding.form) {
      return buildToFormQueryParameterCode(
        paramName,
        resolvedParam,
        explode: resolvedParam.explode,
        allowEmpty: resolvedParam.allowEmptyValue,
        allowReserved: resolvedParam.allowReserved,
      ).statements;
    }

    if (encoding == QueryParameterEncoding.spaceDelimited ||
        encoding == QueryParameterEncoding.pipeDelimited) {
      return buildToDelimitedQueryParameterCode(
        paramName,
        resolvedParam,
        encoding: encoding,
        explode: resolvedParam.explode,
        allowEmpty: resolvedParam.allowEmptyValue,
        allowReserved: resolvedParam.allowReserved,
      ).statements;
    }

    return [_generateDeepObjectEncodingStatement(paramName, resolvedParam)];
  }

  Code _generateDeepObjectEncodingStatement(
    String paramName,
    QueryParameterObject resolvedParam,
  ) {
    final deepObjectExpression = buildToDeepObjectQueryParameterCode(
      paramName,
      resolvedParam,
      allowReserved: resolvedParam.allowReserved,
    );

    return Block.of([
      const Code(r'_$entries.addAll('),
      deepObjectExpression.code,
      const Code(');'),
    ]);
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

  Code _generateReturnStatement() {
    return Block.of([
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
}
