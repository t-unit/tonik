import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/text_encoding_expression.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

// JSON content has a literal for null, so a required nullable value is sent
// rather than dropped.
bool contentParameterGuardsNull({
  required bool isRequired,
  required Model model,
  required ContentSerialization? content,
}) =>
    !isRequired ||
    (content?.contentType != ContentType.json &&
        isNullableParameterType(model));

/// Serializes [value] as a body of the [content] media type, then
/// percent-encodes the whole result as one URI component. Style,
/// `explode` and `allowReserved` do not apply to content values.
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
  bool useImmutableCollections = false,
}) {
  if (content.contentType != ContentType.json) {
    return BuiltExpression.simple(
      value.property('uriEncode').call([], {
        'allowEmpty': literalBool(allowEmpty),
        'textEncoding': textEncodingExpression(content.textEncoding),
      }),
    );
  }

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
}

/// Serializes [value] as a body of the [content] media type for a header
/// field-value. Headers are literal, so nothing is percent-encoded.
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
  if (content.contentType != ContentType.json) {
    return BuiltExpression.simple(value);
  }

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
}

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
