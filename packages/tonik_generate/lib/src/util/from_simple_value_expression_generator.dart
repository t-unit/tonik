import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/tuple_expression_builder.dart';
import 'package:tonik_util/tonik_util.dart';

/// Returns the reason why simple decoding is not supported for the given model,
/// or `null` if simple decoding is supported.
String? getSimpleDecodingUnsupportedReason(Model model) => switch (model) {
  StringModel() ||
  IntegerModel() ||
  NumberModel() ||
  DoubleModel() ||
  DecimalModel() ||
  BooleanModel() ||
  DateTimeModel() ||
  DateModel() ||
  UriModel() ||
  BinaryModel() ||
  Base64Model() ||
  EnumModel() ||
  ClassModel() ||
  AllOfModel() ||
  OneOfModel() ||
  AnyModel() ||
  AnyOfModel() => null,
  NeverModel() => 'NeverModel does not permit any value',
  ListModel(:final content) => _getListContentUnsupportedReason(content),
  TupleModel(:final itemModels) =>
    itemModels.every(_isSingleSimpleValue)
        ? null
        : 'Tuples with complex positions are not supported in simple encoding',
  AliasModel(:final model) => getSimpleDecodingUnsupportedReason(model),
  MapModel(:final valueModel) => _getMapValueUnsupportedReason(valueModel),
  NamedModel() || CompositeModel() => 'Unsupported model type: $model',
};

String? _getMapValueUnsupportedReason(Model model) {
  if (model is AliasModel) {
    return _getMapValueUnsupportedReason(model.model);
  }
  if (model is AnyModel) return null;
  if (model.encodingShape != EncodingShape.simple) {
    return 'Map values must be scalar in simple encoding';
  }
  return getSimpleDecodingUnsupportedReason(model);
}

bool _isSingleSimpleValue(Model model) =>
    model.resolved is! CompositeModel &&
    _getMapValueUnsupportedReason(model) == null;

String? _getListContentUnsupportedReason(Model content) => switch (content) {
  StringModel() ||
  IntegerModel() ||
  NumberModel() ||
  DoubleModel() ||
  DecimalModel() ||
  BooleanModel() ||
  DateTimeModel() ||
  DateModel() ||
  UriModel() ||
  BinaryModel() ||
  Base64Model() ||
  EnumModel() ||
  OneOfModel() ||
  AllOfModel() ||
  AnyModel() ||
  AnyOfModel() => null,
  NeverModel() => 'NeverModel does not permit any value',
  ClassModel() => 'Lists of objects are not supported in simple encoding',
  ListModel() => 'Nested lists are not supported in simple encoding',
  TupleModel() => 'Lists of tuples are not supported in simple encoding',
  AliasModel(:final model) => _getListContentUnsupportedReason(model),
  NamedModel() || CompositeModel() => 'Unsupported model type: $content',
};

BuiltExpression buildSimpleValueExpression(
  Expression value, {
  required Model model,
  required bool isRequired,
  required NameManager nameManager,
  required Expression explode,
  String? package,
  String? contextClass,
  String? contextProperty,
  bool useImmutableCollections = false,
  Expression? isHeader,
}) => BuiltExpression.simple(
  _buildSimpleValueExpression(
    value,
    model: model,
    isRequired: isRequired,
    nameManager: nameManager,
    explode: explode,
    package: package,
    contextClass: contextClass,
    contextProperty: contextProperty,
    useImmutableCollections: useImmutableCollections,
    isHeader: isHeader,
  ),
);

Expression _buildSimpleValueExpression(
  Expression value, {
  required Model model,
  required bool isRequired,
  required NameManager nameManager,
  required Expression explode,
  String? package,
  String? contextClass,
  String? contextProperty,
  bool useImmutableCollections = false,
  Expression? isHeader,
}) {
  final contextParam = (contextClass != null || contextProperty != null)
      ? {
          'context': specLiteralString(
            (contextClass != null && contextProperty != null)
                ? '$contextClass.$contextProperty'
                : contextClass ?? contextProperty!,
          ),
        }
      : <String, Expression>{};

  return switch (model) {
    StringModel() =>
      isRequired
          ? value.property('decodeSimpleString').call([], contextParam)
          : value.property('decodeSimpleNullableString').call([], contextParam),
    IntegerModel() =>
      isRequired
          ? value.property('decodeSimpleInt').call([], contextParam)
          : value.property('decodeSimpleNullableInt').call([], contextParam),
    NumberModel() =>
      isRequired
          ? value.property('decodeSimpleDouble').call([], contextParam)
          : value.property('decodeSimpleNullableDouble').call([], contextParam),
    DoubleModel() =>
      isRequired
          ? value.property('decodeSimpleDouble').call([], contextParam)
          : value.property('decodeSimpleNullableDouble').call([], contextParam),
    DecimalModel() =>
      isRequired
          ? value.property('decodeSimpleBigDecimal').call([], contextParam)
          : value
                .property('decodeSimpleNullableBigDecimal')
                .call([], contextParam),
    BooleanModel() =>
      isRequired
          ? value.property('decodeSimpleBool').call([], contextParam)
          : value.property('decodeSimpleNullableBool').call([], contextParam),
    DateTimeModel() =>
      isRequired
          ? value.property('decodeSimpleDateTime').call([], contextParam)
          : value
                .property('decodeSimpleNullableDateTime')
                .call([], contextParam),
    DateModel() =>
      isRequired
          ? value.property('decodeSimpleDate').call([], contextParam)
          : value.property('decodeSimpleNullableDate').call([], contextParam),
    UriModel() =>
      isRequired
          ? value.property('decodeSimpleUri').call([], contextParam)
          : value.property('decodeSimpleNullableUri').call([], contextParam),
    BinaryModel() => _buildFromSimpleBinaryExpression(
      value,
      isRequired: isRequired,
      contextParam: contextParam,
    ),
    Base64Model() => _buildFromSimpleBase64Expression(
      value,
      isRequired: isRequired,
      contextParam: contextParam,
    ),
    EnumModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => _buildFromSimpleExpression(
      value,
      model,
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
      isHeader: isHeader,
    ),
    final ListModel listModel => _buildListFromSimpleExpression(
      value,
      listModel,
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
      useImmutableCollections: useImmutableCollections,
      isHeader: isHeader,
    ),
    TupleModel() => _buildTupleFromSimpleExpression(
      value,
      model,
      isRequired: isRequired,
      nameManager: nameManager,
      explode: explode,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      useImmutableCollections: useImmutableCollections,
      isHeader: isHeader,
    ),
    final AliasModel aliasModel => _buildSimpleValueExpression(
      value,
      model: aliasModel.model,
      isRequired: isRequired,
      nameManager: nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      useImmutableCollections: useImmutableCollections,
      explode: explode,
      isHeader: isHeader,
    ),
    NeverModel() => _buildNeverModelExpression(value, isRequired),
    AnyModel() => value,
    final MapModel mapModel => _buildMapFromSimpleExpression(
      value,
      mapModel,
      isRequired,
      nameManager,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      explode: explode,
      contextParam: contextParam,
      useImmutableCollections: useImmutableCollections,
      isHeader: isHeader,
    ),
    NamedModel() ||
    CompositeModel() => generateSimpleDecodingExceptionExpression(
      'Unsupported model type for simple decoding.',
    ),
  };
}

Expression _buildTupleFromSimpleExpression(
  Expression value,
  TupleModel model, {
  required bool isRequired,
  required NameManager nameManager,
  required Expression explode,
  required String? package,
  required String? contextClass,
  required String? contextProperty,
  required bool useImmutableCollections,
  required Expression? isHeader,
}) {
  if (getSimpleDecodingUnsupportedReason(model) case final reason?) {
    return generateSimpleDecodingExceptionExpression(reason);
  }

  final typedefName = nameManager.modelName(model);
  final contextLocation = [?contextClass, ?contextProperty].join('.');
  final location = contextLocation.isEmpty ? typedefName : contextLocation;
  final isNullable = !isRequired || model.isNullable;

  return buildTupleFromStringsExpression(
    _buildListDecode(
      value,
      !isNullable,
      contextParam: {'context': specLiteralString(location)},
      isHeader: isHeader,
    ),
    model,
    value: value,
    isNullable: isNullable,
    areStringsDecoded: true,
    typedefName: typedefName,
    package: package,
    location: location,
    useImmutableCollections: useImmutableCollections,
    decodeItem: (item, itemModel, {required isRequired, required location}) =>
        _buildSimpleValueExpression(
          item,
          model: itemModel,
          isRequired: isRequired,
          nameManager: nameManager,
          explode: explode,
          package: package,
          contextProperty: location,
        ),
  );
}

Expression _buildMapFromSimpleExpression(
  Expression value,
  MapModel model,
  bool isRequired,
  NameManager nameManager, {
  required Expression explode,
  required Map<String, Expression> contextParam,
  String? package,
  String? contextClass,
  String? contextProperty,
  bool useImmutableCollections = false,
  Expression? isHeader,
}) {
  final unsupportedReason = _getMapValueUnsupportedReason(model.valueModel);
  if (unsupportedReason != null) {
    return generateSimpleDecodingExceptionExpression('$unsupportedReason.');
  }

  final decodeValue = _buildSimpleValueExpression(
    refer('v'),
    model: model.valueModel,
    // Map values are never null strings, and these types never read an empty
    // string as null.
    isRequired: switch (model.valueModel.resolved) {
      NamedModel() || Base64Model() || BinaryModel() => true,
      _ => !model.isValueNullable && !model.valueModel.isEffectivelyNullable,
    },
    nameManager: nameManager,
    explode: explode,
    package: package,
    contextClass: contextClass,
    contextProperty: contextProperty,
    useImmutableCollections: useImmutableCollections,
  );
  final decoder = Method(
    (b) => b
      ..requiredParameters.add(Parameter((p) => p..name = 'v'))
      ..body = decodeValue.code,
  ).closure;
  final result = value
      .property(isRequired ? 'decodeSimpleMap' : 'decodeSimpleNullableMap')
      .call(
        [decoder],
        {'explode': explode, ...contextParam, 'isHeader': ?isHeader},
      );
  if (!useImmutableCollections) return result;

  final immutableMap = refer(
    'IMap',
    'package:fast_immutable_collections/fast_immutable_collections.dart',
  ).call([result]);
  return isRequired
      ? immutableMap
      : value.equalTo(literalNull).conditional(literalNull, immutableMap);
}

Expression _buildNeverModelExpression(Expression value, bool isRequired) {
  final throwExpr = generateSimpleDecodingExceptionExpression(
    'Cannot decode NeverModel - this type does not permit any value.',
  );
  return isRequired
      ? throwExpr
      : value.equalTo(literalNull).conditional(literalNull, throwExpr);
}

Expression _buildFromSimpleExpression(
  Expression value,
  Model model,
  bool isRequired,
  NameManager nameManager, {
  required Expression explode,
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? isHeader,
}) {
  final name = nameManager.modelName(model);
  final explodeParam = {
    'explode': explode,
    if (isHeader != null &&
        (model is ClassModel ||
            model is AllOfModel ||
            model is OneOfModel ||
            model is AnyOfModel))
      'isHeader': isHeader,
  };

  final url = package != null ? sourceFileUrl(package, 'model', name) : null;

  return isRequired
      ? refer(name, url).property('fromSimple').call([value], explodeParam)
      : value
            .equalTo(literalNull)
            .conditional(
              literalNull,
              refer(
                name,
                url,
              ).property('fromSimple').call([value], explodeParam),
            );
}

Expression _buildListDecode(
  Expression value,
  bool isRequired, {
  bool nullableElements = false,
  Map<String, Expression> contextParam = const {},
  Expression? isHeader,
}) {
  final decoder = switch ((isRequired, nullableElements)) {
    (true, false) => 'decodeSimpleStringList',
    (false, false) => 'decodeSimpleNullableStringList',
    (true, true) => 'decodeSimpleStringNullableList',
    (false, true) => 'decodeSimpleNullableStringNullableList',
  };
  return value.property(decoder).call([], {
    ...contextParam,
    'isHeader': ?isHeader,
  });
}

Expression _buildListFromSimpleExpression(
  Expression value,
  ListModel model,
  bool isRequired,
  NameManager nameManager, {
  required Expression explode,
  required bool useImmutableCollections,
  String? package,
  String? contextClass,
  String? contextProperty,
  Expression? isHeader,
}) {
  final content = model.content;
  final isItemNullable =
      model.isContentNullable || content.isEffectivelyNullable;
  final itemDecoder = isItemNullable ? 'decodeSimpleNullable' : 'decodeSimple';
  // A list of NeverModel still decodes an empty list instead of only throwing.
  if (useImmutableCollections &&
      (content.resolved is NeverModel ||
          getSimpleDecodingUnsupportedReason(model) == null)) {
    final list = _buildListFromSimpleExpression(
      value,
      model,
      isRequired,
      nameManager,
      explode: explode,
      useImmutableCollections: false,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
      isHeader: isHeader,
    );
    final immutableList = refer(
      'IList',
      'package:fast_immutable_collections/fast_immutable_collections.dart',
    );
    if (isRequired) return immutableList.call([list]);
    return CodeExpression(
      Block.of([
        const Code('switch ('),
        list.code,
        const Code(') { null => null, final list => '),
        immutableList.call([refer('list')]).code,
        const Code(', }'),
      ]),
    );
  }
  final contextParam = (contextClass != null || contextProperty != null)
      ? {
          'context': specLiteralString(
            (contextClass != null && contextProperty != null)
                ? '$contextClass.$contextProperty'
                : contextClass ?? contextProperty!,
          ),
        }
      : <String, Expression>{};

  final listDecode = _buildListDecode(
    value,
    isRequired,
    contextParam: contextParam,
    isHeader: isHeader,
  );
  final nullableItemListDecode = _buildListDecode(
    value,
    isRequired,
    nullableElements: isItemNullable,
    contextParam: contextParam,
    isHeader: isHeader,
  );

  return switch (content) {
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
      'decodeSimpleBinary',
      isRequired,
      isItemNullable: isItemNullable,
      contextParam: contextParam,
    ),
    Base64Model() => _buildTonikFilePrimitiveList(
      nullableItemListDecode,
      'decodeSimpleBase64',
      isRequired,
      isItemNullable: isItemNullable,
      contextParam: contextParam,
    ),
    ClassModel() => generateSimpleDecodingExceptionExpression(
      'ClassModel is not supported in lists for simple decoding.',
    ),
    EnumModel() ||
    OneOfModel() ||
    AllOfModel() ||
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
    ListModel() => generateSimpleDecodingExceptionExpression(
      'Nested lists are not supported in simple decoding.',
    ),
    AliasModel() => _buildListFromSimpleExpression(
      value,
      ListModel(
        content: content.model,
        context: model.context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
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
      useImmutableCollections: useImmutableCollections,
      isHeader: isHeader,
    ),
    NeverModel() => _buildNeverList(listDecode, isRequired),
    AnyModel() => listDecode,
    NamedModel() ||
    CompositeModel() => generateSimpleDecodingExceptionExpression(
      'Unsupported model type for simple decoding.',
    ),
  };
}

Expression _buildNeverList(Expression listDecode, bool isRequired) {
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body = generateSimpleDecodingExceptionExpression(
        'Cannot decode List<NeverModel> - this type does not permit any value.',
      ).code,
  ).closure;

  final map = isRequired
      ? listDecode.property('map')
      : listDecode.nullSafeProperty('map');
  return map.call([mapFunction]).property('toList').call([]);
}

Expression _buildPrimitiveList(
  Expression listDecode,
  String decodeMethod,
  bool isRequired, {
  Map<String, Expression> contextParam = const {},
}) {
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body = refer('e').property(decodeMethod).call([], contextParam).code,
  ).closure;

  if (isRequired) {
    return listDecode
        .property('map')
        .call([mapFunction])
        .property('toList')
        .call([]);
  } else {
    // code_builder needs nullSafeProperty to emit ?.map.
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
  required Expression explode,
  String? package,
  String? contextClass,
  String? contextProperty,
}) {
  final className = nameManager.modelName(content);
  final explodeParam = {'explode': explode};

  final url = package != null
      ? sourceFileUrl(package, 'model', className)
      : null;
  final decodedItem = refer(
    className,
    url,
  ).property('fromSimple').call([refer('e')], explodeParam);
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

Expression _buildFromSimpleBinaryExpression(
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
      value.property('decodeSimpleBinary').call([], contextParam),
    ]);
  } else {
    final decodeExpr = value
        .property('decodeSimpleBinary')
        .call([], contextParam);
    return value
        .equalTo(literalNull)
        .conditional(literalNull, tonikFileBytesRef.call([decodeExpr]));
  }
}

Expression _buildFromSimpleBase64Expression(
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
      value.property('decodeSimpleBase64').call([], contextParam),
    ]);
  } else {
    final decodeExpr = value
        .property('decodeSimpleBase64')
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
