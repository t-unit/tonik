import 'package:code_builder/code_builder.dart';
import 'package:collection/collection.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_value_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_label_path_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_matrix_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

/// Generator for creating path method for operations.
class const PathGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  /// Generates the path method for the operation.
  Method generatePathMethod(
    Operation operation,
    List<({String normalizedName, PathParameterObject parameter})>
    pathParameters,
  ) {
    if (pathParameters.isEmpty) {
      final pathSegments = operation.path.pathSegments
          .map(specLiteralStringCode)
          .join(', ');

      return Method(
        (b) => b
          ..name = '_path'
          ..returns = TypeReference(
            (b) => b
              ..symbol = 'List'
              ..url = 'dart:core'
              ..types.add(refer('String', 'dart:core')),
          )
          ..lambda = false
          ..body = Code('return [$pathSegments];'),
      );
    }

    final parameters = <Parameter>[];
    final body = <Code>[];

    for (final pathParam in pathParameters) {
      final paramName = pathParam.normalizedName;
      final resolvedParam = pathParam.parameter;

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
    }

    final pathPartExpressions = <Expression>[];
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    // Split by '/' first to get proper URL segments, then handle parameters
    // within each segment. This ensures that suffixes like '.json' after a
    // parameter (e.g. '{Sid}.json') stay in the same segment rather than
    // becoming a separate path entry.
    for (final segment in operation.path.pathSegments) {
      _processSegment(
        operation,
        segment,
        pathParameters,
        pathPartExpressions,
        body,
        helperContext,
        inlineHelpers,
      );
    }

    final listExpr = literalList(pathPartExpressions);
    body.add(listExpr.returned.statement);

    return Method(
      (b) => b
        ..name = '_path'
        ..returns = TypeReference(
          (b) => b
            ..symbol = 'List'
            ..url = 'dart:core'
            ..types.add(refer('String', 'dart:core')),
        )
        ..optionalParameters.addAll(parameters)
        ..lambda = false
        ..body = Block.of([...spliceInlineHelpers(inlineHelpers), ...body]),
    );
  }

  void _processSegment(
    Operation operation,
    String segment,
    List<({String normalizedName, PathParameterObject parameter})>
    pathParameters,
    List<Expression> pathPartExpressions,
    List<Code> body,
    InlineHelperContext helperContext,
    List<InlineHelper> inlineHelpers,
  ) {
    final parts = segment.splitAndKeep(RegExp(r'\{[^}]+\}'));

    if (!parts.any((p) => p.startsWith('{') && p.endsWith('}'))) {
      pathPartExpressions.add(specLiteralString(segment));
      return;
    }

    // Every expansion belongs to its original slash-delimited segment,
    // including label and matrix prefixes (. or ;) and adjacent literals.
    final currentConcatParts = <_SegmentPart>[];

    for (final part in parts.where((p) => p.isNotEmpty)) {
      if (!part.startsWith('{') || !part.endsWith('}')) {
        currentConcatParts.add(_literalPart(part));
        continue;
      }

      final paramName = part.substring(1, part.length - 1);
      final param = pathParameters.firstWhereOrNull(
        (p) => p.parameter.rawName == paramName,
      );

      if (param == null) {
        currentConcatParts.add(_literalPart(part));
        continue;
      }

      final bool guardNull;
      final Expression encodedValue;
      final String emptyValue;
      switch (param.parameter.serialization) {
        case final ContentSerialization content:
          guardNull = contentParameterGuardsNull(
            isRequired: true,
            model: param.parameter.model,
            content: content,
          );
          final value = buildContentUriValueExpression(
            refer(param.normalizedName),
            param.parameter.model,
            content,
            allowEmpty: param.parameter.allowEmptyValue,
            nameManager: nameManager,
            package: package,
            helperContext: helperContext,
            contextClass: operation.operationId,
            contextProperty: param.parameter.rawName,
            receiverIsPromotedNonNull: guardNull,
            useImmutableCollections: useImmutableCollections,
          );
          inlineHelpers.addAll(value.inlineFunctions);
          encodedValue = value.unsafeRawBody;
          emptyValue = '';
        case PathParameterStyle(:final encoding, :final explode):
          guardNull = isNullableParameterType(param.parameter.model);
          switch (encoding) {
            case PathParameterEncoding.simple:
              final throwReason = simpleEncodingThrowReason(
                param.parameter.model,
              );
              if (throwReason != null) {
                encodedValue = generateEncodingExceptionExpression(
                  'Simple encoding does not support $throwReason '
                  'for path parameter ${param.parameter.rawName}',
                  raw: true,
                );
              } else {
                encodedValue = buildToSimplePathParameterExpression(
                  param.normalizedName,
                  param.parameter,
                  explode: explode,
                  allowEmpty: param.parameter.allowEmptyValue,
                  isNullChecked: true,
                  useImmutableCollections: useImmutableCollections,
                ).expression;
              }
              emptyValue = '';
            case PathParameterEncoding.label:
              if (param.parameter.model.resolved
                  case ListModel(
                    content: Model(
                      resolved: ListModel(
                        :final content,
                        :final isContentNullable,
                      ),
                    ),
                  )
                  when content.resolved is! StringModel ||
                      isContentNullable ||
                      content.isEffectivelyNullable) {
                encodedValue = generateEncodingExceptionExpression(
                  'Label encoding does not support nested arrays of '
                  'non-string items for path parameter '
                  '${param.parameter.rawName}',
                  raw: true,
                );
              } else {
                encodedValue = buildToLabelPathParameterExpression(
                  param.normalizedName,
                  param.parameter,
                  explode: explode,
                  isNullChecked: true,
                  useImmutableCollections: useImmutableCollections,
                ).expression;
              }
              emptyValue = '.';
            case PathParameterEncoding.matrix:
              // `.resolved` is only needed for this pre-flight type test —
              // The nullability check and `buildMatrixParameterExpression`
              // handle aliases.
              final model = param.parameter.model.resolved;
              if (model is ListModel && model.content.resolved is ListModel) {
                encodedValue = generateEncodingExceptionExpression(
                  'Matrix encoding does not support arrays of objects or '
                  'nested arrays for path parameter '
                  '${param.parameter.rawName}',
                  raw: true,
                );
              } else {
                encodedValue = buildMatrixParameterExpression(
                  refer(param.normalizedName),
                  param.parameter.model,
                  paramName: specLiteralString(param.parameter.rawName),
                  explode: literalBool(explode),
                  allowEmpty: literalBool(param.parameter.allowEmptyValue),
                  useImmutableCollections: useImmutableCollections,
                ).expression;
              }
              emptyValue = ';${param.parameter.rawName}';
          }
      }

      if (guardNull) {
        currentConcatParts.add((
          literal: null,
          expression: refer(param.normalizedName)
              .equalTo(literalNull)
              .conditional(specLiteralString(emptyValue), encodedValue)
              .parenthesized,
        ));
        continue;
      }

      // The analyzer rejects appending to a `throw`, so it needs its own
      // statement.
      if (_thrownExpression(encodedValue) case final error?) {
        body.add(error.statement);
        return;
      }
      currentConcatParts.add((literal: null, expression: encodedValue));
    }

    _flushConcatParts(currentConcatParts, pathPartExpressions);
  }

  Expression? _thrownExpression(Expression expression) => switch (expression) {
    ParenthesizedExpression(:final inner) => _thrownExpression(inner),
    BinaryExpression(left: LiteralExpression(literal: 'throw')) => expression,
    _ => null,
  };

  _SegmentPart _literalPart(String text) =>
      (literal: text, expression: specLiteralString(text));

  void _flushConcatParts(List<_SegmentPart> parts, List<Expression> target) {
    if (parts.isEmpty) return;

    if (parts.length == 1) {
      target.add(parts.first.expression);
    } else if (parts.any(_isEscapedLiteral)) {
      target.add(_interpolate(parts));
    } else {
      final codes = <Code>[];
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) {
          codes.add(const Code(' + '));
        }
        codes.add(parts[i].expression.code);
      }
      target.add(CodeExpression(Block.of(codes)));
    }

    parts.clear();
  }

  // The analyzer accepts `+` only next to raw strings.
  bool _isEscapedLiteral(_SegmentPart part) => switch (part.literal) {
    final literal? => !specLiteralStringCode(literal).startsWith('r'),
    null => false,
  };

  Expression _interpolate(List<_SegmentPart> parts) {
    final codes = <Code>[];
    var text = "'";
    for (final (:literal, :expression) in parts) {
      if (literal != null) {
        text += escapeForSingleQuotedDartString(literal);
        continue;
      }
      codes
        ..add(Code('$text\${'))
        ..add(expression.code);
      text = '}';
    }
    codes.add(Code("$text'"));
    return CodeExpression(Block.of(codes));
  }
}

/// One piece of a path segment. [literal] is null for parameter values.
typedef _SegmentPart = ({String? literal, Expression expression});

extension on String {
  /// Slash-delimited segments after the leading `/`. Empty segments are
  /// kept because servers may route `a//b` and `a/b` differently.
  List<String> get pathSegments {
    final relativePath = startsWith('/') ? substring(1) : this;
    return relativePath.isEmpty ? const [] : relativePath.split('/');
  }

  List<String> splitAndKeep(RegExp pattern) {
    final result = <String>[];
    var lastEnd = 0;

    for (final match in pattern.allMatches(this)) {
      if (match.start > lastEnd) {
        result.add(substring(lastEnd, match.start));
      }
      result.add(match.group(0)!);
      lastEnd = match.end;
    }

    if (lastEnd < length) {
      result.add(substring(lastEnd));
    }

    return result;
  }
}
