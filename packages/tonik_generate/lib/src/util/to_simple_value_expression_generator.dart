import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';

/// Returns a non-null reason if simple-encoding [model] would produce a
/// throw expression rather than a real value. Path-generator pre-flight
/// guards must use this — a parallel switch would drift and re-introduce
/// the bug where a throw is concatenated with a literal path suffix.
String? simpleEncodingThrowReason(Model model) => switch (model) {
  NeverModel() => 'never-typed values',
  EncodedTextModel() => null,
  BinaryModel() => 'binary values',
  TupleModel() =>
    hasTupleStrings(model) ? null : 'tuples with complex positions',
  ListModel(:final content) => _listContentThrowReason(content),
  MapModel() => switch (buildMapPropertyValueConversion(
    refer('_'),
    model,
    isNullable: false,
    context: model.name ?? 'map parameter value',
    useImmutableCollections: false,
  )) {
    SupportedMapPropertyValueConversion() => null,
    UnsupportedMapPropertyValueConversion() => 'map with complex value types',
  },
  AliasModel(:final model) => simpleEncodingThrowReason(model),
  ClassModel() ||
  EnumModel() ||
  AllOfModel() ||
  OneOfModel() ||
  AnyOfModel() ||
  StringModel() ||
  IntegerModel() ||
  DoubleModel() ||
  NumberModel() ||
  BooleanModel() ||
  DateTimeModel() ||
  DateModel() ||
  DecimalModel() ||
  UriModel() ||
  Base64Model() ||
  AnyModel() => null,
  // Catch-all throws so a newly-added Model subtype surfaces at runtime
  // instead of silently returning null (drift protection). NamedModel and
  // CompositeModel are mixins on the sealed Model, so the analyzer does
  // not let us enumerate "every concrete subtype" exhaustively here.
  _ => _unreachableModelType('simpleEncodingThrowReason'),
};

Never _unreachableModelType(String fn) =>
    throw UnsupportedError('Unreachable Model subtype in $fn');

String? _listContentThrowReason(Model content) {
  const unsupported = 'lists with unsupported element types';
  return switch (content) {
    EncodedTextModel() => null,
    // _handleListExpression's AnyModel branch would emit
    // `list.toSimple(...)` which has no extension on `List<Object?>` — the
    // predicate intercepts before codegen so the bad code never lands.
    NeverModel() ||
    BinaryModel() ||
    ListModel() ||
    TupleModel() ||
    AnyModel() => unsupported,
    MapModel() => switch (buildMapPropertyValueConversion(
      refer('_'),
      content,
      isNullable: false,
      context: content.name ?? 'map parameter value',
      useImmutableCollections: false,
    )) {
      SupportedMapPropertyValueConversion() => null,
      UnsupportedMapPropertyValueConversion() => unsupported,
    },
    AliasModel(:final model) => _listContentThrowReason(model),
    ClassModel() ||
    EnumModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() ||
    StringModel() ||
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    BooleanModel() ||
    DateTimeModel() ||
    DateModel() ||
    DecimalModel() ||
    UriModel() ||
    Base64Model() => null,
    // Catch-all throws (same drift-protection rationale as
    // simpleEncodingThrowReason).
    _ => _unreachableModelType('_listContentThrowReason'),
  };
}

/// Nullable values need an assertion unless the caller already guards them.
BuiltExpression buildToSimplePathParameterExpression(
  String parameterName,
  PathParameterObject parameter, {
  bool explode = false,
  bool allowEmpty = true,
  bool isNullChecked = false,
  bool useImmutableCollections = false,
}) {
  final model = parameter.model;
  final isNullable = model.isEffectivelyNullable;
  final receiver = isNullable && !isNullChecked
      ? refer(parameterName).nullChecked
      : refer(parameterName);
  return BuiltExpression.simple(
    _buildSimpleSerializationExpression(
      receiver,
      model,
      isNullable: false,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
    ),
  );
}

/// [isNullChecked] suppresses null-aware access for callers already
/// inside an `if (param != null)` block.
///
/// Header field-values are encoded literally (sent as-is).
BuiltExpression buildToSimpleHeaderParameterExpression(
  String parameterName,
  RequestHeaderObject parameter, {
  bool explode = false,
  bool allowEmpty = true,
  bool isNullChecked = false,
  bool useImmutableCollections = false,
}) {
  final model = parameter.model;
  return BuiltExpression.simple(
    _buildSimpleSerializationExpression(
      refer(parameterName),
      model,
      isNullable: !isNullChecked && model.isEffectivelyNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      literal: true,
    ),
  );
}

BuiltExpression buildSimpleValueExpression(
  Expression accessor,
  Model model, {
  required bool explode,
  required bool allowEmpty,
  bool isNullable = false,
  bool literal = false,
  bool useImmutableCollections = false,
}) => BuiltExpression.simple(
  _buildSimpleSerializationExpression(
    accessor,
    model,
    isNullable: isNullable,
    explode: explode,
    allowEmpty: allowEmpty,
    useImmutableCollections: useImmutableCollections,
    literal: literal,
  ),
);

Expression _buildSimpleSerializationExpression(
  Expression receiver,
  Model model, {
  required bool isNullable,
  required bool explode,
  required bool allowEmpty,
  required bool useImmutableCollections,
  bool literal = false,
}) {
  final useNullAware = isNullable;

  Expression callToSimple(Expression target, {required bool asLiteral}) {
    const methodName = 'toSimple';
    final args = <String, Expression>{
      'explode': literalBool(explode),
      'allowEmpty': literalBool(allowEmpty),
      if (asLiteral) 'literal': literalBool(true),
    };
    if (useNullAware) {
      return target.nullSafeProperty(methodName).call([], args);
    } else {
      return target.property(methodName).call([], args);
    }
  }

  return switch (model) {
    NeverModel() => generateEncodingExceptionExpression(
      'Cannot encode NeverModel - this type does not permit any value.',
    ),
    // Primitive types that have toSimple extensions
    StringModel() ||
    IntegerModel() ||
    DoubleModel() ||
    NumberModel() ||
    BooleanModel() ||
    DateTimeModel() ||
    DecimalModel() ||
    UriModel() ||
    DateModel() => callToSimple(receiver, asLiteral: literal),

    EnumModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => callToSimple(receiver, asLiteral: literal),

    // MapModel: convert values to strings, then call toSimple
    MapModel() => _buildMapSimpleExpression(
      receiver,
      model,
      isNullable: isNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      literal: literal,
    ),

    Base64Model() || EncodedTextModel() =>
      buildRawStringExpression(
        receiver,
        model,
        isNullable: isNullable,
      ).property('toSimple').call([], {
        'explode': literalBool(explode),
        'allowEmpty': literalBool(allowEmpty),
        if (literal) 'literal': literalBool(true),
      }),

    TupleModel() => switch (buildTupleStringsExpression(
      receiver,
      model,
      context: model.name ?? 'tuple parameter value',
    )) {
      final strings? => callToSimple(strings, asLiteral: literal),
      null => generateEncodingExceptionExpression(
        'Tuples with complex positions cannot be simple-encoded.',
      ),
    },

    // Lists need special handling
    final ListModel m => _handleListExpression(
      receiver,
      m.content,
      isNullable: isNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      isContentNullable: m.isContentNullable || m.content.isEffectivelyNullable,
      literal: literal,
    ),

    AliasModel() => _buildSimpleSerializationExpression(
      receiver,
      model.model,
      isNullable: isNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      literal: literal,
    ),

    AnyModel() =>
      refer('encodeAnyToSimple', 'package:tonik_util/tonik_util.dart').call(
        [receiver],
        {
          'explode': literalBool(explode),
          'allowEmpty': literalBool(allowEmpty),
          if (literal) 'literal': literalBool(true),
        },
      ),

    _ => generateEncodingExceptionExpression(
      'Unsupported model type for simple encoding.',
    ),
  };
}

Expression _handleListExpression(
  Expression receiver,
  Model contentModel, {
  required bool isNullable,
  required bool explode,
  required bool allowEmpty,
  required bool isContentNullable,
  required bool useImmutableCollections,
  bool literal = false,
}) {
  final toSimpleArgs = <String, Expression>{
    'explode': literalBool(explode),
    'allowEmpty': literalBool(allowEmpty),
    if (literal) 'literal': literalBool(true),
  };

  Expression callToSimpleOnList(Expression listExpr) {
    if (useImmutableCollections) {
      final unlocked = isNullable
          ? listExpr.nullSafeProperty('unlock')
          : listExpr.property('unlock');
      return unlocked.property('toSimple').call([], toSimpleArgs);
    }
    if (isNullable) {
      return listExpr.nullSafeProperty('toSimple').call([], toSimpleArgs);
    } else {
      return listExpr.property('toSimple').call([], toSimpleArgs);
    }
  }

  Expression mapAccess() =>
      isNullable ? receiver.nullSafeProperty('map') : receiver.property('map');

  // A null array element encodes to the empty string, coercing the element type
  // back to non-null `String` so the whole-list extension call matches.
  Expression nullGuard(Expression encoded) => isContentNullable
      ? refer('e').equalTo(literalNull).conditional(literalString(''), encoded)
      : encoded;

  Expression mappedList(Expression body) => mapAccess()
      .call([
        Method(
          (b) => b
            ..requiredParameters.add(Parameter((p) => p..name = 'e'))
            ..body = body.code,
        ).closure,
      ])
      .property('toList')
      .call([]);

  Expression mappedSerialize({required bool asLiteral}) =>
      mappedList(
        nullGuard(
          _buildSimpleSerializationExpression(
            refer('e'),
            contentModel,
            isNullable: false,
            explode: explode,
            allowEmpty: allowEmpty,
            useImmutableCollections: useImmutableCollections,
            literal: asLiteral,
          ),
        ),
      ).property('toSimple').call([], {
        'explode': literalBool(explode),
        'allowEmpty': literalBool(allowEmpty),
        if (asLiteral) 'literal': literalBool(true),
        if (!asLiteral) 'alreadyEncoded': literalTrue,
      });

  return switch (contentModel) {
    NeverModel() => generateEncodingExceptionExpression(
      'Cannot encode List<NeverModel> - this type does not permit any value.',
    ),

    ListModel() => generateEncodingExceptionExpression(
      'Nested lists are not supported for simple encoding.',
    ),

    StringModel() when !isContentNullable => callToSimpleOnList(receiver),

    StringModel() => mappedList(
      refer('e').ifNullThen(literalString('')),
    ).property('toSimple').call([], toSimpleArgs),

    IntegerModel() || DoubleModel() || NumberModel() || BooleanModel() =>
      mappedList(
            nullGuard(
              refer('e').property('uriEncode').call([], {
                'allowEmpty': literalBool(allowEmpty),
                'textEncoding': refer('utf8', 'dart:convert'),
                if (literal) 'literal': literalBool(true),
              }),
            ),
          )
          .property('toSimple')
          .call([], {...toSimpleArgs, 'alreadyEncoded': literalBool(true)}),

    DateTimeModel() ||
    DecimalModel() ||
    UriModel() ||
    DateModel() => mappedSerialize(asLiteral: literal),

    EnumModel() ||
    ClassModel() ||
    AllOfModel() ||
    OneOfModel() ||
    AnyOfModel() => mappedSerialize(asLiteral: literal),

    AliasModel() => _handleListExpression(
      receiver,
      contentModel.model,
      isNullable: isNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      isContentNullable: isContentNullable,
      literal: literal,
    ),

    AnyModel() => callToSimpleOnList(receiver),
    Base64Model() || EncodedTextModel() => mappedList(
      isContentNullable
          ? buildRawStringExpression(
              refer('e'),
              contentModel,
              isNullable: true,
            ).ifNullThen(literalString(''))
          : buildRawStringExpression(refer('e'), contentModel),
    ).property('toSimple').call([], toSimpleArgs),

    MapModel() => _buildListMapContentSimpleExpression(
      receiver,
      contentModel,
      nullGuard: nullGuard,
      isNullable: isNullable,
      explode: explode,
      allowEmpty: allowEmpty,
      useImmutableCollections: useImmutableCollections,
      literal: literal,
    ),

    _ => generateEncodingExceptionExpression(
      'Unsupported content model for simple encoding.',
    ),
  };
}

Expression _buildMapSimpleExpression(
  Expression receiver,
  MapModel model, {
  required bool isNullable,
  required bool explode,
  required bool allowEmpty,
  required bool useImmutableCollections,
  bool literal = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    receiver,
    model,
    isNullable: isNullable,
    context: model.name ?? 'map parameter value',
    useImmutableCollections: useImmutableCollections,
  );
  return switch (conversion) {
    SupportedMapPropertyValueConversion(:final expression) =>
      (isNullable
              ? expression.nullSafeProperty('toSimple')
              : expression.property('toSimple'))
          .call([], {
            'explode': literalBool(explode),
            'allowEmpty': literalBool(allowEmpty),
            if (literal) 'literal': literalBool(true),
          }),
    UnsupportedMapPropertyValueConversion() =>
      generateEncodingExceptionExpression(
        'Map with complex value types cannot be simple-encoded.',
      ),
  };
}

Expression _buildListMapContentSimpleExpression(
  Expression receiver,
  MapModel contentModel, {
  required Expression Function(Expression) nullGuard,
  required bool isNullable,
  required bool explode,
  required bool allowEmpty,
  required bool useImmutableCollections,
  bool literal = false,
}) {
  final conversion = buildMapPropertyValueConversion(
    refer('e'),
    contentModel,
    isNullable: false,
    context: contentModel.name ?? 'map parameter value',
    useImmutableCollections: useImmutableCollections,
  );
  if (conversion is UnsupportedMapPropertyValueConversion) {
    return generateEncodingExceptionExpression(
      'List of maps with complex value types cannot be simple-encoded.',
    );
  }
  final converted =
      (conversion as SupportedMapPropertyValueConversion).expression;

  final listMapAccess = isNullable
      ? receiver.nullSafeProperty('map')
      : receiver.property('map');

  return listMapAccess
      .call([
        Method(
          (b) => b
            ..requiredParameters.add(Parameter((b) => b..name = 'e'))
            ..body = nullGuard(
              converted.property('toSimple').call([], {
                'explode': literalBool(explode),
                'allowEmpty': literalBool(allowEmpty),
                if (literal) 'literal': literalBool(true),
              }),
            ).code,
        ).closure,
      ])
      .property('toList')
      .call([])
      .property('toSimple')
      .call([], {
        'explode': literalBool(explode),
        'allowEmpty': literalBool(allowEmpty),
        'alreadyEncoded': literalBool(true),
        if (literal) 'literal': literalBool(true),
      });
}
