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

  final patterns = [
    PatternProperty(
      pattern: '^x-',
      isUnicode: true,
      model: StringModel(context: context),
      isValueNullable: false,
      nameOverride: null,
    ),
  ];

  test('rejects an allOf member with patterns', () {
    expect(
      multipartBodyLimit(allOf([object(patternProperties: patterns)])),
      'Dynamic multipart sources inside allOf are not supported '
      '(ClassModel at Upload).',
    );
  });

  test('ignores patterns of a read-only allOf member', () {
    expect(
      multipartBodyLimit(
        allOf([
          object(),
          object(patternProperties: patterns, isReadOnly: true),
        ]),
      ),
      isNull,
    );
  });

  test('rejects a body that is not an object', () {
    expect(
      multipartBodyLimit(StringModel(context: context)),
      'Unsupported multipart body root/member StringModel at Upload. '
      'Multipart bodies require a class, an alias to a supported model, or an '
      'allOf containing supported members.',
    );
  });

  test('rejects an allOf member that is not an object', () {
    expect(
      multipartBodyLimit(allOf([object(), AnyModel(context: context)])),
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
