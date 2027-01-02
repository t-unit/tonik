import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  final context = Context.initial();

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

  ClassModel object(String name, List<Property> properties) => ClassModel(
    name: name,
    properties: properties,
    context: context.push(name),
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  MultipartRequestContent content(Model model) => MultipartRequestContent(
    model: model,
    encoding: const {},
    rawContentType: 'multipart/form-data',
    examples: const [],
    wireContentType: null,
    textEncoding: TextEncoding.utf8,
  );

  test('keeps sources and effective content types on named parts', () {
    final label = field('label', StringModel(context: context));
    final file = field('file', BinaryModel(context: context));
    final body = content(object('Upload', [label, file]));

    expect(body.layout.definitionError, isNull);
    expect(body.layout.fields.map((part) => part.wireName), ['label', 'file']);
    expect(body.layout.fields.first.sources.single.property, same(label));
    expect(body.layout.fields.first.encoding.contentType, ContentType.text);
    expect(body.layout.fields.first.encoding.wireContentType, 'text/plain');
    expect(body.layout.fields.last.sources.single.property, same(file));
    expect(body.layout.fields.last.encoding.contentType, ContentType.bytes);
    expect(
      body.layout.fields.last.encoding.wireContentType,
      'application/octet-stream',
    );
    expect(body.layout.fields.first.encoding.rawContentType, 'text/plain');
  });

  test('allOf model replacement swaps the complete layout', () {
    final first = object('First', [
      field('old', StringModel(context: context)),
    ]);
    final second = object('Second', [
      field('new', BinaryModel(context: context)),
    ]);
    final body = content(first);
    final firstLayout = body.layout;

    expect(body.model, same(first));
    expect(body.layout.fields.single.wireName, 'old');

    body.normalizeAllOf((_) => second);

    expect(body.model, same(second));
    expect(body.layout, isNot(same(firstLayout)));
    expect(firstLayout.fields.single.wireName, 'old');
    expect(body.layout.fields.single.wireName, 'new');
    expect(body.layout.fields.single.encoding.contentType, ContentType.bytes);
  });

  test('resolves sources when allOf normalization replaces the root', () {
    final property = field('label', StringModel(context: context));
    final member = object('Member', [property]);
    final root = AllOfModel(
      name: 'Wrapped',
      models: [
        AnyModel(context: context),
        member,
      ],
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );
    const encoding = {
      'label': PartEncoding(
        contentType: ContentType.json,
        rawContentType: 'application/json',
        wireContentType: 'application/json',
        textEncoding: TextEncoding.utf8,
        headers: null,
        style: null,
        explode: null,
        allowReserved: null,
      ),
    };
    final body = MultipartRequestContent(
      model: root,
      encoding: encoding,
      rawContentType: 'multipart/form-data',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    );
    expect(
      body.layout.fields.single.sources.single.members.single.model,
      same(member),
    );
    final requestBody = RequestBodyObject(
      name: 'Request',
      context: context,
      description: null,
      isRequired: true,
      content: {body},
    );
    final document = ApiDocument(
      title: 'Test',
      version: '1',
      summary: null,
      description: null,
      contact: null,
      license: null,
      termsOfService: null,
      externalDocs: null,
      models: {root, member},
      responseHeaders: const {},
      requestHeaders: const {},
      servers: const {},
      operations: const {},
      responses: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      requestBodies: {requestBody},
    );

    const AllOfNormalizer(normalizeSingleMembers: true).apply(document);

    expect(body.model, isA<AliasModel>());
    expect(body.model, same(body.layout.model));
    expect(body.layout.fields.single.sources.single.members, isEmpty);
    expect(body.layout.fields.single.sources.single.property, same(property));
    expect(body.layout.fields.single.encoding.contentType, ContentType.json);
  });

  test('retains repeated source identities and merge policy', () {
    final leftField = field('tag', StringModel(context: context));
    final rightField = field('tag', StringModel(context: context));
    final left = object('Left', [leftField]);
    final right = object('Right', [rightField]);
    final root = AllOfModel(
      name: 'Combined',
      models: [left, right],
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );
    final body = content(root);
    final layout = body.layout;
    final part = layout.fields.single;

    expect(part.sources, hasLength(2));
    expect(part.sources.first.members.single.model, same(left));
    expect(part.sources.first.members.single.index, 0);
    expect(part.sources.last.members.single.model, same(right));
    expect(part.sources.last.members.single.index, 1);
    expect(part.sources.first.property, same(leftField));
    expect(part.sources.last.property, same(rightField));
    expect(part.mergePolicy, MultipartMergePolicy.dynamicValues);
    expect(layout.fields.clear, throwsUnsupportedError);
    expect(part.sources.clear, throwsUnsupportedError);
    expect(part.sources.first.members.clear, throwsUnsupportedError);

    left.properties = const [];
    body.refreshLayoutAfterPropertyExclusion();

    expect(body.layout.fields.single.sources, hasLength(1));
    expect(body.layout.fields.single.sources.single.property, same(rightField));
    expect(body.layout.fields.single.mergePolicy, MultipartMergePolicy.single);
  });

  test('merges a repeated allOf string as a plain value', () {
    AllOfModel allOf(String name, List<Model> models) => AllOfModel(
      name: name,
      models: models,
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );
    final code = allOf('Code', [
      StringModel(context: context),
      StringModel(context: context),
    ]);
    final body = content(
      allOf('Combined', [
        object('Left', [field('code', code)]),
        object('Right', [field('code', code)]),
      ]),
    );

    expect(
      body.layout.fields.single.mergePolicy,
      MultipartMergePolicy.dynamicValues,
    );
  });

  test('keeps named part order when a repeated source is excluded', () {
    final deprecatedTag = field('tag', StringModel(context: context));
    final other = field('other', StringModel(context: context));
    final activeTag = field('tag', StringModel(context: context));
    final left = object('Left', [deprecatedTag, other]);
    final right = object('Right', [activeTag]);
    final root = AllOfModel(
      name: 'Combined',
      models: [left, right],
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );
    final body = content(root);

    expect(body.layout.fields.map((part) => part.wireName), ['tag', 'other']);
    expect(body.layout.fields.first.sources, hasLength(2));

    left.properties = [other];
    body.refreshLayoutAfterPropertyExclusion();

    expect(body.layout.fields.map((part) => part.wireName), ['tag', 'other']);
    expect(body.layout.fields.first.sources.single.property, same(activeTag));
    expect(body.layout.fields.first.mergePolicy, MultipartMergePolicy.single);
    expect(body.layout.fields.last.sources.single.property, same(other));
  });

  test('excluding a field adds its encoding key to an existing error', () {
    final tagged = field('tag', StringModel(context: context));
    final model = object('Upload', [tagged]);
    const partEncoding = PartEncoding(
      contentType: ContentType.text,
      rawContentType: 'text/plain',
      wireContentType: 'text/plain',
      textEncoding: TextEncoding.utf8,
      headers: null,
      style: null,
      explode: null,
      allowReserved: null,
    );
    final body = MultipartRequestContent(
      model: model,
      encoding: const {'unknown': partEncoding, 'tag': partEncoding},
      rawContentType: 'multipart/form-data',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    );

    expect(
      body.layout.definitionError,
      'Multipart encoding references properties that are not writable or '
      'do not exist in the body model: unknown.',
    );

    model.properties = const [];
    body.refreshLayoutAfterPropertyExclusion();

    expect(body.layout.fields, isEmpty);
    expect(
      body.layout.definitionError,
      'Multipart encoding references properties that are not writable or '
      'do not exist in the body model: unknown, tag.',
    );
  });

  test('excluding a field updates additional-property names', () {
    final tagged = field('tag', StringModel(context: context));
    final model = object('Upload', [tagged])
      ..additionalPropertiesPolicy = AllowedAdditionalProperties(
        valueModel: StringModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      );
    final body = content(model);

    expect(body.layout.dynamicFields.single.declaredWireNames, {'tag'});

    model.properties = const [];
    body.refreshLayoutAfterPropertyExclusion();

    expect(body.layout.fields, isEmpty);
    expect(body.layout.dynamicFields.single.declaredWireNames, isEmpty);
  });

  test('copies declared encodings before resolving parts', () {
    final model = object('Upload', [
      field('tag', StringModel(context: context)),
    ]);
    final encoding = <String, PartEncoding>{};
    final body = MultipartRequestContent(
      model: model,
      encoding: encoding,
      rawContentType: 'multipart/form-data',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    );

    encoding['unknown'] = const PartEncoding(
      contentType: ContentType.text,
      rawContentType: 'text/plain',
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
      headers: null,
      style: null,
      explode: null,
      allowReserved: null,
    );

    expect(body.layout.definitionError, isNull);
    expect(body.layout.fields.single.wireName, 'tag');
  });

  test('distinguishes two uses of the same allOf member', () {
    final member = object('Shared', [
      field('tag', StringModel(context: context)),
    ]);
    final root = AllOfModel(
      name: 'Combined',
      models: [member, member],
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    final sources = content(root).layout.fields.single.sources;

    expect(sources, hasLength(2));
    expect(sources.first.members.single.index, 0);
    expect(sources.last.members.single.index, 1);
  });

  group('tuples', () {
    TupleModel pair() => TupleModel(
      name: 'Pair',
      elements: [
        TupleElement(
          model: StringModel(context: context),
          isNullable: false,
          isRequired: true,
        ),
      ],
      rest: null,
      isRestNullable: false,
      rejectsExtraItems: false,
      context: context,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    test('leave an undeclared content type to each position', () {
      final body = MultipartRequestContent(
        model: object('Upload', [field('pair', pair())]),
        encoding: const {
          'pair': PartEncoding(
            contentType: null,
            rawContentType: null,
            wireContentType: null,
            textEncoding: TextEncoding.latin1,
            headers: {},
            style: null,
            explode: null,
            allowReserved: null,
          ),
        },
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      );

      expect(
        body.layout.fields.single.encoding,
        const PartEncoding(
          contentType: null,
          rawContentType: null,
          wireContentType: null,
          textEncoding: TextEncoding.latin1,
          headers: {},
          style: null,
          explode: null,
          allowReserved: null,
        ),
      );
    });

    test('in two allOf members merge only when they have the same shape', () {
      TupleModel tuple(
        List<({Model model, bool isNullable})> positions, {
        Model? rest,
        bool isRestNullable = false,
      }) => TupleModel(
        name: null,
        elements: [
          for (final position in positions)
            TupleElement(
              model: position.model,
              isNullable: position.isNullable,
              isRequired: true,
            ),
        ],
        rest: rest,
        isRestNullable: isRestNullable,
        rejectsExtraItems: false,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      String? mergeError(TupleModel left, TupleModel right) => content(
        AllOfModel(
          name: 'Combined',
          models: [
            object('Left', [field('pair', left)]),
            object('Right', [field('pair', right)]),
          ],
          context: context,
          description: null,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
      ).layout.definitionError;
      final integer = (
        model: IntegerModel(context: context),
        isNullable: false,
      );
      final string = (model: StringModel(context: context), isNullable: false);
      const incompatible =
          'Multipart property "pair" has incompatible definitions '
          '(TupleModel and TupleModel).';

      expect(
        mergeError(
          tuple([integer, string], rest: StringModel(context: context)),
          tuple([integer, string], rest: StringModel(context: context)),
        ),
        isNull,
      );
      expect(
        mergeError(tuple([integer, string]), tuple([integer])),
        incompatible,
      );
      expect(
        mergeError(
          tuple([integer, string]),
          tuple([integer, (model: string.model, isNullable: true)]),
        ),
        incompatible,
      );
      expect(
        mergeError(tuple([integer, string]), tuple([integer, integer])),
        incompatible,
      );
      expect(
        mergeError(
          tuple([integer], rest: StringModel(context: context)),
          tuple([integer]),
        ),
        incompatible,
      );
      expect(
        mergeError(
          tuple([integer], rest: StringModel(context: context)),
          tuple(
            [integer],
            rest: StringModel(context: context),
            isRestNullable: true,
          ),
        ),
        incompatible,
      );
    });
  });

  group('item and value nullability in two allOf members', () {
    final string = StringModel(context: context);
    final nullableString = AliasModel(
      name: 'LegacyLabel',
      model: string,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isNullable: true,
      isReadOnly: false,
      isWriteOnly: false,
    );

    ListModel list(Model content, {bool isContentNullable = false}) =>
        ListModel(
          content: content,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: isContentNullable,
          isReadOnly: false,
          isWriteOnly: false,
        );

    MapModel map(Model value, {bool isValueNullable = false}) => MapModel(
      valueModel: value,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isValueNullable: isValueNullable,
      isReadOnly: false,
      isWriteOnly: false,
    );

    TupleModel tuple(Model rest, {bool isRestNullable = false}) => TupleModel(
      name: null,
      elements: [
        TupleElement(
          model: IntegerModel(context: context),
          isNullable: false,
          isRequired: true,
        ),
      ],
      rest: rest,
      isRestNullable: isRestNullable,
      rejectsExtraItems: false,
      context: context,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    String? mergeError(Model left, Model right) => content(
      AllOfModel(
        name: 'Combined',
        models: [
          object('Left', [field('labels', left)]),
          object('Right', [field('labels', right)]),
        ],
        context: context,
        description: null,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      ),
    ).layout.definitionError;

    test('rejects a list whose second member has a nullable item model', () {
      expect(
        mergeError(list(string), list(nullableString)),
        'Multipart property "labels" has incompatible definitions '
        '(ListModel and ListModel).',
      );
    });

    test('rejects a list whose first member has a nullable item model', () {
      expect(
        mergeError(list(nullableString), list(string)),
        'Multipart property "labels" has incompatible definitions '
        '(ListModel and ListModel).',
      );
    });

    test('merges lists that allow null inline and in the item model', () {
      expect(
        mergeError(list(string, isContentNullable: true), list(nullableString)),
        isNull,
      );
    });

    test('rejects a list of files with one nullable item model', () {
      final file = BinaryModel(context: context);
      final nullableFile = AliasModel(
        name: 'LegacyFile',
        model: file,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: true,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        mergeError(list(file), list(nullableFile)),
        'Multipart property "labels" has incompatible definitions '
        '(ListModel and ListModel).',
      );
    });

    test('rejects a list of objects with one nullable class', () {
      final nullableObject = ClassModel(
        name: 'LegacyAuthor',
        properties: [field('name', string)],
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: true,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        mergeError(
          list(object('Author', [field('name', string)])),
          list(nullableObject),
        ),
        'Multipart property "labels" has incompatible definitions '
        '(ListModel and ListModel).',
      );
    });

    test('rejects a map whose second member has a nullable value model', () {
      expect(
        mergeError(map(string), map(nullableString)),
        'Multipart property "labels" has incompatible definitions '
        '(MapModel and MapModel).',
      );
    });

    test('rejects a map whose first member has a nullable value model', () {
      expect(
        mergeError(map(nullableString), map(string)),
        'Multipart property "labels" has incompatible definitions '
        '(MapModel and MapModel).',
      );
    });

    test('merges maps that allow null inline and in the value model', () {
      expect(
        mergeError(map(string, isValueNullable: true), map(nullableString)),
        isNull,
      );
    });

    test('rejects a tuple whose second member has a nullable rest model', () {
      expect(
        mergeError(tuple(string), tuple(nullableString)),
        'Multipart property "labels" has incompatible definitions '
        '(TupleModel and TupleModel).',
      );
    });

    test('rejects a tuple whose first member has a nullable rest model', () {
      expect(
        mergeError(tuple(nullableString), tuple(string)),
        'Multipart property "labels" has incompatible definitions '
        '(TupleModel and TupleModel).',
      );
    });

    test('merges tuples that allow null inline and in the rest model', () {
      expect(
        mergeError(tuple(string, isRestNullable: true), tuple(nullableString)),
        isNull,
      );
    });
  });
}
