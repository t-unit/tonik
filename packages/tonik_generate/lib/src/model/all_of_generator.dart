import 'package:code_builder/code_builder.dart';
import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/name_utils.dart';
import 'package:tonik_generate/src/util/additional_properties_builders.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/composite_guard_builders.dart';
import 'package:tonik_generate/src/util/composite_library_builder.dart';
import 'package:tonik_generate/src/util/copy_with_method_generator.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/known_keys_collector.dart';
import 'package:tonik_generate/src/util/parameter_value_expression_builder.dart';
import 'package:tonik_generate/src/util/recursion_detector.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart';

/// A generator for creating Dart classes from allOf model definitions.
@immutable
class const AllOfGenerator({
  required final NameManager nameManager,
  required final String package,
  required final StableModelSorter stableModelSorter,
  final bool useImmutableCollections = false,
}) {
  ({String code, String filename}) generate(AllOfModel model) =>
      generateCompositeLibrary(
        model: model,
        isNullable: model.isNullable,
        nameManager: nameManager,
        generateClasses: (actualClassName) =>
            generateClasses(model, actualClassName),
      );

  @visibleForTesting
  List<Spec> generateClasses(AllOfModel model, [String? className]) {
    final actualClassName = className ?? nameManager.modelName(model);
    final models = model.models;

    final pseudoProperties = models.map((m) {
      final typeRef = typeReference(
        m,
        nameManager,
        package,
        useImmutableCollections: useImmutableCollections,
      );
      final isNullable = m.isEffectivelyNullable;
      return Property(
        name: typeRef.symbol,
        model: m,
        isRequired: !isNullable,
        isNullable: isNullable,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
    }).toList();

    final normalizedProperties = _normalizeModelProperties(pseudoProperties);

    final copyWithGetter = _buildCopyWith(
      actualClassName,
      normalizedProperties,
      model,
    );

    return [generateClass(model, copyWithGetter, actualClassName)];
  }

  @visibleForTesting
  Class generateClass(
    AllOfModel model, [
    Method? copyWithGetter,
    String? className,
  ]) {
    final publicClassName = nameManager.modelName(model);

    // Nullable public aliases need a Raw-prefixed concrete class.
    final actualClassName =
        className ??
        (model.isNullable ? nameManager.rawModelName(model) : publicClassName);

    final models = model.models;

    final pseudoProperties = models.map((m) {
      final typeRef = typeReference(
        m,
        nameManager,
        package,
        useImmutableCollections: useImmutableCollections,
      );
      final isNullable = m.isEffectivelyNullable;
      return Property(
        name: typeRef.symbol,
        model: m,
        isRequired: !isNullable,
        isNullable: isNullable,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
    }).toList();

    final normalizedProperties = _normalizeModelProperties(pseudoProperties);
    final semanticProperties = _semanticProperties(normalizedProperties);
    final properties = _buildPropertiesFromNormalized(normalizedProperties);
    final tuples = deepEqualityTuples(
      models,
      useImmutableCollections: useImmutableCollections,
    );

    final effectiveCopyWithGetter =
        copyWithGetter ??
        _buildCopyWith(actualClassName, normalizedProperties, model);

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
        ..constructors.add(
          _buildDefaultConstructor(
            actualClassName,
            normalizedProperties,
            model,
          ),
        )
        ..constructors.addAll([
          if (model.isWriteOnly)
            buildWriteOnlyFromSimpleConstructor(actualClassName)
          else
            _buildFromValueConstructor(
              isForm: false,
              className: actualClassName,
              normalizedProperties: semanticProperties,
              model: model,
            ),
          if (model.isWriteOnly)
            buildWriteOnlyFromFormConstructor(actualClassName)
          else
            _buildFromValueConstructor(
              isForm: true,
              className: actualClassName,
              normalizedProperties: semanticProperties,
              model: model,
            ),
          if (model.isWriteOnly)
            buildWriteOnlyFromJsonConstructor(actualClassName)
          else
            _buildFromJsonConstructor(
              actualClassName,
              semanticProperties,
              model,
            ),
        ])
        ..methods.addAll([
          if (model.isReadOnly)
            buildReadOnlyCurrentEncodingShapeGetter(encodingExceptionBody)
          else
            _buildCurrentEncodingShapeGetter(model, semanticProperties),
          if (model.isReadOnly)
            buildReadOnlyToJsonMethod(encodingExceptionBody)
          else
            _buildToJsonMethod(actualClassName, model, semanticProperties),
          if (model.isReadOnly)
            buildToParameterValueMethod(encodingExceptionBody)
          else
            _buildToParameterValueMethod(actualClassName, semanticProperties),
          generateEqualsMethod(
            className: actualClassName,
            properties: properties,
            tuples: tuples,
          ),
          generateHashCodeMethod(properties: properties, tuples: tuples),
          ?effectiveCopyWithGetter,
        ])
        ..fields.addAll(_buildFields(normalizedProperties, model));
    });
  }

  List<({String normalizedName, Property property})> _normalizeModelProperties(
    List<Property> properties,
  ) {
    final normalized = properties
        .map(
          (prop) => (
            normalizedName: normalizeSingle(prop.name, preserveNumbers: true),
            originalValue: prop,
          ),
        )
        .toList();

    final unique = ensureUniqueness(normalized);

    return unique
        .map(
          (item) => (
            normalizedName: item.normalizedName,
            property: item.originalValue,
          ),
        )
        .toList();
  }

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

  /// Whether [model] has a map that can also hold the keys of other members.
  bool _holdsForeignKeys(Model model) =>
      collectKnownPatterns(model).isNotEmpty || _keepsUnknownKeys(model);

  bool _keepsUnknownKeys(Model model) => switch (model.resolved) {
    ClassModel(:final additionalPropertiesPolicy) =>
      activeApPolicy(additionalPropertiesPolicy) != null,
    AllOfModel(:final models) => models.any(_keepsUnknownKeys),
    _ => false,
  };

  /// The properties of other [members] that a map of [member] also holds.
  ///
  /// They are sent from their own member. Otherwise a property that was cleared
  /// or is read-only would still be sent from that map.
  ///
  /// `nullable` has the keys by the name of their nullable member. Without that
  /// member, only the map has them.
  ({Set<String> always, Map<String, Set<String>> nullable}) _foreignKeys(
    ({String normalizedName, Property property}) member,
    List<({String normalizedName, Property property})> members,
  ) {
    final model = member.property.model;
    final patterns = [
      for (final property in collectKnownPatterns(model))
        RegExp(property.pattern, unicode: property.isUnicode),
    ];
    final keepsUnknownKeys = _keepsUnknownKeys(model);
    final ownKeys = collectKnownKeys(model);
    final always = <String>{};
    final nullable = <String, Set<String>>{};
    for (final other in members) {
      if (other == member) continue;
      final keys = collectCertainKeys(other.property.model).where(
        (key) =>
            !ownKeys.contains(key) &&
            (keepsUnknownKeys ||
                patterns.any((pattern) => pattern.hasMatch(key))),
      );
      if (keys.isEmpty) continue;
      if (other.property.model.isEffectivelyNullable) {
        nullable[other.normalizedName] = keys.toSet();
      } else {
        always.addAll(keys);
      }
    }
    return (always: always, nullable: nullable);
  }

  Expression _constKeySet(Set<String> keys) =>
      literalConstSet({for (final key in keys) specLiteralString(key)});

  /// Sorts the members so that a property is always sent from its own member.
  ///
  /// In parameters the last value wins, so maps with foreign keys go first.
  /// `mergeAdditionalJson` needs the other members first instead.
  List<({String normalizedName, Property property})> _inMergeOrder(
    List<({String normalizedName, Property property})> properties, {
    required bool mapsFirst,
  }) {
    final maps = properties.where((p) => _holdsForeignKeys(p.property.model));
    final others = properties.whereNot(maps.contains);
    return mapsFirst ? [...maps, ...others] : [...others, ...maps];
  }

  /// Recursive maps are encoded by a local function that returns `Object?`.
  bool _encodesToTypedMap(Model model) {
    final resolved = model.resolved;
    return resolved is MapModel && !isRecursive(resolved);
  }

  bool _canEncodeToArray(Model model) => switch (model.resolved) {
    ListModel() || TupleModel() => true,
    OneOfModel(:final models) || AnyOfModel(:final models) => models.any(
      (member) => _canEncodeToArray(member.model),
    ),
    AllOfModel(:final models) => models.any(_canEncodeToArray),
    _ => false,
  };

  Code _mergeMemberJson(
    Expression json,
    ({String normalizedName, Property property}) member,
    List<({String normalizedName, Property property})> members,
  ) {
    if (!_holdsForeignKeys(member.property.model)) {
      return refer(
        'mergeJsonObject',
        'package:tonik_util/tonik_util.dart',
      ).call([refer(r'_$map'), json]).statement;
    }
    final (:always, :nullable) = _foreignKeys(member, members);
    return refer('mergeAdditionalJson', 'package:tonik_util/tonik_util.dart')
        .call(
          [refer(r'_$map'), json],
          {
            'memberKeys': nullable.isEmpty
                ? _constKeySet(always)
                : literalSet({
                    for (final key in always) specLiteralString(key),
                    for (final MapEntry(key: name, value: keys)
                        in nullable.entries)
                      CodeExpression(
                        Block.of([
                          Code('if (this.$name != null) ...'),
                          _constKeySet(keys).code,
                        ]),
                      ),
                  }),
          },
        )
        .statement;
  }

  List<Field> _buildFields(
    List<({String normalizedName, Property property})> normalizedProperties,
    AllOfModel model,
  ) => normalizedProperties.map((normalized) {
    final typeRef = typeReference(
      normalized.property.model,
      nameManager,
      package,
      isNullableOverride: model.isReadOnly,
      useImmutableCollections: useImmutableCollections,
    );
    return Field(
      (b) => b
        ..name = normalized.normalizedName
        ..modifier = FieldModifier.final$
        ..type = typeRef,
    );
  }).toList();

  List<({String normalizedName, bool hasCollectionValue})>
  _buildPropertiesFromNormalized(
    List<({String normalizedName, Property property})> normalizedProperties,
  ) => normalizedProperties
      .map(
        (normalized) => (
          normalizedName: normalized.normalizedName,
          hasCollectionValue: usesDeepCollectionEquality(
            normalized.property.model,
            useImmutableCollections: useImmutableCollections,
          ),
        ),
      )
      .toList();

  Constructor _buildDefaultConstructor(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
    AllOfModel model,
  ) => Constructor((b) {
    b
      ..constant = true
      ..initializers.add(Code('super(${specLiteralStringCode(className)})'))
      ..optionalParameters.addAll(
        normalizedProperties.map(
          (normalized) => Parameter(
            (b) => b
              ..name = normalized.normalizedName
              ..named = true
              ..required = !model.isReadOnly
              ..toThis = true,
          ),
        ),
      );
  });

  Constructor _buildFromJsonConstructor(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
    AllOfModel model,
  ) {
    final helperContext = InlineHelperContext(nameManager: nameManager);

    final fromJsonParams = <Expression>[];
    final fieldNames = <String>[];
    final inlineHelpers = <InlineHelper>[];
    // The switch of a tuple promotes `json` to a list for all later members.
    var isJsonList = false;
    for (final normalized in normalizedProperties) {
      fieldNames.add(normalized.normalizedName);
      final memberModel = normalized.property.model;
      final built = buildFromJsonValueExpression(
        'json',
        model: memberModel,
        nameManager: nameManager,
        package: package,
        helperContext: helperContext,
        contextClass: className,
        useImmutableCollections: useImmutableCollections,
        receiverOverride: isJsonList ? refer('json') : null,
      );
      inlineHelpers.addAll(built.inlineFunctions);
      fromJsonParams.add(built.unsafeRawBody);

      final resolved = memberModel.resolved;
      // A recursive tuple is decoded in a helper, which promotes nothing.
      isJsonList |=
          resolved is TupleModel &&
          !memberModel.isEffectivelyNullable &&
          !isRecursive(resolved);
    }

    final returnStatement = refer(className)
        .call(
          [],
          Map.fromEntries(
            List.generate(
              fromJsonParams.length,
              (i) => MapEntry(fieldNames[i], fromJsonParams[i]),
            ),
          ),
        )
        .returned
        .statement;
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
        ..body = Block.of([
          ...spliceInlineHelpers(inlineHelpers),
          returnStatement,
        ]),
    );
  }

  Method _buildCurrentEncodingShapeGetter(
    AllOfModel model,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final encodingShapeType = refer(
      'EncodingShape',
      'package:tonik_util/tonik_util.dart',
    );

    // Mixed nested models require runtime shape selection.
    final hasDynamicModels = normalizedProperties.any(
      (prop) => prop.property.model.encodingShape == EncodingShape.mixed,
    );

    if (hasDynamicModels) {
      final bodyCode = <Code>[
        const Code(r'final _$shapes = <'),
        encodingShapeType.code,
        const Code('>{};'),
      ];

      for (final prop in normalizedProperties) {
        final isFieldNullable =
            prop.property.isNullable ||
            !prop.property.isRequired ||
            prop.property.model.isEffectivelyNullable;
        final field = refer('this').property(prop.normalizedName);
        final memberModel = prop.property.model.resolved;
        final shape = switch (memberModel) {
          ListModel() ||
          MapModel() ||
          TupleModel() => encodingShapeType.property('complex'),
          _ when memberModel.encodingShape == EncodingShape.simple =>
            encodingShapeType.property('simple'),
          _ => (isFieldNullable ? field.nullChecked : field).property(
            'currentEncodingShape',
          ),
        };
        final addShape = refer(r'_$shapes')
            .property('add')
            .call([shape])
            .statement;
        if (isFieldNullable) {
          bodyCode.addAll([
            Code('if (this.${prop.normalizedName} != null) {'),
            addShape,
            const Code('}'),
          ]);
        } else {
          bodyCode.add(addShape);
        }
      }

      final hasNullableModels = normalizedProperties.any(
        (prop) =>
            prop.property.isNullable ||
            !prop.property.isRequired ||
            prop.property.model.isEffectivelyNullable,
      );
      if (hasNullableModels) {
        bodyCode.addAll([
          const Code(r'if (_$shapes.isEmpty) return '),
          encodingShapeType.property('complex').code,
          const Code(';'),
        ]);
      }
      bodyCode.addAll([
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
          ..body = Block.of(bodyCode),
      );
    }

    // Static shapes can be emitted as a constant getter.
    final shapeRef = switch (model.encodingShape) {
      EncodingShape.simple => encodingShapeType.property('simple'),
      EncodingShape.complex => encodingShapeType.property('complex'),
      EncodingShape.mixed => encodingShapeType.property('mixed'),
    };

    return Method(
      (b) => b
        ..name = 'currentEncodingShape'
        ..type = MethodType.getter
        ..returns = encodingShapeType
        ..lambda = true
        ..body = shapeRef.code,
    );
  }

  Method _buildToJsonMethod(
    String className,
    AllOfModel model,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final inlineHelpers = <InlineHelper>[];

    // Arrays need to be rejected before object-style allOf merging.
    bool isJsonArray(({String normalizedName, Property property}) prop) {
      final resolved = prop.property.model.resolved;
      return resolved is ListModel || resolved is TupleModel;
    }

    final hasListProperties = normalizedProperties.any(isJsonArray);
    final allListProperties =
        hasListProperties && normalizedProperties.every(isJsonArray);

    // JSON cannot merge array and object allOf branches safely.
    if (hasListProperties &&
        !normalizedProperties.every(
          (prop) => _canEncodeToArray(prop.property.model),
        )) {
      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..returns = refer('Object?', 'dart:core')
          ..name = 'toJson'
          ..lambda = true
          ..body = generateEncodingExceptionExpression(
            'Cannot encode $className to JSON: allOf mixing arrays '
            'with other types is not supported',
            raw: true,
          ).code,
      );
    }

    // If all properties are lists, handle like simple encoding
    if (allListProperties) {
      final jsonParts = <Code>[
        declareFinal(r'_$values')
            .assign(literalList([], refer('Object?', 'dart:core')))
            .statement,
      ];

      for (final normalized in normalizedProperties) {
        final fieldName = normalized.normalizedName;
        final fieldNameJson = '_\$${fieldName}Json';
        final built = buildToJsonPropertyExpression(
          refer('this').property(fieldName),
          normalized.property,
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          contextClass: className,
          contextProperty: normalized.property.name,
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(built.inlineFunctions);

        jsonParts.addAll([
          Code('final $fieldNameJson = '),
          built.unsafeRawBody.code,
          const Code(';'),
          refer(r'_$values')
              .property('add')
              .call([refer(fieldNameJson)])
              .statement,
        ]);
      }

      jsonParts.addAll([
        const Code('const deepEquals = '),
        refer(
          'DeepCollectionEquality',
          'package:collection/collection.dart',
        ).newInstance([]).code,
        const Code(';'),
        const Code('for (var i = 1; i < '),
        refer(r'_$values').property('length').code,
        const Code('; i++) {'),
        const Code('if (!'),
        refer('deepEquals').property('equals').call([
          refer(r'_$values').index(literalNum(0)),
          refer(r'_$values').index(refer('i')),
        ]).code,
        const Code(') {'),
        generateEncodingExceptionExpression(
          'Inconsistent allOf JSON encoding: all arrays must encode to '
          'the same result',
        ).statement,
        const Code('}'),
        const Code('}'),
        const Code('return '),
        refer(r'_$values').property('first').code,
        const Code(';'),
      ]);

      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..returns = refer('Object?', 'dart:core')
          ..name = 'toJson'
          ..lambda = false
          ..body = Block.of([
            ...spliceInlineHelpers(inlineHelpers),
            ...jsonParts,
          ]),
      );
    }

    // Unions of arrays have a complex shape but do not encode to a map.
    final hasDynamicModels = normalizedProperties.any(
      (prop) =>
          prop.property.model.encodingShape == EncodingShape.mixed ||
          _canEncodeToArray(prop.property.model),
    );

    if (hasDynamicModels) {
      // Runtime shape checks keep mixed allOf from using simple encoders.
      final encodingShapeType = refer(
        'EncodingShape',
        'package:tonik_util/tonik_util.dart',
      );

      final bodyCode = <Code>[
        const Code('if (this.currentEncodingShape == '),
        encodingShapeType.property('mixed').code,
        const Code(') {'),
        generateEncodingExceptionExpression(
          'Cannot encode $className: mixing simple values (primitives/enums) and complex types is not supported',
          raw: true,
        ).statement,
        const Code('}'),
        const Code(r'final _$map = '),
        buildEmptyMapStringObject().statement,
        declareFinal(r'_$values')
            .assign(literalList([], refer('Object?', 'dart:core')))
            .statement,
        const Code(r'var _$hasMap = false;'),
      ];

      final mapType = buildMapStringObjectType();
      for (final normalized in _inMergeOrder(
        normalizedProperties,
        mapsFirst: false,
      )) {
        final fieldName = normalized.normalizedName;
        final fieldNameJson = '_\$${fieldName}Json';
        final isNullable = normalized.property.model.isEffectivelyNullable;

        if (isNullable) {
          bodyCode.add(Code('if (this.$fieldName != null) {'));
        }

        final toJsonBuilt = buildToJsonPropertyExpression(
          refer('this').property(fieldName),
          normalized.property,
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          contextClass: className,
          contextProperty: normalized.property.name,
          forceNonNullReceiver: isNullable,
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(toJsonBuilt.inlineFunctions);

        if (_encodesToTypedMap(normalized.property.model)) {
          bodyCode.addAll([
            Code('final $fieldNameJson = '),
            toJsonBuilt.unsafeRawBody.code,
            const Code(';'),
            const Code(r'_$hasMap = true;'),
            refer('mergeJsonObject', 'package:tonik_util/tonik_util.dart').code,
            const Code(r'(_$map, '),
            refer(fieldNameJson).code,
            const Code(');'),
          ]);
        } else if (isJsonArray(normalized) ||
            normalized.property.model.encodingShape == EncodingShape.simple) {
          bodyCode.addAll([
            Code('final $fieldNameJson = '),
            toJsonBuilt.unsafeRawBody.code,
            const Code(';'),
            refer(r'_$values')
                .property('add')
                .call([refer(fieldNameJson)])
                .statement,
          ]);
        } else {
          bodyCode.addAll([
            Code('final $fieldNameJson = '),
            toJsonBuilt.unsafeRawBody.code,
            const Code(';'),
            const Code('if ('),
            refer(fieldNameJson).code,
            const Code(' is '),
            mapType.code,
            const Code(') {'),
            const Code(r'_$hasMap = true;'),
            _mergeMemberJson(
              refer(fieldNameJson),
              normalized,
              normalizedProperties,
            ),
            const Code('} else {'),
            refer(r'_$values')
                .property('add')
                .call([refer(fieldNameJson)])
                .statement,
            const Code('}'),
          ]);
        }
        if (isNullable) {
          bodyCode.add(const Code('}'));
        }
      }

      bodyCode.addAll([
        const Code(r'if (_$values.isNotEmpty) {'),
        const Code(r'if (_$hasMap) {'),
        generateEncodingExceptionExpression(
          'Cannot encode $className: mixing JSON objects with other values '
          'is not supported',
          raw: true,
        ).statement,
        const Code('}'),
        const Code('const deepEquals = '),
        refer(
          'DeepCollectionEquality',
          'package:collection/collection.dart',
        ).newInstance([]).code,
        const Code(';'),
        const Code(r'for (var i = 1; i < _$values.length; i++) {'),
        const Code(r'if (!deepEquals.equals(_$values.first, _$values[i])) {'),
        generateEncodingExceptionExpression(
          'Inconsistent allOf JSON encoding: all values must encode to '
          'the same result',
          raw: true,
        ).statement,
        const Code('}'),
        const Code('}'),
        const Code(r'return _$values.first;'),
        const Code('}'),
        const Code(r'return _$map;'),
      ]);

      return Method(
        (b) => b
          ..annotations.add(refer('override', 'dart:core'))
          ..returns = refer('Object?', 'dart:core')
          ..name = 'toJson'
          ..lambda = false
          ..body = Block.of([
            ...spliceInlineHelpers(inlineHelpers),
            ...bodyCode,
          ]),
      );
    }

    switch (model.encodingShape) {
      case EncodingShape.mixed:
        return Method(
          (b) => b
            ..annotations.add(refer('override', 'dart:core'))
            ..returns = refer('Object?', 'dart:core')
            ..name = 'toJson'
            ..lambda = true
            ..body = generateEncodingExceptionExpression(
              'Cannot encode $className: mixing simple values (primitives/enums) and complex types is not supported',
              raw: true,
            ).code,
        );

      case EncodingShape.simple:
        final primaryProperty = _semanticProperties(normalizedProperties).first;
        final firstModel = primaryProperty.property.model;
        final firstFieldName = primaryProperty.normalizedName;
        final simpleBuilt = buildToJsonPropertyExpression(
          refer('this').property(firstFieldName),
          Property(
            name: firstFieldName,
            model: firstModel,
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
          nameManager: nameManager,
          package: package,
          helperContext: helperContext,
          contextClass: className,
          contextProperty: firstFieldName,
          useImmutableCollections: useImmutableCollections,
        );
        inlineHelpers.addAll(simpleBuilt.inlineFunctions);

        if (inlineHelpers.isEmpty) {
          return Method(
            (b) => b
              ..annotations.add(refer('override', 'dart:core'))
              ..returns = refer('Object?', 'dart:core')
              ..name = 'toJson'
              ..lambda = true
              ..body = simpleBuilt.unsafeRawBody.code,
          );
        }
        return Method(
          (b) => b
            ..annotations.add(refer('override', 'dart:core'))
            ..returns = refer('Object?', 'dart:core')
            ..name = 'toJson'
            ..lambda = false
            ..body = Block.of([
              ...spliceInlineHelpers(inlineHelpers),
              const Code('return '),
              simpleBuilt.unsafeRawBody.code,
              const Code(';'),
            ]),
        );

      case EncodingShape.complex:
        // Lists are handled earlier, so this is only for non-list complex types
        final mapType = buildMapStringObjectType();
        final mapParts = <Code>[
          const Code(r'final _$map = '),
          buildEmptyMapStringObject().statement,
        ];

        for (final normalized in _inMergeOrder(
          normalizedProperties,
          mapsFirst: false,
        )) {
          final fieldName = normalized.normalizedName;
          final fieldNameJson = '_\$${fieldName}Json';
          final isNullable = normalized.property.model.isEffectivelyNullable;

          if (isNullable) {
            mapParts.add(Code('if (this.$fieldName != null) {'));
          }

          final toJsonBuilt = buildToJsonPropertyExpression(
            refer('this').property(fieldName),
            normalized.property,
            nameManager: nameManager,
            package: package,
            helperContext: helperContext,
            contextClass: className,
            contextProperty: normalized.property.name,
            forceNonNullReceiver: isNullable,
            useImmutableCollections: useImmutableCollections,
          );
          inlineHelpers.addAll(toJsonBuilt.inlineFunctions);

          if (_encodesToTypedMap(normalized.property.model)) {
            mapParts.addAll([
              Code('final $fieldNameJson = '),
              toJsonBuilt.unsafeRawBody.code,
              const Code(';'),
              refer(
                'mergeJsonObject',
                'package:tonik_util/tonik_util.dart',
              ).code,
              const Code(r'(_$map, '),
              refer(fieldNameJson).code,
              const Code(');'),
            ]);
          } else {
            mapParts.addAll([
              Code('final $fieldNameJson = '),
              toJsonBuilt.unsafeRawBody.code,
              const Code(';'),
              const Code('if ('),
              refer(fieldNameJson).code,
              const Code(' is! '),
              mapType.code,
              const Code(') {'),
              generateEncodingExceptionExpression(
                'Expected '
                '${fieldName.replaceAll(r'$', r'\$')}.toJson() to '
                'return Map<String, Object?>, '
                'got \${$fieldNameJson.runtimeType}',
              ).statement,
              const Code('}'),
              _mergeMemberJson(
                refer(fieldNameJson),
                normalized,
                normalizedProperties,
              ),
            ]);
          }
          if (isNullable) {
            mapParts.add(const Code('}'));
          }
        }

        mapParts.add(const Code(r'return _$map;'));

        return Method(
          (b) => b
            ..annotations.add(refer('override', 'dart:core'))
            ..returns = refer('Object?', 'dart:core')
            ..name = 'toJson'
            ..lambda = false
            ..body = Block.of([
              ...spliceInlineHelpers(inlineHelpers),
              ...mapParts,
            ]),
        );
    }
  }

  /// Builds a fromSimple or fromForm factory constructor for allOf.
  Constructor _buildFromValueConstructor({
    required bool isForm,
    required String className,
    required List<({String normalizedName, Property property})>
    normalizedProperties,
    required AllOfModel model,
  }) {
    final constructorName = isForm ? 'fromForm' : 'fromSimple';

    if (normalizedProperties.isEmpty) {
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
          ..body = Code('return $className();'),
      );
    }

    final constructorArgs = <String, Expression>{};

    for (final normalized in normalizedProperties) {
      final name = normalized.normalizedName;
      final modelType = normalized.property.model;

      final expression = isForm
          ? buildFromFormValueExpression(
              refer('value'),
              model: modelType,
              isRequired: !normalized.property.isNullable,
              nameManager: nameManager,
              package: package,
              contextClass: className,
              contextProperty: name,
              explode: refer('explode'),
              useImmutableCollections: useImmutableCollections,
            )
          : buildSimpleValueExpression(
              refer('value'),
              model: modelType,
              isRequired: !normalized.property.isNullable,
              nameManager: nameManager,
              package: package,
              contextClass: className,
              contextProperty: name,
              explode: refer('explode'),
              isHeader: refer('isHeader'),
              useImmutableCollections: useImmutableCollections,
            );

      constructorArgs[name] = expression.expression;
    }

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
        ..body = refer(className).call([], constructorArgs).returned.statement,
    );
  }

  Method _buildToParameterValueMethod(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
  ) {
    if (normalizedProperties.isEmpty) {
      return buildToParameterValueMethod(literalNull.code);
    }

    final members = <Expression>[];
    for (final member in _inMergeOrder(normalizedProperties, mapsFirst: true)) {
      final memberModel = member.property.model;
      final isNullable = memberModel.isEffectivelyNullable;
      final receiver = isNullable
          ? refer('value')
          : refer('this').property(member.normalizedName);
      final (:always, :nullable) = _foreignKeys(member, normalizedProperties);
      final value = always.isEmpty && nullable.isEmpty
          ? buildParameterValueExpression(
              receiver,
              memberModel,
              context: className,
              useImmutableCollections: useImmutableCollections,
            )
          : objectParameterValue(
              nullable.entries.fold(
                always.fold(
                  receiver.property('parameterProperties').call([], {
                    'allowEmpty': refer('allowEmpty'),
                  }),
                  (properties, key) => properties.cascade('remove').call([
                    specLiteralString(key),
                  ]),
                ),
                (properties, entry) => properties.cascade('removeWhere').call([
                  CodeExpression(
                    Block.of([
                      Code('(key, _) => this.${entry.key} != null && '),
                      _constKeySet(entry.value)
                          .property('contains')
                          .call([refer('key')])
                          .code,
                    ]),
                  ),
                ]),
              ),
            );
      if (value == null) {
        final unsupported = buildUnsupportedParameterValueExpression(
          memberModel,
          className: className,
        );
        if (!isNullable) return buildToParameterValueMethod(unsupported.code);
        members.add(
          CodeExpression(
            Block.of([
              Code('if (this.${member.normalizedName} != null) '),
              unsupported.code,
            ]),
          ),
        );
        continue;
      }
      members.add(
        isNullable
            ? CodeExpression(
                Block.of([
                  Code('if (this.${member.normalizedName} case final value?) '),
                  value.code,
                ]),
              )
            : value,
      );
    }

    final merged = refer(
      'mergeAllOfValues',
      'package:tonik_util/tonik_util.dart',
    ).call([literalList(members)], {'typeName': specLiteralString(className)});
    final models = normalizedProperties.map((p) => p.property.model);
    if (!models.every((model) => model.isEffectivelyNullable)) {
      return buildToParameterValueMethod(merged.code);
    }

    final canBeObject = models.any(
      (model) => switch (model.resolved) {
        ListModel() || TupleModel() => false,
        final resolved => resolved.encodingShape != EncodingShape.simple,
      },
    );
    return buildToParameterValueMethod(
      merged
          .ifNullThen(
            canBeObject
                ? objectParameterValue(literalMap({}))
                : generateEncodingExceptionExpression(
                    'Cannot encode $className: all properties are null',
                    raw: true,
                  ).parenthesized,
          )
          .code,
    );
  }

  Method? _buildCopyWith(
    String className,
    List<({String normalizedName, Property property})> normalizedProperties,
    AllOfModel model,
  ) {
    final copyWithProps = normalizedProperties.map((normalized) {
      final typeRef = typeReference(
        normalized.property.model,
        nameManager,
        package,
        isNullableOverride:
            normalized.property.isNullable ||
            !normalized.property.isRequired ||
            model.isReadOnly,
        useImmutableCollections: useImmutableCollections,
      );
      final propModel = normalized.property.model;
      final resolvedModel = propModel is AliasModel
          ? propModel.resolved
          : propModel;
      return (
        normalizedName: normalized.normalizedName,
        typeRef: typeRef,
        isNullable:
            (typeRef.isNullable ?? false) ||
            propModel.isEffectivelyNullable ||
            resolvedModel is AnyModel,
        // Skip cast for AnyModel since its typedef is Object?
        skipCast: resolvedModel is AnyModel,
      );
    }).toList();

    return generateCopyWith(className: className, properties: copyWithProps);
  }
}
