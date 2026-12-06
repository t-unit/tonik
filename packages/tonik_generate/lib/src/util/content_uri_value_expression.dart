import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/text_encoding_expression.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';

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

  final json = buildToJsonPropertyExpression(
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
