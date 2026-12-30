import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_value_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/form_entries_expression_builder.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart';

class const GeneratedRequestHeaders({
  required final List<Code> statements,
  required final List<Parameter> parameters,
  required final Expression? contentType,
});

/// Builds backend-neutral generated header and cookie statements.
class const RequestHeadersGenerator({
  required final NameManager nameManager,
  required final String package,
  required final Reference headerValueType,
  final bool useImmutableCollections = false,
}) {
  GeneratedRequestHeaders generate(
    Operation operation,
    List<({String normalizedName, RequestHeaderObject parameter})> headers,
    List<({String normalizedName, CookieParameterObject parameter})>
    cookieParameters,
  ) {
    final bodyStatements = <Code>[];
    final parameters = <Parameter>[];
    final contentScope = (
      operationId: operation.operationId,
      helperContext: InlineHelperContext(nameManager: nameManager),
      inlineHelpers: <InlineHelper>[],
    );

    final contentType = _generateContentType(
      operation.requestBody,
      bodyStatements,
      parameters,
    );
    _generateHeaders(
      headers,
      bodyStatements,
      parameters,
      operation,
      contentScope,
    );
    _generateCookieHeader(
      cookieParameters,
      bodyStatements,
      parameters,
      contentScope,
    );

    return GeneratedRequestHeaders(
      statements: [
        ...spliceInlineHelpers(contentScope.inlineHelpers),
        ...bodyStatements,
      ],
      parameters: parameters,
      contentType: contentType,
    );
  }

  Expression? _generateContentType(
    RequestBody? requestBody,
    List<Code> bodyStatements,
    List<Parameter> parameters,
  ) {
    if (requestBody?.resolvedContent.isEmpty ?? true) {
      return null;
    }

    if (requestBody!.contentCount == 1) {
      final singleContent = requestBody.resolvedContent.first;
      if (singleContent.contentType == ContentType.multipart) {
        return literalNull;
      }
      if (requestBody.isRequired) {
        return specLiteralString(singleContent.wireContentType);
      }

      // Optional bodies omit the Content-Type header when no body is sent.
      parameters.add(
        Parameter(
          (b) => b
            ..name = 'body'
            ..type = requestContentTypeReference(
              singleContent,
              nameManager,
              package,
              isNullableOverride: true,
              useImmutableCollections: useImmutableCollections,
            )
            ..named = true
            ..required = false,
        ),
      );
      bodyStatements.add(
        declareFinal(r'_$contentType')
            .assign(
              refer('body')
                  .equalTo(literalNull)
                  .conditional(
                    literalNull,
                    specLiteralString(singleContent.wireContentType),
                  ),
            )
            .statement,
      );
      return refer(r'_$contentType');
    }

    final (baseName, subclassNames) = nameManager.requestBodyNames(requestBody);
    final requestBodyUrl = sourceFileUrl(package, 'request_body', baseName);
    parameters.add(
      Parameter(
        (b) => b
          ..name = 'body'
          ..type = TypeReference(
            (b) => b
              ..symbol = baseName
              ..url = requestBodyUrl
              ..isNullable = !requestBody.isRequired,
          )
          ..named = true
          ..required = requestBody.isRequired,
      ),
    );

    final cases = <Code>[];
    for (final content in requestBody.resolvedContent) {
      final className = subclassNames[content.rawContentType]!;
      final caseCode = [
        refer(className, requestBodyUrl).code,
        const Code(' _ => '),
        if (content.contentType == ContentType.multipart)
          literalNull.code
        else
          specLiteralString(content.wireContentType).code,
        const Code(',\n'),
      ];
      cases.addAll(caseCode);
    }

    // Optional bodies omit the Content-Type header.
    if (!requestBody.isRequired) {
      cases.add(const Code('null => null,\n'));
    }

    bodyStatements.add(
      declareFinal(r'_$contentType')
          .assign(
            CodeExpression(
              Block.of([
                const Code('switch (body) {'),
                ...cases,
                const Code('}'),
              ]),
            ),
          )
          .statement,
    );
    return refer(r'_$contentType');
  }

  void _generateHeaders(
    List<({String normalizedName, RequestHeaderObject parameter})> headers,
    List<Code> bodyStatements,
    List<Parameter> parameters,
    Operation operation,
    _ContentScope contentScope,
  ) {
    // Accept header logic
    final hasAcceptHeader = headers.any(
      (h) => h.parameter.rawName.toLowerCase() == 'accept',
    );
    final acceptHeader = headers
        .cast<({String normalizedName, RequestHeaderObject parameter})?>()
        .firstWhere(
          (h) => h?.parameter.rawName.toLowerCase() == 'accept',
          orElse: () => null,
        );
    String? acceptParamName;
    var acceptIsRequired = false;
    var acceptExplode = false;
    if (acceptHeader != null) {
      acceptParamName = acceptHeader.normalizedName;
      acceptIsRequired = acceptHeader.parameter.isRequired;
      // Accept is always sent as a simple header, so content is ignored.
      acceptExplode = switch (acceptHeader.parameter.serialization) {
        RequestHeaderStyle(:final explode) => explode,
        ContentSerialization() => false,
      };
    }

    // Collect all unique response content types
    final contentTypes = <String>{};

    for (final response in operation.responses.values) {
      for (final body in response.resolved.bodies) {
        contentTypes.add(body.rawContentType);
      }
    }

    final acceptValue = contentTypes.isNotEmpty
        ? contentTypes.join(',')
        : '*/*';

    bodyStatements.add(
      declareFinal(r'_$headers')
          .assign(literalMap({}, refer('String', 'dart:core'), headerValueType))
          .statement,
    );

    // For required Accept header, always assign using encoder
    if (hasAcceptHeader &&
        acceptIsRequired &&
        !isNullableParameterType(acceptHeader!.parameter.model)) {
      bodyStatements.add(
        refer(r'_$headers')
            .index(specLiteralString('Accept'))
            .assign(
              buildToSimpleHeaderParameterExpression(
                acceptParamName!,
                acceptHeader.parameter,
                explode: acceptExplode,
                allowEmpty: acceptHeader.parameter.allowEmptyValue,
                useImmutableCollections: useImmutableCollections,
              ).expression,
            )
            .statement,
      );
    } else if (hasAcceptHeader) {
      bodyStatements
        ..add(Code('if ($acceptParamName != null) {'))
        ..add(
          refer(r'_$headers')
              .index(specLiteralString('Accept'))
              .assign(
                buildToSimpleHeaderParameterExpression(
                  acceptParamName!,
                  acceptHeader!.parameter,
                  explode: acceptExplode,
                  allowEmpty: acceptHeader.parameter.allowEmptyValue,
                  isNullChecked: true,
                  useImmutableCollections: useImmutableCollections,
                ).expression,
              )
              .statement,
        )
        ..add(const Code('} else {'))
        ..add(
          refer(r'_$headers')
              .index(literalString('Accept'))
              .assign(specLiteralString(acceptValue))
              .statement,
        )
        ..add(const Code('}'));
    } else {
      // No Accept header param, just assign default
      bodyStatements.add(
        refer(r'_$headers')
            .index(literalString('Accept'))
            .assign(specLiteralString(acceptValue))
            .statement,
      );
    }

    // Only add headerEncoder if there are user-defined headers
    // (excluding Accept) or Accept needs encoding

    for (final headerParam in headers) {
      // Skip Accept header, already handled
      if (headerParam.parameter.rawName.toLowerCase() == 'accept') {
        parameters.add(
          _generateHeaderParameter(
            headerParam.normalizedName,
            headerParam.parameter,
          ),
        );
        continue;
      }
      final paramName = headerParam.normalizedName;
      final resolvedParam = headerParam.parameter;
      final model = resolvedParam.model;

      final unsupported = switch (resolvedParam.serialization) {
        RequestHeaderStyle(encoding: HeaderParameterEncoding.simple) =>
          _simpleHeaderUnsupportedShape(model),
        ContentSerialization() => null,
      };
      if (unsupported != null) {
        if (resolvedParam.isRequired &&
            !isNullableParameterType(resolvedParam.model)) {
          // Required: immediately throw at runtime
          bodyStatements.add(
            generateEncodingExceptionExpression(
              'Simple encoding does not support $unsupported for header '
              '${resolvedParam.rawName}',
              raw: true,
            ).statement,
          );
        } else {
          // Optional: only throw if provided
          bodyStatements.add(
            Block.of([
              Code('if ($paramName != null) {'),
              generateEncodingExceptionExpression(
                'Simple encoding does not support $unsupported for header '
                '${resolvedParam.rawName}',
                raw: true,
              ).statement,
              const Code('}'),
            ]),
          );
        }
        parameters.add(_generateHeaderParameter(paramName, resolvedParam));
        continue;
      }

      parameters.add(_generateHeaderParameter(paramName, resolvedParam));

      final guardNull = switch (resolvedParam.serialization) {
        final ContentSerialization content => contentParameterGuardsNull(
          isRequired: resolvedParam.isRequired,
          model: model,
          content: content,
        ),
        RequestHeaderStyle() =>
          !resolvedParam.isRequired || isNullableParameterType(model),
      };
      if (guardNull) {
        final headerAssignment = _generateHeaderAssignment(
          paramName,
          resolvedParam,
          contentScope,
          isNullChecked: true,
        );
        bodyStatements.add(
          Block.of([
            Code('if ($paramName != null) {'),
            headerAssignment,
            const Code('}'),
          ]),
        );
      } else {
        final headerAssignment = _generateHeaderAssignment(
          paramName,
          resolvedParam,
          contentScope,
        );
        bodyStatements.add(headerAssignment);
      }
    }
  }

  String? _simpleHeaderUnsupportedShape(Model model) {
    if (model.resolved case final TupleModel tuple
        when !hasTupleStrings(tuple)) {
      return 'tuples with complex positions';
    }
    if (model is ListModel &&
        model.content.encodingShape != EncodingShape.simple) {
      return 'list with complex elements';
    }
    return null;
  }

  void _generateCookieHeader(
    List<({String normalizedName, CookieParameterObject parameter})>
    cookieParameters,
    List<Code> bodyStatements,
    List<Parameter> parameters,
    _ContentScope contentScope,
  ) {
    if (cookieParameters.isEmpty) {
      return;
    }

    for (final cookie in cookieParameters) {
      final paramType = typeReference(
        cookie.parameter.model,
        nameManager,
        package,
        isNullableOverride: !cookie.parameter.isRequired,
        useImmutableCollections: useImmutableCollections,
      );

      parameters.add(
        Parameter(
          (b) => b
            ..name = cookie.normalizedName
            ..type = paramType
            ..named = true
            ..required = cookie.parameter.isRequired,
        ),
      );
    }

    final requiredCookies = cookieParameters
        .where((c) => c.parameter.isRequired)
        .toList();
    final optionalCookies = cookieParameters
        .where((c) => !c.parameter.isRequired)
        .toList();

    bodyStatements.add(
      declareFinal(r'_$cookieParts')
          .assign(literalList([], refer('String', 'dart:core')))
          .statement,
    );

    for (final cookie in requiredCookies) {
      final guardNull = switch (cookie.parameter.serialization) {
        final ContentSerialization content => contentParameterGuardsNull(
          isRequired: true,
          model: cookie.parameter.model,
          content: content,
        ),
        CookieParameterStyle() => isNullableParameterType(
          cookie.parameter.model,
        ),
      };
      if (guardNull) {
        bodyStatements.add(Code('if (${cookie.normalizedName} != null) {'));
      }
      _addCookieEncodingStatement(
        cookie,
        bodyStatements,
        contentScope,
        isNullChecked: guardNull,
      );
      if (guardNull) {
        bodyStatements.add(const Code('}'));
      }
    }

    for (final cookie in optionalCookies) {
      bodyStatements.add(Code('if (${cookie.normalizedName} != null) {'));
      _addCookieEncodingStatement(
        cookie,
        bodyStatements,
        contentScope,
        isNullChecked: true,
      );
      bodyStatements.add(const Code('}'));
    }

    bodyStatements
      ..add(const Code(r'if (_$cookieParts.isNotEmpty) {'))
      ..add(
        refer(r'_$headers')
            .index(specLiteralString('Cookie'))
            .assign(
              refer(r'_$cookieParts')
                  .property('join')
                  .call([literalString('; ')]),
            )
            .statement,
      )
      ..add(const Code('}'));
  }

  void _addCookieEncodingStatement(
    ({String normalizedName, CookieParameterObject parameter}) cookie,
    List<Code> bodyStatements,
    _ContentScope contentScope, {
    required bool isNullChecked,
  }) {
    final model = cookie.parameter.model;
    final rawName = cookie.parameter.rawName;
    final paramName = cookie.normalizedName;

    final bool explode;
    final CookieParameterEncoding encoding;
    switch (cookie.parameter.serialization) {
      case final CookieParameterStyle style:
        explode = style.explode;
        encoding = style.encoding;
      case final ContentSerialization content:
        final value = buildContentUriValueExpression(
          refer(paramName),
          model,
          content,
          allowEmpty: true,
          nameManager: nameManager,
          package: package,
          helperContext: contentScope.helperContext,
          contextClass: contentScope.operationId,
          contextProperty: rawName,
          receiverIsPromotedNonNull: isNullChecked,
          useImmutableCollections: useImmutableCollections,
        );
        contentScope.inlineHelpers.addAll(value.inlineFunctions);
        bodyStatements.add(
          refer(r'_$cookieParts').property('add').call([
            specLiteralString('$rawName=').operatorAdd(value.unsafeRawBody),
          ]).statement,
        );
        return;
    }

    final resolved = model.resolved;
    final isBinary =
        resolved is BinaryModel ||
        (resolved is ListModel && resolved.content.resolved is BinaryModel);
    if (isBinary) {
      bodyStatements.add(
        generateEncodingExceptionExpression(
          'Binary data cannot be form-encoded for cookie $rawName',
          raw: true,
        ).statement,
      );
      return;
    }
    if (resolved is NeverModel ||
        (resolved is ListModel && resolved.content.resolved is NeverModel)) {
      bodyStatements.add(
        generateEncodingExceptionExpression(
          'Cannot encode NeverModel - this type does not permit any value '
          'for cookie $rawName',
          raw: true,
        ).statement,
      );
      return;
    }

    if (resolved is MapModel) {
      final conversion = buildMapPropertyValueConversion(
        refer(paramName),
        resolved,
        isNullable: false,
        context: rawName,
        useImmutableCollections: useImmutableCollections,
      );
      if (conversion is UnsupportedMapPropertyValueConversion) {
        bodyStatements.add(
          generateEncodingExceptionExpression(
            'Map with complex value types cannot be form-encoded '
            'for cookie $rawName',
            raw: true,
          ).statement,
        );
        return;
      }
    }

    if (isAnyModelFormValue(model)) {
      if (encoding == CookieParameterEncoding.cookie) {
        final entries =
            refer(
              'encodeAnyToFormEntries',
              'package:tonik_util/tonik_util.dart',
            ).call(
              [refer(paramName)],
              {
                'name': specLiteralString(rawName),
                'explode': literalBool(explode),
                'allowEmpty': literalBool(true),
                'textEncoding': refer('utf8', 'dart:convert'),
              },
            );
        bodyStatements.add(_addCookieEntries(entries, encoding));
        return;
      }

      final encodedValue =
          refer('encodeAnyToForm', 'package:tonik_util/tonik_util.dart').call(
            [refer(paramName)],
            {
              'explode': literalBool(explode),
              'allowEmpty': literalBool(true),
              'textEncoding': refer('utf8', 'dart:convert'),
            },
          );
      bodyStatements.add(
        refer(r'_$cookieParts').property('add').call([
          literalList([specLiteralString('$rawName='), encodedValue])
              .property('join')
              .call([]),
        ]).statement,
      );
      return;
    }

    final entries = buildFormEntriesValueExpression(
      refer(paramName),
      model,
      paramName: specLiteralString(rawName),
      explode: literalBool(explode),
      allowEmpty: literalBool(true),
      textEncoding: refer('utf8', 'dart:convert'),
      mapContext: rawName,
      useImmutableCollections: useImmutableCollections,
    );

    if (entries == null) {
      bodyStatements.add(
        generateEncodingExceptionExpression(
          'Unsupported model type for form-encoded cookie $rawName',
          raw: true,
        ).statement,
      );
      return;
    }

    bodyStatements.add(_addCookieEntries(entries, encoding));
  }

  Code _addCookieEntries(Expression entries, CookieParameterEncoding encoding) {
    final parts = entries.property('map').call([formEntryToWireString()]);

    return refer(r'_$cookieParts').property('addAll').call([
      switch (encoding) {
        CookieParameterEncoding.form => parts,
        // Undoing the form encoding sends values unchanged, as cookie style
        // requires.
        CookieParameterEncoding.cookie => parts.property('map').call([
          refer('Uri', 'dart:core').property('decodeComponent'),
        ]),
      },
    ]).statement;
  }

  Parameter _generateHeaderParameter(
    String paramName,
    RequestHeaderObject resolvedParam,
  ) {
    final parameterType = typeReference(
      resolvedParam.model,
      nameManager,
      package,
      isNullableOverride: !resolvedParam.isRequired,
      useImmutableCollections: useImmutableCollections,
    );

    return Parameter(
      (b) => b
        ..name = paramName
        ..type = parameterType
        ..named = true
        ..required = resolvedParam.isRequired,
    );
  }

  Code _generateHeaderAssignment(
    String paramName,
    RequestHeaderObject resolvedParam,
    _ContentScope contentScope, {
    bool isNullChecked = false,
  }) {
    final Expression valueExpression;
    switch (resolvedParam.serialization) {
      case final ContentSerialization content:
        final value = buildContentHeaderValueExpression(
          refer(paramName),
          resolvedParam.model,
          content,
          nameManager: nameManager,
          package: package,
          helperContext: contentScope.helperContext,
          contextClass: contentScope.operationId,
          contextProperty: resolvedParam.rawName,
          receiverIsPromotedNonNull: isNullChecked,
          useImmutableCollections: useImmutableCollections,
        );
        contentScope.inlineHelpers.addAll(value.inlineFunctions);
        valueExpression = value.unsafeRawBody;
      case RequestHeaderStyle(:final explode):
        valueExpression = buildToSimpleHeaderParameterExpression(
          paramName,
          resolvedParam,
          explode: explode,
          allowEmpty: resolvedParam.allowEmptyValue,
          isNullChecked: isNullChecked,
          useImmutableCollections: useImmutableCollections,
        ).expression;
    }

    return refer(r'_$headers')
        .index(specLiteralString(resolvedParam.rawName))
        .assign(valueExpression)
        .statement;
  }
}

typedef _ContentScope = ({
  String? operationId,
  InlineHelperContext helperContext,
  List<InlineHelper> inlineHelpers,
});
