import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/multipart_header_plan.dart';
import 'package:tonik_generate/src/transport/multipart_limits.dart';

import 'multipart_test_support.dart';

void main() {
  final context = Context.initial().push('Upload');

  ClassModel object({
    List<PatternProperty> patternProperties = const [],
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
    bool isReadOnly = false,
  }) => ClassModel(
    name: 'Upload',
    context: context,
    properties: const [],
    unionKeys: const {},
    patternProperties: patternProperties,
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: isReadOnly,
    isWriteOnly: false,
  );

  AllOfModel allOf(List<Model> models) => AllOfModel(
    name: 'Combined',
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

  NamedMultipartLayout layout(Model model) => multipartRequestContentFixture(
    model: model,
    encoding: const {},
    rawContentType: 'multipart/form-data',
    examples: const [],
    wireContentType: null,
    textEncoding: TextEncoding.utf8,
  ).layout;

  final patterns = [
    PatternProperty(
      pattern: '^x-',
      isUnicode: true,
      model: StringModel(context: context),
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      nameOverride: null,
    ),
  ];

  test('rejects an allOf member with patterns', () {
    expect(
      multipartBodyLimit(layout(allOf([object(patternProperties: patterns)]))),
      'Dynamic multipart sources inside allOf are not supported '
      '(ClassModel at Upload).',
    );
  });

  test('ignores read-only patterns of an allOf member', () {
    final readOnlyPattern = PatternProperty(
      pattern: '^x-',
      isUnicode: true,
      model: StringModel(context: context),
      isValueNullable: false,
      isReadOnly: true,
      isWriteOnly: false,
      nameOverride: null,
    );

    expect(
      multipartBodyLimit(
        layout(
          allOf([
            object(patternProperties: [readOnlyPattern]),
          ]),
        ),
      ),
      isNull,
    );
  });

  test('ignores patterns of a read-only allOf member', () {
    expect(
      multipartBodyLimit(
        layout(
          allOf([
            object(),
            object(patternProperties: patterns, isReadOnly: true),
          ]),
        ),
      ),
      isNull,
    );
  });

  test('rejects a body that is not an object', () {
    expect(
      multipartBodyLimit(layout(StringModel(context: context))),
      'Unsupported multipart body root/member StringModel at Upload. '
      'Multipart bodies require a class, an alias to a supported model, or an '
      'allOf containing supported members.',
    );
  });

  test('rejects an allOf member that is not an object', () {
    expect(
      multipartBodyLimit(layout(allOf([object(), AnyModel(context: context)]))),
      'Unsupported multipart body root/member AnyModel at Upload. '
      'Multipart bodies require a class, an alias to a supported model, or an '
      'allOf containing supported members.',
    );
  });

  test('rejects arrays of tuples as map values', () {
    final pair = TupleModel(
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

    expect(
      multipartDynamicValueLimit(
        ListModel(
          content: pair,
          context: context,
          name: null,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      ),
      'Arrays of tuples are not supported for dynamic multipart values '
      '(Upload).',
    );
  });

  test('rejects arrays of arrays as map values', () {
    final row = ListModel(
      content: StringModel(context: context),
      context: context,
      name: null,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final table = ListModel(
      content: row,
      context: context,
      name: null,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    expect(
      multipartDynamicValueLimit(table),
      'Arrays of arrays are not supported for dynamic multipart values '
      '(Upload).',
    );
  });

  test('rejects map values that can never exist', () {
    expect(
      multipartDynamicValueLimit(
        NeverModel(context: context, isNullable: false),
      ),
      'Unsupported dynamic multipart value NeverModel (Upload).',
    );
  });

  test('rejects a map that contains itself through a named list', () {
    final tree = MapModel(
      valueModel: StringModel(context: context),
      context: context,
      name: 'Tree',
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    tree.valueModel = ListModel(
      content: tree,
      context: context,
      name: 'Trees',
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    expect(
      multipartDynamicValueLimit(tree),
      'Recursive collection types are not supported for dynamic '
      'multipart values.',
    );
  });

  test('accepts a map with a named map as its value', () {
    final labels = MapModel(
      valueModel: StringModel(context: context),
      context: context,
      name: 'Labels',
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final groups = MapModel(
      valueModel: labels,
      context: context,
      name: 'Groups',
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    expect(multipartDynamicValueLimit(groups), isNull);
  });

  test('reports an unsupported map before an unmatched encoding key', () {
    final content = multipartRequestContentFixture(
      model: object(
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      ),
      examples: const [],
      rawContentType: 'multipart/form-data',
      encoding: const {
        'unknown': PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          headers: null,
          style: null,
          explode: null,
          allowReserved: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      },
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    );

    expect(
      normalizeMultipartProperties(
        content,
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'api',
      ).runtimeEncodingError,
      'Untyped dynamic multipart values are not supported (Upload).',
    );
  });
}
