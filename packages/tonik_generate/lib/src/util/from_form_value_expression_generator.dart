import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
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
  final contextParam = _buildContextParam(contextClass, contextProperty);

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

    BinaryModel() => _buildFromFormBinaryExpression(
      value,
      isRequired: isRequired,
      contextParam: contextParam,
    ),

    Base64Model() => _buildFromFormBase64Expression(
      value,
      isRequired: isRequired,
      contextParam: contextParam,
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
    AnyOfModel() => _buildFromFormExpression(
      value,
      model,
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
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

    NeverModel() => _buildNeverModelExpression(value, isRequired),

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

Expression _buildNeverModelExpression(Expression value, bool isRequired) {
  final throwExpr = generateFormDecodingExceptionExpression(
    _neverFormDecodingMessage,
  );
  return isRequired
      ? throwExpr
      : value.equalTo(literalNull).conditional(literalNull, throwExpr);
}

Expression _buildListNeverFormExpression(
  Expression listDecode,
  bool isRequired,
) {
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body = generateFormDecodingExceptionExpression(
        'Cannot decode List<NeverModel> - this type does not permit any value.',
      ).code,
  ).closure;

  final map = isRequired
      ? listDecode.property('map')
      : listDecode.nullSafeProperty('map');
  return map.call([mapFunction]).property('toList').call([]);
}

Expression _buildFromFormExpression(
  Expression value,
  Model model,
  bool isRequired,
  NameManager nameManager, {
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? explode,
}) {
  final name = nameManager.modelName(model);
  final explodeParam = {'explode': explode ?? literalBool(true)};
  final url = package != null ? sourceFileUrl(package, 'model', name) : null;

  return isRequired
      ? refer(name, url).property('fromForm').call([value], explodeParam)
      : value
            .equalTo(literalNull)
            .conditional(
              literalNull,
              refer(name, url).property('fromForm').call([value], explodeParam),
            );
}

Map<String, Expression> _buildContextParam(
  String? contextClass,
  String? contextProperty,
) {
  if (contextClass != null || contextProperty != null) {
    final contextString = (contextClass != null && contextProperty != null)
        ? '$contextClass.$contextProperty'
        : contextClass ?? contextProperty!;

    return {'context': specLiteralString(contextString)};
  }
  return <String, Expression>{};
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
  final contextParam = _buildContextParam(contextClass, contextProperty);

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

  final result = switch (content) {
    StringModel() => nullableItemListDecode,
    IntegerModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Int',
      isRequired,
      contextParam: contextParam,
    ),
    NumberModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Double',
      isRequired,
      contextParam: contextParam,
    ),
    DoubleModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Double',
      isRequired,
      contextParam: contextParam,
    ),
    DecimalModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}BigDecimal',
      isRequired,
      contextParam: contextParam,
    ),
    BooleanModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Bool',
      isRequired,
      contextParam: contextParam,
    ),
    DateTimeModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}DateTime',
      isRequired,
      contextParam: contextParam,
    ),
    DateModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Date',
      isRequired,
      contextParam: contextParam,
    ),
    UriModel() => _buildPrimitiveList(
      listDecode,
      '${itemDecoder}Uri',
      isRequired,
      contextParam: contextParam,
    ),
    BinaryModel() => _buildTonikFilePrimitiveList(
      nullableItemListDecode,
      'decodeFormBinary',
      isRequired,
      isItemNullable: isItemNullable,
      contextParam: contextParam,
    ),
    Base64Model() => _buildTonikFilePrimitiveList(
      nullableItemListDecode,
      'decodeFormBase64',
      isRequired,
      isItemNullable: isItemNullable,
      contextParam: contextParam,
    ),
    ClassModel() => generateFormDecodingExceptionExpression(
      _classInListFormDecodingMessage,
    ),
    EnumModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => _buildClassList(
      nullableItemListDecode,
      content,
      isRequired,
      nameManager,
      isItemNullable: isItemNullable,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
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
    NeverModel() => _buildListNeverFormExpression(listDecode, isRequired),
    AnyModel() => listDecode,
    NamedModel() || CompositeModel() => generateFormDecodingExceptionExpression(
      _unsupportedFormDecodingMessage,
    ),
  };

  if (!useImmutableCollections || formDecodingPureThrowMessage(model) != null) {
    return result;
  }

  // `.lock` is an extension getter, so using it would not add the import.
  final immutableList = refer(
    'IList',
    'package:fast_immutable_collections/fast_immutable_collections.dart',
  );
  if (isRequired) return immutableList.call([result]);
  return CodeExpression(
    Block.of([
      const Code('switch ('),
      result.code,
      const Code(') { null => null, final list => '),
      immutableList.call([refer('list')]).code,
      const Code(', }'),
    ]),
  );
}

Expression _buildPrimitiveList(
  Expression listDecode,
  String decodeFunctionName,
  bool isRequired, {
  Map<String, Expression> contextParam = const {},
}) {
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body = refer('e')
          .property(decodeFunctionName)
          .call([], contextParam)
          .code,
  ).closure;

  if (isRequired) {
    return listDecode
        .property('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  } else {
    return listDecode
        .nullSafeProperty('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  }
}

Expression _buildClassList(
  Expression listDecode,
  Model content,
  bool isRequired,
  NameManager nameManager, {
  required bool isItemNullable,
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? explode,
}) {
  final name = nameManager.modelName(content);
  final explodeParam = {'explode': explode ?? literalBool(true)};
  final url = package != null ? sourceFileUrl(package, 'model', name) : null;

  final decodedItem = refer(
    name,
    url,
  ).property('fromForm').call([refer('e')], explodeParam);
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body =
          (isItemNullable
                  ? refer('e')
                        .equalTo(literalNull)
                        .conditional(literalNull, decodedItem)
                  : decodedItem)
              .code,
  ).closure;

  if (isRequired) {
    return listDecode
        .property('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  } else {
    return listDecode
        .nullSafeProperty('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  }
}

Expression _buildFromFormBinaryExpression(
  Expression value, {
  required bool isRequired,
  required Map<String, Expression> contextParam,
}) {
  final tonikFileBytesRef = refer(
    'TonikFileBytes',
    'package:tonik_util/tonik_util.dart',
  );

  if (isRequired) {
    return tonikFileBytesRef.call([
      value.property('decodeFormBinary').call([], contextParam),
    ]);
  } else {
    final decodeExpr = value
        .property('decodeFormBinary')
        .call([], contextParam);
    return value
        .equalTo(literalNull)
        .conditional(literalNull, tonikFileBytesRef.call([decodeExpr]));
  }
}

Expression _buildFromFormBase64Expression(
  Expression value, {
  required bool isRequired,
  required Map<String, Expression> contextParam,
}) {
  final tonikFileBytesRef = refer(
    'TonikFileBytes',
    'package:tonik_util/tonik_util.dart',
  );

  if (isRequired) {
    return tonikFileBytesRef.call([
      value.property('decodeFormBase64').call([], contextParam),
    ]);
  } else {
    final decodeExpr = value
        .property('decodeFormBase64')
        .call([], contextParam);
    return value
        .equalTo(literalNull)
        .conditional(literalNull, tonikFileBytesRef.call([decodeExpr]));
  }
}

Expression _buildTonikFilePrimitiveList(
  Expression listDecode,
  String decodeFunctionName,
  bool isRequired, {
  required bool isItemNullable,
  Map<String, Expression> contextParam = const {},
}) {
  final decodedItem = refer(
    'TonikFileBytes',
    'package:tonik_util/tonik_util.dart',
  ).call([refer('e').property(decodeFunctionName).call([], contextParam)]);
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body =
          (isItemNullable
                  ? refer('e')
                        .equalTo(literalNull)
                        .conditional(literalNull, decodedItem)
                  : decodedItem)
              .code,
  ).closure;

  if (isRequired) {
    return listDecode
        .property('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  } else {
    return listDecode
        .nullSafeProperty('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  }
}
