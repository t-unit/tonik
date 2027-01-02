import 'package:test/test.dart';
import 'package:tonik_core/src/transformer/name_override_applier.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  late Context context;

  setUp(() => context = Context.initial());

  PatternProperty pattern(
    String pattern,
    Model model, {
    bool isUnicode = true,
    bool isValueNullable = false,
    String? nameOverride,
  }) => PatternProperty(
    pattern: pattern,
    isUnicode: isUnicode,
    model: model,
    isValueNullable: isValueNullable,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: nameOverride,
  );

  ClassModel object(
    String name, {
    List<Property> properties = const [],
    List<PatternProperty> patternProperties = const [],
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
    bool isReadOnly = false,
  }) => ClassModel(
    name: name,
    properties: properties,
    patternProperties: patternProperties,
    context: context.push(name),
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: isReadOnly,
    isWriteOnly: false,
  );

  AllOfModel allOf(
    String name,
    List<Model> models, {
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  }) => AllOfModel(
    name: name,
    models: models,
    context: context.push(name),
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
    defaultValue: null,
  );

  Property field(String name, Model model) => Property(
    name: name,
    nameOverride: null,
    description: null,
    model: model,
    isRequired: true,
    isNullable: false,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
    examples: const [],
    defaultValue: null,
  );

  group('stable key', () {
    String keyOf(List<PatternProperty> patternProperties) => StableModelSorter()
        .stableKeyOf(object('Resource', patternProperties: patternProperties));

    test('of a class without patterns does not mention patterns', () {
      final model = object(
        'Resource',
        properties: [field('id', StringModel(context: context))],
      );

      expect(
        StableModelSorter().stableKeyOf(model),
        'ClassModel{Resource,id:StringModel,'
        'ap:allowed(implicitDefault,AnyModel)}',
      );
    });

    test('is the same for equal patterns', () {
      expect(
        keyOf([pattern('^x-', StringModel(context: context))]),
        keyOf([pattern('^x-', StringModel(context: context))]),
      );
    });

    test('differs when only one class has patterns', () {
      expect(
        keyOf([pattern('^x-', StringModel(context: context))]),
        isNot(keyOf([])),
      );
    });

    test('differs by regex', () {
      expect(
        keyOf([pattern('^x-', StringModel(context: context))]),
        isNot(keyOf([pattern('^y-', StringModel(context: context))])),
      );
    });

    test('differs by regex mode', () {
      final model = StringModel(context: context);

      expect(
        keyOf([pattern('^x-', model)]),
        isNot(keyOf([pattern('^x-', model, isUnicode: false)])),
      );
    });

    test('differs by value model', () {
      expect(
        keyOf([pattern('^x-', StringModel(context: context))]),
        isNot(keyOf([pattern('^x-', IntegerModel(context: context))])),
      );
    });

    test('differs by value nullability', () {
      final model = StringModel(context: context);

      expect(
        keyOf([pattern('^x-', model)]),
        isNot(keyOf([pattern('^x-', model, isValueNullable: true)])),
      );
    });

    test('differs by pattern order', () {
      final text = pattern('^x-', StringModel(context: context));
      final count = pattern('^x-count', IntegerModel(context: context));

      expect(keyOf([text, count]), isNot(keyOf([count, text])));
    });

    test('is finite for a pattern value that refers to its own class', () {
      final tree = object('Tree');
      tree.patternProperties = [pattern('^child_', tree)];

      expect(StableModelSorter().stableKeyOf(tree), contains('<cycle>'));
    });
  });

  group('allOf normalization', () {
    ApiDocument document(Set<Model> models) => ApiDocument(
      title: 'Test API',
      version: '1.0.0',
      models: models,
      responseHeaders: {},
      requestHeaders: {},
      servers: {},
      operations: {},
      responses: {},
      queryParameters: {},
      pathParameters: {},
      cookieParameters: {},
      requestBodies: {},
      summary: null,
      description: null,
      contact: null,
      license: null,
      termsOfService: null,
      externalDocs: null,
    );

    test('replaces a single-member allOf in a pattern value', () {
      final member = object('Member');
      final holder = object(
        'Holder',
        patternProperties: [
          pattern('^x-', allOf('Wrapped', [member])),
        ],
      );

      const AllOfNormalizer(normalizeSingleMembers: true)
          .apply(document({holder}));

      final value = holder.patternProperties.single.model;
      expect(value, isA<AliasModel>());
      expect((value as AliasModel).name, 'Wrapped');
      expect(value.model, same(member));
    });

    test('updates a pattern value that was visited inside a cycle', () {
      final member = object('Member');
      final wrapped = allOf('Wrapped', [member]);
      member.patternProperties = [pattern('^child_', wrapped)];
      final apiDocument = document({wrapped, member});

      const AllOfNormalizer(normalizeSingleMembers: true).apply(apiDocument);

      final alias = apiDocument.models.whereType<AliasModel>().single;
      expect(member.patternProperties.single.model, same(alias));
    });

    test('finishes for a pattern value that refers to its own class', () {
      final tree = object('Tree');
      tree.patternProperties = [pattern('^child_', tree)];

      const AllOfNormalizer(normalizeSingleMembers: true)
          .apply(document({tree}));

      expect(tree.patternProperties.single.model, same(tree));
    });

    test('keeps an unconstrained allOf that a pattern value refers to', () {
      final node = object('Node');
      final recursive = allOf(
        'Recursive',
        [AnyModel(context: context)],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: node,
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );
      node.patternProperties = [pattern('^child_', recursive)];
      final apiDocument = document({recursive});

      const AllOfNormalizer(normalizeSingleMembers: true).apply(apiDocument);

      expect(apiDocument.models.single, same(recursive));
      expect((recursive.models.single as MapModel).valueModel, same(node));
      expect(node.patternProperties.single.model, same(recursive));
    });
  });

  group('config name override', () {
    test('names the pattern with the given regex', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', StringModel(context: context)),
          pattern('^count_', IntegerModel(context: context)),
        ],
      );

      NameOverrideApplier().applyPropertyOverrides(
        {model},
        {'Resource.^x-': 'extensions'},
      );

      expect(model.patternProperties.first.nameOverride, 'extensions');
      expect(model.patternProperties.last.nameOverride, isNull);
    });

    test('replaces a name from the document', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern(
            '^x-',
            StringModel(context: context),
            nameOverride: 'fromDocument',
          ),
        ],
      );

      NameOverrideApplier().applyPropertyOverrides(
        {model},
        {'Resource.^x-': 'fromConfig'},
      );

      expect(model.patternProperties.single.nameOverride, 'fromConfig');
    });

    test('keeps a name from the document when nothing matches', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern(
            '^x-',
            StringModel(context: context),
            nameOverride: 'fromDocument',
          ),
        ],
      );

      NameOverrideApplier().applyPropertyOverrides(
        {model},
        {'Other.^x-': 'fromConfig'},
      );

      expect(model.patternProperties.single.nameOverride, 'fromDocument');
    });
  });

  group('multipart layout', () {
    NamedMultipartLayout layout(Model model) => MultipartRequestContent(
      model: model,
      encoding: const {},
      rawContentType: 'multipart/form-data',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    ).layout;

    test('accepts a body with patterns', () {
      final body = object(
        'Upload',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expect(layout(body).definitionError, isNull);
      expect(layout(body).fields.single.wireName, 'id');
    });

    test('has one map for a body that is a map', () {
      final value = StringModel(context: context);
      final body = MapModel(
        valueModel: value,
        context: context,
        name: 'Labels',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: true,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final fields = layout(body).dynamicFields.single;

      expect(fields.pattern, isNull);
      expect(fields.valueModel, same(value));
      expect(fields.isValueNullable, isTrue);
      expect(fields.serialization, const TextPart(contentType: 'text/plain'));
    });

    test('sends a list of files in a pattern as binary parts', () {
      final files = ListModel(
        content: BinaryModel(context: context),
        context: context,
        name: null,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final body = object(
        'Upload',
        patternProperties: [pattern('^file_', files)],
      );

      expect(
        layout(body).dynamicFields.single.serialization,
        const RepeatedPart(
          item: FilePart(contentType: 'application/octet-stream'),
        ),
      );
    });

    test('lists the patterns of an allOf member', () {
      final extension = pattern('^x-', StringModel(context: context));
      final member = object(
        'Labels',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [extension],
      );
      final body = allOf('Combined', [object('Base'), member]);

      final fields = layout(body).dynamicFields.single;

      expect(fields.pattern, same(extension));
      expect(fields.source, same(member));
      expect(fields.members, [(model: member, index: 1)]);
      expect(fields.declaredWireNames, {'id'});
    });

    test('lists the additional properties of an allOf member', () {
      final value = StringModel(context: context);
      final member = object(
        'Labels',
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: value,
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );
      final body = allOf('Combined', [member]);

      final fields = layout(body).dynamicFields.single;

      expect(fields.pattern, isNull);
      expect(fields.valueModel, same(value));
      expect(fields.source, same(member));
      expect(fields.members, [(model: member, index: 0)]);
    });

    test('lists the additional properties of the allOf itself', () {
      final value = StringModel(context: context);
      final body = allOf(
        'Combined',
        [
          object(
            'Base',
            properties: [field('id', StringModel(context: context))],
          ),
        ],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: value,
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      final fields = layout(body).dynamicFields.single;

      expect(fields.pattern, isNull);
      expect(fields.valueModel, same(value));
      expect(fields.source, same(body));
      expect(fields.members, isEmpty);
      expect(fields.declaredWireNames, {'id'});
    });

    test('lists the patterns of a nested allOf member with its path', () {
      final member = object(
        'Labels',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );
      final inner = allOf('Inner', [object('Base'), member]);
      final body = allOf('Outer', [inner]);

      expect(layout(body).dynamicFields.single.members, [
        (model: inner, index: 0),
        (model: member, index: 1),
      ]);
    });

    test('leaves out the patterns of a read-only allOf member', () {
      final body = allOf('Combined', [
        object('Base'),
        object(
          'Labels',
          patternProperties: [pattern('^x-', StringModel(context: context))],
          isReadOnly: true,
        ),
      ]);

      expect(layout(body).dynamicFields, isEmpty);
    });

    test('lists an allOf member that is not an object', () {
      final member = AnyModel(context: context);
      final body = allOf('Combined', [object('Base'), member]);

      expect(layout(body).nonObjectModels, [same(member)]);
    });

    test('lists a body that is not an object', () {
      final body = StringModel(context: context);

      expect(layout(body).nonObjectModels, [same(body)]);
    });

    test('has no other models when the body and its members are objects', () {
      final body = allOf('Combined', [object('Base')]);

      expect(layout(body).nonObjectModels, isEmpty);
    });

    String? mergeError(PatternProperty left, PatternProperty right) => layout(
      allOf('Combined', [
        object(
          'Left',
          properties: [
            field('meta', object('LeftMeta', patternProperties: [left])),
          ],
        ),
        object(
          'Right',
          properties: [
            field('meta', object('RightMeta', patternProperties: [right])),
          ],
        ),
      ]),
    ).definitionError;

    const incompatible =
        'Multipart property "meta" has incompatible '
        'definitions (ClassModel and ClassModel).';

    test('merges objects when the same regex has the same value type', () {
      expect(
        mergeError(
          pattern('^x-', StringModel(context: context)),
          pattern('^x-', StringModel(context: context)),
        ),
        isNull,
      );
    });

    test('merges objects with different regexes', () {
      expect(
        mergeError(
          pattern('^x-', StringModel(context: context)),
          pattern('^y-', IntegerModel(context: context)),
        ),
        isNull,
      );
    });

    test('rejects merging when the same regex has different value types', () {
      expect(
        mergeError(
          pattern('^x-', StringModel(context: context)),
          pattern('^x-', IntegerModel(context: context)),
        ),
        incompatible,
      );
    });

    test('rejects merging when the same regex differs in nullability', () {
      expect(
        mergeError(
          pattern('^x-', StringModel(context: context)),
          pattern('^x-', StringModel(context: context), isValueNullable: true),
        ),
        incompatible,
      );
    });

    test('rejects merging when patterns inside allOf differ', () {
      final body = allOf('Combined', [
        object(
          'Left',
          properties: [
            field(
              'meta',
              allOf('LeftMeta', [
                object(
                  'LeftMember',
                  patternProperties: [
                    pattern('^x-', StringModel(context: context)),
                  ],
                ),
              ]),
            ),
          ],
        ),
        object(
          'Right',
          properties: [
            field(
              'meta',
              allOf('RightMeta', [
                object(
                  'RightMember',
                  patternProperties: [
                    pattern('^x-', IntegerModel(context: context)),
                  ],
                ),
              ]),
            ),
          ],
        ),
      ]);

      expect(
        layout(body).definitionError,
        'Multipart property "meta" has incompatible '
        'definitions (AllOfModel and AllOfModel).',
      );
    });
  });
}
