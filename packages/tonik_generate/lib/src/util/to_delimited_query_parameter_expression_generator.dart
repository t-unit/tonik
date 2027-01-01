import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/uri_encode_expression_generator.dart';
import 'package:tonik_util/tonik_util.dart';

BuiltStatements buildToDelimitedQueryParameterCode(
  String parameterName,
  QueryParameterObject parameter, {
  required QueryParameterEncoding encoding,
  bool explode = false,
  bool allowEmpty = true,
  bool allowReserved = false,
  bool useImmutableCollections = false,
}) => BuiltStatements.simple(
  _buildToDelimitedQueryParameterCode(
    parameterName,
    parameter,
    encoding: encoding,
    explode: explode,
    allowEmpty: allowEmpty,
    allowReserved: allowReserved,
    useImmutableCollections: useImmutableCollections,
  ),
);

List<Code> _buildToDelimitedQueryParameterCode(
  String parameterName,
  QueryParameterObject parameter, {
  required QueryParameterEncoding encoding,
  required bool useImmutableCollections,
  bool explode = false,
  bool allowEmpty = true,
  bool allowReserved = false,
}) {
  final resolved = parameter.model.resolved;
  final encodingName = encoding == QueryParameterEncoding.spaceDelimited
      ? 'spaceDelimited'
      : 'pipeDelimited';

  return switch (resolved) {
    ListModel() => _buildDelimitedCode(
      parameterName,
      resolved.content,
      parameter.rawName,
      encoding: encoding,
      explode: explode,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
      encodingName: encodingName,
      useImmutableCollections: useImmutableCollections,
      isContentNullable:
          resolved.isContentNullable || resolved.content.isEffectivelyNullable,
    ),
    TupleModel() => _buildTupleDelimitedCode(
      parameterName,
      parameter.rawName,
      resolved,
      encoding: encoding,
      encodingName: encodingName,
      explode: explode,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    ),
    MapModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() ||
    AnyModel() when explode => [
      generateEncodingExceptionExpression(
        'Parameter $parameterName: $encodingName encoding of objects with '
        'explode: true is not defined by the specification',
        raw: true,
      ).statement,
    ],
    MapModel() => _buildMapDelimitedCode(
      parameterName,
      parameter.rawName,
      resolved,
      encoding: encoding,
      encodingName: encodingName,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
      useImmutableCollections: useImmutableCollections,
    ),
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => _buildObjectDelimitedCode(
      parameterName,
      parameter.rawName,
      encoding: encoding,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    ),
    AnyModel() => _buildAnyDelimitedCode(
      parameterName,
      parameter.rawName,
      encoding: encoding,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
    ),
    _ => [
      generateEncodingExceptionExpression(
        'Parameter $parameterName: $encodingName encoding supports only '
        'array and object types',
        raw: true,
      ).statement,
    ],
  };
}

List<Code> _buildTupleDelimitedCode(
  String parameterName,
  String rawName,
  TupleModel model, {
  required QueryParameterEncoding encoding,
  required String encodingName,
  required bool explode,
  required bool allowEmpty,
  required bool allowReserved,
}) {
  final strings = buildTupleStringsExpression(
    refer(parameterName),
    model,
    context: rawName,
  );
  if (strings == null) {
    return [
      generateEncodingExceptionExpression(
        'Parameter $parameterName: $encodingName encoding does not support '
        'tuples with complex positions',
        raw: true,
      ).statement,
    ];
  }
  return _buildForLoop(
    strings,
    rawName,
    encoding == QueryParameterEncoding.spaceDelimited
        ? 'toSpaceDelimited'
        : 'toPipeDelimited',
    explode,
    allowEmpty,
    needsMapping: false,
    allowReserved: allowReserved,
  );
}

List<Code> _buildMapDelimitedCode(
  String parameterName,
  String rawName,
  MapModel model, {
  required QueryParameterEncoding encoding,
  required String encodingName,
  required bool allowEmpty,
  required bool allowReserved,
  required bool useImmutableCollections,
}) {
  final methodName = encoding == QueryParameterEncoding.spaceDelimited
      ? 'toSpaceDelimited'
      : 'toPipeDelimited';

  final conversion = buildMapPropertyValueConversion(
    refer(parameterName),
    model,
    isNullable: false,
    context: rawName,
    useImmutableCollections: useImmutableCollections,
  );

  return switch (conversion) {
    SupportedMapPropertyValueConversion(:final expression) => [
      refer(r'_$entries').property('addAll').call([
        expression
            .property(methodName)
            .call(
              [specLiteralString(rawName)],
              {
                'allowEmpty': literalBool(allowEmpty),
                if (allowReserved) 'allowReserved': literalBool(true),
              },
            ),
      ]).statement,
    ],
    UnsupportedMapPropertyValueConversion() => [
      generateEncodingExceptionExpression(
        'Parameter $parameterName: $encodingName encoding does not support '
        'Map types with complex values',
        raw: true,
      ).statement,
    ],
  };
}

List<Code> _buildObjectDelimitedCode(
  String parameterName,
  String rawName, {
  required QueryParameterEncoding encoding,
  required bool allowEmpty,
  required bool allowReserved,
}) {
  final methodName = encoding == QueryParameterEncoding.spaceDelimited
      ? 'toSpaceDelimited'
      : 'toPipeDelimited';

  final flattened = refer(parameterName)
      .property('parameterProperties')
      .call([], {'allowEmpty': literalBool(allowEmpty)})
      .property(methodName)
      .call(
        [specLiteralString(rawName)],
        {
          'allowEmpty': literalBool(allowEmpty),
          if (allowReserved) 'allowReserved': literalBool(true),
        },
      );

  return [
    refer(r'_$entries').property('addAll').call([flattened]).statement,
  ];
}

List<Code> _buildAnyDelimitedCode(
  String parameterName,
  String rawName, {
  required QueryParameterEncoding encoding,
  required bool allowEmpty,
  required bool allowReserved,
}) {
  final functionName = encoding == QueryParameterEncoding.spaceDelimited
      ? 'encodeAnyToSpaceDelimited'
      : 'encodeAnyToPipeDelimited';

  final entries = refer(functionName, 'package:tonik_util/tonik_util.dart')
      .call(
        [refer(parameterName), specLiteralString(rawName)],
        {
          'allowEmpty': literalBool(allowEmpty),
          if (allowReserved) 'allowReserved': literalBool(true),
        },
      );

  return [
    refer(r'_$entries').property('addAll').call([entries]).statement,
  ];
}

List<Code> _buildDelimitedCode(
  String parameterName,
  Model contentModel,
  String rawName, {
  required QueryParameterEncoding encoding,
  required bool explode,
  required bool allowEmpty,
  required bool allowReserved,
  required String encodingName,
  required bool isContentNullable,
  required bool useImmutableCollections,
}) {
  final methodName = encoding == QueryParameterEncoding.spaceDelimited
      ? 'toSpaceDelimited'
      : 'toPipeDelimited';

  // A null array element encodes to the empty string, coercing the element
  // type back to non-null `String` for the whole-list extension.
  Expression nullGuard(Expression encoded) => isContentNullable
      ? refer('e').equalTo(literalNull).conditional(literalString(''), encoded)
      : encoded;

  final scalarItem = nullGuard(
    uriEncodeReceiverExpression(
      contentModel,
      refer('e'),
    ).property('uriEncode').call([], {
      'allowEmpty': literalBool(allowEmpty),
      'textEncoding': refer('utf8', 'dart:convert'),
      if (allowReserved) 'allowReserved': literalTrue,
    }),
  );

  return switch (contentModel) {
    StringModel() when !isContentNullable => _buildForLoop(
      useImmutableCollections
          ? refer(parameterName).property('unlock')
          : refer(parameterName),
      rawName,
      methodName,
      explode,
      allowEmpty,
      allowReserved: allowReserved,
      needsMapping: false,
    ),

    StringModel() ||
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    BooleanModel() ||
    DateTimeModel() ||
    DecimalModel() ||
    UriModel() ||
    DateModel() ||
    Base64Model() => _buildForLoop(
      refer(parameterName),
      rawName,
      methodName,
      explode,
      allowEmpty,
      needsMapping: true,
      mapExpression: scalarItem,
    ),

    EnumModel() => _buildForLoop(
      refer(parameterName),
      rawName,
      methodName,
      explode,
      allowEmpty,
      needsMapping: true,
      mapExpression: scalarItem,
    ),

    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => _buildForLoopWithRuntimeCheck(
      parameterName,
      rawName,
      methodName,
      explode,
      allowEmpty,
      encodingName,
      allowReserved: allowReserved,
      isContentNullable: isContentNullable,
    ),

    AliasModel() => _buildDelimitedCode(
      parameterName,
      contentModel.model,
      rawName,
      encoding: encoding,
      explode: explode,
      allowEmpty: allowEmpty,
      allowReserved: allowReserved,
      encodingName: encodingName,
      useImmutableCollections: useImmutableCollections,
      isContentNullable: isContentNullable,
    ),

    _ => [
      generateEncodingExceptionExpression(
        'Parameter $parameterName: $encodingName encoding does not '
        'support list content type',
        raw: true,
      ).statement,
    ],
  };
}

List<Code> _buildForLoop(
  Expression values,
  String rawName,
  String methodName,
  bool explode,
  bool allowEmpty, {
  required bool needsMapping,
  bool allowReserved = false,
  Expression? mapExpression,
}) {
  final encodedName = rawName.uriEncode(allowEmpty: true, textEncoding: utf8);
  final receiver = needsMapping
      ? values
            .property('map')
            .call([
              Method(
                (b) => b
                  ..requiredParameters.add(Parameter((p) => p..name = 'e'))
                  ..body = mapExpression!.code,
              ).closure,
            ])
            .property('toList')
            .call([])
      : values;
  final baseExpression = receiver.property(methodName).call([], {
    'explode': literalBool(explode),
    'allowEmpty': literalBool(allowEmpty),
    if (allowReserved) 'allowReserved': literalTrue,
    if (needsMapping) 'alreadyEncoded': literalTrue,
  });

  return [
    Block.of([
      const Code('for (final value in '),
      baseExpression.code,
      const Code(') {'),
    ]),
    Code(
      r'_$entries'
      '.add((name: ${specLiteralStringCode(encodedName)}, value: value));',
    ),
    const Code('}'),
  ];
}

List<Code> _buildForLoopWithRuntimeCheck(
  String parameterName,
  String rawName,
  String methodName,
  bool explode,
  bool allowEmpty,
  String encodingName, {
  required bool allowReserved,
  required bool isContentNullable,
}) {
  final encodedName = rawName.uriEncode(allowEmpty: true, textEncoding: utf8);
  final nonNullEncodedItem = refer('item').property('uriEncode').call([], {
    'allowEmpty': literalBool(allowEmpty),
    'textEncoding': refer('utf8', 'dart:convert'),
    if (allowReserved) 'allowReserved': literalTrue,
  });
  final encodedItem = isContentNullable
      ? refer('item')
            .equalTo(literalNull)
            .conditional(literalString(''), nonNullEncodedItem)
      : nonNullEncodedItem;

  Code validateItem() => Block.of([
    const Code('if ('),
    if (isContentNullable) const Code('item != null && '),
    const Code('item.currentEncodingShape != '),
    refer(
      'EncodingShape',
      'package:tonik_util/tonik_util.dart',
    ).property('simple').code,
    const Code(') {'),
    generateEncodingExceptionExpression(
      'Parameter $parameterName: $encodingName encoding requires simple '
      'encoding shape',
      raw: true,
    ).statement,
    const Code('}'),
  ]);

  if (explode) {
    return [
      Code('for (final item in $parameterName) { '),
      validateItem(),
      Block.of([
        const Code(r'_$entries.add((name: '),
        specLiteralString(encodedName).code,
        const Code(', value: '),
        encodedItem.code,
        const Code('));'),
      ]),
      const Code('}'),
    ];
  } else {
    final encodedItems = refer(parameterName)
        .property('map')
        .call([
          Method(
            (b) => b
              ..requiredParameters.add(Parameter((p) => p..name = 'item'))
              ..body = encodedItem.code,
          ).closure,
        ])
        .property('toList')
        .call([])
        .property(methodName)
        .call([], {
          'explode': literalBool(explode),
          'allowEmpty': literalBool(allowEmpty),
          'alreadyEncoded': literalTrue,
        });
    return [
      Code('for (final item in $parameterName) { '),
      validateItem(),
      const Code('}'),
      Block.of([
        const Code('for (final value in '),
        encodedItems.code,
        const Code(') {'),
      ]),
      Code(
        r'_$entries'
        '.add((name: ${specLiteralStringCode(encodedName)}, value: value));',
      ),
      const Code('}'),
    ];
  }
}
