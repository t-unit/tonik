import 'package:code_builder/code_builder.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/property_name_normalizer.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/composite_guard_builders.dart';
import 'package:tonik_generate/src/util/composite_library_builder.dart';
import 'package:tonik_generate/src/util/copy_with_method_generator.dart';
import 'package:tonik_generate/src/util/discriminator_json_value.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/parameter_value_expression_builder.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart';

@immutable
class const AnyOfGenerator({
  required final NameManager nameManager,
  required final String package,
  required final StableModelSorter stableModelSorter,
  final bool useImmutableCollections = false,
}) {
  ({String code, String filename}) generate(AnyOfModel model) =>
      generateCompositeLibrary(
        model: model,
        isNullable: model.isNullable,
        nameManager: nameManager,
        generateClasses: (actualClassName) =>
            generateClasses(model, actualClassName),
      );

  @visibleForTesting
  List<Spec> generateClasses(AnyOfModel model, [String? className]) {
    final actualClassName = className ?? nameManager.modelName(model);

    // NeverModel has no runtime value; emitting Never? is dead weight.
    final pseudoProperties = model.models
        .where((d) => d.model.resolved is! NeverModel)
        .map((discriminated) {
          final typeRef = typeReference(
            discriminated.model,
            nameManager,
            package,
            useImmutableCollections: useImmutableCollections,
          );
          return Property(
            name: typeRef.symbol,
            model: discriminated.model,
            isRequired: false,
            isNullable: true,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          );
        })
        .toList();

    final normalized = normalizeProperties(pseudoProperties);

    final copyWithGetter = _buildCopyWith(actualClassName, normalized);

    return [generateClass(model, copyWithGetter, actualClassName)];
  }

  Method? _buildCopyWith(
    String className,
    List<({String normalizedName, Property property})> normalized,
  ) => generateCopyWith(
    className: className,
    properties: normalized.map((n) {
      final model = n.property.model;
      final resolvedModel = model.resolved;
      final typeRef = typeReference(
        n.property.model,
        nameManager,
        package,
        isNullableOverride: n.property.isNullable || !n.property.isRequired,
        useImmutableCollections: useImmutableCollections,
      );
      return (
        normalizedName: n.normalizedName,
        typeRef: typeRef,
        isNullable:
            (typeRef.isNullable ?? false) ||
            model.isEffectivelyNullable ||
            resolvedModel is AnyModel,
        skipCast: resolvedModel is AnyModel,
      );
    }).toList(),
  );

  @visibleForTesting
  Class generateClass(
    AnyOfModel model, [
    Method? copyWithGetter,
    String? className,
  ]) {
    final publicClassName = nameManager.modelName(model);

    // Nullable public aliases need a Raw-prefixed concrete class.
    final actualClassName =
        className ??
        (model.isNullable ? nameManager.rawModelName(model) : publicClassName);

    final pseudoProperties = model.models
        .where((d) => d.model.resolved is! NeverModel)
        .map((discriminated) {
          final typeRef = typeReference(
            discriminated.model,
            nameManager,
            package,
            useImmutableCollections: useImmutableCollections,
          );
          return Property(
            name: typeRef.symbol,
            model: discriminated.model,
            isRequired: false,
            isNullable: true,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          );
        })
        .toList();

    final normalized = normalizeProperties(pseudoProperties);
    final semanticProperties = _semanticProperties(normalized);

    final effectiveCopyWithGetter =
        copyWithGetter ?? _buildCopyWith(actualClassName, normalized);

    final fields = normalized.map((n) {
      final ref = typeReference(
        n.property.model,
        nameManager,
        package,
        isNullableOverride: true,
        useImmutableCollections: useImmutableCollections,
      );
      return Field(
        (b) => b
          ..name = n.normalizedName
          ..modifier = FieldModifier.final$
          ..type = ref,
      );
    }).toList();

    final defaultCtor = Constructor(
      (b) => b
        ..constant = true
        ..initializers.add(
          Code('super(${specLiteralStringCode(actualClassName)})'),
        )
        ..optionalParameters.addAll(
          normalized.map(
            (n) => Parameter(
              (p) => p
                ..name = n.normalizedName
                ..named = true
                ..toThis = true,
            ),
          ),
        ),
    );

    final fromJsonCtor = model.isWriteOnly
        ? buildWriteOnlyFromJsonConstructor(actualClassName)
        : _buildFromJsonConstructor(actualClassName, semanticProperties);

    final fromSimpleCtor = model.isWriteOnly
        ? buildWriteOnlyFromSimpleConstructor(actualClassName)
        : _buildFromValueConstructor(
            isForm: false,
            className: actualClassName,
            normalizedProperties: semanticProperties,
          );

    final fromFormCtor = model.isWriteOnly
        ? buildWriteOnlyFromFormConstructor(actualClassName)
        : _buildFromValueConstructor(
            isForm: true,
            className: actualClassName,
            normalizedProperties: semanticProperties,
          );

    final propsForEquality = normalized
        .map(
          (n) => (
            normalizedName: n.normalizedName,
            hasCollectionValue: usesDeepCollectionEquality(
              n.property.model,
              useImmutableCollections: useImmutableCollections,
            ),
          ),
        )
        .toList();
    final tuples = deepEqualityTuples(
      normalized.map((n) => n.property.model),
      useImmutableCollections: useImmutableCollections,
    );

    return Class((b) {
      b
        ..name = actualClassName
        ..docs.addAll(formatDocsWithExamples(model.description, model.examples))
        ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
        ..extend = refer(
          'CompositeParameterEncodable',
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
        '$actualClassName is read-only and cannot be encoded.',
        raw: true,
      ).code;

      b
        ..constructors.add(defaultCtor)
        ..constructors.add(fromJsonCtor)
        ..constructors.add(fromSimpleCtor)
        ..constructors.add(fromFormCtor)
        ..methods.addAll([
          if (model.isReadOnly)
            buildReadOnlyCurrentEncodingShapeGetter(encodingExceptionBody)
          else
            _buildCurrentEncodingShapeGetter(
              actualClassName,
              semanticProperties,
            ),
          Method(
            (b) => b
              ..annotations.add(refer('override', 'dart:core'))
              ..name = 'toJson'
              ..returns = refer('Object?', 'dart:core')
              ..body = model.isReadOnly
                  ? encodingExceptionBody
                  : _buildToJsonMethod(
                      actualClassName,
                      model,
                      semanticProperties,
                    ).body
              ..lambda = model.isReadOnly,
          ),
          if (model.isReadOnly)
            buildToParameterValueMethod(encodingExceptionBody)
          else
            _buildToParameterValueMethod(
              actualClassName,
              model,
              semanticProperties,
            ),
          generateEqualsMethod(
            className: actualClassName,
            properties: propsForEquality,
            tuples: tuples,
          ),
          generateHashCodeMethod(properties: propsForEquality, tuples: tuples),
          ?effectiveCopyWithGetter,
        ])
        ..fields.addAll(fields);
    });
  }

  Reference _nullableTypeReference(Model model) => typeReference(
    model,
    nameManager,
    package,
    isNullableOverride: true,
    useImmutableCollections: useImmutableCollections,
  );

  List<({String normalizedName, Property property})> _semanticProperties(
    List<({String normalizedName, Property property})> properties,
  ) {
    final sortedModels = stableModelSorter.sortModels(
      properties.map((property) => property.property.model),
    );
    final remaining = properties.toList();
    return sortedModels.map((model) {
      final index = remaining.indexWhere(
        (property) => identical(property.property.model, model),
      );
      return remaining.removeAt(index);
    }).toList();
  }

  Code _tryAssignLocal({
    required String variableName,
    required Reference nullableType,
    required Expression decodeExpression,
  }) => Block.of([
    nullableType.code,
    Code(' $variableName;'),
    const Code('\ntry {\n  '),
    Code('$variableName = '),
    decodeExpression.code,
    const Code(';\n} on '),
    refer('Object', 'dart:core').code,
    const Code(' catch (_) {\n  '),
    Code('$variableName = null;'),
    const Code('\n}\n'),
  ]);

  Map<Model, String?> _discriminatorMap(AnyOfModel model) => {
    for (final dm in stableModelSorter.sortDiscriminatedModels(model.models))
      dm.model: dm.discriminatorValue,
  };

  Constructor _buildFromJsonConstructor(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];
    final localDecls = <Code>[];

    final typedProperties = <({String normalizedName, Property property})>[];
    final anyProperties = <({String normalizedName, Property property})>[];
    for (final n in normalizedProperties) {
      if (n.property.model.resolved is AnyModel) {
        anyProperties.add(n);
      } else {
        typedProperties.add(n);
      }
    }

    for (final n in typedProperties) {
      final modelType = n.property.model;
      final varName = '_\$decoded${n.normalizedName}';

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

      localDecls.add(
        _tryAssignLocal(
          variableName: varName,
          nullableType: _nullableTypeReference(modelType),
          decodeExpression: decodeBuilt.unsafeRawBody,
        ),
      );
    }

    // AnyModel is the catch-all: assigned only when no typed variant decodes.
    for (final n in anyProperties) {
      final modelType = n.property.model;
      final varName = '_\$decoded${n.normalizedName}';

      localDecls.addAll([
        _nullableTypeReference(modelType).code,
        Code(' $varName;'),
      ]);

      if (typedProperties.isEmpty) {
        // Degenerate anyOf with only AnyModel variants — assign directly.
        localDecls.add(Code('$varName = json;'));
      } else {
        final typedNullChecks = typedProperties
            .map((t) => '_\$decoded${t.normalizedName} == null')
            .join(' && ');
        localDecls.addAll([
          Code('if ($typedNullChecks) {'),
          Code('$varName = json;'),
          const Code('}'),
        ]);
      }
    }

    final ctorArgs = {
      for (final n in normalizedProperties)
        n.normalizedName: refer('_\$decoded${n.normalizedName}'),
    };

    final decodableProperties = [...typedProperties, ...anyProperties];
    // AnyModel-only: catch-all assigns; no validation needed.
    final validationCheck = typedProperties.isEmpty
        ? const Code('')
        : _buildAllNullValidation(
            decodableProperties,
            'Invalid JSON for $className: all variants failed to decode',
            generateJsonDecodingExceptionExpression,
            raw: true,
          );

    return Constructor(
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
        ..body = Block.of([
          ...spliceInlineHelpers(inlineHelpers),
          ...localDecls,
          validationCheck,
          refer(className).call([], ctorArgs).returned.statement,
        ]),
    );
  }

  Method _buildToJsonMethod(
    String className,
    AnyOfModel model,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    final body = <Code>[
      declareFinal(r'_$values')
          .assign(literalSet([], refer('Object?', 'dart:core')))
          .statement,
      declareFinal(r'_$mapValues')
          .assign(literalList([], buildMapStringObjectType()))
          .statement,
    ];

    final hasDiscriminator = model.discriminator != null;
    final discMap = _discriminatorMap(model);
    if (hasDiscriminator) {
      final hasBooleanTag = model.models.any(
        (m) => hasBooleanDiscriminator(m, model.discriminator),
      );
      body
        ..add(
          TypeReference(
            (b) => b
              ..symbol = hasBooleanTag ? 'Object' : 'String'
              ..url = 'dart:core'
              ..isNullable = true,
          ).code,
        )
        ..add(const Code(r' _$discriminatorValue;'));
    }

    for (final n in normalizedProperties) {
      final name = n.normalizedName;
      final valueBuilt = buildToJsonPropertyExpression(
        refer('this').property(name),
        n.property,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: className,
        contextProperty: n.property.name,
        forceNonNullReceiver: true,
        useImmutableCollections: useImmutableCollections,
      );
      inlineHelpers.addAll(valueBuilt.inlineFunctions);

      final discValue = discMap[n.property.model];
      final discCode = discriminatorJsonCode((
        discriminatorValue: discValue,
        model: n.property.model,
      ), model.discriminator);

      final openIf = Code('if (this.$name != null) {');
      final decl = Block.of([
        const Code('final '),
        refer('Object?', 'dart:core').code,
        Code(' _\$${name}Json = '),
        valueBuilt.unsafeRawBody.code,
        const Code(';'),
      ]);

      final blocks = <Code>[openIf, decl];

      final ifMapOpen = [
        const Code('if ('),
        Code('_\$${name}Json'),
        const Code(' is '),
        buildMapStringObjectType().code,
        const Code(') {'),
      ];
      final addMap = Code('_\$mapValues.add(_\$${name}Json);');
      final maybeDisc = hasDiscriminator && discValue != null
          ? Code(
              r'_$discriminatorValue ??= '
              '$discCode;',
            )
          : const Code('');

      blocks
        ..addAll([
          ...ifMapOpen,
          addMap,
          maybeDisc,
          const Code('} else {'),
          Code('_\$values.add(_\$${name}Json);'),
          const Code('}'),
        ])
        ..add(const Code('}'));

      body.addAll(blocks);
    }

    body
      ..add(
        const Code(
          r'if (_$values.isEmpty && _$mapValues.isEmpty) return null;',
        ),
      )
      // Simple and complex values cannot share one anyOf wire shape.
      ..addAll([
        const Code(r'if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {'),
        generateEncodingExceptionExpression(
          'Mixed encoding not supported for $className: cannot encode both '
          'simple and complex values',
          raw: true,
        ).statement,
        const Code('}'),
      ])
      ..addAll([
        // anyOf permits an instance to satisfy several members; emit the
        // first deterministically rather than treating it as ambiguous.
        const Code(r'if (_$values.isNotEmpty) {'),
        const Code(r'return _$values.first;'),
        const Code('}'),
      ]);

    // Complex anyOf branches serialize as maps, so merge selected branches.
    final mergeBlocks = [
      const Code(r'final _$map = '),
      literalMap(
        {},
        refer('String', 'dart:core'),
        refer('Object?', 'dart:core'),
      ).statement,
      const Code(r'for (final _$m in _$mapValues) {'),
      refer(
        'mergeJsonObject',
        'package:tonik_util/tonik_util.dart',
      ).call([refer(r'_$map'), refer(r'_$m')]).statement,
      const Code('}'),
    ];
    if (hasDiscriminator) {
      mergeBlocks.add(
        Code(
          r'final _$discValue = _$discriminatorValue; '
          r'if (_$discValue != null) { '
          r'_$map.putIfAbsent('
          '${specLiteralStringCode(model.discriminator!)}, '
          r'() => _$discValue); }',
        ),
      );
    }
    mergeBlocks.add(const Code(r'return _$map;'));

    body
      ..addAll([
        const Code(r'if (_$mapValues.isNotEmpty) {'),
        ...mergeBlocks,
        const Code('}'),
      ])
      ..add(const Code('return null;'));

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toJson'
        ..returns = refer('Object?', 'dart:core')
        ..lambda = false
        ..body = Block.of([...spliceInlineHelpers(inlineHelpers), ...body]),
    );
  }

  Method _buildToParameterValueMethod(
    String className,
    AnyOfModel model,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final discriminator = model.discriminator;
    final discMap = _discriminatorMap(model);

    final members = normalizedProperties.map((n) {
      final fieldModel = n.property.model;
      final value = buildParameterValueExpression(
        refer('value'),
        fieldModel,
        context: className,
        useImmutableCollections: useImmutableCollections,
      );
      if (value == null) {
        return CodeExpression(
          Block.of([
            Code('if (this.${n.normalizedName} != null) '),
            buildUnsupportedParameterValueExpression(
              fieldModel,
              className: className,
            ).code,
          ]),
        );
      }
      final discriminatorValue = discriminator == null
          ? null
          : discMap[fieldModel];
      return CodeExpression(
        Block.of([
          Code('if (this.${n.normalizedName} case final value?) '),
          literalRecord([
            value,
            if (discriminatorValue == null)
              literalNull
            else
              specLiteralString(discriminatorValue),
          ], {}).code,
        ]),
      );
    });

    final merged =
        refer('mergeAnyOfValues', 'package:tonik_util/tonik_util.dart').call(
          [literalList(members)],
          {
            'typeName': specLiteralString(className),
            if (discriminator != null)
              'discriminator': specLiteralString(discriminator),
          },
        );

    // Keeps the empty-value policy when only object members exist.
    final hasOnlyObjects =
        normalizedProperties.isNotEmpty &&
        normalizedProperties.every(
          (n) => switch (n.property.model.resolved) {
            ListModel() || TupleModel() => false,
            final resolved => resolved.encodingShape == EncodingShape.complex,
          },
        );
    return buildToParameterValueMethod(
      (hasOnlyObjects
              ? merged.ifNullThen(objectParameterValue(literalMap({})))
              : merged)
          .code,
    );
  }

  /// Builds a fromSimple or fromForm factory constructor for anyOf.
  Constructor _buildFromValueConstructor({
    required bool isForm,
    required String className,
    required List<({String normalizedName, Property property})>
    normalizedProperties,
  }) {
    final constructorName = isForm ? 'fromForm' : 'fromSimple';
    final encodingStyleName = isForm ? 'form' : 'simple';
    final localDecls = <Code>[];
    final decodableProperties =
        <({String normalizedName, Property property})>[];
    final nonDecodableProperties =
        <({String normalizedName, Property property})>[];

    for (final n in normalizedProperties) {
      final modelType = n.property.model;
      final resolvedModel = modelType.resolved;
      final varName = '_\$decoded${n.normalizedName}';

      if (resolvedModel is AnyModel) {
        // AnyModel has no parameter-string decoding; the field stays null.
        nonDecodableProperties.add(n);
      } else if ((resolvedModel is ListModel &&
              !resolvedModel.hasSimpleContent) ||
          resolvedModel is MapModel ||
          resolvedModel is TupleModel) {
        nonDecodableProperties.add(n);
      } else {
        decodableProperties.add(n);

        final decodeExpr = switch (modelType) {
          EnumModel() ||
          ClassModel() ||
          AllOfModel() ||
          OneOfModel() ||
          AnyOfModel() =>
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
          _ =>
            (isForm
                    ? buildFromFormValueExpression(
                        refer('value'),
                        model: modelType,
                        isRequired: true,
                        nameManager: nameManager,
                        package: package,
                        contextClass: className,
                        useImmutableCollections: useImmutableCollections,
                      )
                    : buildSimpleValueExpression(
                        refer('value'),
                        model: modelType,
                        isRequired: true,
                        nameManager: nameManager,
                        package: package,
                        contextClass: className,
                        explode: refer('explode'),
                        isHeader: refer('isHeader'),
                        useImmutableCollections: useImmutableCollections,
                      ))
                .expression,
        };

        localDecls.add(
          _tryAssignLocal(
            variableName: varName,
            nullableType: _nullableTypeReference(modelType),
            decodeExpression: decodeExpr,
          ),
        );
      }
    }

    final ctorArgs = {
      for (final n in normalizedProperties)
        n.normalizedName: nonDecodableProperties.contains(n)
            ? literalNull
            : refer('_\$decoded${n.normalizedName}'),
    };

    final errorMessage =
        'Invalid $encodingStyleName value for $className: '
        'all variants failed to decode';
    final exceptionGenerator = isForm
        ? generateFormDecodingExceptionExpression
        : generateSimpleDecodingExceptionExpression;
    final validationCheck = decodableProperties.isEmpty
        ? exceptionGenerator(errorMessage, raw: true).statement
        : _buildAllNullValidation(
            decodableProperties,
            errorMessage,
            exceptionGenerator,
            raw: true,
          );

    return Constructor(
      (b) => b
        ..factory = true
        ..name = constructorName
        ..requiredParameters.add(
          Parameter(
            (p) => p
              ..name = 'value'
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          buildBoolParameter('explode', required: true),
          if (!isForm) buildBoolParameter('isHeader'),
        ])
        ..body = Block.of([
          ...localDecls,
          validationCheck,
          if (decodableProperties.isNotEmpty)
            refer(className).call([], ctorArgs).returned.statement,
        ]),
    );
  }

  Method _buildCurrentEncodingShapeGetter(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final encodingShapeType = refer(
      'EncodingShape',
      'package:tonik_util/tonik_util.dart',
    );

    final body = <Code>[
      const Code(r'final _$shapes = <'),
      encodingShapeType.code,
      const Code('>{};'),
    ];

    for (final n in normalizedProperties) {
      final name = n.normalizedName;
      final fieldModel = n.property.model.resolved;
      final isAnyModel = fieldModel.resolved is AnyModel;
      final isSimple = fieldModel.encodingShape == EncodingShape.simple;
      final isList = fieldModel is ListModel;
      final isMap = fieldModel is MapModel;
      final isTuple = fieldModel is TupleModel;

      body.add(Code('if (this.$name != null) {'));
      if (isAnyModel) {
        body.add(
          generateEncodingExceptionExpression(
            'AnyModel variant of $className cannot determine encoding shape',
            raw: true,
          ).statement,
        );
      } else if (isSimple) {
        body.addAll([
          const Code(r'  _$shapes.add('),
          encodingShapeType.property('simple').code,
          const Code(');'),
        ]);
      } else if (isList || isMap || isTuple) {
        body.addAll([
          const Code(r'  _$shapes.add('),
          encodingShapeType.property('complex').code,
          const Code(');'),
        ]);
      } else {
        body.add(Code('  _\$shapes.add(this.$name!.currentEncodingShape);'));
      }
      body.add(const Code('}'));
    }

    body.addAll([
      const Code(r'if (_$shapes.isEmpty) {'),
      const Code('  throw '),
      refer('StateError', 'dart:core').call([
        literalString('At least one field must be non-null in anyOf'),
      ]).statement,
      const Code('}'),
      const Code(r'if (_$shapes.length > 1) return '),
      encodingShapeType.property('mixed').statement,
      const Code(r'return _$shapes.first;'),
    ]);

    return Method(
      (b) => b
        ..name = 'currentEncodingShape'
        ..type = MethodType.getter
        ..returns = encodingShapeType
        ..lambda = false
        ..body = Block.of(body),
    );
  }

  Code _buildAllNullValidation(
    List<({String normalizedName, Property property})> normalizedProperties,
    String errorMessage,
    Expression Function(String, {bool raw}) exceptionGenerator, {
    bool raw = false,
  }) {
    if (normalizedProperties.isEmpty) {
      return const Code('');
    }

    final nullChecks = normalizedProperties
        .map((n) => '_\$decoded${n.normalizedName} == null')
        .join(' && ');

    return Block.of([
      Code('if ($nullChecks) {'),
      exceptionGenerator(errorMessage, raw: raw).statement,
      const Code('}'),
    ]);
  }
}
