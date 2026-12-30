import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/text_encoding_expression.dart';
import 'package:tonik_generate/src/util/to_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

// JSON content has a literal for null, so a required nullable value is sent
// rather than dropped.
bool contentParameterGuardsNull({
  required bool isRequired,
  required Model model,
  required ContentSerialization content,
}) =>
    !isRequired ||
    (content.contentType != ContentType.json && isNullableParameterType(model));

BuiltExpression buildContentUriValueExpression(
  Expression value,
  Model model,
  ContentSerialization content, {
  required bool allowEmpty,
  required NameManager nameManager,
  required String package,
  required InlineHelperContext helperContext,
  required String? contextClass,
  required String contextProperty,
  required bool receiverIsPromotedNonNull,
  bool isEntireQuery = false,
  bool useImmutableCollections = false,
}) {
  switch (content.contentType) {
    case ContentType.json:
      final json = _buildContentJsonExpression(
        value,
        model,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: contextClass,
        contextProperty: contextProperty,
        receiverIsPromotedNonNull: receiverIsPromotedNonNull,
        useImmutableCollections: useImmutableCollections,
      );
      return BuiltExpression(
        body: refer('jsonEncode', 'dart:convert')
            .call([json.unsafeRawBody])
            .property('uriEncode')
            .call([], {
              'allowEmpty': literalBool(allowEmpty),
              'textEncoding': refer('utf8', 'dart:convert'),
            }),
        inlineFunctions: json.inlineFunctions,
      );
    case ContentType.form:
      final form = _buildContentFormExpression(
        value,
        model,
        content,
        receiverIsPromotedNonNull: receiverIsPromotedNonNull,
        useImmutableCollections: useImmutableCollections,
      );
      // A form string is already a valid query string.
      if (isEntireQuery) return BuiltExpression.simple(form);
      // Unsupported models yield a `throw`, the only binary expression here.
      // Without parentheses it would swallow whatever the caller appends.
      if (form is BinaryExpression) {
        return BuiltExpression.simple(form.parenthesized);
      }
      // The form string is already in its charset, so its bytes are utf8.
      return BuiltExpression.simple(
        form.property('uriEncode').call([], {
          'allowEmpty': literalBool(allowEmpty),
          'textEncoding': refer('utf8', 'dart:convert'),
        }),
      );
    case ContentType.text || ContentType.bytes || ContentType.multipart:
      return BuiltExpression.simple(
        value.property('uriEncode').call([], {
          'allowEmpty': literalBool(allowEmpty),
          'textEncoding': textEncodingExpression(content.textEncoding),
        }),
      );
  }
}

// Headers are literal, so nothing is percent-encoded.
BuiltExpression buildContentHeaderValueExpression(
  Expression value,
  Model model,
  ContentSerialization content, {
  required NameManager nameManager,
  required String package,
  required InlineHelperContext helperContext,
  required String? contextClass,
  required String contextProperty,
  required bool receiverIsPromotedNonNull,
  bool useImmutableCollections = false,
}) {
  switch (content.contentType) {
    case ContentType.json:
      final json = _buildContentJsonExpression(
        value,
        model,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: contextClass,
        contextProperty: contextProperty,
        receiverIsPromotedNonNull: receiverIsPromotedNonNull,
        useImmutableCollections: useImmutableCollections,
      );
      return BuiltExpression(
        body: refer(
          'encodeJsonHeaderValue',
          'package:tonik_util/tonik_util.dart',
        ).call([json.unsafeRawBody]),
        inlineFunctions: json.inlineFunctions,
      );
    case ContentType.form:
      return BuiltExpression.simple(
        _buildContentFormExpression(
          value,
          model,
          content,
          receiverIsPromotedNonNull: receiverIsPromotedNonNull,
          useImmutableCollections: useImmutableCollections,
        ),
      );
    case ContentType.text || ContentType.bytes || ContentType.multipart:
      return BuiltExpression.simple(value);
  }
}

Expression _buildContentFormExpression(
  Expression value,
  Model model,
  ContentSerialization content, {
  required bool receiverIsPromotedNonNull,
  required bool useImmutableCollections,
}) => buildToFormValueExpression(
  value,
  model,
  useQueryComponent: true,
  textEncoding: content.textEncoding,
  encoding: content.formEncoding,
  receiverIsPromotedNonNull: receiverIsPromotedNonNull,
  useImmutableCollections: useImmutableCollections,
).expression;

BuiltExpression _buildContentJsonExpression(
  Expression value,
  Model model, {
  required NameManager nameManager,
  required String package,
  required InlineHelperContext helperContext,
  required String? contextClass,
  required String contextProperty,
  required bool receiverIsPromotedNonNull,
  required bool useImmutableCollections,
}) => buildToJsonPropertyExpression(
  value,
  Property(
    name: contextProperty,
    model: model,
    isRequired: true,
    isNullable: false,
    isDeprecated: false,
    defaultValue: null,
    examples: const [],
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
    description: null,
  ),
  nameManager: nameManager,
  package: package,
  helperContext: helperContext,
  useImmutableCollections: useImmutableCollections,
  contextClass: contextClass,
  contextProperty: contextProperty,
  receiverIsPromotedNonNull: receiverIsPromotedNonNull,
);
