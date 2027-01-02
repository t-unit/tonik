import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/decoded_value_builders.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/tuple_expression_builder.dart';

BuiltExpression buildFromFormValueExpression(
  Expression value, {
  required Model model,
  required bool isRequired,
  required NameManager nameManager,
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? explode,
  bool useImmutableCollections = false,
}) => BuiltExpression.simple(
  _buildFromFormValueExpression(
    value,
    model: model,
    isRequired: isRequired,
    nameManager: nameManager,
    package: package,
    contextClass: contextClass,
    contextProperty: contextProperty,
    explode: explode,
    useImmutableCollections: useImmutableCollections,
  ),
);

/// Message of the pure `throw` that [buildFromFormValueExpression] collapses
/// to for a non-null input value, or null when the built expression
/// references the value.
String? formDecodingPureThrowMessage(Model model) => switch (model) {
  AliasModel() => formDecodingPureThrowMessage(model.model),
  NeverModel() => _neverFormDecodingMessage,
  MapModel() => _mapFormDecodingMessage,
  ListModel() => _listContentPureThrowMessage(model.content),
  // Both formats decode the same position types.
  TupleModel() =>
    getSimpleDecodingUnsupportedReason(model) == null
        ? null
        : _complexTupleFormDecodingMessage,
  PrimitiveModel() ||
  EnumModel() ||
  ClassModel() ||
  AllOfModel() ||
  OneOfModel() ||
  AnyOfModel() ||
  AnyModel() => null,
  NamedModel() || CompositeModel() => _unsupportedFormDecodingMessage,
};

String? _listContentPureThrowMessage(Model content) => switch (content) {
  AliasModel() => _listContentPureThrowMessage(content.model),
  ClassModel() => _classInListFormDecodingMessage,
  ListModel() => _nestedListFormDecodingMessage,
  PrimitiveModel() ||
  EnumModel() ||
  AllOfModel() ||
  OneOfModel() ||
  AnyOfModel() ||
  AnyModel() ||
  NeverModel() => null,
  NamedModel() || CompositeModel() => _unsupportedFormDecodingMessage,
};

const _neverFormDecodingMessage =
    'Cannot decode NeverModel - this type does not permit any value.';
const _mapFormDecodingMessage = 'Map types cannot be form-decoded.';
const _classInListFormDecodingMessage =
    'ClassModel is not supported in lists for form decoding.';
const _nestedListFormDecodingMessage =
    'Nested lists are not supported in form decoding.';
const _complexTupleFormDecodingMessage =
    'Tuples with complex positions are not supported in form decoding.';
const _unsupportedFormDecodingMessage =
    'Unsupported model type for form decoding.';

Expression _buildFromFormValueExpression(
  Expression value, {
  required Model model,
  required bool isRequired,
  required NameManager nameManager,
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? explode,
  bool useImmutableCollections = false,
}) {
  final contextParam = buildDecodingContextParam(contextClass, contextProperty);

  return switch (model) {
    StringModel() =>
      value
          .property(
            isRequired ? 'decodeFormString' : 'decodeFormNullableString',
          )
          .call([], contextParam),

    // urlencoded carries no type information: an untyped value is a string on
    // the wire, decoded into the Object? slot (JSON keeps AnyModel raw).
    AnyModel() =>
      value
          .property(
            isRequired ? 'decodeFormString' : 'decodeFormNullableString',
          )
          .call([], contextParam),

    IntegerModel() =>
      value
          .property(isRequired ? 'decodeFormInt' : 'decodeFormNullableInt')
          .call([], contextParam),

    DoubleModel() =>
      value
          .property(
            isRequired ? 'decodeFormDouble' : 'decodeFormNullableDouble',
          )
          .call([], contextParam),

    NumberModel() =>
      value
          .property(
            isRequired ? 'decodeFormDouble' : 'decodeFormNullableDouble',
          )
          .call([], contextParam),

    BooleanModel() =>
      value
          .property(isRequired ? 'decodeFormBool' : 'decodeFormNullableBool')
          .call([], contextParam),

    DateTimeModel() =>
      value
          .property(
            isRequired ? 'decodeFormDateTime' : 'decodeFormNullableDateTime',
          )
          .call([], contextParam),

    DateModel() =>
      value
          .property(isRequired ? 'decodeFormDate' : 'decodeFormNullableDate')
          .call([], contextParam),

    DecimalModel() =>
      value
          .property(
            isRequired
                ? 'decodeFormBigDecimal'
                : 'decodeFormNullableBigDecimal',
          )
          .call([], contextParam),

    UriModel() =>
      value
          .property(isRequired ? 'decodeFormUri' : 'decodeFormNullableUri')
          .call([], contextParam),

    BinaryModel() => buildNullGuardedDecoding(
      value,
      buildTonikFileDecoding(value, 'decodeFormBinary', contextParam),
      isRequired: isRequired,
    ),

    Base64Model() => buildNullGuardedDecoding(
      value,
      buildTonikFileDecoding(value, 'decodeFormBase64', contextParam),
      isRequired: isRequired,
    ),

    AliasModel() => _buildFromFormValueExpression(
      value,
      model: model.model,
      isRequired: isRequired,
      nameManager: nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
      useImmutableCollections: useImmutableCollections,
    ),

    EnumModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => buildNullGuardedDecoding(
      value,
      buildModelDecoding(
        value,
        model,
        constructorName: 'fromForm',
        arguments: {'explode': explode ?? literalBool(true)},
        nameManager: nameManager,
        package: package,
      ),
      isRequired: isRequired,
    ),

    final ListModel listModel => _buildListFromFormExpression(
      value,
      listModel,
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
      useImmutableCollections: useImmutableCollections,
    ),

    TupleModel() => _buildTupleFromFormExpression(
      value,
      model,
      isRequired: isRequired,
      nameManager: nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      useImmutableCollections: useImmutableCollections,
    ),

    NeverModel() => buildNullGuardedDecoding(
      value,
      generateFormDecodingExceptionExpression(_neverFormDecodingMessage),
      isRequired: isRequired,
    ),

    MapModel() => generateFormDecodingExceptionExpression(
      _mapFormDecodingMessage,
    ),

    _ => generateFormDecodingExceptionExpression(
      _unsupportedFormDecodingMessage,
    ),
  };
}

Expression _buildTupleFromFormExpression(
  Expression value,
  TupleModel model, {
  required bool isRequired,
  required NameManager nameManager,
  required String? package,
  required String? contextClass,
  required String? contextProperty,
  required bool useImmutableCollections,
}) {
  if (formDecodingPureThrowMessage(model) case final message?) {
    return generateFormDecodingExceptionExpression(message);
  }

  final typedefName = nameManager.modelName(model);
  final contextLocation = [?contextClass, ?contextProperty].join('.');
  final location = contextLocation.isEmpty ? typedefName : contextLocation;
  final isNullable = !isRequired || model.isNullable;

  return buildTupleFromStringsExpression(
    value
        .property(
          isNullable
              ? 'decodeSimpleNullableStringList'
              : 'decodeSimpleStringList',
        )
        .call([], {'context': specLiteralString(location)}),
    model,
    value: value,
    isNullable: isNullable,
    areStringsDecoded: false,
    typedefName: typedefName,
    package: package,
    location: location,
    useImmutableCollections: useImmutableCollections,
    decodeItem: (item, itemModel, {required isRequired, required location}) =>
        _buildFromFormValueExpression(
          item,
          model: itemModel,
          isRequired: isRequired,
          nameManager: nameManager,
          package: package,
          contextProperty: location,
        ),
  );
}

Expression _buildListFromFormExpression(
  Expression value,
  ListModel model,
  bool isRequired,
  NameManager nameManager, {
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? explode,
  bool useImmutableCollections = false,
}) {
  final content = model.content;
  final isItemNullable =
      model.isContentNullable || content.isEffectivelyNullable;
  final itemDecoder = isItemNullable ? 'decodeFormNullable' : 'decodeForm';
  final contextParam = buildDecodingContextParam(contextClass, contextProperty);

  // Other item types percent-decode through their own form decoder.
  final listDecode = value
      .property(switch (content) {
        StringModel() || AnyModel() || NeverModel() =>
          isRequired ? 'decodeFormStringList' : 'decodeFormNullableStringList',
        _ =>
          isRequired
              ? 'decodeSimpleStringList'
              : 'decodeSimpleNullableStringList',
      })
      .call([], contextParam);

  final nullableItemListDecode = isItemNullable
      ? value
            .property(switch (content) {
              StringModel() =>
                isRequired
                    ? 'decodeFormStringNullableList'
                    : 'decodeFormNullableStringNullableList',
              _ =>
                isRequired
                    ? 'decodeSimpleStringNullableList'
                    : 'decodeSimpleNullableStringNullableList',
            })
            .call([], contextParam)
      : listDecode;

  final item = refer('e');
  Expression decodeItem(String decodeMethod) =>
      item.property(decodeMethod).call([], contextParam);

  final result = switch (content) {
    StringModel() => nullableItemListDecode,
    IntegerModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Int'),
      isRequired: isRequired,
    ),
    NumberModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Double'),
      isRequired: isRequired,
    ),
    DoubleModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Double'),
      isRequired: isRequired,
    ),
    DecimalModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}BigDecimal'),
      isRequired: isRequired,
    ),
    BooleanModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Bool'),
      isRequired: isRequired,
    ),
    DateTimeModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}DateTime'),
      isRequired: isRequired,
    ),
    DateModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Date'),
      isRequired: isRequired,
    ),
    UriModel() => buildListItemsDecoding(
      listDecode,
      decodeItem('${itemDecoder}Uri'),
      isRequired: isRequired,
    ),
    BinaryModel() => buildListItemsDecoding(
      nullableItemListDecode,
      buildNullGuardedDecoding(
        item,
        buildTonikFileDecoding(item, 'decodeFormBinary', contextParam),
        isRequired: !isItemNullable,
      ),
      isRequired: isRequired,
    ),
    Base64Model() => buildListItemsDecoding(
      nullableItemListDecode,
      buildNullGuardedDecoding(
        item,
        buildTonikFileDecoding(item, 'decodeFormBase64', contextParam),
        isRequired: !isItemNullable,
      ),
      isRequired: isRequired,
    ),
    ClassModel() => generateFormDecodingExceptionExpression(
      _classInListFormDecodingMessage,
    ),
    EnumModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => buildListItemsDecoding(
      nullableItemListDecode,
      buildNullGuardedDecoding(
        item,
        buildModelDecoding(
          item,
          content,
          constructorName: 'fromForm',
          arguments: {'explode': explode ?? literalBool(true)},
          nameManager: nameManager,
          package: package,
        ),
        isRequired: !isItemNullable,
      ),
      isRequired: isRequired,
    ),
    ListModel() => generateFormDecodingExceptionExpression(
      _nestedListFormDecodingMessage,
    ),
    // Decodes to a plain list because the result is locked once below.
    AliasModel() => _buildListFromFormExpression(
      value,
      ListModel(
        content: content.model,
        isNullable: model.isEffectivelyNullable,
        context: model.context,
        examples: const [],
        name: null,
        nameOverride: null,
        isContentNullable: isItemNullable,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
    ),
    NeverModel() => buildListItemsDecoding(
      listDecode,
      generateFormDecodingExceptionExpression(
        'Cannot decode List<NeverModel> - this type does not permit any value.',
      ),
      isRequired: isRequired,
    ),
    AnyModel() => listDecode,
    NamedModel() || CompositeModel() => generateFormDecodingExceptionExpression(
      _unsupportedFormDecodingMessage,
    ),
  };

  if (!useImmutableCollections || formDecodingPureThrowMessage(model) != null) {
    return result;
  }

  return buildImmutableListDecoding(result, isRequired: isRequired);
}
