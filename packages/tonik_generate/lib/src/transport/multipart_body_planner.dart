import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/multipart_header_plan.dart';
import 'package:tonik_generate/src/transport/operation_request_plan.dart';
import 'package:tonik_generate/src/util/additional_properties_builders.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_value_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/flat_value_codec_plan.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/map_property_value_expression_builder.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/text_encoding_expression.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/to_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/tuple_expression_builder.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart' show EncodingShape;

/// Resolves serialization before native multipart containers are constructed.
class const MultipartBodyPlanner({
  required final TransportBackend backend,
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  bool get _dio => backend == TransportBackend.dio;

  MultipartBodyPlan plan(
    MultipartRequestContent content, {
    required String bodyAccessor,
    required bool isRequired,
    List<MultipartHeaderParamInfo>? headerParameters,
    MultipartPropertyNormalizationResult? normalization,
  }) {
    normalization ??= normalizeMultipartProperties(
      content,
      nameManager: nameManager,
      package: package,
    );
    final parameters =
        (headerParameters ??
                extractMultipartHeaderParamInfo(
                  content,
                  nameManager: nameManager,
                  package: package,
                  normalization: normalization,
                ))
            .where((parameter) => identical(parameter.content, content))
            .toList();
    final emissions = <MultipartEmission>[];
    final mergeHelpers = <MultipartMergeHelper>{};
    if (normalization.runtimeEncodingError case final runtimeEncodingError?) {
      return MultipartBodyPlan(
        value: refer(bodyAccessor),
        rawContentType: content.rawContentType,
        isRequired: isRequired,
        emissions: const [],
        runtimeEncodingError: runtimeEncodingError,
        readsBody: false,
      );
    }
    final dynamicSources = normalization.dynamicSources;
    final reservedNames =
        dynamicSources.where(_isSent).firstOrNull?.fields.declaredWireNames ??
        const <String>{};
    if (reservedNames.isNotEmpty) {
      emissions.add(
        MultipartCode(
          declareFinal(r'_$multipartReservedNames')
              .assign(
                literalSet(
                  reservedNames.map(specLiteralString),
                  refer('String', 'dart:core'),
                ),
              )
              .statement,
        ),
      );
    }
    final properties = normalization.properties;
    var readsBody = false;
    for (final property in properties) {
      final accesses = [
        for (final path in property.accessPaths)
          _access(refer(bodyAccessor), path),
      ];
      final mergePolicy = property.part.mergePolicy;
      final mergedObjects =
          mergePolicy == MultipartMergePolicy.objects ||
          mergePolicy == MultipartMergePolicy.objectProperties;
      final mergedMaps = mergePolicy == MultipartMergePolicy.maps;
      final mergedLists = mergePolicy == MultipartMergePolicy.lists;
      final mergedObjectProperties =
          mergePolicy == MultipartMergePolicy.objectProperties;
      final isNullable = property.accessPaths.indexed.every(
        (entry) =>
            entry.$2.any((segment) => segment.receiverNullable) ||
            _occurrenceIsNullable(property.part.sources[entry.$1].property),
      );
      final nullable = isNullable || !property.part.isRequired;
      // A merged value is dynamic, so these get their type back.
      final hasMergedType =
          accesses.length > 1 &&
          (property.part.model.resolved is PrimitiveModel ||
              property.part.model.resolved is TupleModel);
      final isNullChecked =
          property.part.isRequired &&
          (hasMergedType ||
              (accesses.length > 1 && (mergedLists || mergedObjectProperties)));
      final guardNullable = nullable && !isNullChecked;
      final mergeIndex = emissions.length;
      MultipartCode? mergeDeclaration;
      MultipartMergeHelper? mergeHelper;
      final Expression accessor;
      if (accesses.length == 1) {
        accessor = accesses.single;
      } else {
        final variable = '_\$${property.normalizedName}MultipartValue';
        mergeHelper = mergedObjectProperties
            ? MultipartMergeHelper.propertyValues
            : mergedLists
            ? MultipartMergeHelper.lists
            : MultipartMergeHelper.dynamicValues;
        final mergeFunction = switch (mergeHelper) {
          MultipartMergeHelper.propertyValues =>
            '_mergeMultipartPropertyValues',
          MultipartMergeHelper.lists => '_mergeMultipartLists',
          MultipartMergeHelper.dynamicValues => '_mergeMultipartValues',
        };
        var mergeExpression = refer(mergeFunction).call(
          [
            literalList([
              for (var i = 0; i < accesses.length; i++)
                if (mergedObjects)
                  _objectMergeValue(
                    accesses[i],
                    nullable: _occurrenceIsNullable(
                      property.part.sources[i].property,
                    ),
                    asProperties: mergedObjectProperties,
                  )
                else if (useImmutableCollections &&
                    (property.part.sources[i].property.model.resolved
                            is ListModel ||
                        property.part.sources[i].property.model.resolved
                            is MapModel))
                  _immutableMergeValue(
                    accesses[i],
                    nullable: _occurrenceIsNullable(
                      property.part.sources[i].property,
                    ),
                  )
                else
                  accesses[i],
            ]),
          ],
          {
            'propertyName': specLiteralString(property.part.wireName),
            if ((mergedObjects && !mergedObjectProperties) || mergedMaps)
              'mergeObjects': literalTrue,
          },
        );
        if (!nullable && (mergedObjectProperties || mergedLists)) {
          mergeExpression = mergeExpression.nullChecked;
        }
        final mergedType = hasMergedType
            ? typeReference(
                property.part.model.resolved,
                nameManager,
                package,
                isNullableOverride: nullable,
              )
            : null;
        mergeDeclaration = MultipartCode(
          declareFinal(
            variable,
            type: mergedType,
          ).assign(mergeExpression).statement,
        );
        accessor = refer(variable);
      }
      if (property.part.isRequired && isNullable) {
        emissions.add(
          MultipartCode(
            Block.of([
              const Code('if ('),
              accessor.code,
              const Code(' == null) { '),
              generateEncodingExceptionExpression(
                'Required multipart property '
                '"${property.part.wireName}" is null.',
                raw: true,
              ).code,
              const Code('; }'),
            ]),
          ),
        );
      }
      if (guardNullable) {
        emissions.add(
          MultipartCode(
            Block.of([
              const Code('if ('),
              accessor.code,
              const Code(' != null) {'),
            ]),
          ),
        );
      }
      final headers = _headers(
        property.part.headers,
        property.normalizedName,
        parameters,
        // Header parameters are also optional when only the body is nullable.
        property.part.isNullable || !property.part.isRequired,
        emissions,
        base64: switch (property.part.model.resolved) {
          Base64Model() => true,
          ListModel(:final content) => content.resolved is Base64Model,
          _ => false,
        },
      );
      final hasNullAwareAccess =
          accesses.length == 1 &&
          property.accessPaths.single.any(
            (segment) => segment.receiverNullable,
          );
      final input = (
        name: property.part.wireName,
        wireName: specLiteralString(property.part.wireName),
        preserveOrder: dynamicSources.isNotEmpty,
        normalizedName: property.normalizedName,
        value: nullable && accesses.length == 1
            ? (hasNullAwareAccess ? accessor.parenthesized : accessor)
                  .nullChecked
            : accessor,
        textEncoding: property.part.textEncoding,
        headers: headers,
        isMergedObject: mergedObjects,
        isMergedMap: mergedMaps,
        isMergedList: mergedLists,
        isMergedObjectProperties: mergedObjectProperties,
      );
      final parts = _part(
        input,
        property.part.model.resolved,
        property.part.serialization,
      );
      // Without a null check, a part that only throws never reads the value.
      final readsValue = nullable || parts.first is! MultipartThrow;
      readsBody = readsBody || readsValue;
      if (mergeDeclaration != null && mergeHelper != null && readsValue) {
        emissions.insert(mergeIndex, mergeDeclaration);
        mergeHelpers.add(mergeHelper);
      }
      for (final emission in parts) {
        if (reservedNames.isNotEmpty && emission is MultipartAppend) {
          emissions.add(
            MultipartCode(
              refer(r'_$multipartReservedNames')
                  .property('add')
                  .call([emission.name])
                  .statement,
            ),
          );
        }
        emissions.add(emission);
      }
      if (guardNullable) emissions.add(const MultipartCode(Code('}')));
    }
    final dynamicParts = _allDynamicParts(
      dynamicSources,
      refer(bodyAccessor),
      content.model,
      checkCollisions: reservedNames.isNotEmpty,
    );
    emissions.addAll(dynamicParts);
    return MultipartBodyPlan(
      value: refer(bodyAccessor),
      rawContentType: content.rawContentType,
      isRequired: isRequired,
      emissions: emissions,
      usesCustomParts:
          !_dio &&
          (parameters.isNotEmpty ||
              emissions.whereType<MultipartAppend>().any(
                (part) => part.headers != null,
              )),
      mergeHelpers: mergeHelpers,
      readsBody: readsBody || dynamicParts.isNotEmpty,
    );
  }

  bool _isReadOnly(MultipartDynamicSource source) =>
      source.fields.pattern?.isReadOnly ?? false;

  bool _isSent(MultipartDynamicSource source) =>
      source.limit == null && !_isReadOnly(source);

  List<MultipartEmission> _allDynamicParts(
    List<MultipartDynamicSource> sources,
    Expression body,
    Model model, {
    required bool checkCollisions,
  }) {
    final patterns = [
      for (final source in sources)
        if (source.fields.pattern case final property?)
          PatternField(
            fieldName: source.accessPath.last.name,
            property: property,
          ),
    ];
    final sentCount = sources.where(_isSent).length;

    return [
      if (sentCount > 0)
        for (final pattern in patterns) MultipartCode(pattern.regexDeclaration),
      for (final source in sources)
        if (source.limit case final error? when !_isReadOnly(source))
          _rejectEntries(source, body, error),
      for (final (index, source) in sources.indexed)
        if (_isSent(source)) ...[
          // Every loop declares the same local variables.
          if (sentCount > 1) const MultipartCode(Code('{')),
          ..._dynamicParts(
            source,
            body,
            keyChecks: [
              ?_dynamicKeyCheck(
                patterns,
                index,
                model,
                checkCollisions: checkCollisions,
              ),
              if (index < patterns.length)
                ..._overlapChecks(
                  sources.take(patterns.length).toList(),
                  patterns,
                  index,
                  body,
                  model,
                ),
            ],
          ),
          if (sentCount > 1) const MultipartCode(Code('}')),
        ],
    ];
  }

  MultipartEmission _rejectEntries(
    MultipartDynamicSource source,
    Expression body,
    String error,
  ) {
    final isNotEmpty = _access(body, source.accessPath).property('isNotEmpty');
    return _throwWhen(
      source.receiverNullable
          ? isNotEmpty.ifNullThen(literalFalse)
          : isNotEmpty,
      error,
    );
  }

  /// Throws for a key that decoding would put into another field.
  MultipartEmission? _dynamicKeyCheck(
    List<PatternField> patterns,
    int index,
    Model model, {
    required bool checkCollisions,
  }) {
    final key = refer(r'_$multipartEntry').property('key');
    final pattern = patterns.elementAtOrNull(index);
    final rejectWhen = [
      if (checkCollisions)
        refer(r'_$multipartReservedNames').property('contains').call([key]),
      if (pattern == null)
        for (final other in patterns) other.matches(key)
      else
        pattern.matches(key).negate(),
    ];
    if (rejectWhen.isEmpty) return null;

    final String message;
    if (patterns.isEmpty) {
      message =
          'Additional property keys must not collide with declared wire '
          'keys or emitted named multipart parts.';
    } else {
      final className = nameManager.modelName(model.resolved);
      message = pattern == null
          ? wrongAdditionalKeyMessage(className)
          : wrongPatternKeyMessage(className, pattern);
    }
    return _throwWhen(rejectWhen.reduce((a, b) => a.or(b)), message);
  }

  /// Handles keys that also match another pattern, so that each key is sent
  /// once.
  List<MultipartEmission> _overlapChecks(
    List<MultipartDynamicSource> sources,
    List<PatternField> patterns,
    int index,
    Expression body,
    Model model,
  ) {
    final key = refer(r'_$multipartEntry').property('key');
    final className = nameManager.modelName(model.resolved);
    final pattern = patterns[index];

    Expression isMissingFrom(MultipartDynamicSource source) {
      final containsKey = _access(
        body,
        source.accessPath,
      ).property('containsKey').call([key]);
      return (source.receiverNullable
              ? containsKey.ifNullThen(literalFalse).parenthesized
              : containsKey)
          .negate();
    }

    return [
      for (final (otherIndex, other) in patterns.indexed)
        if (otherIndex != index && !other.property.isReadOnly)
          _throwWhen(
            other.matches(key).and(isMissingFrom(sources[otherIndex])),
            missingPatternKeyMessage(className, pattern, other),
          ),
      for (final other in patterns)
        if (other.property.isReadOnly) MultipartCode(skipKeyOf(other, key)),
      for (final (otherIndex, other) in patterns.take(index).indexed)
        if (sources[otherIndex].limit == null && !other.property.isReadOnly)
          if (_isObject(pattern.property.model) &&
              _isObject(other.property.model))
            _throwWhen(
              other.matches(key),
              'Objects with the same key in $className.${other.fieldName} and '
              '$className.${pattern.fieldName} cannot be sent as multipart',
            )
          else
            MultipartCode(skipKeyOf(other, key)),
    ];
  }

  MultipartCode _throwWhen(Expression condition, String message) =>
      MultipartCode(
        Block.of([
          const Code('if ('),
          condition.code,
          const Code(') {'),
          generateEncodingExceptionExpression(message, raw: true).statement,
          const Code('}'),
        ]),
      );

  List<MultipartEmission> _dynamicParts(
    MultipartDynamicSource source,
    Expression body, {
    required List<MultipartEmission> keyChecks,
  }) {
    final emissions = <MultipartEmission>[
      MultipartCode(
        declareFinal(r'_$multipartMap')
            .assign(_access(body, source.accessPath))
            .statement,
      ),
      if (source.receiverNullable)
        MultipartCode(
          Block.of([
            const Code(r'if (_$multipartMap == null) {'),
            generateEncodingExceptionExpression(
              'Required multipart body is null.',
              raw: true,
            ).statement,
            const Code('}'),
          ]),
        ),
    ];
    final entry = refer(r'_$multipartEntry');
    final value = refer(r'_$multipartValue');
    final headerCode = <MultipartEmission>[];
    final headers = _headers(
      null,
      'dynamic',
      const [],
      false,
      headerCode,
      base64: switch (source.fields.valueModel.resolved) {
        Base64Model() => true,
        ListModel(:final content) => content.resolved is Base64Model,
        _ => false,
      },
    );
    final part = (
      name: 'dynamic value',
      wireName: entry.property('key'),
      normalizedName: r'_$dynamic',
      preserveOrder: true,
      value: value,
      textEncoding: TextEncoding.utf8,
      headers: headers,
      isMergedObject: false,
      isMergedMap: false,
      isMergedList: false,
      isMergedObjectProperties: false,
    );
    final parts = _part(
      part,
      source.fields.valueModel.resolved,
      source.fields.serialization,
    );
    final readsValue =
        source.fields.isValueNullable || parts.first is! MultipartThrow;
    if (!readsValue && keyChecks.isEmpty) {
      return [
        ...emissions,
        const MultipartCode(Code(r'if (_$multipartMap.isNotEmpty) {')),
        ...parts,
        const MultipartCode(Code('}')),
      ];
    }
    return [
      ...emissions,
      ..._loop(
        r'_$multipartEntry',
        refer(r'_$multipartMap').property('entries'),
        [
          ...keyChecks,
          if (readsValue)
            MultipartCode(
              declareFinal(r'_$multipartValue')
                  .assign(entry.property('value'))
                  .statement,
            ),
          if (source.fields.isValueNullable)
            const MultipartCode(
              Code(r'if (_$multipartValue == null) continue;'),
            ),
          ...headerCode,
          ...parts,
        ],
      ),
    ];
  }

  List<MultipartEmission> _part(
    _Part part,
    Model model,
    PartSerialization serialization,
  ) => switch (serialization) {
    JsonPart(:final contentType) => _jsonPart(part, model, contentType),
    TextPart(:final contentType) => [
      _text(part, _textValue(part, model), contentType),
    ],
    UrlEncodedPart(:final contentType) =>
      model is MapModel
          ? _urlEncodedMap(part, contentType)
          : _urlEncodedObject(part, contentType),
    FilePart(:final contentType) => [_file(part, model, contentType)],
    StyledPart() => _styled(part, model, serialization),
    DeepObjectPart() => _deepObject(part, model),
    RepeatedPart(:final item) => _repeated(part, model, item),
    JoinedPart(:final delimiter) => [
      _itemTextPart(
        part,
        _strings(part, model).property('join').call([literalString(delimiter)]),
        null,
      ),
    ],
    TuplePart() => _tuple(part, model as TupleModel, serialization),
    UnsupportedPart(:final reason) => _error(reason),
  };

  /// A [contentType] of `null` sends no content type.
  MultipartAppend _text(
    _Part part,
    Expression text,
    String? contentType, {
    bool field = false,
    Expression? name,
  }) {
    final encoding = part.textEncoding;
    final plain = _dio && encoding == TextEncoding.utf8;
    return MultipartAppend(
      name: name ?? part.wireName,
      value: plain
          ? text
          : textEncodingExpression(encoding).property('encode').call([text]),
      source: plain
          ? (field && !part.preserveOrder && part.headers == null
                ? MultipartValueSource.field
                : MultipartValueSource.text)
          : MultipartValueSource.bytes,
      contentType: contentType,
      headers: part.headers,
    );
  }

  MultipartAppend _file(_Part part, Model model, String contentType) =>
      model is Base64Model
      ? MultipartAppend(
          name: part.wireName,
          value: refer('ascii', 'dart:convert').property('encode').call([
            part.value.property('toBase64String').call([]),
          ]),
          source: MultipartValueSource.bytes,
          filename: part.value.property('fileName').ifNullThen(part.wireName),
          contentType: contentType,
          headers: part.headers,
        )
      : MultipartAppend(
          name: part.wireName,
          value: part.value,
          source: MultipartValueSource.file,
          filename: part.wireName,
          contentType: contentType,
          headers: part.headers,
        );

  List<MultipartEmission> _repeated(
    _Part part,
    Model model,
    PartSerialization item,
  ) {
    if (model is! ListModel) {
      return _loop('item', _strings(part, model), [
        _itemTextPart(part, refer('item'), null),
      ]);
    }
    return _listItems(
      part,
      model,
      _item(
        _with(part, value: refer('item')),
        model.content.resolved,
        item,
        isNullable: false,
      ),
    );
  }

  /// The items of an array or tuple as a list of strings.
  Expression _strings(_Part part, Model model) {
    if (model is! ListModel) {
      return buildTupleStringsExpression(
        part.value,
        model as TupleModel,
        context: part.name,
      )!;
    }
    final item = model.content.resolved;
    final itemNullable =
        model.isContentNullable || multipartModelIsNullable(model.content);
    if (item is StringModel && !itemNullable) return part.value;
    return _mapped(
      part.value,
      _itemText(
        _with(part, value: refer('item')),
        item,
        isNullable: itemNullable,
      ),
    );
  }

  /// One part per position, each with its own serialization.
  List<MultipartEmission> _tuple(
    _Part part,
    TupleModel model,
    TuplePart serialization,
  ) {
    final elements = model.elements;
    final rest = model.rest;
    final fields = [
      for (var index = 0; index < elements.length; index++) 'e$index',
      if (rest != null) 'rest: rest',
    ].join(', ');
    return [
      MultipartCode(
        Block.of([
          Code(
            '{ final ($fields${elements.length == 1 && rest == null ? ',' : ''}'
            ') = ',
          ),
          part.value.statement,
        ]),
      ),
      for (final (index, element) in elements.indexed)
        ..._tuplePosition(
          part,
          model,
          index,
          element,
          serialization.elements[index],
        ),
      if (rest != null)
        ..._loop(
          'item',
          refer('rest'),
          _tupleItem(
            _with(part, value: refer('item')),
            rest.resolved,
            serialization.rest!,
            isNullable: model.isRestNullable || rest.isEffectivelyNullable,
            description: 'A rest item',
          ),
        ),
      const MultipartCode(Code('}')),
    ];
  }

  List<MultipartEmission> _tuplePosition(
    _Part part,
    TupleModel model,
    int index,
    TupleElement element,
    PartSerialization serialization,
  ) {
    final presenceChecks = tuplePresenceChecks(model, index);
    final item = _tupleItem(
      _with(part, value: refer('e$index')),
      element.model.resolved,
      serialization,
      isNullable: presenceChecks.isEmpty
          ? element.isEffectivelyNullable
          : presenceChecks.length > 1,
      description: 'Position $index',
    );
    if (presenceChecks.isEmpty) return item;
    return [
      MultipartCode(Code('if (${presenceChecks.join(' || ')}) {')),
      ...item,
      const MultipartCode(Code('}')),
    ];
  }

  /// The part of one position or rest item, held by a local variable.
  ///
  /// A `null` is sent, because leaving it out would shift the later items.
  List<MultipartEmission> _tupleItem(
    _Part part,
    Model model,
    PartSerialization serialization, {
    required bool isNullable,
    required String description,
  }) => [
    if (serialization is FilePart && isNullable)
      _throwWhen(
        part.value.equalTo(literalNull),
        '$description of multipart property "${part.name}" is null, '
        'but a file cannot be left out.',
      ),
    ..._item(
      model is Base64Model ? _withBase64Header(part) : part,
      model,
      serialization,
      isNullable: isNullable,
    ),
  ];

  /// The part of one array or tuple item.
  List<MultipartEmission> _item(
    _Part part,
    Model model,
    PartSerialization serialization, {
    required bool isNullable,
  }) => switch (serialization) {
    TextPart(:final contentType) => [
      _itemTextPart(
        part,
        _itemText(part, model, isNullable: isNullable),
        contentType,
      ),
    ],
    JsonPart(:final contentType) => _jsonPart(
      part,
      model,
      contentType,
      isNullable: isNullable,
    ),
    _ => _part(part, model, serialization),
  };

  _Part _withBase64Header(_Part part) => _with(
    part,
    headers: literalMap(
      {literalSpread(): ?part.headers, ..._base64Header},
      refer('String', 'dart:core'),
      _headerValueType,
    ),
  );

  Map<Expression, Expression> get _base64Header => {
    specLiteralString('Content-Transfer-Encoding'): _dio
        ? literalList([specLiteralString('base64')])
        : specLiteralString('base64'),
  };

  Reference get _headerValueType => _dio
      ? TypeReference(
          (b) => b
            ..symbol = 'List'
            ..url = 'dart:core'
            ..types.add(refer('String', 'dart:core')),
        )
      : refer('String', 'dart:core');

  List<MultipartEmission> _listItems(
    _Part part,
    ListModel model,
    List<MultipartEmission> body,
  ) {
    final itemNullable =
        model.isContentNullable || multipartModelIsNullable(model.content);
    if (model.content.resolved is NeverModel) {
      final items = itemNullable ? part.value.property('nonNulls') : part.value;
      return [
        _throwWhen(
          items.property('isNotEmpty'),
          'Multipart property "${part.name}" must be an empty array.',
        ),
      ];
    }
    return _loop('item', part.value, [
      if (itemNullable)
        const MultipartCode(Code('if (item == null) continue;')),
      ...body,
    ]);
  }

  /// Without a [contentType], dio sends none for plain UTF-8 text.
  MultipartAppend _itemTextPart(
    _Part part,
    Expression text,
    String? contentType,
  ) => _text(
    part,
    text,
    contentType ??
        (_dio && part.textEncoding == TextEncoding.utf8 ? null : 'text/plain'),
    field: _dio,
  );

  /// Null is sent as empty text.
  Expression _itemText(_Part part, Model model, {required bool isNullable}) {
    final text = _textValue(part, model);
    if (!isNullable) return text;
    return model is StringModel
        ? part.value.ifNullThen(literalString(''))
        : part.value.equalTo(literalNull).conditional(literalString(''), text);
  }

  Expression _textValue(_Part part, Model model) => switch (model) {
    AnyModel() => refer(
      'encodeAnyToText',
      'package:tonik_util/tonik_util.dart',
    ).call([part.value]),
    CompositeModel() => refer(
      'encodeParameterValueToText',
      'package:tonik_util/tonik_util.dart',
    ).call([_parameterValue(part)], {'context': part.wireName}),
    NeverModel() => part.value.property('toString').call([]),
    _ => buildRawStringExpression(part.value, model),
  };

  List<MultipartEmission> _jsonPart(
    _Part part,
    Model model,
    String contentType, {
    bool isNullable = false,
  }) {
    final encoded = part.isMergedObject || part.isMergedMap
        ? BuiltExpression.simple(_anyJson(part.value))
        : buildToJsonModelExpression(
            part.value,
            model,
            isNullable: isNullable,
            nameManager: nameManager,
            package: package,
            useImmutableCollections: useImmutableCollections,
          );
    return [
      if (encoded.inlineFunctions.isNotEmpty) const MultipartCode(Code('{')),
      for (final code in spliceInlineHelpers(encoded.inlineFunctions))
        MultipartCode(code),
      _text(part, _json(encoded.unsafeRawBody), contentType),
      if (encoded.inlineFunctions.isNotEmpty) const MultipartCode(Code('}')),
    ];
  }

  /// One text part per scalar, such as `address[lines][0]`.
  List<MultipartEmission> _deepObject(_Part part, Model model) {
    final json = part.isMergedObject || part.isMergedMap
        ? BuiltExpression.simple(part.value)
        : buildToJsonModelExpression(
            part.value,
            model,
            nameManager: nameManager,
            package: package,
            useImmutableCollections:
                useImmutableCollections && !part.isMergedList,
          );
    final entries = refer(
      'encodeAnyToDeepObjectParts',
      'package:tonik_util/tonik_util.dart',
    ).call([json.unsafeRawBody, part.wireName]);
    return [
      if (json.inlineFunctions.isNotEmpty) const MultipartCode(Code('{')),
      for (final code in spliceInlineHelpers(json.inlineFunctions))
        MultipartCode(code),
      ..._loop('entry', entries, [
        _text(
          part,
          refer('entry').property('value'),
          _dio ? null : 'text/plain',
          name: refer('entry').property('name'),
          field: _dio,
        ),
      ]),
      if (json.inlineFunctions.isNotEmpty) const MultipartCode(Code('}')),
    ];
  }

  List<MultipartEmission> _urlEncodedObject(_Part part, String contentType) {
    final entries = part.value
        .property('toForm')
        .call(
          [part.wireName],
          {
            'explode': literalTrue,
            'allowEmpty': literalTrue,
            'useQueryComponent': literalTrue,
            'textEncoding': textEncodingExpression(part.textEncoding),
          },
        );
    final variable = '_\$${part.normalizedName}Entries';
    final joined = (_dio ? refer(variable) : entries)
        .property('map')
        .call([
          Method(
            (b) => b
              ..lambda = true
              ..requiredParameters.add(
                Parameter((p) => p..name = _dio ? 'e' : 'entry'),
              )
              ..body = _dio
                  ? const Code(r"'${e.name}=${e.value}'")
                  : const Code(r"'${entry.name}=${entry.value}'"),
          ).closure,
        ])
        .property('join')
        .call([literalString('&')]);
    return [
      if (_dio) MultipartCode(declareFinal(variable).assign(entries).statement),
      _text(part, joined, contentType),
    ];
  }

  List<MultipartEmission> _styled(_Part part, Model model, StyledPart style) =>
      switch (model) {
        MapModel() => _styledMap(part, model, style),
        ClassModel() || AllOfModel()
            when model.encodingShape != EncodingShape.simple =>
          _styledParts(
            part,
            part.isMergedObjectProperties
                ? part.value
                : part.value.property('parameterProperties').call([], {
                    'allowEmpty': literalTrue,
                  }),
            style,
          ),
        _ => _partEntries(
          part,
          refer(
            'encodeParameterValueToParts',
            'package:tonik_util/tonik_util.dart',
          ).call([
            _parameterValue(part),
            part.wireName,
          ], _styleArguments(style)),
        ),
      };

  List<MultipartEmission> _styledMap(
    _Part part,
    MapModel model,
    StyledPart style,
  ) {
    final conversion = buildMapPropertyValueConversion(
      // A merged map is dynamic, so it gets its type back.
      part.isMergedMap
          ? part.value.asA(refer('Map', 'dart:core')).property('cast').call(
              [],
              {},
              [
                refer('String', 'dart:core'),
                typeReference(
                  model.valueModel,
                  nameManager,
                  package,
                  isNullableOverride:
                      model.isValueNullable ||
                      model.valueModel.isEffectivelyNullable,
                  useImmutableCollections: useImmutableCollections,
                ),
              ],
            )
          : part.value,
      model,
      isNullable: false,
      context: part.name,
      useImmutableCollections: useImmutableCollections && !part.isMergedMap,
    );
    return switch (conversion) {
      SupportedMapPropertyValueConversion(:final expression) => _styledParts(
        part,
        expression,
        style,
      ),
      UnsupportedMapPropertyValueConversion(:final reason) => _error(
        '$reason for multipart property "${part.name}"',
      ),
    };
  }

  Expression _parameterValue(_Part part) =>
      part.value.property('toParameterValue').call([]);

  /// [properties] is a `Map<String, PropertyValue>`.
  List<MultipartEmission> _styledParts(
    _Part part,
    Expression properties,
    StyledPart style,
  ) => _partEntries(
    part,
    properties.property('toRawStyleParts').call([
      part.wireName,
    ], _styleArguments(style)),
  );

  Map<String, Expression> _styleArguments(StyledPart style) => {
    'explode': literalBool(style.explode),
    if (style.delimiter != ',') 'delimiter': literalString(style.delimiter),
  };

  /// [entries] is a `List<ParameterEntry>`.
  List<MultipartEmission> _partEntries(_Part part, Expression entries) {
    final variable = _dio ? r'_$part' : 'entry';
    final partsVariable = '_\$${part.normalizedName}RawParts';
    return [
      if (_dio)
        MultipartCode(declareFinal(partsVariable).assign(entries).statement),
      ..._loop(variable, _dio ? refer(partsVariable) : entries, [
        _text(
          part,
          refer(variable).property('value'),
          _dio ? null : 'text/plain',
          name: refer(variable).property('name'),
        ),
      ]),
    ];
  }

  List<MultipartEmission> _urlEncodedMap(_Part part, String contentType) {
    final encoding = textEncodingExpression(part.textEncoding);
    final variable = '_\$${part.normalizedName}Pairs';
    final mapValue = useImmutableCollections && !part.isMergedMap
        ? part.value.property('unlock')
        : part.value;
    return [
      MultipartCode(
        declareFinal(variable)
            .assign(literalList([], refer('String', 'dart:core')))
            .statement,
      ),
      MultipartCode(
        Block.of([
          const Code('for (final entry in ('),
          mapValue.asA(refer('Map', 'dart:core')).code,
          const Code(').entries) {'),
          declareFinal('value')
              .assign(refer('entry').property('value'))
              .statement,
          const Code('if (value == null) continue; if (value is '),
          refer('Map', 'dart:core').code,
          const Code(' || value is '),
          refer('List', 'dart:core').code,
          const Code(') { throw '),
          refer('EncodingException', 'package:tonik_util/tonik_util.dart').code,
          Code(
            "('Standard URL encoding does not support nested values "
            "(property: ' ${specLiteralStringCode(part.name)} "
            r"', key: ${entry.key}). "
            "Only flat key=value pairs are allowed.');}",
          ),
          refer(variable).property('add').call([
            literalList([
              refer('entry')
                  .property('key')
                  .property('toString')
                  .call([])
                  .property('uriEncode')
                  .call([], {
                    'allowEmpty': literalTrue,
                    'useQueryComponent': literalTrue,
                    'textEncoding': encoding,
                  }),
              refer(
                'encodeAnyToForm',
                'package:tonik_util/tonik_util.dart',
              ).call(
                [refer('value')],
                {
                  'explode': literalTrue,
                  'allowEmpty': literalTrue,
                  'useQueryComponent': literalTrue,
                  'textEncoding': encoding,
                },
              ),
            ]).property('join').call([literalString('=')]),
          ]).statement,
          const Code('}'),
        ]),
      ),
      _text(
        part,
        refer(variable).property('join').call([literalString('&')]),
        contentType,
      ),
    ];
  }

  Expression? _headers(
    Map<String, ResponseHeader>? declaredHeaders,
    String normalizedName,
    List<MultipartHeaderParamInfo> parameters,
    bool nullable,
    List<MultipartEmission> emissions, {
    required bool base64,
  }) {
    final headers = declaredHeaders?.entries
        .where((entry) => entry.key.toLowerCase() != 'content-type')
        .toList();
    if (!base64 && (headers == null || headers.isEmpty)) return null;
    final variable = '_\$${normalizedName}Headers';
    emissions.add(
      MultipartCode(
        declareFinal(variable)
            .assign(
              literalMap(
                {if (base64) ..._base64Header},
                refer('String', 'dart:core'),
                _headerValueType,
              ),
            )
            .statement,
      ),
    );
    for (final entry in headers ?? <MapEntry<String, ResponseHeader>>[]) {
      final header = entry.value.resolve();
      final parameter = parameters.firstWhere(
        (parameter) =>
            parameter.normalizedPropertyName == normalizedName &&
            parameter.rawHeaderName == entry.key,
      );
      final (guardNull, sendsJsonNull) = switch (header.serialization) {
        final ContentSerialization content => (
          contentParameterGuardsNull(
            isRequired: header.isRequired,
            model: header.model,
            content: content,
          ),
          header.isRequired &&
              content.contentType == ContentType.json &&
              isNullableParameterType(header.model),
        ),
        ResponseHeaderStyle() => (
          !header.isRequired || isNullableParameterType(header.model),
          false,
        ),
      };
      final promoteNonNull = nullable && !sendsJsonNull;
      final parameterValue = promoteNonNull && !guardNull
          ? refer(parameter.name).nullChecked
          : refer(parameter.name);
      final serialized = switch (header.serialization) {
        final ContentSerialization content => buildContentHeaderValueExpression(
          parameterValue,
          header.model,
          content,
          nameManager: nameManager,
          package: package,
          helperContext: InlineHelperContext(nameManager: nameManager),
          contextClass: null,
          contextProperty: entry.key,
          receiverIsPromotedNonNull: promoteNonNull || guardNull,
          useImmutableCollections: useImmutableCollections,
        ),
        ResponseHeaderStyle(:final explode) => buildSimpleValueExpression(
          parameterValue,
          header.model,
          explode: explode,
          allowEmpty: true,
          literal: true,
          useImmutableCollections: useImmutableCollections,
        ),
      };
      final throwReason = header.serialization is ResponseHeaderStyle
          ? simpleEncodingThrowReason(header.model)
          : null;
      final headerStatement = throwReason != null
          ? generateEncodingExceptionExpression(
              'Simple encoding does not support $throwReason '
              'for header ${entry.key}',
              raw: true,
            ).statement
          : base64 && entry.key.toLowerCase() == 'content-transfer-encoding'
          ? Block.of([
              const Code('if ('),
              serialized.unsafeRawBody.parenthesized
                  .property('toLowerCase')
                  .call([])
                  .code,
              const Code(" != 'base64') {"),
              generateEncodingExceptionExpression(
                'Multipart property "$normalizedName" requires '
                'Content-Transfer-Encoding: base64.',
                raw: true,
              ).statement,
              const Code('}'),
            ])
          : refer(variable)
                .index(specLiteralString(entry.key))
                .assign(
                  _dio
                      ? literalList([serialized.unsafeRawBody])
                      : serialized.unsafeRawBody,
                )
                .statement;
      final assignment = serialized.inlineFunctions.isEmpty
          ? headerStatement
          : Block.of([
              const Code('{'),
              ...spliceInlineHelpers(serialized.inlineFunctions),
              headerStatement,
              const Code('}'),
            ]);
      emissions.add(
        MultipartCode(
          guardNull
              ? Block.of([
                  Code('if (${parameter.name} != null) {'),
                  assignment,
                  const Code('}'),
                ])
              : assignment,
        ),
      );
    }
    if (headers?.isNotEmpty ?? false) {
      emissions.add(
        MultipartCode(
          Block.of([
            Code(
              'for (final headerValue in $variable.values'
              '${_dio ? '.expand((values) => values)' : ''}) {',
            ),
            const Code(
              r"if (headerValue.contains('\r') || headerValue.contains('\n')) {",
            ),
            generateEncodingExceptionExpression(
              'Multipart header values must not contain line breaks.',
            ).statement,
            const Code('}'),
            const Code('}'),
          ]),
        ),
      );
    }
    return refer(variable);
  }
}

typedef _Part = ({
  String name,
  Expression wireName,
  bool preserveOrder,
  String normalizedName,
  Expression value,
  TextEncoding textEncoding,
  Expression? headers,
  bool isMergedObject,
  bool isMergedMap,
  bool isMergedList,
  bool isMergedObjectProperties,
});

_Part _with(_Part part, {Expression? value, Expression? headers}) => (
  name: part.name,
  wireName: part.wireName,
  preserveOrder: part.preserveOrder,
  normalizedName: part.normalizedName,
  value: value ?? part.value,
  textEncoding: part.textEncoding,
  headers: headers ?? part.headers,
  isMergedObject: part.isMergedObject,
  isMergedMap: part.isMergedMap,
  isMergedList: part.isMergedList,
  isMergedObjectProperties: part.isMergedObjectProperties,
);

Expression _objectMergeValue(
  Expression value, {
  required bool nullable,
  required bool asProperties,
}) {
  final member = asProperties ? 'parameterProperties' : 'toJson';
  return nullable
      ? value
            .nullSafeProperty(member)
            .call([], asProperties ? {'allowEmpty': literalTrue} : const {})
      : value
            .property(member)
            .call([], asProperties ? {'allowEmpty': literalTrue} : const {});
}

Expression _immutableMergeValue(Expression value, {required bool nullable}) =>
    nullable ? value.nullSafeProperty('unlock') : value.property('unlock');

Expression _access(Expression root, List<MultipartAccessSegment> path) {
  var result = root;
  for (final segment in path) {
    result = segment.receiverNullable
        ? result.nullSafeProperty(segment.name)
        : result.property(segment.name);
  }
  return result;
}

bool _occurrenceIsNullable(Property property) =>
    property.isNullable ||
    multipartModelIsNullable(property.model) ||
    !property.isRequired ||
    property.isWriteOnly;

bool _isObject(Model model) =>
    model.encodingShape != EncodingShape.simple &&
    model.resolved is! ListModel &&
    model.resolved is! TupleModel;

Expression _json(Expression value) =>
    refer('jsonEncode', 'dart:convert').call([value]);
Expression _anyJson(Expression value) => refer(
  'encodeAnyToJson',
  'package:tonik_util/tonik_util.dart',
).call([value]);
Expression _mapped(
  Expression value,
  Expression item, {
  String variable = 'item',
}) => value
    .property('map')
    .call([
      Method(
        (b) => b
          ..lambda = true
          ..requiredParameters.add(Parameter((p) => p..name = variable))
          ..body = item.code,
      ).closure,
    ])
    .property('toList')
    .call([]);

List<MultipartEmission> _error(String message) => [
  MultipartThrow(
    generateEncodingExceptionExpression(message, raw: true).statement,
  ),
];

List<MultipartEmission> _loop(
  String variable,
  Expression values,
  List<MultipartEmission> body,
) => [
  MultipartCode(
    Block.of([
      Code('for (final $variable in '),
      values.code,
      const Code(') {'),
    ]),
  ),
  ...body,
  const MultipartCode(Code('}')),
];
