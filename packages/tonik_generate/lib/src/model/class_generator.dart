import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/object_declaration.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/property_name_normalizer.dart';
import 'package:tonik_generate/src/util/additional_properties_builders.dart';
import 'package:tonik_generate/src/util/additional_properties_helpers.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/copy_with_method_generator.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/default_resolution.dart';
import 'package:tonik_generate/src/util/doc_comment_formatter.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/format_with_header.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/property_value_expression_generator.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart';

final Logger _classGeneratorLog = Logger('ClassGenerator');

/// A generator for creating Dart class files from model definitions.
@immutable
class const ClassGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  static const deprecatedPropertyMessage = 'This property is deprecated.';

  ({String code, String filename}) generate(ClassModel model) => _generate(
    ObjectDeclaration.fromModel(model, nameManager.modelName(model)),
  );

  ({String code, String filename}) _generate(ObjectDeclaration model) =>
      _generateFile(model.name, _generateClasses(model));

  ({String code, String filename}) _generateFile(
    String name,
    List<Spec> specs,
  ) {
    final emitter = DartEmitter(
      allocator: CorePrefixedAllocator(
        additionalImports: [
          if (specs.any((spec) => spec is Class))
            'package:tonik_util/tonik_util.dart',
        ],
      ),
      orderDirectives: true,
      useNullSafetySyntax: true,
    );

    final fileName = nameManager.fileNameForClass(name);

    final library = Library((b) {
      b.body.addAll(specs);
    });

    final formatter = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    );

    final code = formatter.formatWithHeader(library.accept(emitter).toString());

    return (code: code, filename: fileName);
  }

  @visibleForTesting
  List<Spec> generateClasses(ClassModel model) => _generateClasses(
    ObjectDeclaration.fromModel(model, nameManager.modelName(model)),
  );

  List<Spec> _generateClasses(ObjectDeclaration model) {
    final className = model.name;
    final actualClassName = model.isNullable
        ? nameManager.rawObjectName(className)
        : className;

    final normalizedProperties = normalizeProperties(model.properties.toList());

    final copyWithGetter = _buildCopyWith(
      actualClassName,
      normalizedProperties,
      model,
    );

    return [
      _generateClassWithName(
        model,
        actualClassName,
        copyWithGetter: copyWithGetter,
      ),
      if (model.isNullable)
        TypeDef(
          (b) => b
            ..name = className
            ..definition = refer('$actualClassName?'),
        ),
    ];
  }

  @visibleForTesting
  Class generateClass(ClassModel model, [Method? copyWithGetter]) {
    final className = nameManager.modelName(model);
    return _generateClassWithName(
      ObjectDeclaration.fromModel(model, className),
      className,
      copyWithGetter: copyWithGetter,
    );
  }

  Class _generateClassWithName(
    ObjectDeclaration model,
    String className, {
    Method? copyWithGetter,
  }) {
    final normalizedProperties = normalizeProperties(model.properties.toList());
    final hasAP = activeApPolicy(model.additionalPropertiesPolicy) != null;
    final apFieldName = nameManager.additionalPropertiesFieldName(
      normalizedProperties,
      patternProperties: model.patternProperties,
    );
    final patterns = _patternFields(model);
    // Decoding matches every pattern. Encoding matches them only to check the
    // keys of a map it sends.
    final usesPatternRegexes =
        !model.isWriteOnly ||
        (!model.isReadOnly &&
            (hasAP || patterns.any((p) => !p.property.isReadOnly)));
    final defaultsByName = _resolveDefaults(
      normalizedProperties,
      className,
      mapFieldNames: [
        for (final pattern in patterns) pattern.fieldName,
        if (hasAP) apFieldName,
      ],
    );

    final effectiveCopyWithGetter =
        copyWithGetter ??
        _buildCopyWith(className, normalizedProperties, model);

    bool hasConstDefault(({String normalizedName, Property property}) p) =>
        defaultsByName[p.normalizedName] is ConstDefaultBinding;

    bool isParamRequired(({String normalizedName, Property property}) p) =>
        !hasConstDefault(p) &&
        p.property.isRequired &&
        !p.property.isReadOnly &&
        !model.isReadOnly;

    final sortedProperties = [...normalizedProperties]
      ..sort((a, b) {
        final aRequired = isParamRequired(a);
        final bRequired = isParamRequired(b);
        if (aRequired != bRequired) {
          return aRequired ? -1 : 1;
        }
        return normalizedProperties.indexOf(a) -
            normalizedProperties.indexOf(b);
      });

    // Typed immutable collections provide value equality; free-form values
    // can still contain mutable collections in either collection mode.
    final equalityProps = [
      for (final prop in normalizedProperties)
        if (prop.property.model.resolved is! NeverModel)
          (
            normalizedName: prop.normalizedName,
            hasCollectionValue: usesDeepCollectionEquality(
              prop.property.model,
              useImmutableCollections: useImmutableCollections,
            ),
          ),
    ];
    for (final pattern in patterns) {
      equalityProps.add((
        normalizedName: pattern.fieldName,
        hasCollectionValue: !useImmutableCollections,
      ));
    }
    if (hasAP) {
      equalityProps.add((
        normalizedName: apFieldName,
        hasCollectionValue: !useImmutableCollections,
      ));
    }

    final tuples = deepEqualityTuples([
      for (final prop in normalizedProperties) prop.property.model,
      for (final pattern in model.patternProperties) pattern.model,
      if (model.additionalPropertiesPolicy case AllowedAdditionalProperties(
        :final valueModel,
      ))
        valueModel,
    ], useImmutableCollections: useImmutableCollections);

    return Class((b) {
      b
        ..name = className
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

      b.constructors.addAll([
        Constructor((b) {
          b
            ..constant = true
            ..initializers.add(
              Code('super(${specLiteralStringCode(className)})'),
            )
            ..optionalParameters.addAll(
              sortedProperties.map((prop) {
                final defaulted = defaultsByName[prop.normalizedName];
                return Parameter(
                  (b) => b
                    ..name = prop.normalizedName
                    ..named = true
                    ..required = isParamRequired(prop)
                    ..defaultTo = defaulted is ConstDefaultBinding
                        ? refer(defaulted.memberName).code
                        : null
                    ..toThis = true,
                );
              }),
            );
          b.optionalParameters.addAll([
            for (final pattern in patterns)
              _mapFieldParameter(pattern.fieldName),
            if (hasAP) _mapFieldParameter(apFieldName),
          ]);
        }),
        _buildFromSimpleConstructor(className, model, defaultsByName),
        _buildFromJsonConstructor(className, model, defaultsByName),
        _buildFromFormConstructor(className, model, defaultsByName),
      ]);

      b.methods.addAll([
        _buildToJsonMethod(model),
        ?effectiveCopyWithGetter,
        generateEqualsMethod(
          className: className,
          properties: equalityProps,
          tuples: tuples,
        ),
        generateHashCodeMethod(properties: equalityProps, tuples: tuples),
        _buildCurrentEncodingShapeGetter(),
        ?_buildParameterPropertiesMethod(
          model,
          normalizedProperties.where((p) => !p.property.isReadOnly).toList(),
        ),
      ]);

      for (final prop in normalizedProperties) {
        final defaulted = defaultsByName[prop.normalizedName];
        switch (defaulted) {
          case null:
            break;
          case ConstDefaultBinding(:final resolved):
            b.fields.add(defaultField(resolved));
          case RuntimeDefaultBinding(:final resolved):
            b.methods.add(resolved.getter);
        }
      }

      b.fields
        ..addAll([
          if (usesPatternRegexes)
            for (final pattern in patterns) pattern.regexField,
        ])
        ..addAll(
          normalizedProperties.map(
            (prop) => _generateField(
              prop.property,
              prop.normalizedName,
              classModel: model,
            ),
          ),
        )
        ..addAll(patterns.map(_generatePatternMapField));

      if (hasAP) {
        b.fields.add(
          Field(
            (b) => b
              ..name = apFieldName
              ..modifier = FieldModifier.final$
              ..type = apMapTypeReference(
                activeApPolicy(model.additionalPropertiesPolicy)!.valueModel,
                nameManager,
                package,
                useImmutableCollections: useImmutableCollections,
              ),
          ),
        );
      }
    });
  }

  List<PatternField> _patternFields(ObjectDeclaration model) {
    final names = nameManager.patternPropertiesFieldNames(
      normalizeProperties(model.properties.toList()),
      model.patternProperties,
    );
    return [
      for (final (index, property) in model.patternProperties.indexed)
        PatternField(fieldName: names[index], property: property),
    ];
  }

  Parameter _mapFieldParameter(String name) => Parameter(
    (b) => b
      ..name = name
      ..named = true
      ..required = false
      ..defaultTo = useImmutableCollections
          ? refer(
              'IMapConst',
              'package:fast_immutable_collections/'
                  'fast_immutable_collections.dart',
            ).constInstance([literalConstMap({})]).code
          : const Code('const {}')
      ..toThis = true,
  );

  Field _generatePatternMapField(PatternField pattern) => Field(
    (b) => b
      ..name = pattern.fieldName
      ..docs.addAll(
        formatDocComment(
          'Entries whose key matches `${pattern.property.pattern}`.',
        ),
      )
      ..modifier = FieldModifier.final$
      ..type = _patternMapType(pattern),
  );

  TypeReference _patternMapType(PatternField pattern) => apMapTypeReference(
    pattern.property.model,
    nameManager,
    package,
    isValueNullable: pattern.property.isValueNullable,
    useImmutableCollections: useImmutableCollections,
  );

  Map<String, DefaultBinding> _resolveDefaults(
    List<({String normalizedName, Property property})> normalizedProperties,
    String className, {
    required List<String> mapFieldNames,
  }) {
    final reservedNames = <String>{
      for (final p in normalizedProperties) p.normalizedName,
      ...mapFieldNames,
    };

    final result = <String, DefaultBinding>{};
    for (final prop in normalizedProperties) {
      final raw = prop.property.effectiveDefaultValue;
      if (raw == null) continue;

      var dropped = false;
      final resolved = resolveSingleDefault(
        normalizedName: prop.normalizedName,
        specName: prop.property.name,
        model: prop.property.model,
        rawDefault: raw,
        containerName: className,
        reservedNames: reservedNames,
        nameManager: nameManager,
        package: package,
        onDroppedDefault: (message) {
          dropped = true;
          _classGeneratorLog.warning(message);
        },
        isNullableOverride: prop.property.isNullable,
        useImmutableCollections: useImmutableCollections,
      );
      if (resolved != null) {
        result[prop.normalizedName] = ConstDefaultBinding(resolved);
        continue;
      }
      if (dropped) continue;

      final runtime = resolveRuntimeDefault(
        normalizedName: prop.normalizedName,
        specName: prop.property.name,
        model: prop.property.model,
        rawDefault: raw,
        containerName: className,
        reservedNames: reservedNames,
        nameManager: nameManager,
        package: package,
        isNullableOverride: prop.property.isNullable,
        useImmutableCollections: useImmutableCollections,
      );
      if (runtime == null) continue;
      _classGeneratorLog.fine(
        'Routing default to runtime fallback for '
        '$className.${prop.property.name}.',
      );
      result[prop.normalizedName] = RuntimeDefaultBinding(runtime);
    }
    return result;
  }

  Expression _defaultIfAbsent({
    required Expression decoded,
    required String key,
    required DefaultBinding defaulted,
  }) =>
      refer(r'_$values')
          .property('containsKey')
          .call([specLiteralString(key)])
          .conditional(decoded, refer(defaulted.memberName));

  Method? _buildCopyWith(
    String className,
    List<({String normalizedName, Property property})> properties,
    ObjectDeclaration model,
  ) {
    final copyWithProps = properties.map((prop) {
      final propModel = prop.property.model;
      final resolvedModel = propModel.resolved;
      final typeRef = _getSchemaAwareTypeReference(prop.property, model);
      return (
        normalizedName: prop.normalizedName,
        typeRef: typeRef,
        isNullable:
            (typeRef.isNullable ?? false) ||
            propModel.isEffectivelyNullable ||
            resolvedModel is AnyModel,
        skipCast: resolvedModel is AnyModel,
      );
    }).toList();

    for (final pattern in _patternFields(model)) {
      copyWithProps.add((
        normalizedName: pattern.fieldName,
        typeRef: _patternMapType(pattern),
        isNullable: false,
        skipCast: false,
      ));
    }

    final copyWithApPolicy = activeApPolicy(model.additionalPropertiesPolicy);
    if (copyWithApPolicy != null) {
      final apFieldName = nameManager.additionalPropertiesFieldName(
        properties,
        patternProperties: model.patternProperties,
      );
      copyWithProps.add((
        normalizedName: apFieldName,
        typeRef: apMapTypeReference(
          copyWithApPolicy.valueModel,
          nameManager,
          package,
          useImmutableCollections: useImmutableCollections,
        ),
        isNullable: false,
        skipCast: false,
      ));
    }

    return generateCopyWith(className: className, properties: copyWithProps);
  }

  Constructor _buildFromSimpleConstructor(
    String className,
    ObjectDeclaration model,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    // Schema-level writeOnly: decoding is never valid.
    if (model.isWriteOnly) {
      return Constructor(
        (b) => b
          ..factory = true
          ..name = 'fromSimple'
          ..requiredParameters.add(
            Parameter(
              (b) => b
                ..name = 'value'
                ..type = refer('String?', 'dart:core'),
            ),
          )
          ..optionalParameters.addAll([
            buildBoolParameter('explode', required: true),
            buildBoolParameter('isHeader'),
          ])
          ..lambda = true
          ..body = generateSimpleDecodingExceptionExpression(
            '$className is write-only and cannot be decoded.',
            raw: true,
          ).code,
      );
    }

    final readProperties = model.properties
        .where((p) => !p.isWriteOnly)
        .toList();
    final allProperties = normalizeProperties(model.properties.toList());
    final normalizedProperties = allProperties
        .where((p) => !p.property.isWriteOnly)
        .toList();
    final writeOnlyRequiredNames = allProperties
        .where((p) => p.property.isWriteOnly && p.property.isRequired)
        .map((p) => p.normalizedName)
        .toList();

    final canBeSimplyEncoded = readProperties.every((property) {
      final propertyModel = property.model.resolved;
      final shape = propertyModel.encodingShape;

      if (shape == .simple || shape == .mixed) {
        return true;
      }

      if (propertyModel is ListModel && propertyModel.hasSimpleContent) {
        return true;
      }

      return propertyModel is TupleModel &&
          getSimpleDecodingUnsupportedReason(propertyModel) == null;
    });

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromSimple'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'value'
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          buildBoolParameter('explode', required: true),
          buildBoolParameter('isHeader'),
        ])
        ..body = _buildFromSimpleBody(
          className,
          normalizedProperties,
          canBeSimplyEncoded,
          model.properties.isNotEmpty,
          allProperties,
          writeOnlyRequiredNames,
          model,
          defaultsByName,
        ),
    );
  }

  Block _buildFromSimpleBody(
    String className,
    List<({String normalizedName, Property property})> properties,
    bool canBeSimplyEncoded,
    bool hasAnyProperties,
    List<({String normalizedName, Property property})> allProperties,
    List<String> writeOnlyRequiredNames,
    ObjectDeclaration classModel,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    if (properties.isEmpty &&
        classModel.patternProperties.isEmpty &&
        activeApPolicy(classModel.additionalPropertiesPolicy) == null) {
      if (hasAnyProperties) {
        final constructorArgs = <String, Expression>{
          for (final prop in allProperties) prop.normalizedName: literalNull,
        };

        return Block.of([
          refer(className).call([], constructorArgs).returned.statement,
        ]);
      }
      return Block.of([Code('return $className();')]);
    }

    if (!canBeSimplyEncoded) {
      return Block.of([
        generateSimpleDecodingExceptionExpression(
          'Simple encoding not supported for $className: '
          'contains complex types',
          raw: true,
        ).statement,
      ]);
    }

    final constructorArgs = <String, Expression>{};
    for (final prop in properties) {
      final normalizedName = prop.normalizedName;
      final propertyName = prop.property.name;
      final modelType = prop.property.model;
      final defaulted = defaultsByName[normalizedName];
      final isRequired = prop.property.isRequired && !prop.property.isWriteOnly;
      final isNullable =
          prop.property.isNullable || modelType.isEffectivelyNullable;
      final decodeIsRequired = defaulted != null
          ? !isNullable
          : isRequired && !isNullable;

      var expr = buildSimpleValueExpression(
        refer('_\$values[${specLiteralStringCode(propertyName)}]'),
        model: modelType,
        isRequired: decodeIsRequired,
        nameManager: nameManager,
        package: package,
        contextClass: className,
        contextProperty: propertyName,
        explode: refer('explode'),
        isHeader: refer('isHeader'),
        // Lists and maps are locked below.
        useImmutableCollections:
            useImmutableCollections && modelType.resolved is TupleModel,
      ).expression;

      if (useImmutableCollections && isCollectionModel(modelType)) {
        final resolved = modelType.resolved;
        final needsNullCheck =
            !decodeIsRequired &&
            !(resolved is ListModel && isListDecodedPerItem(resolved.content));
        expr = needsNullCheck
            ? expr.nullSafeProperty('lock')
            : expr.property('lock');
      }

      if (defaulted != null) {
        expr = _defaultIfAbsent(
          decoded: expr,
          key: propertyName,
          defaulted: defaulted,
        );
      }

      constructorArgs[normalizedName] = expr;
    }

    for (final name in writeOnlyRequiredNames) {
      constructorArgs.putIfAbsent(name, () => literalNull);
    }

    final expectedKeys = properties.map((p) => p.property.name).toSet();
    final listKeys = properties
        .where((p) => isArrayModel(p.property.model))
        .map((p) => p.property.name)
        .toSet();

    final hasMapFields =
        classModel.patternProperties.isNotEmpty ||
        activeApPolicy(classModel.additionalPropertiesPolicy) != null;
    final decodeObjectArgs = <String, Expression>{
      'explode': refer('explode'),
      'explodeSeparator': literalString(','),
      'expectedKeys': literalSet(expectedKeys.map(specLiteralString)),
      'listKeys': literalSet(listKeys.map(specLiteralString)),
      'context': specLiteralString(className),
      'isHeader': refer('isHeader'),
      'percentDecodeKeys': literalFalse,
    };
    if (hasMapFields) {
      decodeObjectArgs['captureAdditionalKeys'] = literalTrue;
    }

    final codes = <Code>[
      if (hasMapFields || properties.any((p) => _isDecoded(p, defaultsByName)))
        declareFinal(r'_$values')
            .assign(
              refer('value')
                  .property('decodeObject')
                  .call([], decodeObjectArgs),
            )
            .statement,
    ];

    if (hasMapFields) {
      final captured = _captureFlatMapFields(
        className,
        classModel,
        allProperties,
        format: FlatWireFormat.simple,
      );
      codes.addAll(captured.codes);
      constructorArgs.addAll(captured.constructorArgs);
    }

    codes.add(refer(className).call([], constructorArgs).returned.statement);

    return Block.of(codes);
  }

  /// Whether the decoders read the property. A required property that permits
  /// no value only throws.
  bool _isDecoded(
    ({String normalizedName, Property property}) prop,
    Map<String, DefaultBinding> defaultsByName,
  ) =>
      prop.property.model.resolved is! NeverModel ||
      prop.property.model.isEffectivelyNullable ||
      prop.property.isNullable ||
      !prop.property.isRequired ||
      defaultsByName.containsKey(prop.normalizedName);

  /// Sorts the entries of `_$values` into the pattern and additional maps.
  ({List<Code> codes, Map<String, Expression> constructorArgs})
  _captureFlatMapFields(
    String className,
    ObjectDeclaration model,
    List<({String normalizedName, Property property})> allProperties, {
    required FlatWireFormat format,
  }) {
    final capture = buildApFlatCaptureLoop(
      AdditionalPropertiesPlan(
        valueModel: activeApPolicy(model.additionalPropertiesPolicy)
            ?.valueModel,
        knownWireKeys: model.properties.map((p) => p.name).toSet(),
        patterns: _patternFields(model),
      ),
      format: format,
      sourceMapVar: r'_$values',
      nameManager: nameManager,
      package: package,
      contextClass: className,
      useImmutableCollections: useImmutableCollections,
    );

    Expression asFieldValue(String variable) => useImmutableCollections
        ? refer(
            'IMap',
            'package:fast_immutable_collections/'
                'fast_immutable_collections.dart',
          ).call([refer(variable)])
        : refer(variable);

    return (
      codes: capture.codes,
      constructorArgs: {
        for (final pattern in capture.capturedPatterns)
          pattern.fieldName: asFieldValue(pattern.valuesVar),
        if (capture is CapturingApFlatCapture)
          nameManager.additionalPropertiesFieldName(
            allProperties,
            patternProperties: model.patternProperties,
          ): asFieldValue(
            r'_$additional',
          ),
      },
    );
  }

  Constructor _buildFromJsonConstructor(
    String className,
    ObjectDeclaration model,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    // Schema-level writeOnly: decoding is never valid.
    if (model.isWriteOnly) {
      return Constructor(
        (b) => b
          ..factory = true
          ..name = 'fromJson'
          ..requiredParameters.add(
            Parameter(
              (b) => b
                ..name = 'json'
                ..type = refer('Object?', 'dart:core'),
            ),
          )
          ..lambda = true
          ..body = generateJsonDecodingExceptionExpression(
            '$className is write-only and cannot be decoded.',
            raw: true,
          ).code,
      );
    }

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromJson'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'json'
              ..type = refer('Object?', 'dart:core'),
          ),
        )
        ..body = _buildFromJsonBody(className, model, defaultsByName),
    );
  }

  Code _buildFromJsonBody(
    String className,
    ObjectDeclaration model,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    final allProperties = normalizeProperties(model.properties.toList());
    final normalizedProperties = allProperties
        .where((p) => !p.property.isWriteOnly)
        .toList();
    final apPolicy = activeApPolicy(model.additionalPropertiesPolicy);
    final patterns = _patternFields(model);
    final hasMapFields = apPolicy != null || patterns.isNotEmpty;
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    // If there is nothing to read, return an empty model.
    if (normalizedProperties.isEmpty && !hasMapFields) {
      if (model.properties.isNotEmpty) {
        final constructorArgs = <String, Expression>{
          for (final prop in allProperties) prop.normalizedName: literalNull,
        };

        return Block.of([
          refer(className).call([], constructorArgs).returned.statement,
        ]);
      }
      return Block.of([Code('return $className();')]);
    }

    final codes = <Code>[
      if (hasMapFields ||
          normalizedProperties.any((p) => _isDecoded(p, defaultsByName)))
        Code(
          r"final _$map = json.decodeMap(context: r'"
          "$className');",
        ),
    ];

    final propertyAssignments = <Code>[];

    for (final prop in normalizedProperties) {
      final property = prop.property;
      final normalizedName = prop.normalizedName;
      final jsonKey = property.name;
      final requiredInResponse = property.isRequired && !property.isWriteOnly;
      final defaulted = defaultsByName[normalizedName];

      final decodeIsNullable = defaulted != null
          ? property.isNullable || property.model.isEffectivelyNullable
          : property.isNullable ||
                !requiredInResponse ||
                property.model.isEffectivelyNullable;

      final valueBuilt = buildFromJsonValueExpression(
        '_\$map[${specLiteralStringCode(jsonKey)}]',
        model: property.model,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: className,
        contextProperty: jsonKey,
        isNullable: decodeIsNullable,
        useImmutableCollections: useImmutableCollections,
      );
      inlineHelpers.addAll(valueBuilt.inlineFunctions);

      propertyAssignments.add(Code('$normalizedName: '));
      if (defaulted != null) {
        propertyAssignments
          ..add(
            Code(
              r'_$map.containsKey('
              '${specLiteralStringCode(jsonKey)}) ? ',
            ),
          )
          ..add(valueBuilt.unsafeRawBody.code)
          ..add(const Code(' : '))
          ..add(refer(defaulted.memberName).code);
      } else {
        propertyAssignments.add(valueBuilt.unsafeRawBody.code);
      }
      propertyAssignments.add(const Code(','));
    }

    final writeOnlyRequiredProperties = allProperties.where(
      (p) => p.property.isWriteOnly && p.property.isRequired,
    );

    for (final prop in writeOnlyRequiredProperties) {
      propertyAssignments
        ..add(Code('${prop.normalizedName}: '))
        ..add(literalNull.code)
        ..add(const Code(','));
    }

    if (hasMapFields) {
      final capture = buildApJsonCaptureLoop(
        AdditionalPropertiesPlan(
          valueModel: apPolicy?.valueModel,
          knownWireKeys: model.properties.map((p) => p.name).toSet(),
          patterns: patterns,
        ),
        sourceMapVar: r'_$map',
        nameManager: nameManager,
        package: package,
        contextClass: className,
        helperContext: helperContext,
        useImmutableCollections: useImmutableCollections,
      );
      inlineHelpers.addAll(capture.inlineHelpers);
      codes.addAll(capture.codes);

      List<Code> assignMap(String fieldName, String valuesVar) => [
        Code('$fieldName: '),
        if (useImmutableCollections)
          refer(
            'IMap',
            'package:fast_immutable_collections/'
                'fast_immutable_collections.dart',
          ).call([refer(valuesVar)]).code
        else
          Code(valuesVar),
        const Code(','),
      ];

      for (final pattern in patterns) {
        if (pattern.property.isWriteOnly) continue;
        propertyAssignments.addAll(
          assignMap(pattern.fieldName, pattern.valuesVar),
        );
      }
      if (apPolicy != null) {
        final apFieldName = nameManager.additionalPropertiesFieldName(
          allProperties,
          patternProperties: model.patternProperties,
        );
        propertyAssignments.addAll(assignMap(apFieldName, r'_$additional'));
      }
    }

    codes
      ..add(Code('return $className('))
      ..addAll(propertyAssignments)
      ..add(const Code(');'));

    return Block.of([...spliceInlineHelpers(inlineHelpers), ...codes]);
  }

  Method _buildToJsonMethod(ObjectDeclaration model) {
    final className = model.name;

    // Schema-level readOnly: encoding is never valid.
    if (model.isReadOnly) {
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..name = 'toJson'
          ..returns = refer('Object?', 'dart:core')
          ..lambda = true
          ..body = generateEncodingExceptionExpression(
            '$className is read-only and cannot be encoded.',
            raw: true,
          ).code,
      );
    }

    final normalizedProperties = normalizeProperties(model.properties.toList())
        .where((p) => !p.property.isReadOnly)
        .toList();

    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    final requiredWriteOnlyNonNullable = normalizedProperties
        .where(
          (p) =>
              p.property.isWriteOnly &&
              p.property.isRequired &&
              !p.property.isNullable &&
              !p.property.model.isEffectivelyNullable,
        )
        .toList();

    final mapEntries = <Code>[];
    for (final prop in normalizedProperties) {
      final name = prop.normalizedName;
      final property = prop.property;
      final requiredInRequest = property.isRequired && !property.isReadOnly;
      final forceNonNullReceiver =
          property.isWriteOnly &&
          requiredInRequest &&
          !property.isNullable &&
          !property.model.isEffectivelyNullable;

      final valueBuilt = buildToJsonPropertyExpression(
        refer('this').property(name),
        property,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: className,
        contextProperty: property.name,
        forceNonNullReceiver: forceNonNullReceiver,
        useImmutableCollections: useImmutableCollections,
      );
      inlineHelpers.addAll(valueBuilt.inlineFunctions);

      final keyLiteral = specLiteralStringCode(property.name);
      final omitWhenNull = !requiredInRequest && !property.isNullable;
      final entryPrefix = switch (omitWhenNull) {
        // A null-aware `?value` would drop the key where today the map
        // holds `key: null`, e.g. for an anyOf that matched no member.
        true when _toJsonCanReturnNull(property.model, {}) => Code(
          'if (this.$name != null) $keyLiteral: ',
        ),
        true => Code('$keyLiteral: ?'),
        false => Code('$keyLiteral: '),
      };
      mapEntries
        ..add(entryPrefix)
        ..add(valueBuilt.unsafeRawBody.code)
        ..add(const Code(','));
    }

    final toJsonApPolicy = activeApPolicy(model.additionalPropertiesPolicy);
    final patterns = _patternFields(model);
    final hasMapFields = toJsonApPolicy != null || patterns.isNotEmpty;
    final mapEncodeCodes = <Code>[];
    if (hasMapFields) {
      final allNormalized = normalizeProperties(model.properties.toList());
      final apFieldName = nameManager.additionalPropertiesFieldName(
        allNormalized,
        patternProperties: model.patternProperties,
      );
      final mapEncode = buildApJsonEncode(
        AdditionalPropertiesPlan(
          valueModel: toJsonApPolicy?.valueModel,
          knownWireKeys: model.properties.map((p) => p.name).toSet(),
          patterns: patterns,
        ),
        targetMapVar: r'_$map',
        apAccess: toJsonApPolicy == null
            ? null
            : refer('this').property(apFieldName),
        nameManager: nameManager,
        package: package,
        contextClass: className,
        helperContext: helperContext,
        useImmutableCollections: useImmutableCollections,
      );
      inlineHelpers.addAll(mapEncode.inlineHelpers);
      mapEncodeCodes.addAll(mapEncode.codes);
    }

    final helperPrelude = spliceInlineHelpers(inlineHelpers);

    if (hasMapFields) {
      final nullChecks = <Code>[];
      for (final prop in requiredWriteOnlyNonNullable) {
        nullChecks
          ..add(Code('if (this.${prop.normalizedName} == null) {'))
          ..add(
            generateEncodingExceptionExpression(
              'Required property ${prop.property.name} is null.',
              raw: true,
            ).statement,
          )
          ..add(const Code('}'));
      }
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..name = 'toJson'
          ..returns = refer('Object?', 'dart:core')
          ..body = Block.of([
            ...helperPrelude,
            ...nullChecks,
            const Code(r'final _$map = <'),
            refer('String', 'dart:core').code,
            const Code(', '),
            refer('Object?', 'dart:core').code,
            const Code('>{'),
            ...mapEntries,
            const Code('};'),
            ...mapEncodeCodes,
            const Code(r'return _$map;'),
          ]),
      );
    }

    if (requiredWriteOnlyNonNullable.isEmpty) {
      if (helperPrelude.isEmpty) {
        // A bare `{}` infers Map<dynamic, dynamic>, which composite guards
        // reject as not Map<String, Object?>, so type an empty map explicitly.
        final toJsonBody = mapEntries.isEmpty
            ? buildEmptyMapStringObject().code
            : Block.of([const Code('{'), ...mapEntries, const Code('}')]);
        return Method(
          (b) => b
            ..annotations.add(refer('override', 'dart:core'))
            ..name = 'toJson'
            ..returns = refer('Object?', 'dart:core')
            ..lambda = true
            ..body = toJsonBody,
        );
      }
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..name = 'toJson'
          ..returns = refer('Object?', 'dart:core')
          ..body = Block.of([
            ...helperPrelude,
            const Code('return {'),
            ...mapEntries,
            const Code('};'),
          ]),
      );
    }

    final nullChecks = <Code>[];
    for (final prop in requiredWriteOnlyNonNullable) {
      nullChecks
        ..add(Code('if (this.${prop.normalizedName} == null) {'))
        ..add(
          generateEncodingExceptionExpression(
            'Required property ${prop.property.name} is null.',
            raw: true,
          ).statement,
        )
        ..add(const Code('}'));
    }

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'toJson'
        ..returns = refer('Object?', 'dart:core')
        ..body = Block.of([
          ...helperPrelude,
          ...nullChecks,
          const Code('return {'),
          ...mapEntries,
          const Code('};'),
        ]),
    );
  }

  Field _generateField(
    Property property,
    String normalizedName, {
    ObjectDeclaration? classModel,
  }) {
    final fieldBuilder = FieldBuilder()
      ..name = normalizedName
      ..docs.addAll(
        formatDocsWithExamples(property.description, property.examples),
      )
      ..modifier = FieldModifier.final$
      ..type = classModel != null
          ? _getSchemaAwareTypeReference(property, classModel)
          : _getTypeReference(property);

    if (property.isDeprecated) {
      fieldBuilder.annotations.add(
        refer(
          'Deprecated',
          'dart:core',
        ).call([literalString(deprecatedPropertyMessage)]),
      );
    }

    return fieldBuilder.build();
  }

  TypeReference _getTypeReference(Property property) => typeReference(
    property.model,
    nameManager,
    package,
    isNullableOverride:
        property.isNullable ||
        !property.isRequired ||
        property.isReadOnly ||
        property.isWriteOnly,
    useImmutableCollections: useImmutableCollections,
  );

  TypeReference _getSchemaAwareTypeReference(
    Property property,
    ObjectDeclaration model,
  ) => typeReference(
    property.model,
    nameManager,
    package,
    isNullableOverride:
        property.isNullable ||
        !property.isRequired ||
        property.isReadOnly ||
        property.isWriteOnly ||
        model.isReadOnly,
    useImmutableCollections: useImmutableCollections,
  );

  Method _buildCurrentEncodingShapeGetter() {
    final shapeRef = refer(
      'EncodingShape',
      'package:tonik_util/tonik_util.dart',
    ).property('complex');

    return Method(
      (b) => b
        ..name = 'currentEncodingShape'
        ..type = MethodType.getter
        ..returns = refer('EncodingShape', 'package:tonik_util/tonik_util.dart')
        ..lambda = true
        ..body = shapeRef.code,
    );
  }

  Method? _buildParameterPropertiesMethod(
    ObjectDeclaration model,
    List<({String normalizedName, Property property})> properties,
  ) {
    final className = model.name;

    // Schema-level readOnly: encoding is never valid.
    if (model.isReadOnly) {
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..name = 'parameterProperties'
          ..returns = buildMapStringPropertyValueType()
          ..optionalParameters.addAll(_buildParameterPropertiesParameters())
          ..lambda = true
          ..body = generateEncodingExceptionExpression(
            '$className is read-only and cannot be encoded.',
            raw: true,
          ).code,
      );
    }

    final hasOnlySimpleProperties = properties.every(
      (prop) => prop.property.model.encodingShape == EncodingShape.simple,
    );

    if (hasOnlySimpleProperties) {
      return _buildSimpleParameterPropertiesMethod(
        className,
        properties,
        model,
      );
    }

    final hasComplexProperties = properties.any(
      (prop) => prop.property.model.encodingShape == EncodingShape.complex,
    );

    if (hasComplexProperties) {
      final allComplexAreFlatValues = properties
          .where((p) => p.property.model.encodingShape == EncodingShape.complex)
          .every((p) {
            final resolved = p.property.model.resolved;
            return (resolved is ListModel && resolved.hasSimpleContent) ||
                (resolved is TupleModel && hasTupleStrings(resolved)) ||
                resolved is OneOfModel ||
                resolved is AnyOfModel ||
                resolved is AllOfModel;
          });

      if (allComplexAreFlatValues) {
        return _buildListParameterPropertiesMethod(
          className,
          properties,
          model,
        );
      }

      // The inherited parameterProperties throws for complex models.
      return null;
    }

    return _buildMixedParameterPropertiesMethod(className, properties, model);
  }

  List<Code> _buildMapFieldsParameterLoops(ObjectDeclaration model) {
    final apPolicy = activeApPolicy(model.additionalPropertiesPolicy);

    final allNormalized = normalizeProperties(model.properties.toList());
    final apFieldName = nameManager.additionalPropertiesFieldName(
      allNormalized,
      patternProperties: model.patternProperties,
    );
    final className = model.name;

    return buildApPropertyValueEntries(
      AdditionalPropertiesPlan(
        valueModel: apPolicy?.valueModel,
        knownWireKeys: model.properties.map((p) => p.name).toSet(),
        patterns: _patternFields(model),
      ),
      targetVar: r'_$result',
      apAccess: apPolicy == null ? null : refer('this').property(apFieldName),
      contextClass: className,
      useImmutableCollections: useImmutableCollections,
    ).codes;
  }

  List<Parameter> _buildParameterPropertiesParameters() =>
      buildParameterPropertiesParameters();

  Code _scalarPropertyAssignment(String propertyName, Expression raw) =>
      refer(r'_$result')
          .index(specLiteralString(propertyName))
          .assign(propertyValueScalar(raw))
          .statement;

  Expression _rawScalarExpression(Expression receiver, Model model) =>
      switch (model.resolved) {
        OneOfModel() || AnyOfModel() || AllOfModel() =>
          refer(
            'encodeAnyValueToString',
            'package:tonik_util/tonik_util.dart',
          ).call(
            [receiver.property('toJson').call([])],
            {'allowEmpty': refer('allowEmpty')},
          ),
        _ => buildRawStringExpression(receiver, model),
      };

  List<Code> _buildScalarPropertyAssignment({
    required String name,
    required String propertyName,
    required bool isRequired,
    required bool isNullable,
    required bool isFieldNullable,
    required Model model,
  }) {
    Code assign(Expression receiver) => _scalarPropertyAssignment(
      propertyName,
      _rawScalarExpression(receiver, model),
    );

    if (isRequired && !isNullable && !isFieldNullable) {
      return [assign(refer('this').property(name))];
    }

    final checked = refer('this').property(name).nullChecked;
    if (isRequired && !isNullable) {
      return [
        Code('if (this.$name == null) {'),
        generateEncodingExceptionExpression(
          'Required property $propertyName is null.',
          raw: true,
        ).statement,
        const Code('}'),
        assign(checked),
      ];
    }

    return [
      Code('if (this.$name != null) {'),
      assign(checked),
      const Code('}'),
    ];
  }

  Method _buildSimpleParameterPropertiesMethod(
    String className,
    List<({String normalizedName, Property property})> properties,
    ObjectDeclaration model,
  ) {
    if (properties.isEmpty &&
        model.patternProperties.isEmpty &&
        activeApPolicy(model.additionalPropertiesPolicy) == null) {
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..name = 'parameterProperties'
          ..returns = buildMapStringPropertyValueType()
          ..optionalParameters.addAll(_buildParameterPropertiesParameters())
          ..body = buildEmptyMapStringPropertyValue().returned.statement,
      );
    }

    final propertyAssignments = <Code>[];

    for (final prop in properties) {
      final name = prop.normalizedName;
      final propertyName = prop.property.name;
      final isRequired = prop.property.isRequired && !prop.property.isReadOnly;
      final isNullable =
          prop.property.isNullable || prop.property.model.isEffectivelyNullable;
      final isFieldNullable = isNullable || prop.property.isWriteOnly;
      final model = prop.property.model;
      final resolvedModel = model.resolved;

      if (resolvedModel is NeverModel) {
        if (!isRequired) continue;
        propertyAssignments.add(
          generateEncodingExceptionExpression(
            'Cannot encode NeverModel property $propertyName: '
            'this type does not permit any value',
            raw: true,
          ).statement,
        );
        continue;
      }

      propertyAssignments.addAll(
        _buildScalarPropertyAssignment(
          name: name,
          propertyName: propertyName,
          isRequired: isRequired,
          isNullable: isNullable,
          isFieldNullable: isFieldNullable,
          model: model,
        ),
      );
    }

    final methodBody = [
      const Code(r'final _$result = '),
      buildEmptyMapStringPropertyValue().statement,
      ...propertyAssignments,
      ..._buildMapFieldsParameterLoops(model),
      const Code(r'return _$result;'),
    ];

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'parameterProperties'
        ..returns = buildMapStringPropertyValueType()
        ..optionalParameters.addAll(_buildParameterPropertiesParameters())
        ..body = Block.of(methodBody),
    );
  }

  Method _buildListParameterPropertiesMethod(
    String className,
    List<({String normalizedName, Property property})> properties,
    ObjectDeclaration model,
  ) {
    final propertyAssignments = <Code>[];

    for (final prop in properties) {
      final name = prop.normalizedName;
      final propertyName = prop.property.name;
      final fieldModel = prop.property.model;
      final resolvedModel = fieldModel.resolved;
      final isRequired = prop.property.isRequired && !prop.property.isReadOnly;
      final isNullable =
          prop.property.isNullable || fieldModel.isEffectivelyNullable;
      final isFieldNullable = isNullable || prop.property.isWriteOnly;

      if (fieldModel.resolved is NeverModel) {
        if (isRequired) {
          propertyAssignments.add(
            generateEncodingExceptionExpression(
              'Cannot encode NeverModel property $propertyName: '
              'this type does not permit any value',
              raw: true,
            ).statement,
          );
        }
        continue;
      }

      if (resolvedModel is AnyModel) {
        propertyAssignments.addAll([
          Code('if (this.$name != null) {'),
          _scalarPropertyAssignment(
            propertyName,
            refer(
              'encodeUnknownFlatScalar',
              'package:tonik_util/tonik_util.dart',
            ).call(
              [refer('this').property(name).nullChecked],
              {'context': specLiteralString('$className.$propertyName')},
            ),
          ),
          const Code('}'),
        ]);
        continue;
      }

      if (fieldModel.encodingShape == EncodingShape.simple) {
        propertyAssignments.addAll(
          _buildScalarPropertyAssignment(
            name: name,
            propertyName: propertyName,
            isRequired: isRequired,
            isNullable: isNullable,
            isFieldNullable: isFieldNullable,
            model: fieldModel,
          ),
        );
      } else if ((resolvedModel is ListModel &&
              resolvedModel.hasSimpleContent) ||
          resolvedModel is TupleModel) {
        final valueRef = (isRequired && !isNullable)
            ? (isFieldNullable
                  ? refer('this').property(name).nullChecked
                  : refer('this').property(name))
            : refer('this').property(name).nullChecked;
        final Expression rawList;
        if (resolvedModel is TupleModel) {
          rawList = buildTupleStringsExpression(
            valueRef,
            resolvedModel,
            context: '$className.$propertyName',
          )!;
        } else {
          final list = resolvedModel as ListModel;
          rawList = buildRawStringListExpression(
            valueRef,
            list.content,
            isContentNullable:
                list.isContentNullable || list.content.isEffectivelyNullable,
            useImmutableCollections: useImmutableCollections,
          );
        }

        final assignmentExpr = refer(r'_$result')
            .index(specLiteralString(propertyName))
            .assign(propertyValueArray(rawList));

        if (isRequired && !isNullable) {
          if (isFieldNullable) {
            propertyAssignments
              ..add(Code('if (this.$name == null) {'))
              ..add(
                generateEncodingExceptionExpression(
                  'Required property $propertyName is null.',
                  raw: true,
                ).statement,
              )
              ..add(const Code('}'));
          }
          propertyAssignments.add(assignmentExpr.statement);
        } else {
          propertyAssignments
            ..add(Code('if (this.$name != null) {'))
            ..add(assignmentExpr.statement)
            ..add(const Code('}'));
        }
      } else if (resolvedModel is OneOfModel ||
          resolvedModel is AnyOfModel ||
          resolvedModel is AllOfModel) {
        propertyAssignments.addAll(
          _buildComposedPropertyAssignment(
            name: name,
            propertyName: propertyName,
            isRequired: isRequired,
            isNullable: isNullable,
            isFieldNullable: isFieldNullable,
          ),
        );
      }
    }

    final methodBody = <Code>[
      const Code(r'final _$result = '),
      buildEmptyMapStringPropertyValue().statement,
      ...propertyAssignments,
      ..._buildMapFieldsParameterLoops(model),
      const Code(r'return _$result;'),
    ];

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'parameterProperties'
        ..returns = buildMapStringPropertyValueType()
        ..optionalParameters.addAll(_buildParameterPropertiesParameters())
        ..body = Block.of(methodBody),
    );
  }

  List<Code> _buildComposedPropertyAssignment({
    required String name,
    required String propertyName,
    required bool isRequired,
    required bool isNullable,
    required bool isFieldNullable,
  }) {
    final receiver = refer('this').property(name);
    final value = isFieldNullable || !isRequired
        ? receiver.nullChecked
        : receiver;
    final assignment = refer(r'_$result')
        .index(specLiteralString(propertyName))
        .assign(
          refer(
            'encodeAnyValueToPropertyValue',
            'package:tonik_util/tonik_util.dart',
          ).call(
            [value.property('toJson').call([])],
            {'allowEmpty': refer('allowEmpty')},
          ),
        )
        .statement;

    if (isRequired && !isNullable) {
      return [
        if (isFieldNullable) ...[
          Code('if (this.$name == null) {'),
          generateEncodingExceptionExpression(
            'Required property $propertyName is null.',
            raw: true,
          ).statement,
          const Code('}'),
        ],
        assignment,
      ];
    }
    return [Code('if (this.$name != null) {'), assignment, const Code('}')];
  }

  Method _buildMixedParameterPropertiesMethod(
    String className,
    List<({String normalizedName, Property property})> properties,
    ObjectDeclaration model,
  ) {
    final propertyAssignments = <Code>[];

    for (final prop in properties) {
      final name = prop.normalizedName;
      final propertyName = prop.property.name;
      final isRequired = prop.property.isRequired && !prop.property.isReadOnly;
      final isNullable =
          prop.property.isNullable || prop.property.model.isEffectivelyNullable;
      final isFieldNullable = isNullable || prop.property.isWriteOnly;
      final model = prop.property.model;
      final resolvedModel = model.resolved;

      if (resolvedModel is AnyModel) {
        propertyAssignments.addAll([
          Code('if (this.$name != null) {'),
          _scalarPropertyAssignment(
            propertyName,
            refer(
              'encodeUnknownFlatScalar',
              'package:tonik_util/tonik_util.dart',
            ).call(
              [refer('this').property(name).nullChecked],
              {'context': specLiteralString('$className.$propertyName')},
            ),
          ),
          const Code('}'),
        ]);
        continue;
      }

      if (resolvedModel is NeverModel) {
        if (!isRequired) continue;
        propertyAssignments.add(
          generateEncodingExceptionExpression(
            'Cannot encode NeverModel property $propertyName: '
            'this type does not permit any value',
            raw: true,
          ).statement,
        );
        continue;
      }

      if (model.encodingShape == .simple) {
        propertyAssignments.addAll(
          _buildScalarPropertyAssignment(
            name: name,
            propertyName: propertyName,
            isRequired: isRequired,
            isNullable: isNullable,
            isFieldNullable: isFieldNullable,
            model: model,
          ),
        );
      } else {
        propertyAssignments.addAll(
          _buildComposedPropertyAssignment(
            name: name,
            propertyName: propertyName,
            isRequired: isRequired,
            isNullable: isNullable,
            isFieldNullable: isFieldNullable,
          ),
        );
      }
    }

    final methodBody = [
      const Code(r'final _$result = '),
      buildEmptyMapStringPropertyValue().statement,
      ...propertyAssignments,
      ..._buildMapFieldsParameterLoops(model),
      const Code(r'return _$result;'),
    ];

    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = 'parameterProperties'
        ..returns = buildMapStringPropertyValueType()
        ..optionalParameters.addAll(_buildParameterPropertiesParameters())
        ..body = Block.of(methodBody),
    );
  }

  Constructor _buildFromFormConstructor(
    String className,
    ObjectDeclaration model,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    // Schema-level writeOnly: decoding is never valid.
    if (model.isWriteOnly) {
      return Constructor(
        (b) => b
          ..factory = true
          ..name = 'fromForm'
          ..requiredParameters.add(
            Parameter(
              (b) => b
                ..name = 'value'
                ..type = refer('String?', 'dart:core'),
            ),
          )
          ..optionalParameters.add(
            buildBoolParameter('explode', required: true),
          )
          ..lambda = true
          ..body = generateFormDecodingExceptionExpression(
            '$className is write-only and cannot be decoded.',
            raw: true,
          ).code,
      );
    }

    final readProperties = model.properties
        .where((p) => !p.isWriteOnly)
        .toList();
    final allProperties = normalizeProperties(model.properties.toList());
    final normalizedProperties = allProperties
        .where((p) => !p.property.isWriteOnly)
        .toList();
    final writeOnlyRequiredNames = allProperties
        .where((p) => p.property.isWriteOnly && p.property.isRequired)
        .map((p) => p.normalizedName)
        .toList();

    final canBeFormEncoded = readProperties.every((property) {
      final propertyModel = property.model.resolved;
      final shape = propertyModel.encodingShape;

      if (shape == .simple || shape == .mixed) {
        return true;
      }

      if (propertyModel is ListModel && propertyModel.hasSimpleContent) {
        return true;
      }

      return propertyModel is TupleModel &&
          formDecodingPureThrowMessage(propertyModel) == null;
    });

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromForm'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'value'
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.add(buildBoolParameter('explode', required: true))
        ..body = _buildFromFormBody(
          className,
          normalizedProperties,
          canBeFormEncoded,
          model.properties.isNotEmpty,
          allProperties,
          writeOnlyRequiredNames,
          model,
          defaultsByName,
        ),
    );
  }

  Block _buildFromFormBody(
    String className,
    List<({String normalizedName, Property property})> properties,
    bool canBeFormEncoded,
    bool hasAnyProperties,
    List<({String normalizedName, Property property})> allProperties,
    List<String> writeOnlyRequiredNames,
    ObjectDeclaration classModel,
    Map<String, DefaultBinding> defaultsByName,
  ) {
    if (properties.isEmpty &&
        classModel.patternProperties.isEmpty &&
        activeApPolicy(classModel.additionalPropertiesPolicy) == null) {
      if (hasAnyProperties) {
        final constructorArgs = <String, Expression>{
          for (final prop in allProperties) prop.normalizedName: literalNull,
        };

        return Block.of([
          refer(className).call([], constructorArgs).returned.statement,
        ]);
      }
      return Block.of([Code('return $className();')]);
    }

    if (!canBeFormEncoded) {
      return Block.of([
        generateFormDecodingExceptionExpression(
          'Form encoding not supported for $className: contains complex types',
          raw: true,
        ).statement,
      ]);
    }

    final constructorArgs = <String, Expression>{};
    for (final prop in properties) {
      final normalizedName = prop.normalizedName;
      final propertyName = prop.property.name;
      final modelType = prop.property.model;
      final defaulted = defaultsByName[normalizedName];
      final isRequired = prop.property.isRequired && !prop.property.isWriteOnly;
      final isNullable =
          prop.property.isNullable ||
          modelType.isEffectivelyNullable ||
          modelType.resolved is AnyModel;
      final decodeIsRequired = defaulted != null
          ? !isNullable
          : isRequired && !isNullable;

      var expr = buildFromFormValueExpression(
        refer('_\$values[${specLiteralStringCode(propertyName)}]'),
        model: modelType,
        isRequired: decodeIsRequired,
        nameManager: nameManager,
        package: package,
        contextClass: className,
        contextProperty: propertyName,
        explode: refer('explode'),
        useImmutableCollections: useImmutableCollections,
      ).expression;

      if (defaulted != null) {
        expr = _defaultIfAbsent(
          decoded: expr,
          key: propertyName,
          defaulted: defaulted,
        );
      }

      constructorArgs[normalizedName] = expr;
    }

    for (final name in writeOnlyRequiredNames) {
      constructorArgs.putIfAbsent(name, () => literalNull);
    }

    final expectedKeys = properties.map((p) => p.property.name).toSet();
    final listKeys = properties
        .where((p) => isArrayModel(p.property.model))
        .map((p) => p.property.name)
        .toSet();

    final hasMapFields =
        classModel.patternProperties.isNotEmpty ||
        activeApPolicy(classModel.additionalPropertiesPolicy) != null;
    final decodeObjectArgs = <String, Expression>{
      'explode': refer('explode'),
      'explodeSeparator': literalString('&'),
      'expectedKeys': literalSet(expectedKeys.map(specLiteralString)),
      'listKeys': literalSet(listKeys.map(specLiteralString)),
      'context': specLiteralString(className),
    };
    if (hasMapFields) {
      decodeObjectArgs['captureAdditionalKeys'] = literalTrue;
    }

    final codes = <Code>[
      if (hasMapFields || properties.any((p) => _isDecoded(p, defaultsByName)))
        declareFinal(r'_$values')
            .assign(
              refer('value')
                  .property('decodeObject')
                  .call([], decodeObjectArgs),
            )
            .statement,
    ];

    if (hasMapFields) {
      final captured = _captureFlatMapFields(
        className,
        classModel,
        allProperties,
        format: FlatWireFormat.form,
      );
      codes.addAll(captured.codes);
      constructorArgs.addAll(captured.constructorArgs);
    }

    codes.add(refer(className).call([], constructorArgs).returned.statement);

    return Block.of(codes);
  }
}

bool _toJsonCanReturnNull(Model model, Set<Model> visited) {
  if (!visited.add(model)) return false;
  bool memberCanBeNull(Model member) =>
      member.isEffectivelyNullable || _toJsonCanReturnNull(member, visited);
  return switch (model) {
    AnyOfModel() || AnyModel() => true,
    AliasModel(:final model) => _toJsonCanReturnNull(model, visited),
    OneOfModel(:final models) => models.any((m) => memberCanBeNull(m.model)),
    AllOfModel(:final models) => models.any(memberCanBeNull),
    _ => false,
  };
}
