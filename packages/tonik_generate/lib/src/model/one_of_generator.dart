import 'package:code_builder/code_builder.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/composite_guard_builders.dart';
import 'package:tonik_generate/src/util/composite_library_builder.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/form_entries_expression_builder.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/property_value_expression_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/to_label_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_matrix_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_simple_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_generate/src/util/uri_encode_expression_generator.dart';
import 'package:tonik_util/tonik_util.dart';

/// A generator for creating sealed Dart classes from OneOf model definitions.
@immutable
class const OneOfGenerator({
  required final NameManager nameManager,
  required final String package,
  required final StableModelSorter stableModelSorter,
  final bool useImmutableCollections = false,
}) {
  ({String code, String filename}) generate(OneOfModel model) =>
      generateCompositeLibrary(
        model: model,
        isNullable: model.isNullable,
        nameManager: nameManager,
        generateClasses: (actualClassName) =>
            generateClasses(model, actualClassName),
      );

  @visibleForTesting
  List<Class> generateClasses(OneOfModel model, [String? className]) {
    final actualClassName = className ?? nameManager.modelName(model);

    final variantNames = _generateVariantNames(model, actualClassName);
    final baseClass = _generateBaseClass(model, actualClassName, variantNames);
    final subClasses = _generateSubClasses(
      model,
      actualClassName,
      variantNames,
    );

    return [baseClass, ...subClasses];
  }

  /// Generate a map of discriminated model to variant class name
  Map<DiscriminatedModel, String> _generateVariantNames(
    OneOfModel model,
    String parentClassName,
  ) {
    final variantNames = <DiscriminatedModel, String>{};

    for (final discriminatedModel in model.models) {
      final uniqueVariantName = nameManager.generateVariantName(
        parentClassName: parentClassName,
        model: discriminatedModel.model,
        discriminatorValue: discriminatedModel.discriminatorValue,
      );
      variantNames[discriminatedModel] = uniqueVariantName;
    }

    return variantNames;
  }

  Class _generateBaseClass(
    OneOfModel model,
    String className,
    Map<DiscriminatedModel, String> variantNames,
  ) => Class((b) {
    b
      ..name = className
      ..sealed = true
      ..docs.addAll(formatDocsWithExamples(model.description, model.examples))
      ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
      ..extend = refer(
        'ObjectParameterEncodable',
        'package:tonik_util/tonik_util.dart',
      );

    if (model.isDeprecated) {
      b.annotations.add(
        refer(
          'Deprecated',
          'dart:core',
        ).call([literalString('This class is deprecated.')]),
      );
    }

    final encodingExceptionBody = generateEncodingExceptionExpression(
      '$className is read-only and cannot be encoded.',
      raw: true,
    ).code;

    // Empty `oneOf: []` produces `switch (this) {}` which the analyzer
    // infers as `Object?` — toJson's record-destructuring then fails
    // `pattern_type_mismatch_in_irrefutable_context`. Route every
    // encoder through a throwing body instead.
    final useThrowBody = model.isReadOnly || model.models.isEmpty;
    final throwBody = model.isReadOnly
        ? encodingExceptionBody
        : generateEncodingExceptionExpression(
            '$className has no variants and cannot be encoded.',
            raw: true,
          ).code;

    b
      ..constructors.add(
        Constructor(
          (b) => b
            ..constant = true
            ..initializers.add(
              Code('super(${specLiteralStringCode(className)})'),
            ),
        ),
      )
      ..constructors.add(
        model.isWriteOnly
            ? buildWriteOnlyFromSimpleConstructor(className)
            : _generateFromValueConstructor(
                isForm: false,
                className: className,
                model: model,
                variantNames: variantNames,
              ),
      )
      ..constructors.add(
        model.isWriteOnly
            ? buildWriteOnlyFromFormConstructor(className)
            : _generateFromValueConstructor(
                isForm: true,
                className: className,
                model: model,
                variantNames: variantNames,
              ),
      )
      ..methods.addAll([
        if (useThrowBody)
          buildReadOnlyCurrentEncodingShapeGetter(throwBody)
        else
          _generateCurrentEncodingShapeGetter(model, variantNames),
        if (useThrowBody)
          buildReadOnlyParameterPropertiesMethod(throwBody)
        else
          ?_generateParameterPropertiesMethod(className, model, variantNames),
        if (useThrowBody)
          buildReadOnlyToSimpleMethod(throwBody)
        else
          _generateToSimpleMethod(className, model, variantNames),
        if (useThrowBody)
          buildReadOnlyToFormMethod(throwBody)
        else
          _generateToFormMethod(className, model, variantNames),
        if (useThrowBody)
          buildReadOnlyToLabelMethod(throwBody)
        else
          _generateToLabelMethod(className, model, variantNames),
        if (useThrowBody)
          buildReadOnlyToMatrixMethod(throwBody)
        else
          _generateToMatrixMethod(className, model, variantNames),
        if (useThrowBody) ...[
          buildReadOnlyToDeepObjectMethod(throwBody),
          buildReadOnlyToPipeDelimitedMethod(throwBody),
          buildReadOnlyToSpaceDelimitedMethod(throwBody),
        ],
        if (useThrowBody)
          buildReadOnlyUriEncodeMethod(throwBody)
        else
          _generateUriEncodeMethod(className, model, variantNames),
        if (useThrowBody)
          buildReadOnlyToJsonMethod(throwBody)
        else
          Method(
            (b) => b
              ..annotations.add(refer('override', 'dart:core'))
              ..name = 'toJson'
              ..returns = refer('Object?', 'dart:core')
              ..body = _generateToJsonBody(className, model, variantNames),
          ),
      ])
      ..constructors.add(
        model.isWriteOnly
            ? buildWriteOnlyFromJsonConstructor(className)
            : Constructor(
                (b) => b
                  ..factory = true
                  ..name = 'fromJson'
                  ..requiredParameters.add(
                    Parameter(
                      (p) => p
                        ..name = 'json'
                        ..type = refer('Object?', 'dart:core'),
                    ),
                  )
                  ..body = _generateFromJsonBody(
                    className,
                    model,
                    variantNames,
                  ),
              ),
      );
  });

  List<Class> _generateSubClasses(
    OneOfModel model,
    String parentClassName,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final classes = <Class>[];

    for (final discriminatedModel in model.models) {
      final variantName = variantNames[discriminatedModel]!;

      final typeRef = typeReference(
        discriminatedModel.model,
        nameManager,
        package,
        isNullableOverride: discriminatedModel.model.isEffectivelyNullable,
        useImmutableCollections: useImmutableCollections,
      );

      final hasCollectionValue = usesDeepCollectionEquality(
        discriminatedModel.model,
        useImmutableCollections: useImmutableCollections,
      );

      classes.add(
        Class(
          (b) => b
            ..name = variantName
            ..extend = refer(parentClassName)
            ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
            ..fields.add(
              Field(
                (b) => b
                  ..name = 'value'
                  ..modifier = FieldModifier.final$
                  ..type = typeRef,
              ),
            )
            ..constructors.add(
              Constructor(
                (b) => b
                  ..constant = true
                  ..requiredParameters.add(
                    Parameter((b) => b..name = 'this.value'),
                  ),
              ),
            )
            ..methods.addAll([
              generateEqualsMethod(
                className: variantName,
                properties: [
                  (
                    normalizedName: 'value',
                    hasCollectionValue: hasCollectionValue,
                  ),
                ],
              ),
              _buildHashCodeMethod(hasCollectionValue),
            ]),
        ),
      );
    }

    return classes;
  }

  Code _generateToJsonBody(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];
    final caseCodes = <Code>[];
    final members = model.models;
    for (var i = 0; i < members.length; i++) {
      final discriminatedModel = members[i];
      final variantName = variantNames[discriminatedModel]!;
      final resolvedType = discriminatedModel.model.resolved;

      final discriminatorValue = discriminatedModel.discriminatorValue != null
          ? specLiteralStringCode(discriminatedModel.discriminatorValue!)
          : 'null';

      if (resolvedType is NeverModel) {
        caseCodes
          ..add(Code('$variantName() => '))
          ..add(
            generateEncodingExceptionExpression(
              'Cannot encode NeverModel variant to JSON.',
            ).code,
          );
      } else if (resolvedType is AnyModel) {
        caseCodes
          ..add(Code('$variantName(:final value) => ('))
          ..add(
            refer(
              'encodeAnyToJson',
              'package:tonik_util/tonik_util.dart',
            ).call([refer('value')]).code,
          )
          ..add(Code(', $discriminatorValue)'));
      } else {
        final property = Property(
          name: 'value',
          model: discriminatedModel.model,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        );
        final jsonValueBuilt = buildToJsonPropertyExpression(
          refer('value'),
          property,
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          contextClass: className,
          contextProperty: 'value',
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(jsonValueBuilt.inlineFunctions);

        caseCodes
          ..add(Code('$variantName(:final value) => ('))
          ..add(jsonValueBuilt.unsafeRawBody.code)
          ..add(Code(', $discriminatorValue)'));
      }
      if (i < members.length - 1) {
        caseCodes.add(const Code(',\n'));
      }
    }

    final blocks = <Code>[
      const Code('final ('),
      refer('dynamic', 'dart:core').code,
      const Code(r' _$json, '),
      refer('String?', 'dart:core').code,
      const Code(r' _$discriminator) = switch (this) {'),
      const Code('\n'),
      ...caseCodes,
      const Code('\n};'),
    ];

    if (model.discriminator != null) {
      blocks.addAll([
        const Code(r'if (_$discriminator != null && _$json is '),
        buildMapStringObjectType().code,
        const Code(') {'),
        const Code(r'final _$map = <'),
        refer('String', 'dart:core').code,
        const Code(', '),
        refer('Object?', 'dart:core').code,
        const Code(r'>{..._$json};'),
        Code(
          '_\$map.putIfAbsent(${specLiteralStringCode(model.discriminator!)}'
          r', () => _$discriminator);',
        ),
        const Code(r'return _$map;'),
        const Code('}'),
      ]);
    }

    blocks.add(const Code(r'return _$json;'));

    return Block.of([...spliceInlineHelpers(inlineHelpers), ...blocks]);
  }

  Iterable<String> _discriminatorValues(
    OneOfModel model,
    DiscriminatedModel member,
  ) sync* {
    final canonical = member.discriminatorValue;
    if (canonical == null) return;
    yield canonical;
    yield* model.discriminatorAliases.entries
        .where((entry) => entry.value == canonical)
        .map((entry) => entry.key);
  }

  Code _generateFromJsonBody(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    if (model.models.isEmpty) {
      return generateJsonDecodingExceptionExpression(
        '$className has no variants and cannot be decoded.',
        raw: true,
      ).statement;
    }

    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];
    final blocks = <Code>[];

    if (model.discriminator != null) {
      final discriminatorCode = [
        const Code(r'final _$discriminator = json is '),
        buildMapStringObjectType().code,
        const Code(' ? '),
        Code('json[${specLiteralStringCode(model.discriminator!)}]'),
        const Code(' : null;'),
      ];

      final resultCases = <Code>[];

      for (final m in model.models.where(
        (m) =>
            m.discriminatorValue != null &&
            m.model.resolved is! PrimitiveModel &&
            m.model.resolved is! ListModel &&
            m.model.resolved is! MapModel &&
            m.model.resolved is! TupleModel &&
            m.model.resolved is! AnyModel &&
            m.model.resolved is! NeverModel,
      )) {
        final variantName = variantNames[m]!;

        final pattern = _discriminatorValues(
          model,
          m,
        ).map(specLiteralStringCode).join(' || ');
        resultCases.addAll([
          Code('$pattern => '),
          refer(variantName).call([
            refer(
              nameManager.modelName(m.model),
              sourceFileUrl(package, 'model', nameManager.modelName(m.model)),
            ).property('fromJson').call([refer('json')]),
          ]).code,
          const Code(','),
        ]);
      }

      resultCases.add(const Code('_ => null'));

      blocks.addAll([
        ...discriminatorCode,
        const Code(r'final _$result = switch (_$discriminator) {'),
        ...resultCases,
        const Code('};'),
        const Code(r'if (_$result != null) {'),
        const Code(r'return _$result;'),
        const Code('}'),
      ]);
    }

    final hasAnyModel = model.models.any((m) => m.model.resolved is AnyModel);

    final hasNumberMember = model.models.any(
      (m) => m.model.resolved is DoubleModel || m.model.resolved is NumberModel,
    );
    final hasIntegerMember = model.models.any(
      (m) => m.model.resolved is IntegerModel,
    );
    final hasNumMember = model.models.any(
      (m) => m.model.resolved is NumberModel,
    );

    final semanticMembers = stableModelSorter.sortDiscriminatedModels(
      model.models,
    );

    // int and double arrive as distinct Dart runtime types and the numeric
    // JSON decoders overlap leniently, so numeric/bool members dispatch on the
    // runtime type instead of joining the ordered try-each below.
    for (final m in semanticMembers.where(
      (m) => _scalarRuntimeType(m.model.resolved) != null,
    )) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;

      // Without a competing numeric sibling a member absorbs every JSON
      // number via its lenient decoder: integers take whole-number doubles,
      // doubles take JSON integers.
      final lenientDecoder = switch (resolvedType) {
        IntegerModel() when !hasNumberMember => 'decodeJsonInt',
        DoubleModel() when !hasIntegerMember && !hasNumMember =>
          'decodeJsonDouble',
        _ => null,
      };
      if (lenientDecoder != null) {
        blocks.addAll([
          const Code('if ('),
          refer('json').isA(refer('num', 'dart:core')).code,
          const Code(') {'),
          refer(variantName)
              .call([
                refer('json')
                    .property(lenientDecoder)
                    .call([], {'context': specLiteralString(className)}),
              ])
              .returned
              .statement,
          const Code('}'),
        ]);
        continue;
      }

      final typeRef = _scalarRuntimeType(resolvedType)!;
      blocks.addAll([
        const Code('if ('),
        refer('json').isA(typeRef).code,
        const Code(') {'),
        refer(variantName).call([refer('json')]).returned.statement,
        const Code('}'),
      ]);
    }

    // Members are attempted in stable semantic order. This keeps narrower
    // string-encoded and structured variants reachable before catch-all wire
    // representations such as plain strings and maps.
    for (final m in semanticMembers.where(
      (m) =>
          _scalarRuntimeType(m.model.resolved) == null &&
          m.model.resolved is! AnyModel &&
          m.model.resolved is! NeverModel,
    )) {
      final modelType = m.model;
      final resolvedType = modelType.resolved;
      final variantName = variantNames[m]!;

      final Expression decodeArg;
      if (resolvedType is ListModel ||
          resolvedType is MapModel ||
          resolvedType is TupleModel ||
          resolvedType is PrimitiveModel) {
        final decodeBuilt = buildFromJsonValueExpression(
          'json',
          model: modelType,
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          contextClass: className,
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(decodeBuilt.inlineFunctions);
        decodeArg = decodeBuilt.unsafeRawBody;
      } else {
        final modelName = nameManager.modelName(modelType);
        decodeArg = refer(
          modelName,
          sourceFileUrl(package, 'model', modelName),
        ).property('fromJson').call([refer('json')]);
      }

      blocks
        ..add(const Code('try {'))
        ..add(refer(variantName).call([decodeArg]).returned.statement);

      if (resolvedType is PrimitiveModel) {
        blocks.addAll([
          const Code('} on '),
          refer('DecodingException', 'package:tonik_util/tonik_util.dart').code,
          const Code(' catch (_) {} on '),
          refer('FormatException', 'dart:core').code,
          const Code(' catch (_) {}'),
        ]);
      } else {
        blocks.addAll([
          const Code('} on '),
          refer('Object', 'dart:core').code,
          const Code(' catch(_) {}'),
        ]);
      }
    }

    // AnyModel is a catch-all: wraps the raw JSON value directly.
    // Must be tried last since it accepts any value.
    if (hasAnyModel) {
      final anyModelVariant = model.models.firstWhere(
        (m) => m.model.resolved is AnyModel,
      );
      final variantName = variantNames[anyModelVariant]!;
      blocks.add(refer(variantName).call([refer('json')]).returned.statement);
    } else {
      blocks.add(
        generateJsonDecodingExceptionExpression(
          'Invalid JSON for $className',
          raw: true,
        ).statement,
      );
    }

    return Block.of([...spliceInlineHelpers(inlineHelpers), ...blocks]);
  }

  Reference? _scalarRuntimeType(Model resolved) => switch (resolved) {
    DoubleModel() => refer('double', 'dart:core'),
    NumberModel() => refer('num', 'dart:core'),
    BooleanModel() => refer('bool', 'dart:core'),
    IntegerModel() => refer('int', 'dart:core'),
    _ => null,
  };

  /// Builds a fromSimple or fromForm factory constructor for oneOf.
  Constructor _generateFromValueConstructor({
    required bool isForm,
    required String className,
    required OneOfModel model,
    required Map<DiscriminatedModel, String> variantNames,
  }) {
    final constructorName = isForm ? 'fromForm' : 'fromSimple';
    final encodingStyleName = isForm ? 'form' : 'simple';
    final bodyBlocks = <Code>[];

    if (model.models.isEmpty) {
      return Constructor(
        (b) => b
          ..factory = true
          ..name = constructorName
          ..requiredParameters.add(
            Parameter(
              (b) => b
                ..name = 'value'
                ..type = refer('String?', 'dart:core'),
            ),
          )
          ..optionalParameters.addAll([
            buildBoolParameter('explode', required: true),
            if (!isForm) buildBoolParameter('isHeader'),
          ])
          ..lambda = true
          ..body =
              (isForm
                      ? generateFormDecodingExceptionExpression
                      : generateSimpleDecodingExceptionExpression)(
                    '$className has no variants and cannot be decoded.',
                    raw: true,
                  )
                  .code,
      );
    }

    if (model.discriminator != null) {
      final discriminatedComplexTypes = model.models.where(
        (m) =>
            m.discriminatorValue != null &&
            m.model.resolved is! PrimitiveModel &&
            m.model.resolved is! ListModel &&
            m.model.resolved is! MapModel &&
            m.model.resolved is! TupleModel &&
            m.model.resolved is! AnyModel &&
            m.model.resolved is! NeverModel,
      );

      if (discriminatedComplexTypes.isNotEmpty) {
        bodyBlocks.addAll([
          const Code('if (explode && value != null && value.isNotEmpty) {'),
          if (isForm) const Code(r"final _$pairs = value.split('&');"),
          refer('String?', 'dart:core').code,
          const Code(r' _$discriminator;'),
          if (!isForm) ...[
            const Code('if (isHeader) {'),
            refer(r'_$discriminator')
                .assign(
                  refer('value').property('findHeaderDiscriminator').call([
                    specLiteralString(model.discriminator!),
                    literalSet(
                      discriminatedComplexTypes.expand(
                        (m) => _discriminatorValues(
                          model,
                          m,
                        ).map(specLiteralString),
                      ),
                    ),
                  ]),
                )
                .statement,
            const Code('} else {'),
          ],
          if (!isForm) const Code(r"final _$pairs = value.split(',');"),
          const Code(r'for (final pair in _$pairs) {'),
          const Code(r"final _$separator = pair.indexOf('=');"),
          const Code(r'if (_$separator >= 0) {'),
          if (isForm) ...[
            const Code('final '),
            refer('String', 'dart:core').code,
            const Code(r' _$key;'),
            const Code('try {'),
            const Code(r'_$key = '),
            refer('Uri', 'dart:core').property('decodeComponent').call([
              refer('pair')
                  .property('substring')
                  .call([literalNum(0), refer(r'_$separator')]),
            ]).statement,
            const Code('// ignore: avoid_catching_errors\n} on '),
            refer('ArgumentError', 'dart:core').code,
            const Code(' catch (_) { continue; } on '),
            refer('FormatException', 'dart:core').code,
            const Code(' catch (_) { continue; }'),
          ] else
            const Code(r'final _$key = pair.substring(0, _$separator);'),
          Code(
            r'if (_$key == '
            '${specLiteralStringCode(model.discriminator!)}) {',
          ),
          const Code(r'_$discriminator = pair.substring(_$separator + 1);'),
          const Code('break;'),
          const Code('}'),
          const Code('}'),
          const Code('}'),
          if (!isForm) const Code('}'),
        ]);

        for (final m in discriminatedComplexTypes) {
          final variantName = variantNames[m]!;
          final modelType = m.model;

          final discriminatorCondition = _discriminatorValues(model, m)
              .map(
                (value) =>
                    r'_$discriminator == ' + specLiteralStringCode(value),
              )
              .join(' || ');
          bodyBlocks.addAll([
            Code('if ($discriminatorCondition) {'),
            const Code('return '),
            refer(variantName).call([
              refer(
                    nameManager.modelName(modelType),
                    sourceFileUrl(
                      package,
                      'model',
                      nameManager.modelName(modelType),
                    ),
                  )
                  .property(constructorName)
                  .call(
                    [refer('value')],
                    {
                      'explode': refer('explode'),
                      if (!isForm &&
                          (modelType.resolved is ClassModel ||
                              modelType.resolved is AllOfModel ||
                              modelType.resolved is OneOfModel ||
                              modelType.resolved is AnyOfModel))
                        'isHeader': refer('isHeader'),
                    },
                  ),
            ]).statement,
            const Code('}'),
          ]);
        }

        bodyBlocks.add(const Code('}'));
      }
    }

    for (final m in stableModelSorter.sortDiscriminatedModels(model.models)) {
      final variantName = variantNames[m]!;
      final modelType = m.model;

      final tryBody = <Code>[];

      final resolvedType = modelType.resolved;

      if (resolvedType is AnyModel ||
          resolvedType is NeverModel ||
          resolvedType is TupleModel) {
        // These models cannot be meaningfully decoded from parameter
        // encoding — skip so other variants remain reachable.
        continue;
      } else if (resolvedType is PrimitiveModel) {
        final decodeExpr = isForm
            ? buildFromFormValueExpression(
                refer('value'),
                model: resolvedType,
                isRequired: true,
                nameManager: nameManager,
                package: package,
                contextClass: className,
                explode: refer('explode'),
                useImmutableCollections: useImmutableCollections,
              )
            : buildSimpleValueExpression(
                refer('value'),
                model: resolvedType,
                isRequired: true,
                nameManager: nameManager,
                package: package,
                contextClass: className,
                explode: refer('explode'),
                isHeader: refer('isHeader'),
              );
        tryBody.add(
          refer(variantName).call([decodeExpr.expression]).returned.statement,
        );
      } else if (resolvedType is ListModel && resolvedType.hasSimpleContent) {
        final decodeExpr = isForm
            ? buildFromFormValueExpression(
                refer('value'),
                model: resolvedType,
                isRequired: true,
                nameManager: nameManager,
                package: package,
                contextClass: className,
                explode: refer('explode'),
                useImmutableCollections: useImmutableCollections,
              )
            : buildSimpleValueExpression(
                refer('value'),
                model: resolvedType,
                isRequired: true,
                nameManager: nameManager,
                package: package,
                contextClass: className,
                explode: refer('explode'),
                isHeader: refer('isHeader'),
              );
        tryBody.add(
          refer(variantName).call([decodeExpr.expression]).returned.statement,
        );
      } else if (resolvedType is ListModel) {
        // The throw must bypass tryBody so the decoding catch does not swallow
        // it.
        final message = resolvedType.hasSimpleContent
            ? 'List decoding from $encodingStyleName encoding '
                  'is not supported in $className'
            : 'List types with complex content cannot be decoded '
                  'from $encodingStyleName encoding in $className';
        bodyBlocks.add(
          generateSimpleDecodingExceptionExpression(
            message,
            raw: true,
          ).statement,
        );
        continue;
      } else if (resolvedType is MapModel) {
        bodyBlocks.add(
          generateSimpleDecodingExceptionExpression(
            'Map types cannot be decoded from '
            '$encodingStyleName encoding in $className',
            raw: true,
          ).statement,
        );
        continue;
      } else {
        final innerDecode =
            refer(
                  nameManager.modelName(modelType),
                  sourceFileUrl(
                    package,
                    'model',
                    nameManager.modelName(modelType),
                  ),
                )
                .property(constructorName)
                .call(
                  [refer('value')],
                  {
                    'explode': refer('explode'),
                    if (!isForm &&
                        (modelType.resolved is ClassModel ||
                            modelType.resolved is AllOfModel ||
                            modelType.resolved is OneOfModel ||
                            modelType.resolved is AnyOfModel))
                      'isHeader': refer('isHeader'),
                  },
                );
        tryBody.add(refer(variantName).call([innerDecode]).returned.statement);
      }

      bodyBlocks.addAll([
        const Code('try {'),
        ...tryBody,
        const Code('} on '),
        refer('DecodingException', 'package:tonik_util/tonik_util.dart').code,
        const Code(' catch (_) {} on '),
        refer('FormatException', 'dart:core').code,
        const Code(' catch (_) {}'),
      ]);
    }

    bodyBlocks.add(
      generateSimpleDecodingExceptionExpression(
        'Invalid $encodingStyleName value for $className',
        raw: true,
      ).statement,
    );

    return Constructor(
      (b) => b
        ..factory = true
        ..name = constructorName
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'value'
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          buildBoolParameter('explode', required: true),
          if (!isForm) buildBoolParameter('isHeader'),
        ])
        ..body = Block.of(bodyBlocks),
    );
  }

  Method _generateToSimpleMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;

      final encodingShape = m.model.encodingShape;
      final discriminatorValue = m.discriminatorValue;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
            ' variant cannot be simple-encoded',
          ).code,
          const Code(','),
        ]);
      } else if (model.discriminator != null &&
          encodingShape != EncodingShape.simple &&
          discriminatorValue != null &&
          resolvedType is! ListModel &&
          resolvedType is! MapModel &&
          resolvedType is! TupleModel) {
        final isNullable = m.model.isEffectivelyNullable;

        if (encodingShape == EncodingShape.mixed) {
          caseCodes.add(
            Code.scope(
              (allocate) => '${allocate(refer(variantName))}(:final value) => ',
            ),
          );

          if (isNullable) {
            caseCodes.addAll([const Code("value == null ? '' : ")]);
          }

          caseCodes.addAll([
            refer('value')
                .property('currentEncodingShape')
                .equalTo(refer('EncodingShape').property('complex'))
                .code,
            const Code('? {'),
            const Code('...'),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(','),
            Code('${specLiteralStringCode(model.discriminator!)}: '),
            propertyValueScalar(specLiteralString(discriminatorValue)).code,
            const Code(','),
            const Code('}'),
            const Code(
              '.toSimple(explode: explode, allowEmpty: allowEmpty, '
              'literal: literal) : ',
            ),
            refer('value').property('toSimple').call([], {
              'explode': refer('explode'),
              'allowEmpty': refer('allowEmpty'),
              'literal': refer('literal'),
            }).code,
            const Code(','),
          ]);
        } else {
          caseCodes.add(
            Code.scope(
              (allocate) => '${allocate(refer(variantName))}(:final value) => ',
            ),
          );

          if (isNullable) {
            caseCodes.addAll([const Code("value == null ? '' : ")]);
          }

          caseCodes.addAll([
            const Code('{'),
            const Code('...'),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(','),
            Code('${specLiteralStringCode(model.discriminator!)}: '),
            propertyValueScalar(specLiteralString(discriminatorValue)).code,
            const Code(','),
            const Code('}'),
            const Code(
              '.toSimple(explode: explode, allowEmpty: allowEmpty, '
              'literal: literal),',
            ),
          ]);
        }
      } else if (resolvedType is ListModel && resolvedType.hasSimpleContent) {
        final isNullableList = m.model.isEffectivelyNullable;

        caseCodes.addAll([
          Code.scope(
            (allocate) => '${allocate(refer(variantName))}(:final value) => ',
          ),
          if (isNullableList) const Code("value == null ? '' : "),
          buildSimpleParameterExpression(
            refer('value'),
            m.model.resolved as ListModel,
            explode: refer('explode'),
            allowEmpty: refer('allowEmpty'),
            literal: refer('literal'),
          ).code,
          const Code(','),
        ]);
      } else if (m.model.resolved is ListModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          refer('EncodingException', 'package:tonik_util/tonik_util.dart')
              .call([
                literalString(
                  'Lists with complex content are not supported for encoding',
                ),
              ])
              .thrown
              .code,
          const Code(','),
        ]);
      } else if (m.model.resolved is Base64Model) {
        final isNullable = m.model.isEffectivelyNullable;

        caseCodes.add(Code('$variantName(:final value) => '));

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          refer('value')
              .property('toBase64String')
              .call([])
              .property('toSimple')
              .call([], {
                'explode': refer('explode'),
                'allowEmpty': refer('allowEmpty'),
                'literal': refer('literal'),
              })
              .code,
          const Code(','),
        ]);
      } else if (m.model.resolved is BinaryModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            'Binary data cannot be simple-encoded',
          ).code,
          const Code(','),
        ]);
      } else if (m.model.resolved is MapModel ||
          m.model.resolved is TupleModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${m.model.resolved is MapModel ? 'Map types' : 'Tuples'} '
            'cannot be simple-encoded',
          ).code,
          const Code(','),
        ]);
      } else {
        final isNullable = m.model.isEffectivelyNullable;

        caseCodes.add(
          Code.scope(
            (allocate) => '${allocate(refer(variantName))}(:final value) => ',
          ),
        );

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          refer('value').property('toSimple').call([], {
            'explode': refer('explode'),
            'allowEmpty': refer('allowEmpty'),
            'literal': refer('literal'),
          }).code,
          const Code(','),
        ]);
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toSimple'
        ..returns = refer('String', 'dart:core')
        ..optionalParameters.addAll(buildSimpleEncodingParameters())
        ..lambda = false
        ..body = body,
    );
  }

  Method _generateToFormMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final emptyEntries = <Code>[
      const Code('const <'),
      refer('ParameterEntry', 'package:tonik_util/tonik_util.dart').code,
      const Code('>[]'),
    ];

    Expression? listEntriesExpr(ListModel listModel) =>
        buildFormEntriesValueExpression(
          refer('value'),
          listModel,
          paramName: refer('paramName'),
          explode: refer('explode'),
          allowEmpty: refer('allowEmpty'),
          useQueryComponent: refer('useQueryComponent'),
          textEncoding: refer('textEncoding'),
        );

    Map<String, Expression> memberFormArgs(Model member) => {
      'explode': refer('explode'),
      'allowEmpty': refer('allowEmpty'),
      'useQueryComponent': refer('useQueryComponent'),
      'allowReserved': refer('allowReserved'),
      if (member is ClassModel ||
          member is CompositeModel ||
          member is EnumModel)
        'fieldEncodings': refer('fieldEncodings'),
      'textEncoding': refer('textEncoding'),
    };

    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;
      final encodingShape = m.model.encodingShape;
      final discriminatorValue = m.discriminatorValue;
      final isNullable = m.model.isEffectivelyNullable;
      final listEntries =
          resolvedType is ListModel && resolvedType.hasSimpleContent
          ? listEntriesExpr(resolvedType)
          : null;

      void addValueArm(Iterable<Code> valueCodes) {
        caseCodes.add(Code('$variantName(:final value) => '));
        if (isNullable) {
          caseCodes
            ..add(const Code('value == null ? '))
            ..addAll(emptyEntries)
            ..add(const Code(' : '));
        }
        caseCodes
          ..addAll(valueCodes)
          ..add(const Code(','));
      }

      void addThrowArm(String message) {
        caseCodes
          ..add(Code('$variantName() => '))
          ..add(generateEncodingExceptionExpression(message).code)
          ..add(const Code(','));
      }

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        addThrowArm(
          '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
          ' variant cannot be form-encoded',
        );
      } else if (model.discriminator != null &&
          encodingShape != EncodingShape.simple &&
          discriminatorValue != null &&
          resolvedType is! ListModel &&
          resolvedType is! MapModel &&
          resolvedType is! TupleModel) {
        final discriminatedMap = <Code>[
          const Code('{'),
          const Code('...'),
          refer('value')
              .property('parameterProperties')
              .call([], {'allowEmpty': refer('allowEmpty')})
              .code,
          const Code(','),
          Code('${specLiteralStringCode(model.discriminator!)}: '),
          propertyValueScalar(specLiteralString(discriminatorValue)).code,
          const Code(','),
          const Code('}'),
          const Code(
            '.toForm(paramName, explode: explode, allowEmpty: allowEmpty, '
            'useQueryComponent: useQueryComponent, '
            'allowReserved: allowReserved, fieldEncodings: fieldEncodings, '
            'textEncoding: textEncoding)',
          ),
        ];

        if (encodingShape == EncodingShape.mixed) {
          addValueArm([
            refer('value')
                .property('currentEncodingShape')
                .equalTo(refer('EncodingShape').property('complex'))
                .code,
            const Code('? '),
            ...discriminatedMap,
            const Code(' : '),
            refer('value')
                .property('toForm')
                .call([refer('paramName')], memberFormArgs(resolvedType))
                .code,
          ]);
        } else {
          addValueArm(discriminatedMap);
        }
      } else if (listEntries != null) {
        addValueArm([listEntries.code]);
      } else if (resolvedType is ListModel) {
        addThrowArm(
          'Lists with complex content are not supported for encoding',
        );
      } else if (resolvedType is Base64Model) {
        addValueArm([
          refer('value')
              .property('toBase64String')
              .call([])
              .property('toForm')
              .call([refer('paramName')], memberFormArgs(resolvedType))
              .code,
        ]);
      } else if (resolvedType is BinaryModel) {
        addThrowArm('Binary data cannot be form-encoded');
      } else if (resolvedType is MapModel || resolvedType is TupleModel) {
        addThrowArm(
          '${resolvedType is MapModel ? 'Map types' : 'Tuples'} '
          'cannot be form-encoded',
        );
      } else {
        addValueArm([
          refer('value')
              .property('toForm')
              .call([refer('paramName')], memberFormArgs(resolvedType))
              .code,
        ]);
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toForm'
        ..returns = buildParameterEntryListType()
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'paramName'
              ..type = refer('String', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll(buildFormEncodingParameters())
        ..lambda = false
        ..body = body,
    );
  }

  Method _buildHashCodeMethod(bool hasCollectionValue) =>
      generateHashCodeMethod(
        properties: [
          (normalizedName: 'value', hasCollectionValue: hasCollectionValue),
        ],
      );

  Method _generateCurrentEncodingShapeGetter(
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;
      final isSimple = m.model.encodingShape == EncodingShape.simple;
      final isList = resolvedType is ListModel;
      final isMap = resolvedType is MapModel;
      final isTuple = resolvedType is TupleModel;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes.addAll([
          Code('$variantName() => '),
          generateEncodingExceptionExpression(
            'Cannot determine encoding shape for '
            '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
            ' variant in oneOf',
            raw: true,
          ).code,
          const Code(','),
        ]);
      } else if (isSimple) {
        caseCodes.addAll([
          Code('$variantName() => '),
          refer(
            'EncodingShape',
            'package:tonik_util/tonik_util.dart',
          ).property('simple').code,
          const Code(','),
        ]);
      } else if (isList || isMap || isTuple) {
        caseCodes.addAll([
          Code('$variantName() => '),
          refer(
            'EncodingShape',
            'package:tonik_util/tonik_util.dart',
          ).property('complex').code,
          const Code(','),
        ]);
      } else {
        final isNullable = m.model.isEffectivelyNullable;

        if (isNullable) {
          caseCodes.addAll([
            Code('$variantName(:final value) => '),
            const Code('value == null ? '),
            refer(
              'EncodingShape',
              'package:tonik_util/tonik_util.dart',
            ).property('simple').code,
            const Code(' : value.currentEncodingShape,'),
          ]);
        } else {
          caseCodes.addAll([
            Code('$variantName(:final value) => '),
            const Code('value.currentEncodingShape,'),
          ]);
        }
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..name = 'currentEncodingShape'
        ..type = MethodType.getter
        ..returns = refer('EncodingShape', 'package:tonik_util/tonik_util.dart')
        ..lambda = false
        ..body = body,
    );
  }

  Method? _generateParameterPropertiesMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final hasOnlyPrimitives = !model.models.any(
      (m) => m.model.resolved is! PrimitiveModel,
    );

    // The inherited parameterProperties throws for primitive-only models.
    if (hasOnlyPrimitives) {
      return null;
    }

    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;
      final encodingShape = m.model.encodingShape;
      final discriminatorValue = m.discriminatorValue;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes
          ..add(Code('$variantName() => '))
          ..add(
            generateEncodingExceptionExpression(
              '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
              ' variant cannot be parameter encoded',
            ).code,
          );
      } else if (encodingShape == EncodingShape.simple) {
        caseCodes
          ..add(Code('$variantName() => '))
          ..add(
            generateEncodingExceptionExpression(
              'parameterProperties not supported for $className: '
              'cannot determine properties at runtime',
              raw: true,
            ).code,
          );
      } else if (encodingShape == EncodingShape.mixed) {
        final isNullable = m.model.isEffectivelyNullable;

        caseCodes.add(Code('$variantName(:final value) => '));

        if (isNullable) {
          caseCodes.addAll([
            const Code('value == null ? '),
            buildEmptyMapStringPropertyValue().code,
            const Code(' : '),
          ]);
        }

        if (model.discriminator != null && discriminatorValue != null) {
          caseCodes.addAll([
            const Code('value.currentEncodingShape == '),
            refer(
              'EncodingShape',
              'package:tonik_util/tonik_util.dart',
            ).property('complex').code,
            const Code('? {'),
            const Code('...'),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(','),
            Code('${specLiteralStringCode(model.discriminator!)}: '),
            propertyValueScalar(specLiteralString(discriminatorValue)).code,
            const Code(','),
            const Code('} : '),
            generateEncodingExceptionExpression(
              'parameterProperties not supported for $className: '
              'cannot determine properties at runtime',
              raw: true,
            ).code,
          ]);
        } else {
          caseCodes.addAll([
            const Code('value.currentEncodingShape == '),
            refer(
              'EncodingShape',
              'package:tonik_util/tonik_util.dart',
            ).property('complex').code,
            const Code('? '),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(': '),
            generateEncodingExceptionExpression(
              'parameterProperties not supported for $className: '
              'cannot determine properties at runtime',
              raw: true,
            ).code,
          ]);
        }
      } else {
        if (m.model.resolved is ListModel) {
          caseCodes
            ..add(Code('$variantName() => '))
            ..add(
              generateEncodingExceptionExpression(
                'Lists are not supported in parameterProperties',
              ).code,
            );
        } else if (m.model.resolved is MapModel ||
            m.model.resolved is TupleModel) {
          caseCodes
            ..add(Code('$variantName() => '))
            ..add(
              generateEncodingExceptionExpression(
                '${m.model.resolved is MapModel ? 'Map types' : 'Tuples'} '
                'cannot be parameter encoded',
              ).code,
            );
        } else {
          final isNullable = m.model.isEffectivelyNullable;

          caseCodes.add(Code('$variantName(:final value) => '));

          if (isNullable) {
            caseCodes.addAll([
              const Code('value == null ? '),
              buildEmptyMapStringPropertyValue().code,
              const Code(' : '),
            ]);
          }

          if (model.discriminator != null && discriminatorValue != null) {
            caseCodes.addAll([
              const Code('{'),
              const Code('...'),
              refer('value')
                  .property('parameterProperties')
                  .call([], {'allowEmpty': refer('allowEmpty')})
                  .code,
              const Code(','),
              Code('${specLiteralStringCode(model.discriminator!)}: '),
              propertyValueScalar(specLiteralString(discriminatorValue)).code,
              const Code(','),
              const Code('}'),
            ]);
          } else {
            caseCodes.add(
              refer('value')
                  .property('parameterProperties')
                  .call([], {'allowEmpty': refer('allowEmpty')})
                  .code,
            );
          }
        }
      }
      caseCodes.add(const Code(','));
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'parameterProperties'
        ..returns = buildMapStringPropertyValueType()
        ..optionalParameters.addAll(buildParameterPropertiesParameters())
        ..lambda = false
        ..body = body,
    );
  }

  Method _generateToLabelMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;

      final encodingShape = m.model.encodingShape;
      final discriminatorValue = m.discriminatorValue;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
            ' variant cannot be label-encoded',
          ).code,
          const Code(','),
        ]);
      } else if (model.discriminator != null &&
          encodingShape != EncodingShape.simple &&
          discriminatorValue != null &&
          resolvedType is! ListModel &&
          resolvedType is! MapModel &&
          resolvedType is! TupleModel) {
        final isNullable = m.model.isEffectivelyNullable;

        if (encodingShape == EncodingShape.mixed) {
          caseCodes.add(
            Code.scope(
              (allocate) => '${allocate(refer(variantName))}(:final value) => ',
            ),
          );

          if (isNullable) {
            caseCodes.addAll([const Code("value == null ? '' : ")]);
          }

          caseCodes.addAll([
            refer('value')
                .property('currentEncodingShape')
                .equalTo(refer('EncodingShape').property('complex'))
                .code,
            const Code('? {'),
            const Code('...'),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(','),
            Code('${specLiteralStringCode(model.discriminator!)}: '),
            propertyValueScalar(specLiteralString(discriminatorValue)).code,
            const Code(','),
            const Code('}'),
            const Code('.toLabel(explode: explode, allowEmpty: allowEmpty) : '),
            refer('value').property('toLabel').call([], {
              'explode': refer('explode'),
              'allowEmpty': refer('allowEmpty'),
            }).code,
            const Code(','),
          ]);
        } else {
          caseCodes.add(
            Code.scope(
              (allocate) => '${allocate(refer(variantName))}(:final value) => ',
            ),
          );

          if (isNullable) {
            caseCodes.addAll([const Code("value == null ? '' : ")]);
          }

          caseCodes.addAll([
            const Code('{  ...'),
            refer('value')
                .property('parameterProperties')
                .call([], {'allowEmpty': refer('allowEmpty')})
                .code,
            const Code(','),
            Code('${specLiteralStringCode(model.discriminator!)}: '),
            propertyValueScalar(specLiteralString(discriminatorValue)).code,
            const Code(','),
            const Code('}'),
            const Code('.toLabel(explode: explode, allowEmpty: allowEmpty),'),
          ]);
        }
      } else if (resolvedType is ListModel && resolvedType.hasSimpleContent) {
        final isNullableList = m.model.isEffectivelyNullable;

        caseCodes.addAll([
          Code.scope(
            (allocate) => '${allocate(refer(variantName))}(:final value) => ',
          ),
          if (isNullableList) const Code("value == null ? '' : "),
          buildLabelParameterExpression(
            refer('value'),
            m.model.resolved as ListModel,
            explode: refer('explode'),
            allowEmpty: refer('allowEmpty'),
          ).code,
          const Code(','),
        ]);
      } else if (m.model.resolved is ListModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          refer('EncodingException', 'package:tonik_util/tonik_util.dart')
              .call([
                literalString(
                  'Lists with complex content are not supported for encoding',
                ),
              ])
              .thrown
              .code,
          const Code(','),
        ]);
      } else if (m.model.resolved is Base64Model) {
        final isNullable = m.model.isEffectivelyNullable;

        caseCodes.add(Code('$variantName(:final value) => '));

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          refer('value')
              .property('toBase64String')
              .call([])
              .property('toLabel')
              .call([], {
                'explode': refer('explode'),
                'allowEmpty': refer('allowEmpty'),
              })
              .code,
          const Code(','),
        ]);
      } else if (m.model.resolved is BinaryModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            'Binary data cannot be label-encoded',
          ).code,
          const Code(','),
        ]);
      } else if (m.model.resolved is MapModel ||
          m.model.resolved is TupleModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${m.model.resolved is MapModel ? 'Map types' : 'Tuples'} '
            'cannot be label-encoded',
          ).code,
          const Code(','),
        ]);
      } else {
        final isNullable = m.model.isEffectivelyNullable;

        caseCodes.add(
          Code.scope(
            (allocate) => '${allocate(refer(variantName))}(:final value) => ',
          ),
        );

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          refer('value').property('toLabel').call([], {
            'explode': refer('explode'),
            'allowEmpty': refer('allowEmpty'),
          }).code,
          const Code(','),
        ]);
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toLabel'
        ..returns = refer('String', 'dart:core')
        ..optionalParameters.addAll(buildEncodingParameters())
        ..lambda = false
        ..body = body,
    );
  }

  Method _generateToMatrixMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final resolvedType = m.model.resolved;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
            ' variant cannot be matrix-encoded',
          ).code,
          const Code(','),
        ]);
      } else if (resolvedType is TupleModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression('Tuples cannot be matrix-encoded')
              .code,
          const Code(','),
        ]);
      } else {
        final usesValue = matrixParameterExpressionUsesValue(m.model);
        final isNullable = usesValue && m.model.isEffectivelyNullable;

        caseCodes.add(
          Code.scope(
            (allocate) => usesValue
                ? '${allocate(refer(variantName))}(:final value) => '
                : '${allocate(refer(variantName))}() => ',
          ),
        );

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          buildMatrixParameterExpression(
            refer('value'),
            m.model,
            paramName: refer('paramName'),
            explode: refer('explode'),
            allowEmpty: refer('allowEmpty'),
          ).code,
          const Code(','),
        ]);
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toMatrix'
        ..returns = refer('String', 'dart:core')
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'paramName'
              ..type = refer('String', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll(buildEncodingParameters())
        ..lambda = false
        ..body = body,
    );
  }

  Method _generateUriEncodeMethod(
    String className,
    OneOfModel model,
    Map<DiscriminatedModel, String> variantNames,
  ) {
    final caseCodes = <Code>[];

    for (final m in model.models) {
      final variantName = variantNames[m]!;
      final modelType = m.model;
      final resolvedType = modelType.resolved;

      if (resolvedType is AnyModel || resolvedType is NeverModel) {
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            '${resolvedType is AnyModel ? 'AnyModel' : 'NeverModel'}'
            ' variant cannot be URI encoded',
          ).code,
          const Code(','),
        ]);
      } else if (modelType.encodingShape == EncodingShape.complex) {
        // Avoid destructuring values that cannot be URI encoded.
        caseCodes.addAll([
          Code.scope((allocate) => '${allocate(refer(variantName))}() => '),
          generateEncodingExceptionExpression(
            'Cannot uriEncode $className: variant contains complex type',
            raw: true,
          ).code,
          const Code(','),
        ]);
      } else {
        final isNullable = modelType.isEffectivelyNullable;

        caseCodes.add(
          Code.scope(
            (allocate) => '${allocate(refer(variantName))}(:final value) => ',
          ),
        );

        if (isNullable) {
          caseCodes.addAll([const Code("value == null ? '' : ")]);
        }

        caseCodes.addAll([
          uriEncodeReceiverExpression(
            modelType,
            refer('value'),
          ).property('uriEncode').call([], {
            'allowEmpty': refer('allowEmpty'),
            'textEncoding': refer('textEncoding'),
            'useQueryComponent': refer('useQueryComponent'),
            'allowReserved': refer('allowReserved'),
          }).code,
          const Code(','),
        ]);
      }
    }

    final body = Block.of([
      const Code('return switch (this) {'),
      ...caseCodes,
      const Code('};'),
    ]);

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'uriEncode'
        ..returns = refer('String', 'dart:core')
        ..optionalParameters.addAll(buildUriEncodeParameters())
        ..lambda = false
        ..body = body,
    );
  }
}
