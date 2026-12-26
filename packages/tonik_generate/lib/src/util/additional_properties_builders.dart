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
});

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
}

final class const ApBuilderResult({
  required final List<Code> codes,
  final List<InlineHelper> inlineHelpers = const [],
});

sealed class const ApFlatCaptureResult({required final List<Code> codes});

final class const CapturingApFlatCapture({required super.codes})
    extends ApFlatCaptureResult;

final class const RejectingApFlatCapture({required super.codes})
    extends ApFlatCaptureResult;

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
      declareTarget(
        pattern.valuesVar,
        pattern.property.model,
        isValueNullable: pattern.property.isValueNullable,
      ),
    if (valueModel != null) declareTarget(r'_$additional', valueModel),
    Code('for (final _\$entry in $sourceMapVar.entries) {'),
    ..._exclusionOpen(plan),
    for (final (index, pattern) in plan.patterns.indexed) ...[
      Code(index == 0 ? 'if (' : '} else if ('),
      pattern.matches(refer(r'_$entry').property('key')).code,
      const Code(') {'),
      ...capture(
        pattern.valuesVar,
        pattern.property.model,
        contextProperty: pattern.fieldName,
        isValueNullable: pattern.property.isValueNullable,
      ),
    ],
    if (valueModel != null) ...[
      if (plan.patterns.isNotEmpty) const Code('} else {'),
      ...capture(
        r'_$additional',
        valueModel,
        contextProperty: 'additionalProperties',
      ),
    ],
    if (plan.patterns.isNotEmpty) const Code('}'),
    ..._exclusionClose(plan),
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
    return refer(targetMapVar)
        .property('addAll')
        .call([encoded.unsafeRawBody])
        .statement;
  }

  final valueModel = plan.valueModel;
  final codes = <Code>[
    ..._knownKeysConst(plan),
    for (final (index, pattern) in plan.patterns.indexed) ...[
      ..._patternGuard(plan, index, contextClass: contextClass),
      addAll(
        refer('this').property(pattern.fieldName),
        pattern.property.model,
        contextProperty: pattern.fieldName,
        isValueNullable: pattern.property.isValueNullable,
      ),
    ],
    if (valueModel != null) ...[
      ..._collisionGuard(plan, apAccess: apAccess!, contextClass: contextClass),
      addAll(apAccess, valueModel, contextProperty: 'additionalProperties'),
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
  final valueModel = plan.valueModel!;
  final decodePlan = buildFlatDecodePlan(
    refer(r'_$entry').property('value'),
    valueModel,
    format: format,
    isRequired: true,
    nameManager: nameManager,
    explode: refer('explode'),
    package: package,
    contextClass: contextClass,
    contextProperty: 'additionalProperties',
  );

  switch (decodePlan) {
    case UnsupportedFlatDecodePlan(:final reason):
      final throwExpression = switch (format) {
        FlatWireFormat.simple => generateSimpleDecodingExceptionExpression(
          '$reason at $contextClass.additionalProperties',
          raw: true,
        ),
        FlatWireFormat.form => generateFormDecodingExceptionExpression(
          '$reason at $contextClass.additionalProperties',
          raw: true,
        ),
      };
      return RejectingApFlatCapture(
        codes: [
          ..._knownKeysConst(plan),
          Code(
            'for (final ${plan.knownWireKeys.isEmpty ? '_' : r'_$entry'} '
            'in $sourceMapVar.entries) {',
          ),
          ..._exclusionOpen(plan),
          throwExpression.statement,
          ..._exclusionClose(plan),
          const Code('}'),
        ],
      );
    case FlatScalarDecodePlan(:final value):
      return CapturingApFlatCapture(
        codes: [
          ..._knownKeysConst(plan),
          declareFinal(r'_$additional')
              .assign(
                literalMap(
                  {},
                  refer('String', 'dart:core'),
                  apValueTypeReference(
                    valueModel,
                    nameManager,
                    package,
                    useImmutableCollections: useImmutableCollections,
                  ),
                ),
              )
              .statement,
          Code('for (final _\$entry in $sourceMapVar.entries) {'),
          ..._exclusionOpen(plan),
          const Code(r'_$additional[_$entry.key] = '),
          value.code,
          const Code(';'),
          ..._exclusionClose(plan),
          const Code('}'),
        ],
      );
  }
}

ApBuilderResult buildApPropertyValueEntries(
  AdditionalPropertiesPlan plan, {
  required String targetVar,
  required Expression apAccess,
  required String contextClass,
  bool useImmutableCollections = false,
}) {
  final context = '$contextClass.additionalProperties';
  final valueModel = plan.valueModel!;
  final omitsNull =
      valueModel.isEffectivelyNullable || valueModel.resolved is AnyModel;
  final receiver = omitsNull ? refer(r'_$v') : refer(r'_$e').property('value');

  final encodePlan = buildFlatEncodePlan(
    receiver,
    valueModel,
    context: context,
    useImmutableCollections: useImmutableCollections,
  );

  switch (encodePlan) {
    case UnsupportedFlatEncodePlan(:final reason):
      return ApBuilderResult(
        codes: [
          const Code('if ('),
          apAccess.property('isNotEmpty').code,
          const Code(') {'),
          generateEncodingExceptionExpression(
            '$reason at $context',
            raw: true,
          ).statement,
          const Code('}'),
        ],
      );
    case FlatScalarEncodePlan(:final value):
      return _propertyValueEntriesLoop(
        plan,
        targetVar: targetVar,
        apAccess: apAccess,
        contextClass: contextClass,
        omitsNull: omitsNull,
        entryValue: propertyValueScalar(value),
      );
    case FlatArrayEncodePlan(:final values):
      return _propertyValueEntriesLoop(
        plan,
        targetVar: targetVar,
        apAccess: apAccess,
        contextClass: contextClass,
        omitsNull: omitsNull,
        entryValue: propertyValueArray(values),
      );
  }
}

ApBuilderResult _propertyValueEntriesLoop(
  AdditionalPropertiesPlan plan, {
  required String targetVar,
  required Expression apAccess,
  required String contextClass,
  required bool omitsNull,
  required Expression entryValue,
}) => ApBuilderResult(
  codes: [
    ..._knownKeysConst(plan),
    const Code(r'for (final _$e in '),
    apAccess.property('entries').code,
    const Code(') {'),
    ..._collisionThrowInLoop(plan, contextClass: contextClass),
    if (omitsNull) ...[
      declareFinal(r'_$v').assign(refer(r'_$e').property('value')).statement,
      const Code(r'if (_$v == null) continue;'),
    ],
    refer(targetVar)
        .index(refer(r'_$e').property('key'))
        .assign(entryValue)
        .statement,
    const Code('}'),
  ],
);

List<Code> _knownKeysConst(AdditionalPropertiesPlan plan) {
  if (plan.knownWireKeys.isEmpty) return const [];
  final keys = plan.knownWireKeys.map(specLiteralStringCode).join(', ');
  return [Code('const _\$knownKeys = {$keys};')];
}

List<Code> _exclusionOpen(AdditionalPropertiesPlan plan) {
  if (plan.knownWireKeys.isEmpty) return const [];
  return [const Code(r'if (!_$knownKeys.contains(_$entry.key)) {')];
}

List<Code> _exclusionClose(AdditionalPropertiesPlan plan) {
  if (plan.knownWireKeys.isEmpty) return const [];
  return [const Code('}')];
}

List<Code> _collisionGuard(
  AdditionalPropertiesPlan plan, {
  required Expression apAccess,
  required String contextClass,
}) => _keyGuard(
  apAccess,
  rejectWhen: [
    ..._knownKeyCheck(plan),
    for (final pattern in plan.patterns) pattern.matches(refer(r'_$k')),
  ],
  message: plan.patterns.isEmpty
      ? _collisionMessage(contextClass)
      : 'Keys of $contextClass.additionalProperties must not belong to '
            'another field',
);

List<Code> _patternGuard(
  AdditionalPropertiesPlan plan,
  int index, {
  required String contextClass,
}) {
  final pattern = plan.patterns[index];
  return _keyGuard(
    refer('this').property(pattern.fieldName),
    rejectWhen: [
      ..._knownKeyCheck(plan),
      for (final earlier in plan.patterns.take(index))
        earlier.matches(refer(r'_$k')),
      pattern.matches(refer(r'_$k')).negate(),
    ],
    message:
        'Keys of $contextClass.${pattern.fieldName} must match '
        '${pattern.property.pattern} and must not belong to another field',
  );
}

List<Expression> _knownKeyCheck(AdditionalPropertiesPlan plan) => [
  if (plan.knownWireKeys.isNotEmpty)
    refer(r'_$knownKeys').property('contains').call([refer(r'_$k')]),
];

List<Code> _keyGuard(
  Expression field, {
  required List<Expression> rejectWhen,
  required String message,
}) {
  if (rejectWhen.isEmpty) return const [];
  return [
    const Code(r'for (final _$k in '),
    field.property('keys').code,
    const Code(') {'),
    const Code('if ('),
    rejectWhen.reduce((a, b) => a.or(b)).code,
    const Code(') {'),
    generateEncodingExceptionExpression(message, raw: true).statement,
    const Code('}'),
    const Code('}'),
  ];
}

List<Code> _collisionThrowInLoop(
  AdditionalPropertiesPlan plan, {
  required String contextClass,
}) {
  if (plan.knownWireKeys.isEmpty) return const [];
  return [
    const Code(r'if (_$knownKeys.contains(_$e.key)) {'),
    generateEncodingExceptionExpression(
      _collisionMessage(contextClass),
      raw: true,
    ).statement,
    const Code('}'),
  ];
}

String _collisionMessage(String contextClass) =>
    'Additional property keys must not collide with declared wire keys '
    'of $contextClass';
