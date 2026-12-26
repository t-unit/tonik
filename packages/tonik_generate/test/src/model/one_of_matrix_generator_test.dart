import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late OneOfGenerator generator;
  late NameManager nameManager;
  late NameGenerator nameGenerator;
  late Context context;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    generator = OneOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('toMatrix', () {
    test('generates toMatrix method with correct signature', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'PrimitiveChoice',
        models: [
          (discriminatorValue: 'i', model: IntegerModel(context: context)),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'PrimitiveChoice');

      final toMatrixMethod = baseClass.methods.firstWhere(
        (m) => m.name == 'toMatrix',
      );

      expect(toMatrixMethod.returns?.accept(emitter).toString(), 'String');
      expect(toMatrixMethod.requiredParameters.length, 1);
      expect(toMatrixMethod.requiredParameters.first.name, 'paramName');
      expect(
        toMatrixMethod.requiredParameters.first.type
            ?.accept(emitter)
            .toString(),
        'String',
      );
      expect(toMatrixMethod.optionalParameters.length, 2);
      expect(
        toMatrixMethod.optionalParameters.map((p) => p.name),
        containsAll(['explode', 'allowEmpty']),
      );
    });

    test('generates toMatrix for primitive-only variants', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'PrimitiveChoice',
        models: [
          (discriminatorValue: 'i', model: IntegerModel(context: context)),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'PrimitiveChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            PrimitiveChoiceI(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            PrimitiveChoiceS(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for class variants with discriminator', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'A',
        properties: [
          Property(
            name: 'id',
            model: IntegerModel(context: context),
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
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Choice',
        models: [(discriminatorValue: 'a', model: classA)],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Choice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            ChoiceA(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for mixed variants with discriminator', () {
      final classM = ClassModel(
        isDeprecated: false,
        name: 'M',
        properties: [
          Property(
            name: 'flag',
            model: BooleanModel(context: context),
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
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'MixedChoice',
        models: [
          (discriminatorValue: 'm', model: classM),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        discriminator: 'kind',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'MixedChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            MixedChoiceM(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            MixedChoiceS(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for mixed encoding shape with discriminator', () {
      final listModel = ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'MixedEncodingChoice',
        models: [
          (discriminatorValue: 'list', model: listModel),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere(
        (c) => c.name == 'MixedEncodingChoice',
      );
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            MixedEncodingChoiceList(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            MixedEncodingChoiceS(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for complex variants without discriminator', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'A',
        properties: [
          Property(
            name: 'id',
            model: IntegerModel(context: context),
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
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final classB = ClassModel(
        isDeprecated: false,
        name: 'B',
        properties: [
          Property(
            name: 'name',
            model: StringModel(context: context),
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
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'ComplexChoice',
        models: [
          (discriminatorValue: null, model: classA),
          (discriminatorValue: null, model: classB),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'ComplexChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            ComplexChoiceA(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            ComplexChoiceB(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for enum variants', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StatusChoice',
        models: [
          (discriminatorValue: 'status', model: enumModel),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'StatusChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StatusChoiceStatus(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StatusChoiceS(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for list variant with mixed encoding', () {
      final listModel = ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'ListChoice',
        models: [(discriminatorValue: 'list', model: listModel)],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'ListChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            ListChoiceList(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test(
      'generates toMatrix for multiple class variants with discriminator',
      () {
        final classA = ClassModel(
          isDeprecated: false,
          name: 'A',
          properties: [
            Property(
              name: 'a',
              model: StringModel(context: context),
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
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final classB = ClassModel(
          isDeprecated: false,
          name: 'B',
          properties: [
            Property(
              name: 'b',
              model: IntegerModel(context: context),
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
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final classC = ClassModel(
          isDeprecated: false,
          name: 'C',
          properties: [
            Property(
              name: 'c',
              model: BooleanModel(context: context),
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
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = OneOfModel(
          isDeprecated: false,
          name: 'MultiChoice',
          models: [
            (discriminatorValue: 'a', model: classA),
            (discriminatorValue: 'b', model: classB),
            (discriminatorValue: 'c', model: classC),
          ],
          discriminator: 'type',
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'MultiChoice');
        final generated = format(baseClass.accept(emitter).toString());

        const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            MultiChoiceA(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            MultiChoiceB(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
            MultiChoiceC(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      },
    );

    test('generates toMatrix for nested OneOf variants', () {
      final innerOneOf = OneOfModel(
        isDeprecated: false,
        name: 'Inner',
        models: [
          (discriminatorValue: 'i', model: IntegerModel(context: context)),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Outer',
        models: [
          (discriminatorValue: 'inner', model: innerOneOf),
          (discriminatorValue: 'b', model: BooleanModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Outer');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            OuterInner(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            OuterB(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for single primitive variant', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'SingleChoice',
        models: [
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'SingleChoice');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            SingleChoiceS(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for single class variant with discriminator', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'A',
        properties: [
          Property(
            name: 'value',
            model: StringModel(context: context),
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
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'SingleClassChoice',
        models: [(discriminatorValue: 'a', model: classA)],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere(
        (c) => c.name == 'SingleClassChoice',
      );
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(String paramName, {required bool explode, required bool allowEmpty}) {
          return switch (this) {
            SingleClassChoiceA(:final value) => value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });
  });

  group('toMatrix with list models', () {
    test('generates toMatrix for OneOf with List<String> variant', () {
      final listModel = ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StringOrList',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: listModel),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'StringOrList');
      final generated = format(baseClass.accept(emitter).toString());

      // For List<String>, should call toMatrix directly (no mapping needed)
      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StringOrListString(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StringOrListList(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for OneOf with List<int> variant', () {
      final listModel = ListModel(
        content: IntegerModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StringOrIntList',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: listModel),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'StringOrIntList');
      final generated = format(baseClass.accept(emitter).toString());

      // For List<int>, should map each element to string then call toMatrix
      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StringOrIntListString(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StringOrIntListList(:final value) =>
              value
                  .map<String>(
                    (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                  )
                  .toList()
                  .toMatrix(
                    paramName,
                    explode: explode,
                    allowEmpty: allowEmpty,
                    alreadyEncoded: true,
                  ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for OneOf with List<DateTime> variant', () {
      final listModel = ListModel(
        content: DateTimeModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StringOrDateTimeList',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: listModel),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere(
        (c) => c.name == 'StringOrDateTimeList',
      );
      final generated = format(baseClass.accept(emitter).toString());

      // For List<DateTime>, should map each element to string then
      // call toMatrix
      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StringOrDateTimeListString(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StringOrDateTimeListList(:final value) =>
              value
                  .map<String>(
                    (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                  )
                  .toList()
                  .toMatrix(
                    paramName,
                    explode: explode,
                    allowEmpty: allowEmpty,
                    alreadyEncoded: true,
                  ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for OneOf with List<Enum> variant', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final listModel = ListModel(
        content: enumModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StringOrEnumList',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: listModel),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'StringOrEnumList');
      final generated = format(baseClass.accept(emitter).toString());

      // For List<Enum>, should map each element to string then call toMatrix
      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StringOrEnumListString(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StringOrEnumListList(:final value) =>
              value
                  .map<String>(
                    (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                  )
                  .toList()
                  .toMatrix(
                    paramName,
                    explode: explode,
                    allowEmpty: allowEmpty,
                    alreadyEncoded: true,
                  ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'generates EncodingException for OneOf with List<ClassModel> variant',
      () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'Row',
          properties: [
            Property(
              name: 'id',
              model: StringModel(context: context),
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
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final listOfClassModel = ListModel(
          content: classModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = OneOfModel(
          isDeprecated: false,
          name: 'RowsOrModel',
          models: [
            (discriminatorValue: null, model: listOfClassModel),
            (discriminatorValue: null, model: classModel),
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'RowsOrModel');
        final generated = format(baseClass.accept(emitter).toString());

        const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            RowsOrModelList() => throw EncodingException(
              'Lists with complex content cannot be matrix-encoded',
            ),
            RowsOrModelRow(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
          };
        }
      ''';
        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      },
    );

    test('binds list-of-map values only in supported matrix branches', () {
      final integerMaps = ListModel(
        content: MapModel(
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        name: 'IntegerMaps',
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final userMaps = ListModel(
        content: MapModel(
          valueModel: ClassModel(
            isDeprecated: false,
            name: 'User',
            properties: [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        name: 'UserMaps',
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = OneOfModel(
        isDeprecated: false,
        name: 'MapListChoice',
        models: [
          (discriminatorValue: null, model: integerMaps),
          (discriminatorValue: null, model: userMaps),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final baseClass = generator.generateClasses(model).first;
      final toMatrix = baseClass.methods.firstWhere(
        (method) => method.name == 'toMatrix',
      );
      final generated = format(toMatrix.accept(emitter).toString());

      const expected = '''
        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            MapListChoiceIntegerMaps(:final value) => value
                .map<String>(
                  (e) => e
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString())))
                      .toMatrix(
                        paramName,
                        explode: explode,
                        allowEmpty: allowEmpty,
                      ),
                )
                .toList()
                .toMatrix(
                  paramName,
                  explode: explode,
                  allowEmpty: allowEmpty,
                  alreadyEncoded: true,
                ),
            MapListChoiceUserMaps() => throw EncodingException(
              'List of maps with complex value types cannot be matrix-encoded.',
            ),
          };
        }
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('keeps the null guard for nullable unsupported map lists', () {
      final userMaps = ListModel(
        content: MapModel(
          valueModel: ClassModel(
            isDeprecated: false,
            name: 'User',
            properties: [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        name: 'UserMaps',
        nameOverride: null,
        isNullable: true,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = OneOfModel(
        isDeprecated: false,
        name: 'NullableMapListChoice',
        models: [(discriminatorValue: null, model: userMaps)],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final baseClass = generator.generateClasses(model).first;
      final toMatrix = baseClass.methods.firstWhere(
        (method) => method.name == 'toMatrix',
      );
      final generated = format(toMatrix.accept(emitter).toString());

      const expected = '''
        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            NullableMapListChoiceUserMaps(:final value) => value == null
                ? ''
                : throw EncodingException(
                    'List of maps with complex value types cannot be matrix-encoded.',
                  ),
          };
        }
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix for OneOf with only list variants', () {
      final listStringModel = ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final listIntModel = ListModel(
        content: IntegerModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'StringListOrIntList',
        models: [
          (discriminatorValue: null, model: listStringModel),
          (discriminatorValue: null, model: listIntModel),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere(
        (c) => c.name == 'StringListOrIntList',
      );
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            StringListOrIntListList(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
            StringListOrIntListListModel(:final value) =>
              value
                  .map<String>(
                    (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                  )
                  .toList()
                  .toMatrix(
                    paramName,
                    explode: explode,
                    allowEmpty: allowEmpty,
                    alreadyEncoded: true,
                  ),
          };
        }
      ''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
