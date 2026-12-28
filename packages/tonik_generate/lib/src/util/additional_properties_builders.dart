import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/property_value_expression_generator.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

final class const AdditionalPropertiesPlan({
  /// Null when keys that match no property and no pattern are ignored.
  required final Model? valueModel,
  required final Set<String> knownWireKeys,
  final List<PatternField> patterns = const [],

  /// Patterns of allOf members, which hold the matching entries themselves.
  final List<PatternField> memberPatterns = const [],

  /// Keys of allOf members whose objects additional properties can add to.
  final Set<String> sharedWireKeys = const {},

  /// Patterns of allOf members whose objects additional properties can add to.
  final List<PatternField> sharedPatterns = const [],
}) {
  bool get _hasShared => sharedWireKeys.isNotEmpty || sharedPatterns.isNotEmpty;

  /// Whether a key can match more than one pattern.
  bool get _canOverlap => patterns.length > 1;
}

/// The generated map field for one [PatternProperty].
final class const PatternField({
  required final String fieldName,
  required final PatternProperty property,
}) {
  /// The static field that holds the compiled regex.
  String get regexVar => '_\$${fieldName}Pattern';

  /// The local variable that collects decoded entries.
  String get valuesVar => '_\$${fieldName}Values';

  Expression matches(Expression key) =>
      refer(regexVar).property('hasMatch').call([key]);

  /// The static field that compiles the regex.
  Field get regexField => Field(
    (b) => b
      ..name = regexVar
      ..static = true
      ..modifier = FieldModifier.final$
      ..type = refer('RegExp', 'dart:core')
      ..assignment = _regex.code,
  );

  /// The local variable that compiles the regex, for code outside the model.
  Code get regexDeclaration => declareFinal(regexVar).assign(_regex).statement;

  Expression get _regex => refer('RegExp', 'dart:core').call(
    [specLiteralString(property.pattern)],
    {if (property.isUnicode) 'unicode': literalTrue},
  );
}

final class const ApBuilderResult({
  required final List<Code> codes,
  final List<InlineHelper> inlineHelpers = const [],
});

sealed class const ApFlatCaptureResult({
  required final List<Code> codes,

  /// The patterns whose entries are collected. The others throw or are
  /// write-only.
  final List<PatternField> capturedPatterns = const [],
});

/// Collects additional entries in `_$additional`.
final class const CapturingApFlatCapture({
  required super.codes,
  super.capturedPatterns,
}) extends ApFlatCaptureResult;

/// Has no `_$additional`, because additional entries throw or are ignored.
final class const RejectingApFlatCapture({
  required super.codes,
  super.capturedPatterns,
}) extends ApFlatCaptureResult;

const _ficUrl =
    'package:fast_immutable_collections/fast_immutable_collections.dart';

AllowedAdditionalProperties? activeApPolicy(AdditionalPropertiesPolicy policy) {
  if (policy is AllowedAdditionalProperties &&
      policy.origin == AdditionalPropertiesOrigin.explicit) {
    return policy;
  }
  return null;
}

TypeReference apMapTypeReference(
  Model valueModel,
  NameManager nameManager,
  String package, {
  bool isValueNullable = false,
  bool useImmutableCollections = false,
}) => TypeReference(
  (b) => b
    ..symbol = useImmutableCollections ? 'IMap' : 'Map'
    ..url = useImmutableCollections ? _ficUrl : 'dart:core'
    ..types.addAll([
      refer('String', 'dart:core'),
      apValueTypeReference(
        valueModel,
        nameManager,
        package,
        isValueNullable: isValueNullable,
        useImmutableCollections: useImmutableCollections,
      ),
    ]),
);

Reference apValueTypeReference(
  Model valueModel,
  NameManager nameManager,
  String package, {
  bool isValueNullable = false,
  bool useImmutableCollections = false,
}) {
  if (valueModel.resolved is AnyModel) {
    return refer('Object?', 'dart:core');
  }
  return typeReference(
    valueModel,
    nameManager,
    package,
    isNullableOverride: isValueNullable,
    useImmutableCollections: useImmutableCollections,
  );
}

ApBuilderResult buildApJsonCaptureLoop(
  AdditionalPropertiesPlan plan, {
  required String sourceMapVar,
  required NameManager nameManager,
  required String package,
  required String contextClass,
  InlineHelperContext? helperContext,
  bool useImmutableCollections = false,
}) {
  final helpers = <InlineHelper>[];

  Code declareTarget(
    String target,
    Model valueModel, {
    bool isValueNullable = false,
  }) => declareFinal(target)
      .assign(
        literalMap(
          {},
          refer('String', 'dart:core'),
          apValueTypeReference(
            valueModel,
            nameManager,
            package,
            isValueNullable: isValueNullable,
            useImmutableCollections: useImmutableCollections,
          ),
        ),
      )
      .statement;

  List<Code> capture(
    String target,
    Model valueModel, {
    required String contextProperty,
    bool isValueNullable = false,
  }) {
    if (valueModel.resolved is AnyModel) {
      return [Code('$target[_\$entry.key] = _\$entry.value;')];
    }
    final decodeBuilt = buildFromJsonValueExpression(
      r'_$entry.value',
      model: valueModel,
      nameManager: nameManager,
      package: package,
      helperContext: helperContext,
      contextClass: contextClass,
      contextProperty: contextProperty,
      isNullable: isValueNullable,
      useImmutableCollections: useImmutableCollections,
    );
    helpers.addAll(decodeBuilt.inlineFunctions);
    return [
      Code('$target[_\$entry.key] = '),
      decodeBuilt.unsafeRawBody.code,
      const Code(';'),
    ];
  }

  final valueModel = plan.valueModel;
  final codes = <Code>[
    ..._knownKeysConst(plan),
    for (final pattern in plan.patterns)
      if (!pattern.property.isWriteOnly)
        declareTarget(
          pattern.valuesVar,
          pattern.property.model,
          isValueNullable: pattern.property.isValueNullable,
        ),
    if (valueModel != null) declareTarget(r'_$additional', valueModel),
    Code('for (final _\$entry in $sourceMapVar.entries) {'),
    ..._captureEntry(
      plan,
      capturePattern: (pattern) => capture(
        pattern.valuesVar,
        pattern.property.model,
        contextProperty: pattern.fieldName,
        isValueNullable: pattern.property.isValueNullable,
      ),
      captureAdditional: valueModel == null
          ? null
          : capture(
              r'_$additional',
              valueModel,
              contextProperty: 'additionalProperties',
            ),
    ),
    const Code('}'),
  ];
  return ApBuilderResult(codes: codes, inlineHelpers: helpers);
}

ApBuilderResult buildApJsonEncode(
  AdditionalPropertiesPlan plan, {
  required String targetMapVar,
  required Expression? apAccess,
  required NameManager nameManager,
  required String package,
  required String contextClass,
  InlineHelperContext? helperContext,
  bool useImmutableCollections = false,
}) {
  final helpers = <InlineHelper>[];

  Code addAll(
    Expression field,
    Model valueModel, {
    required String contextProperty,
    bool isValueNullable = false,
    bool isPattern = false,
    Expression? isShared,
  }) {
    final encoded = buildToJsonAdditionalPropertiesExpression(
      field,
      valueModel,
      nameManager: nameManager,
      package: package,
      helperContext: helperContext,
      contextClass: contextClass,
      contextProperty: contextProperty,
      isValueNullable: isValueNullable,
      useImmutableCollections: useImmutableCollections,
    );
    helpers.addAll(encoded.inlineFunctions);
    if (isPattern && plan._canOverlap) {
      return refer(
        'mergeJsonObject',
        'package:tonik_util/tonik_util.dart',
      ).call([
        refer(targetMapVar),
        _withoutReadOnlyKeys(plan, encoded.unsafeRawBody),
      ]).statement;
    }
    if (isShared != null) {
      return refer('mergeAdditionalJson', 'package:tonik_util/tonik_util.dart')
          .call(
            [refer(targetMapVar), encoded.unsafeRawBody],
            {'isShared': isShared},
          )
          .statement;
    }
    return refer(targetMapVar)
        .property('addAll')
        .call([encoded.unsafeRawBody])
        .statement;
  }

  final valueModel = plan.valueModel;
  final codes = <Code>[
    ..._knownKeysConst(plan),
    for (final (index, pattern) in plan.patterns.indexed)
      if (!pattern.property.isReadOnly) ...[
        ..._keyGuard(
          refer('this').property(pattern.fieldName),
          _patternKeyCheck(
            plan,
            index,
            key: refer(r'_$k'),
            contextClass: contextClass,
          ),
        ),
        addAll(
          refer('this').property(pattern.fieldName),
          pattern.property.model,
          contextProperty: pattern.fieldName,
          isValueNullable: pattern.property.isValueNullable,
          isPattern: true,
        ),
      ],
    if (valueModel != null) ...[
      ..._keyGuard(
        apAccess!,
        _additionalKeyCheck(
          plan,
          key: refer(r'_$k'),
          contextClass: contextClass,
        ),
      ),
      addAll(
        apAccess,
        valueModel,
        contextProperty: 'additionalProperties',
        isShared: _isSharedCallback(plan),
      ),
    ],
  ];
  return ApBuilderResult(codes: codes, inlineHelpers: helpers);
}

ApFlatCaptureResult buildApFlatCaptureLoop(
  AdditionalPropertiesPlan plan, {
  required FlatWireFormat format,
  required String sourceMapVar,
  required NameManager nameManager,
  required String package,
  required String contextClass,
  bool useImmutableCollections = false,
}) {
  FlatDecodePlan decodePlan(
    Model valueModel, {
    required String contextProperty,
    bool isValueNullable = false,
  }) => buildFlatDecodePlan(
    refer(r'_$entry').property('value'),
    valueModel,
    format: format,
    isRequired: !isValueNullable,
    nameManager: nameManager,
    explode: refer('explode'),
    package: package,
    contextClass: contextClass,
    contextProperty: contextProperty,
  );

  Code declareTarget(
    String target,
    Model valueModel, {
    bool isValueNullable = false,
  }) => declareFinal(target)
      .assign(
        literalMap(
          {},
          refer('String', 'dart:core'),
          apValueTypeReference(
            valueModel,
            nameManager,
            package,
            isValueNullable: isValueNullable,
            useImmutableCollections: useImmutableCollections,
          ),
        ),
      )
      .statement;

  List<Code> capture(
    String target,
    FlatDecodePlan decodePlan, {
    required String contextProperty,
  }) => switch (decodePlan) {
    FlatScalarDecodePlan(:final value) => [
      Code('$target[_\$entry.key] = '),
      value.code,
      const Code(';'),
    ],
    UnsupportedFlatDecodePlan(:final reason) => [
      switch (format) {
        FlatWireFormat.simple => generateSimpleDecodingExceptionExpression(
          '$reason at $contextClass.$contextProperty',
          raw: true,
        ),
        FlatWireFormat.form => generateFormDecodingExceptionExpression(
          '$reason at $contextClass.$contextProperty',
          raw: true,
        ),
      }.statement,
    ],
  };

  final valueModel = plan.valueModel;
  final additionalPlan = valueModel == null
      ? null
      : decodePlan(valueModel, contextProperty: 'additionalProperties');
  final patternPlans = {
    for (final pattern in plan.patterns)
      pattern: decodePlan(
        pattern.property.model,
        contextProperty: pattern.fieldName,
        isValueNullable: pattern.property.isValueNullable,
      ),
  };
  final capturedPatterns = [
    for (final MapEntry(key: pattern, value: decodePlan)
        in patternPlans.entries)
      if (decodePlan is FlatScalarDecodePlan && !pattern.property.isWriteOnly)
        pattern,
  ];
  final usesEntry =
      plan.knownWireKeys.isNotEmpty ||
      plan.patterns.isNotEmpty ||
      plan.memberPatterns.isNotEmpty ||
      additionalPlan is FlatScalarDecodePlan;

  final codes = <Code>[
    ..._knownKeysConst(plan),
    for (final pattern in capturedPatterns)
      declareTarget(
        pattern.valuesVar,
        pattern.property.model,
        isValueNullable: pattern.property.isValueNullable,
      ),
    if (additionalPlan is FlatScalarDecodePlan)
      declareTarget(r'_$additional', valueModel!),
    Code(
      'for (final ${usesEntry ? r'_$entry' : '_'} '
      'in $sourceMapVar.entries) {',
    ),
    ..._captureEntry(
      plan,
      capturePattern: (pattern) => capture(
        pattern.valuesVar,
        patternPlans[pattern]!,
        contextProperty: pattern.fieldName,
      ),
      captureAdditional: additionalPlan == null
          ? null
          : capture(
              r'_$additional',
              additionalPlan,
              contextProperty: 'additionalProperties',
            ),
    ),
    const Code('}'),
  ];

  return additionalPlan is FlatScalarDecodePlan
      ? CapturingApFlatCapture(codes: codes, capturedPatterns: capturedPatterns)
      : RejectingApFlatCapture(
          codes: codes,
          capturedPatterns: capturedPatterns,
        );
}

ApBuilderResult buildApPropertyValueEntries(
  AdditionalPropertiesPlan plan, {
  required String targetVar,
  required Expression? apAccess,
  required String contextClass,
  bool useImmutableCollections = false,
}) {
  final key = refer(r'_$e').property('key');
  var hasKnownKeysConst = false;

  List<Code> entries(
    Expression field,
    Model valueModel, {
    required _KeyCheck keyCheck,
    required String contextProperty,
    Iterable<PatternField> skippedPatterns = const [],
    bool isValueNullable = false,
  }) {
    final context = '$contextClass.$contextProperty';
    final omitsNull =
        isValueNullable ||
        valueModel.isEffectivelyNullable ||
        valueModel.resolved is AnyModel;
    final encodePlan = buildFlatEncodePlan(
      omitsNull ? refer(r'_$v') : refer(r'_$e').property('value'),
      valueModel,
      context: context,
      useImmutableCollections: useImmutableCollections,
    );

    final Expression entryValue;
    switch (encodePlan) {
      case UnsupportedFlatEncodePlan(:final reason):
        return [
          const Code('if ('),
          field.property('isNotEmpty').code,
          const Code(') {'),
          generateEncodingExceptionExpression(
            '$reason at $context',
            raw: true,
          ).statement,
          const Code('}'),
        ];
      case FlatScalarEncodePlan(:final value):
        entryValue = propertyValueScalar(value);
      case FlatArrayEncodePlan(:final values):
        entryValue = propertyValueArray(values);
    }

    final knownKeysConst = hasKnownKeysConst
        ? const <Code>[]
        : _knownKeysConst(plan);
    hasKnownKeysConst = true;
    return [
      ...knownKeysConst,
      const Code(r'for (final _$e in '),
      field.property('entries').code,
      const Code(') {'),
      ..._throwOnWrongKey(keyCheck),
      for (final skipped in skippedPatterns) skipKeyOf(skipped, key),
      if (omitsNull) ...[
        declareFinal(r'_$v').assign(refer(r'_$e').property('value')).statement,
        const Code(r'if (_$v == null) continue;'),
      ],
      refer(targetVar).index(key).assign(entryValue).statement,
      const Code('}'),
    ];
  }

  final valueModel = plan.valueModel;
  return ApBuilderResult(
    codes: [
      for (final (index, pattern) in plan.patterns.indexed)
        if (!pattern.property.isReadOnly)
          ...entries(
            refer('this').property(pattern.fieldName),
            pattern.property.model,
            keyCheck: _patternKeyCheck(
              plan,
              index,
              key: key,
              contextClass: contextClass,
            ),
            contextProperty: pattern.fieldName,
            skippedPatterns: plan.patterns.where((p) => p.property.isReadOnly),
            isValueNullable: pattern.property.isValueNullable,
          ),
      if (valueModel != null)
        ...entries(
          apAccess!,
          valueModel,
          keyCheck: _additionalKeyCheck(
            plan,
            key: key,
            contextClass: contextClass,
          ),
          contextProperty: 'additionalProperties',
        ),
    ],
  );
}

List<Code> _knownKeysConst(AdditionalPropertiesPlan plan) {
  String literals(Set<String> keys) =>
      keys.map(specLiteralStringCode).join(', ');
  return [
    if (plan.knownWireKeys.isNotEmpty)
      Code('const _\$knownKeys = {${literals(plan.knownWireKeys)}};'),
    if (plan.sharedWireKeys.isNotEmpty)
      Code('const _\$sharedKeys = {${literals(plan.sharedWireKeys)}};'),
  ];
}

Expression get _isSharedKey => refer(r'_$sharedKeys').property('contains');

/// Whether [key] belongs to a member, but additional properties can add to it.
List<Expression> _sharedKeyCheck(
  AdditionalPropertiesPlan plan,
  Expression key,
) => [
  if (plan.sharedWireKeys.isNotEmpty) _isSharedKey.call([key]),
  for (final pattern in plan.sharedPatterns) pattern.matches(key),
];

/// The `isShared` argument of `mergeAdditionalJson`, or null without shared
/// keys.
Expression? _isSharedCallback(AdditionalPropertiesPlan plan) {
  if (!plan._hasShared) return null;
  if (plan.sharedPatterns.isEmpty) return _isSharedKey;
  if (plan.sharedWireKeys.isEmpty && plan.sharedPatterns.length == 1) {
    return refer(plan.sharedPatterns.single.regexVar).property('hasMatch');
  }
  return Method(
    (b) => b
      ..lambda = true
      ..requiredParameters.add(Parameter((b) => b..name = r'_$k'))
      ..body = _sharedKeyCheck(
        plan,
        refer(r'_$k'),
      ).reduce((a, b) => a.or(b)).code,
  ).closure;
}

/// The loop body that puts `_$entry` into the maps its key belongs to.
List<Code> _captureEntry(
  AdditionalPropertiesPlan plan, {
  required List<Code> Function(PatternField pattern) capturePattern,
  required List<Code>? captureAdditional,
}) {
  final key = refer(r'_$entry').property('key');
  if (!plan._canOverlap) {
    final pattern = plan.patterns.firstOrNull;
    return [
      ..._exclusionOpen(plan),
      if (pattern != null) ...[
        const Code('if ('),
        pattern.matches(key).code,
        const Code(') {'),
        if (pattern.property.isWriteOnly)
          const Code('continue;')
        else
          ...capturePattern(pattern),
        if (captureAdditional != null) const Code('} else {'),
      ],
      ...?captureAdditional,
      if (pattern != null) const Code('}'),
      ..._exclusionClose(plan),
    ];
  }

  final readPatterns = plan.patterns.where((p) => !p.property.isWriteOnly);
  return [
    for (final pattern in plan.patterns)
      if (pattern.property.isWriteOnly) skipKeyOf(pattern, key),
    ..._exclusionOpen(plan),
    for (final pattern in readPatterns) ...[
      const Code('if ('),
      pattern.matches(key).code,
      const Code(') {'),
      ...capturePattern(pattern),
      const Code('}'),
    ],
    if (captureAdditional != null) ...[
      if (readPatterns.isNotEmpty) ...[
        const Code('if ('),
        readPatterns
            .map((pattern) => pattern.matches(key).negate())
            .reduce((a, b) => a.and(b))
            .code,
        const Code(') {'),
      ],
      ...captureAdditional,
      if (readPatterns.isNotEmpty) const Code('}'),
    ],
    ..._exclusionClose(plan),
  ];
}

/// Skips the current loop entry when [key] matches [pattern].
Code skipKeyOf(PatternField pattern, Expression key) => Block.of([
  const Code('if ('),
  pattern.matches(key).code,
  const Code(') continue;'),
]);

List<Code> _exclusionOpen(AdditionalPropertiesPlan plan) {
  final key = refer(r'_$entry').property('key');
  final conditions = [
    for (final exclusion in _foreignKeyCheck(plan, key)) exclusion.negate(),
  ];
  if (plan._hasShared) {
    // Only an object can hold fields that the member does not know.
    final addsToMember = _sharedKeyCheck(plan, key)
        .map((isShared) => isShared.negate())
        .reduce((a, b) => a.and(b))
        .or(
          refer(r'_$entry').property('value').isA(buildMapStringObjectType()),
        );
    conditions.add(
      conditions.isEmpty ? addsToMember : addsToMember.parenthesized,
    );
  }
  if (conditions.isEmpty) return const [];
  return [
    const Code('if ('),
    conditions.reduce((a, b) => a.and(b)).code,
    const Code(') {'),
  ];
}

List<Code> _exclusionClose(AdditionalPropertiesPlan plan) => [
  if (plan.knownWireKeys.isNotEmpty ||
      plan.memberPatterns.isNotEmpty ||
      plan._hasShared)
    const Code('}'),
];

/// Leaves out the entries of [map] whose keys match a read-only pattern.
Expression _withoutReadOnlyKeys(AdditionalPropertiesPlan plan, Expression map) {
  final readOnly = plan.patterns.where((p) => p.property.isReadOnly);
  if (readOnly.isEmpty) return map;
  final key = refer(r'_$e').property('key');
  return CodeExpression(
    Block.of([
      const Code(r'{for (final _$e in '),
      map.property('entries').code,
      const Code(') if ('),
      readOnly
          .map((pattern) => pattern.matches(key).negate())
          .reduce((a, b) => a.and(b))
          .code,
      const Code(r') _$e.key: _$e.value,}'),
    ]),
  );
}

/// When a key must not be sent, and the error message for each case.
typedef _KeyCheck = List<({Expression rejectWhen, String message})>;

_KeyCheck _additionalKeyCheck(
  AdditionalPropertiesPlan plan, {
  required Expression key,
  required String contextClass,
}) {
  final belongsElsewhere = [
    ..._foreignKeyCheck(plan, key),
    for (final pattern in plan.patterns) pattern.matches(key),
  ];
  return [
    if (belongsElsewhere.isNotEmpty)
      (
        rejectWhen: belongsElsewhere.reduce((a, b) => a.or(b)),
        message: plan.patterns.isEmpty && plan.memberPatterns.isEmpty
            ? _collisionMessage(contextClass)
            : wrongAdditionalKeyMessage(contextClass),
      ),
  ];
}

_KeyCheck _patternKeyCheck(
  AdditionalPropertiesPlan plan,
  int index, {
  required Expression key,
  required String contextClass,
}) {
  final pattern = plan.patterns[index];
  return [
    (
      rejectWhen: [
        ..._foreignKeyCheck(plan, key),
        pattern.matches(key).negate(),
      ].reduce((a, b) => a.or(b)),
      message: wrongPatternKeyMessage(contextClass, pattern),
    ),
    for (final other in plan.patterns)
      if (other != pattern && !other.property.isReadOnly)
        (
          rejectWhen: other
              .matches(key)
              .and(
                refer('this')
                    .property(other.fieldName)
                    .property('containsKey')
                    .call([key])
                    .negate(),
              ),
          message: missingPatternKeyMessage(contextClass, pattern, other),
        ),
  ];
}

/// Whether [key] belongs to a named property or to a pattern of a member.
List<Expression> _foreignKeyCheck(
  AdditionalPropertiesPlan plan,
  Expression key,
) => [
  if (plan.knownWireKeys.isNotEmpty)
    refer(r'_$knownKeys').property('contains').call([key]),
  for (final pattern in plan.memberPatterns) pattern.matches(key),
];

List<Code> _keyGuard(Expression field, _KeyCheck keyCheck) {
  if (keyCheck.isEmpty) return const [];
  return [
    const Code(r'for (final _$k in '),
    field.property('keys').code,
    const Code(') {'),
    ..._throwOnWrongKey(keyCheck),
    const Code('}'),
  ];
}

List<Code> _throwOnWrongKey(_KeyCheck keyCheck) => [
  for (final (:rejectWhen, :message) in keyCheck) ...[
    const Code('if ('),
    rejectWhen.code,
    const Code(') {'),
    generateEncodingExceptionExpression(message, raw: true).statement,
    const Code('}'),
  ],
];

String wrongPatternKeyMessage(String contextClass, PatternField pattern) =>
    'Keys of $contextClass.${pattern.fieldName} must match '
    '${pattern.property.pattern} and must not belong to another field';

String missingPatternKeyMessage(
  String contextClass,
  PatternField pattern,
  PatternField other,
) =>
    'Keys of $contextClass.${pattern.fieldName} that match '
    '${other.property.pattern} must also be in '
    '$contextClass.${other.fieldName}';

String wrongAdditionalKeyMessage(String contextClass) =>
    'Keys of $contextClass.additionalProperties must not belong to '
    'another field';

String _collisionMessage(String contextClass) =>
    'Additional property keys must not collide with declared wire keys '
    'of $contextClass';
