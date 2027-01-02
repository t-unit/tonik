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
      final resolvedEncoding = property.part.encoding;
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
        resolvedEncoding,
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
        encoding: resolvedEncoding,
        headers: headers,
        isMergedObject: mergedObjects,
        isMergedMap: mergedMaps,
        isMergedList: mergedLists,
        isMergedObjectProperties: mergedObjectProperties,
      );
      final parts = _part(input, property.part.model.resolved);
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
    final valueModel = source.fields.valueModel.resolved;
    final itemModel = valueModel is ListModel
        ? valueModel.content.resolved
        : valueModel;
    final part = (
      name: 'dynamic value',
      wireName: entry.property('key'),
      normalizedName: r'_$dynamic',
      preserveOrder: true,
      value: value,
      encoding: source.fields.encoding,
      headers: headers,
      isMergedObject: false,
      isMergedMap: false,
      isMergedList: false,
      isMergedObjectProperties: false,
    );
    final parts = valueModel is ListModel
        ? _listItems(
            part,
            valueModel,
            _part(_with(part, value: refer('item')), itemModel),
          )
        : _part(part, itemModel);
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

  List<MultipartEmission> _part(_Part part, Model model) => switch (model) {
    BinaryModel() => _file(part),
    Base64Model() => [_base64(part)],
    ListModel() ||
    TupleModel() ||
    MapModel() ||
    ClassModel() ||
    CompositeModel() when part.encoding.style == EncodingStyle.deepObject =>
      _deepObject(part, model),
    ListModel() => _list(part, model),
    TupleModel() => _tuple(part, model),
    NeverModel() => _error(
      "Cannot encode NeverModel property '${part.name}' - this type does not "
      'permit any value.',
    ),
    StringModel() when part.encoding.contentType != ContentType.json => [
      _text(part, part.value),
    ],
    AnyModel()
        when part.encoding.contentType == ContentType.text &&
            !part.encoding.isStyleBased =>
      [_text(part, _itemText(part, model))],
    AnyModel() => [
      _text(part, _json(_anyJson(part.value)), fallback: 'application/json'),
    ],
    MapModel() => _map(part, model),
    CompositeModel()
        when !part.isMergedObject && _isCompositeText(model, part.encoding) =>
      part.encoding.isStyleBased
          ? _styledComposite(part)
          : [_text(part, _itemText(part, model))],
    ClassModel() || CompositeModel() => _object(part),
    EnumModel() => [_text(part, _enum(part.value, model, part.encoding))],
    PrimitiveModel() => [
      _text(part, _primitive(part.value, model, part.encoding)),
    ],
    NamedModel() => _error(
      "Cannot encode cyclic AliasModel property '${part.name}'.",
    ),
  };

  MultipartAppend _text(
    _Part part,
    Expression text, {
    String fallback = 'text/plain',
    String? contentType,
    bool omitContentType = false,
    bool field = false,
    Expression? name,
  }) {
    final encoding = part.encoding.textEncoding;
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
      contentType: omitContentType
          ? null
          : contentType ?? part.encoding.wireContentType ?? fallback,
      headers: part.headers,
    );
  }

  List<MultipartEmission> _file(_Part part) {
    final contentType =
        part.encoding.wireContentType ?? 'application/octet-stream';
    return [
      MultipartAppend(
        name: part.wireName,
        value: part.value,
        source: MultipartValueSource.file,
        filename: part.wireName,
        contentType: contentType,
        headers: part.headers,
      ),
    ];
  }

  MultipartAppend _base64(_Part part) => MultipartAppend(
    name: part.wireName,
    value: refer(
      'ascii',
      'dart:convert',
    ).property('encode').call([part.value.property('toBase64String').call([])]),
    source: MultipartValueSource.bytes,
    filename: part.value.property('fileName').ifNullThen(part.wireName),
    contentType: part.encoding.wireContentType ?? 'application/octet-stream',
    headers: part.headers,
  );

  List<MultipartEmission> _list(_Part part, ListModel model) {
    final encoding = part.encoding;
    final item = model.content.resolved;
    final itemNullable =
        model.isContentNullable || multipartModelIsNullable(model.content);
    final contentBased =
        !encoding.isStyleBased &&
        encoding.contentType != null &&
        encoding.contentType != ContentType.text;
    if (item is ListModel) {
      return _error(
        'Arrays of arrays are not supported for multipart encoding '
        '(property: ${part.name}).',
      );
    }
    if (item is TupleModel) {
      return _error(
        'Arrays of tuples are not supported for multipart encoding '
        '(property: ${part.name}).',
      );
    }
    if (item is AliasModel) {
      return _error(
        'Cannot encode cyclic AliasModel list items for multipart '
        "property '${part.name}'.",
      );
    }
    final itemPart = _with(part, value: refer('item'));
    if (item is Base64Model) {
      return _listItems(part, model, [_base64(itemPart)]);
    }
    if (item is BinaryModel) {
      return _listItems(part, model, _file(itemPart));
    }
    if (contentBased) {
      if (encoding.contentType != ContentType.json &&
          encoding.contentType != ContentType.bytes) {
        return _error(
          'Unsupported contentType "${encoding.rawContentType ?? ''}" '
          'for array multipart property "${part.name}". Only application/json '
          'is supported for content-based array serialization.',
        );
      }
      return _listItems(
        part,
        model,
        _jsonPart(itemPart, item, immutable: useImmutableCollections),
      );
    }
    if (item is MapModel) {
      return _listItems(
        part,
        model,
        _jsonPart(itemPart, item, immutable: useImmutableCollections),
      );
    }
    if (item is ClassModel ||
        (item is CompositeModel && !_isCompositeText(item, encoding))) {
      return _listItems(part, model, [
        _text(
          part,
          _json(refer('item').property('toJson').call([])),
          fallback: 'application/json',
        ),
      ]);
    }
    final itemText = _itemText(itemPart, item);
    if (encoding.explode ?? true) {
      return _listItems(part, model, [_listText(part, itemText)]);
    }
    final strings = itemNullable
        ? _mapped(
            part.value,
            item is StringModel
                ? refer('item').ifNullThen(literalString(''))
                : refer('item')
                      .equalTo(literalNull)
                      .conditional(literalString(''), itemText),
          )
        : item is StringModel
        ? part.value
        : _mapped(part.value, itemText);
    return [_listText(part, _joined(strings, encoding))];
  }

  Expression _joined(Expression strings, PartEncoding encoding) =>
      strings.property('join').call([
        literalString(switch (encoding.style) {
          EncodingStyle.spaceDelimited => ' ',
          EncodingStyle.pipeDelimited => '|',
          _ => ',',
        }),
      ]);

  /// One part per position, each with its own default content type.
  List<MultipartEmission> _tuple(_Part part, TupleModel model) {
    final encoding = part.encoding;
    for (final item in model.itemModels) {
      if (item.resolved is NeverModel) return _part(part, item.resolved);
    }
    if (encoding.isStyleBased) {
      final strings = buildTupleStringsExpression(
        part.value,
        model,
        context: part.name,
      );
      final explode = encoding.explode ?? true;
      if (strings != null) {
        return explode
            ? _loop('item', strings, [_listText(part, refer('item'))])
            : [_listText(part, _joined(strings, encoding))];
      }
      if (!explode) {
        return _error(
          'Tuples with complex positions cannot be encoded as text in '
          'multipart property "${part.name}".',
        );
      }
    }
    final contentType = encoding.contentType;
    if (contentType != null &&
        contentType != ContentType.json &&
        contentType != ContentType.bytes &&
        contentType != ContentType.text) {
      return _error(
        'Unsupported contentType "${encoding.rawContentType ?? ''}" '
        'for tuple multipart property "${part.name}".',
      );
    }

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
        ..._tuplePosition(part, model, index, element),
      if (rest != null)
        ..._loop(
          'item',
          refer('rest'),
          _tupleItem(
            _with(part, value: refer('item')),
            rest,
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
  ) {
    final presenceChecks = tuplePresenceChecks(model, index);
    final item = _tupleItem(
      _with(part, value: refer('e$index')),
      element.model,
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
    Model model, {
    required bool isNullable,
    required String description,
  }) {
    final item = model.resolved;
    final isFile = item is BinaryModel || item is Base64Model;
    // A nested array is one JSON part, not one part per item.
    final itemPart = item is ListModel || item is TupleModel
        ? part
        : _with(part, encoding: resolveMultipartEncoding(part.encoding, item));
    if (isFile) {
      return [
        if (isNullable)
          MultipartCode(
            Block.of([
              const Code('if ('),
              part.value.code,
              const Code(' == null) {'),
              generateEncodingExceptionExpression(
                '$description of multipart property "${part.name}" is null, '
                'but a file cannot be left out.',
                raw: true,
              ).statement,
              const Code('}'),
            ]),
          ),
        if (item is BinaryModel)
          ..._file(itemPart)
        else
          _base64(_withBase64Header(itemPart)),
      ];
    }
    final contentType = itemPart.encoding.contentType;
    final isText =
        _isCompositeText(item, itemPart.encoding) ||
        (item is AnyModel && contentType == ContentType.text) ||
        ((item is PrimitiveModel || item is EnumModel) &&
            contentType != ContentType.json &&
            contentType != ContentType.bytes);
    if (!isText) {
      return _jsonPart(
        itemPart,
        item,
        isNullable: isNullable,
        immutable: useImmutableCollections,
      );
    }
    final text = _itemText(itemPart, item);
    if (!isNullable) return [_listText(itemPart, text)];
    return [
      _listText(
        itemPart,
        item is StringModel
            ? part.value.ifNullThen(literalString(''))
            : part.value
                  .equalTo(literalNull)
                  .conditional(literalString(''), text),
      ),
    ];
  }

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

  MultipartAppend _listText(_Part part, Expression text) => _text(
    part,
    text,
    field: _dio,
    omitContentType:
        _dio &&
        part.encoding.textEncoding == TextEncoding.utf8 &&
        part.encoding.isStyleBased,
  );

  Expression _itemText(_Part part, Model model) {
    if (model is StringModel) return part.value;
    if (model is AnyModel) {
      return refer(
        'encodeAnyToText',
        'package:tonik_util/tonik_util.dart',
      ).call([part.value]);
    }
    if (model is EnumModel) {
      return _enum(part.value, model, part.encoding);
    }
    if (model is CompositeModel) {
      return refer(
        'encodeParameterValueToText',
        'package:tonik_util/tonik_util.dart',
      ).call([_parameterValue(part)], {'context': part.wireName});
    }
    return _primitive(part.value, model, part.encoding);
  }

  Expression _enum(
    Expression value,
    EnumModel<dynamic> model,
    PartEncoding encoding,
  ) {
    final json = value.property('toJson').call([]);
    if (encoding.contentType == ContentType.json) return _json(json);
    return model is EnumModel<String>
        ? json
        : json.property('toString').call([]);
  }

  Expression _primitive(Expression value, Model model, PartEncoding encoding) {
    if (encoding.contentType == ContentType.json && model is PrimitiveModel) {
      return _json(
        buildToJsonModelExpression(
          value,
          model,
          nameManager: nameManager,
          package: package,
        ).unsafeRawBody,
      );
    }
    return value
        .property(switch (model) {
          DateTimeModel() => 'toTimeZonedIso8601String',
          DecimalModel() => 'toPlainString',
          _ => 'toString',
        })
        .call([]);
  }

  List<MultipartEmission> _map(_Part part, MapModel model) {
    if (part.encoding.isStyleBased) return _styledMap(part, model);
    if (part.encoding.contentType == ContentType.form) {
      return _urlEncodedMap(part);
    }
    if (!part.isMergedMap) {
      return _jsonPart(part, model, immutable: useImmutableCollections);
    }
    return [
      _text(part, _json(_anyJson(part.value)), fallback: 'application/json'),
    ];
  }

  List<MultipartEmission> _jsonPart(
    _Part part,
    Model model, {
    required bool immutable,
    bool isNullable = false,
  }) {
    final encoded = buildToJsonModelExpression(
      part.value,
      model,
      isNullable: isNullable,
      nameManager: nameManager,
      package: package,
      useImmutableCollections: immutable,
    );
    return [
      if (encoded.inlineFunctions.isNotEmpty) const MultipartCode(Code('{')),
      for (final code in spliceInlineHelpers(encoded.inlineFunctions))
        MultipartCode(code),
      _text(part, _json(encoded.unsafeRawBody), fallback: 'application/json'),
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
          name: refer('entry').property('name'),
          field: _dio,
          omitContentType: _dio,
          contentType: 'text/plain',
        ),
      ]),
      if (json.inlineFunctions.isNotEmpty) const MultipartCode(Code('}')),
    ];
  }

  List<MultipartEmission> _object(_Part part) {
    final encoding = part.encoding;
    if (encoding.isStyleBased) {
      return _styledParts(
        part,
        part.isMergedObjectProperties
            ? part.value
            : part.value.property('parameterProperties').call([], {
                'allowEmpty': literalTrue,
              }),
      );
    }
    if (encoding.contentType == ContentType.form) {
      final entries = part.value
          .property('toForm')
          .call(
            [part.wireName],
            {
              'explode': literalTrue,
              'allowEmpty': literalTrue,
              'useQueryComponent': literalTrue,
              'textEncoding': textEncodingExpression(encoding.textEncoding),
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
        if (_dio)
          MultipartCode(declareFinal(variable).assign(entries).statement),
        _text(part, joined, fallback: 'application/x-www-form-urlencoded'),
      ];
    }
    return [
      _text(
        part,
        _json(
          part.isMergedObject
              ? _anyJson(part.value)
              : part.value.property('toJson').call([]),
        ),
        fallback: 'application/json',
      ),
    ];
  }

  List<MultipartEmission> _styledMap(_Part part, MapModel model) {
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
      ),
      UnsupportedMapPropertyValueConversion(:final reason) => _error(
        '$reason for multipart property "${part.name}"',
      ),
    };
  }

  List<MultipartEmission> _styledComposite(_Part part) {
    final delimiter = _objectDelimiter(part.encoding);
    return _partEntries(
      part,
      refer(
        'encodeParameterValueToParts',
        'package:tonik_util/tonik_util.dart',
      ).call(
        [_parameterValue(part), part.wireName],
        {
          'explode': literalBool(part.encoding.explode ?? true),
          if (delimiter != null) 'delimiter': literalString(delimiter),
        },
      ),
    );
  }

  Expression _parameterValue(_Part part) =>
      part.value.property('toParameterValue').call([]);

  String? _objectDelimiter(PartEncoding encoding) => switch (encoding.style) {
    EncodingStyle.pipeDelimited => '|',
    EncodingStyle.spaceDelimited => ' ',
    _ => null,
  };

  /// [properties] is a `Map<String, PropertyValue>`.
  List<MultipartEmission> _styledParts(_Part part, Expression properties) {
    final encoding = part.encoding;
    final explode = encoding.explode ?? true;
    final delimiter = _objectDelimiter(encoding);
    if (delimiter != null && explode) {
      return _error(
        '${encoding.style!.name} encoding of objects with explode: true is '
        'not defined by the specification (property: ${part.name}).',
      );
    }
    final entries = properties
        .property('toRawStyleParts')
        .call(
          [part.wireName],
          {
            'explode': literalBool(explode),
            if (delimiter != null) 'delimiter': literalString(delimiter),
          },
        );
    return _partEntries(part, entries);
  }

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
          name: refer(variable).property('name'),
          omitContentType: _dio,
          contentType: 'text/plain',
        ),
      ]),
    ];
  }

  List<MultipartEmission> _urlEncodedMap(_Part part) {
    final encoding = textEncodingExpression(part.encoding.textEncoding);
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
        fallback: 'application/x-www-form-urlencoded',
      ),
    ];
  }

  Expression? _headers(
    PartEncoding? encoding,
    String normalizedName,
    List<MultipartHeaderParamInfo> parameters,
    bool nullable,
    List<MultipartEmission> emissions, {
    required bool base64,
  }) {
    final headers = encoding?.headers?.entries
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
  PartEncoding encoding,
  Expression? headers,
  bool isMergedObject,
  bool isMergedMap,
  bool isMergedList,
  bool isMergedObjectProperties,
});

_Part _with(
  _Part part, {
  Expression? value,
  PartEncoding? encoding,
  Expression? headers,
}) => (
  name: part.name,
  wireName: part.wireName,
  preserveOrder: part.preserveOrder,
  normalizedName: part.normalizedName,
  value: value ?? part.value,
  encoding: encoding ?? part.encoding,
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

/// Whether only the running app can tell how to write [model] as text.
///
/// An `allOf` object is sent like any other object.
bool _isCompositeText(Model model, PartEncoding encoding) =>
    model is CompositeModel &&
    (model is! AllOfModel || model.encodingShape == EncodingShape.simple) &&
    (encoding.isStyleBased || encoding.contentType == ContentType.text);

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
