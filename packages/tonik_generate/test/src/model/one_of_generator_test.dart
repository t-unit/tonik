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

  test('generates simple encoding shape getter for primitive oneOf', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (discriminatorValue: null, model: IntegerModel(context: context)),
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
    final baseClass = classes.firstWhere((c) => c.name == 'Value');
    final generated = format(baseClass.accept(emitter).toString());

    const expectedGetter = '''
      EncodingShape get currentEncodingShape {
        return switch (this) {
          ValueString() => EncodingShape.simple,
          ValueInt() => EncodingShape.simple,
        };
      }
    ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedGetter)),
    );
  });

  test('generates complex encoding shape getter for class oneOf', () {
    final classA = ClassModel(
      isDeprecated: false,
      name: 'A',
      properties: const [],
      context: context,
      examples: const [],
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final classB = ClassModel(
      isDeprecated: false,
      name: 'B',
      properties: const [],
      context: context,
      examples: const [],
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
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
    final baseClass = classes.firstWhere((c) => c.name == 'Value');
    final generated = format(baseClass.accept(emitter).toString());

    const expectedGetter = '''
      EncodingShape get currentEncodingShape {
        return switch (this) {
          ValueA(:final value) => value.currentEncodingShape,
          ValueB(:final value) => value.currentEncodingShape,
        };
      }
    ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedGetter)),
    );
  });

  group('doc comments', () {
    test('generates sealed class with doc comment from description', () {
      final model = OneOfModel(
        isDeprecated: false,
        description: 'Represents either a string or an integer value',
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      expect(baseClass.docs, [
        '/// Represents either a string or an integer value',
      ]);
    });

    test('generates sealed class with multiline doc comment', () {
      final model = OneOfModel(
        isDeprecated: false,
        description: 'A flexible value type.\nCan be string or integer.',
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      expect(baseClass.docs, [
        '/// A flexible value type.',
        '/// Can be string or integer.',
      ]);
    });

    test(
      'generates sealed class without doc comment when description is null',
      () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'Value',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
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
        final baseClass = classes.firstWhere((c) => c.name == 'Value');

        expect(baseClass.docs, isEmpty);
      },
    );

    test(
      'generates sealed class without doc comment when description is empty',
      () {
        final model = OneOfModel(
          isDeprecated: false,
          description: '',
          name: 'Value',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'Value');

        expect(baseClass.docs, isEmpty);
      },
    );

    test('renders sealed-class-level examples', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        context: context,
        examples: const [
          DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      expect(baseClass.docs, [
        '/// **Example**:',
        '/// ```json',
        '/// 1',
        '/// ```',
      ]);
    });

    test('appends examples after description', () {
      final model = OneOfModel(
        isDeprecated: false,
        description: 'A flexible value',
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        context: context,
        examples: const [
          DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ],
        nameOverride: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      expect(baseClass.docs, [
        '/// A flexible value',
        '///',
        '/// **Example**:',
        '/// ```json',
        '/// 1',
        '/// ```',
      ]);
    });
  });

  test('generates sealed class extending CompositeParameterEncodable', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (discriminatorValue: null, model: IntegerModel(context: context)),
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
    final baseClass = classes.firstWhere((c) => c.name == 'Value');

    expect(baseClass.extend?.symbol, 'CompositeParameterEncodable');
    expect(baseClass.extend?.url, 'package:tonik_util/tonik_util.dart');
    expect(baseClass.implements, isEmpty);
  });

  test('sealed class passes its own name to the base class', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (discriminatorValue: null, model: IntegerModel(context: context)),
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

    final constructor = generator
        .generateClasses(model)
        .firstWhere((c) => c.name == 'Value')
        .constructors
        .singleWhere((c) => c.name == null);
    final library = Library(
      (b) => b.body.add(
        Class(
          (c) => c
            ..name = 'Value'
            ..constructors.add(constructor),
        ),
      ),
    );

    expect(format(library.accept(emitter).toString()), '''
class Value {
  const Value() : super(r'Value');
}
''');
  });

  test('generates mixed encoding shape getter for mixed oneOf', () {
    final classA = ClassModel(
      isDeprecated: false,
      name: 'A',
      properties: const [],
      context: context,
      examples: const [],
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (discriminatorValue: null, model: classA),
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
    final baseClass = classes.firstWhere((c) => c.name == 'Value');
    final generated = format(baseClass.accept(emitter).toString());

    const expectedGetter = '''
      EncodingShape get currentEncodingShape {
        return switch (this) {
          ValueString() => EncodingShape.simple,
          ValueA(:final value) => value.currentEncodingShape,
        };
      }
    ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedGetter)),
    );
  });

  test('generates sealed class with standard constructor', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Result',
      models: [
        (discriminatorValue: 'success', model: StringModel(context: context)),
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
    expect(classes, hasLength(2));
    final baseClass = classes.firstWhere((c) => c.name == 'Result');
    expect(baseClass.sealed, isTrue);

    // Base class should have a default const constructor,
    // fromSimple, fromForm, and fromJson factories
    expect(baseClass.constructors.length, 4);
    final baseConstructor = baseClass.constructors.firstWhere(
      (c) => c.name == null,
    );
    expect(baseConstructor.constant, isTrue);
    expect(baseConstructor.factory, isFalse);

    final fromSimple = baseClass.constructors.firstWhere(
      (c) => c.name == 'fromSimple',
    );
    expect(fromSimple.factory, isTrue);
    expect(
      fromSimple.requiredParameters.first.type?.accept(emitter).toString(),
      'String?',
    );
    expect(fromSimple.optionalParameters.first.name, 'explode');
    expect(
      fromSimple.optionalParameters.first.type?.accept(emitter).toString(),
      'bool',
    );
    final successClass = classes.firstWhere((c) => c.name == 'ResultSuccess');
    expect(successClass.extend?.symbol, 'Result');

    // Success subclass should have one constructor
    expect(successClass.constructors, hasLength(1));
    final successConstructor = successClass.constructors.first;
    expect(successConstructor.name, isNull);
    expect(successConstructor.constant, isTrue);

    // Success subclass should have a value field
    expect(successClass.fields, hasLength(1));
    final successField = successClass.fields.first;
    expect(successField.name, 'value');
    expect(successField.type?.accept(emitter).toString(), 'String');
    expect(successField.modifier, FieldModifier.final$);
  });

  test('generates subclasses for each model in oneOf', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Result',
      models: [
        (discriminatorValue: 'success', model: StringModel(context: context)),
        (discriminatorValue: 'error', model: IntegerModel(context: context)),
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
    expect(classes, hasLength(3));
    final baseClass = classes.firstWhere((c) => c.name == 'Result');
    expect(baseClass.sealed, isTrue);
    expect(baseClass.constructors.length, 4);
    expect(
      baseClass.constructors.firstWhere((c) => c.name == null).constant,
      isTrue,
    );
    expect(
      baseClass.constructors.firstWhere((c) => c.name == 'fromSimple').factory,
      isTrue,
    );
    final successClass = classes.firstWhere((c) => c.name == 'ResultSuccess');
    expect(successClass.extend?.symbol, 'Result');
    expect(successClass.constructors, hasLength(1));
    expect(successClass.constructors.first.constant, isTrue);
    expect(successClass.fields, hasLength(1));
    expect(successClass.fields.first.name, 'value');
    expect(
      successClass.fields.first.type?.accept(emitter).toString(),
      'String',
    );
    final errorClass = classes.firstWhere((c) => c.name == 'ResultError');
    expect(errorClass.extend?.symbol, 'Result');
    expect(errorClass.constructors, hasLength(1));
    expect(errorClass.constructors.first.constant, isTrue);
    expect(errorClass.fields, hasLength(1));
    expect(errorClass.fields.first.name, 'value');
    expect(errorClass.fields.first.type?.accept(emitter).toString(), 'int');
  });

  test('uses model name when discriminator value is not available', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Result',
      models: [
        (
          discriminatorValue: null,
          model: ClassModel(
            isDeprecated: false,
            name: 'Success',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
        (
          discriminatorValue: null,
          model: ClassModel(
            isDeprecated: false,
            name: 'Error',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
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
    expect(classes, hasLength(3));
    final baseClass = classes.firstWhere((c) => c.name == 'Result');
    expect(baseClass.sealed, isTrue);
    expect(baseClass.constructors.length, 4);
    expect(
      baseClass.constructors.firstWhere((c) => c.name == null).constant,
      isTrue,
    );
    expect(
      baseClass.constructors.firstWhere((c) => c.name == 'fromSimple').factory,
      isTrue,
    );
    final successClass = classes.firstWhere((c) => c.name == 'ResultSuccess');
    expect(successClass.extend?.symbol, 'Result');
    expect(successClass.constructors, hasLength(1));
    final errorClass = classes.firstWhere((c) => c.name == 'ResultError');
    expect(errorClass.extend?.symbol, 'Result');
    expect(errorClass.constructors, hasLength(1));
  });

  test('handles nested models correctly', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Result',
      models: [
        (
          discriminatorValue: 'data',
          model: ListModel(
            content: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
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
    expect(classes, hasLength(2));
    final baseClass = classes.firstWhere((c) => c.name == 'Result');
    expect(baseClass.sealed, isTrue);
    expect(baseClass.constructors.length, 4);
    expect(
      baseClass.constructors.firstWhere((c) => c.name == null).constant,
      isTrue,
    );
    expect(
      baseClass.constructors.firstWhere((c) => c.name == 'fromSimple').factory,
      isTrue,
    );
    final dataClass = classes.firstWhere((c) => c.name == 'ResultData');
    expect(dataClass.extend?.symbol, 'Result');
    expect(dataClass.constructors, hasLength(1));
    expect(dataClass.constructors.first.constant, isTrue);
    expect(dataClass.fields, hasLength(1));
    expect(dataClass.fields.first.name, 'value');
    expect(
      dataClass.fields.first.type?.accept(emitter).toString(),
      'List<String>',
    );
  });

  test('fromJson factory includes proper catch clause with on Object', () {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'TestOneOf',
      models: [
        (
          discriminatorValue: null,
          model: ClassModel(
            isDeprecated: false,
            name: 'TestClass',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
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
    final baseClass = classes.firstWhere((c) => c.name == 'TestOneOf');
    final generatedCode = format(baseClass.accept(emitter).toString());
    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace('factory TestOneOf.fromJson(Object? json)')),
    );
    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace('on Object catch (_) {}')),
    );
  });

  group('subclass equals', () {
    test('generates equals method for primitive type', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (discriminatorValue: 'success', model: StringModel(context: context)),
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
      final successClass = classes.firstWhere((c) => c.name == 'ResultSuccess');

      const expectedClass = '''
        @immutable
        class ResultSuccess extends Result {
          const ResultSuccess(this.value);

          final String value;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is ResultSuccess && other.value == this.value;
          }

          @override
          int get hashCode => this.value.hashCode;
        }
      ''';

      expect(
        collapseWhitespace(format(successClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });

    test('generates equals method for collection type', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (
            discriminatorValue: 'strings',
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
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
      final listClass = classes.firstWhere((c) => c.name == 'ResultStrings');

      const expectedMethod = r'''
        @immutable
        class ResultStrings extends Result {
          const ResultStrings(this.value);
          final List<String> value;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            const _$deepEquals = DeepCollectionEquality();
            return other is ResultStrings && _$deepEquals.equals(other.value, this.value);
          }

          @override
          int get hashCode {
            const deepEquals = DeepCollectionEquality();
            return deepEquals.hash(this.value);
          }
        }
      ''';

      expect(
        collapseWhitespace(format(listClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  group('subclass names', () {
    test('generates meaningful names for primitive models', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: BooleanModel(context: context)),
          (discriminatorValue: null, model: DateTimeModel(context: context)),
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
      final classNames = classes.map((c) => c.name).toList();

      expect(classNames, contains('ValueString'));
      expect(classNames, contains('ValueInt'));
      expect(classNames, contains('ValueBool'));
      expect(classNames, contains('ValueDateTime'));
    });

    test('generates meaningful names for complex models', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'ClassA',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'AllOfExample',
        models: [classA],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: classA),
          (discriminatorValue: null, model: allOfModel),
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
      final classNames = classes.map((c) => c.name).toList();

      expect(classNames, contains('ValueClassA'));
      expect(classNames, contains('ValueAllOfExample'));
    });

    test('generates meaningful names for alias models', () {
      final aliasModel = AliasModel(
        name: 'user-profile',
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [(discriminatorValue: null, model: aliasModel)],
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
      final classNames = classes.map((c) => c.name).toList();

      expect(classNames, contains('ValueUserProfile'));
    });
  });

  test('preserves declaration order for discriminated models', () {
    final sharedContext = context.push('TestOneOf').push('oneOf');

    final model = OneOfModel(
      isDeprecated: false,
      name: 'TestOneOf',
      models: [
        (
          discriminatorValue: 'zebra',
          model: StringModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'apple',
          model: IntegerModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'banana',
          model: BooleanModel(context: sharedContext),
        ),
      ],
      discriminator: 'type',
      context: context.push('TestOneOf'),
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    nameManager.prime(
      models: {model},
      requestBodies: const [],
      responses: const [],
      operations: const [],
      tags: const [],
      servers: const [],
    );

    final classes = generator.generateClasses(model);
    final variantNames = classes
        .where((c) => c.name != 'TestOneOf')
        .map((c) => c.name)
        .toList();

    // Variants follow the schema member order, including discriminator values.
    expect(variantNames, [
      'TestOneOfZebra',
      'TestOneOfApple',
      'TestOneOfBanana',
    ]);
  });

  group('nullable oneOf', () {
    test('generates Raw-prefixed sealed class for nullable oneOf', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: [
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Cat',
              properties: const [],
              context: context,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Dog',
              properties: const [],
              context: context,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
        ],
        context: context,
        isNullable: true,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      nameManager.prime(
        models: {model},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      final classes = generator.generateClasses(model, r'$RawPet');
      final baseClass = classes.first;

      expect(baseClass.name, r'$RawPet');
      expect(baseClass.sealed, isTrue);
    });

    test('generates normal sealed class for non-nullable oneOf', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: [
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Cat',
              properties: const [],
              context: context,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Dog',
              properties: const [],
              context: context,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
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

      nameManager.prime(
        models: {model},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.first;

      expect(baseClass.name, 'Pet');
      expect(baseClass.sealed, isTrue);
    });

    test('generate method creates typedef for nullable oneOf', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Response',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        context: context,
        isNullable: true,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      nameManager.prime(
        models: {model},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      final result = generator.generate(model);
      final formatted = format(result.code);

      expect(
        collapseWhitespace(formatted),
        contains(collapseWhitespace(r'typedef Response = $RawResponse?;')),
      );
    });

    test('generate method does not create typedef for non-nullable oneOf', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Response',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      nameManager.prime(
        models: {model},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      final result = generator.generate(model);

      expect(result.code, isNot(contains('typedef')));
    });
  });

  group('ListModel handling', () {
    test('currentEncodingShape returns complex for ListModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            EncodingShape get currentEncodingShape {
              return switch (this) {
                ValueList() => EncodingShape.complex,
                ValueInt() => EncodingShape.simple,
              };
            }
          '''),
        ),
      );
    });

    test('fromSimple uses decode helpers for ListModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromSimple(
    String? value, {
    required bool explode,
    bool isHeader = false,
  }) {
              try {
                return ValueList( value.decodeSimpleStringList(context: r'Value', isHeader: isHeader), );
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(value.decodeSimpleString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw SimpleDecodingException(r'Invalid simple value for Value');
            }
          '''),
        ),
      );
    });

    test('fromForm uses decode helpers for ListModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromForm(String? value, {required bool explode}) {
              try {
                return ValueList(value.decodeFormStringList(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(value.decodeFormString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw SimpleDecodingException(r'Invalid form value for Value');
            }
          '''),
        ),
      );
    });

    test('fromJson uses decode helpers for ListModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');

      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              try {
                return ValueList(json.decodeJsonList<String>(context: r'Value'));
              } on Object catch (_) {}
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('fromSimple with discriminator excludes ListModel from '
        'discriminator dispatch', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        discriminator: 'type',
        models: [
          (
            discriminatorValue: 'list',
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: 'str', model: StringModel(context: context)),
        ],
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // ListModel should NOT appear in the discriminator dispatch block
      // and should only be handled via the try/catch decode path
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
              factory Value.fromSimple(
    String? value, {
    required bool explode,
    bool isHeader = false,
  }) {
                try {
                  return ValueList( value.decodeSimpleStringList(context: r'Value', isHeader: isHeader), );
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                try {
                  return ValueStr(value.decodeSimpleString(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                throw SimpleDecodingException(r'Invalid simple value for Value');
              }
            '''),
        ),
      );
    });

    test('fromForm with discriminator excludes ListModel from '
        'discriminator dispatch', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        discriminator: 'type',
        models: [
          (
            discriminatorValue: 'list',
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: 'str', model: StringModel(context: context)),
        ],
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
              factory Value.fromForm(String? value, {required bool explode}) {
                try {
                  return ValueList(value.decodeFormStringList(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                try {
                  return ValueStr(value.decodeFormString(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                throw SimpleDecodingException(r'Invalid form value for Value');
              }
            '''),
        ),
      );
    });
  });

  group('nullable variant encoding', () {
    test('currentEncodingShape generates null check for nullable ClassModel '
        'variant', () {
      final nullableClass = ClassModel(
        isDeprecated: false,
        name: 'Details',
        properties: [
          Property(
            name: 'info',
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
        isNullable: true,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: nullableClass),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedGetter = '''
          EncodingShape get currentEncodingShape {
            return switch (this) {
              ValueDetails(:final value) => value == null
                ? EncodingShape.simple
                : value.currentEncodingShape,
              ValueString() => EncodingShape.simple,
            };
          }
        ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('nullable ClassModel variant subclass has nullable value field', () {
      final nullableClass = ClassModel(
        isDeprecated: false,
        name: 'Details',
        properties: [
          Property(
            name: 'info',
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
        isNullable: true,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: nullableClass),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final subclass = classes.firstWhere((c) => c.name == 'ValueDetails');
      final valueField = subclass.fields.firstWhere((f) => f.name == 'value');
      final fieldType = valueField.type!.accept(emitter).toString();

      expect(fieldType, 'Details?');
    });

    test('nullable ListModel variant subclass has nullable value field', () {
      final nullableList = ListModel(
        name: 'Items',
        content: StringModel(context: context),
        context: context,
        isNullable: true,
        examples: const [],
        nameOverride: null,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: nullableList),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final subclass = classes.firstWhere((c) => c.name == 'ValueItems');
      final valueField = subclass.fields.firstWhere((f) => f.name == 'value');
      final fieldType = valueField.type!.accept(emitter).toString();

      // Named list models reference their typedef name, matching the
      // behaviour of named MapModels — both are emitted as typedefs.
      expect(fieldType, 'Items?');
    });

    test(
      'non-nullable ClassModel variant subclass has non-nullable value field',
      () {
        final nonNullableClass = ClassModel(
          isDeprecated: false,
          name: 'Details',
          properties: [
            Property(
              name: 'info',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Value',
          models: [
            (discriminatorValue: null, model: nonNullableClass),
            (discriminatorValue: null, model: StringModel(context: context)),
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
        final subclass = classes.firstWhere((c) => c.name == 'ValueDetails');
        final valueField = subclass.fields.firstWhere((f) => f.name == 'value');
        final fieldType = valueField.type!.accept(emitter).toString();

        expect(fieldType, 'Details');
      },
    );
  });

  group('MapModel in OneOf', () {
    test('currentEncodingShape returns complex for MapModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: MapModel(
              name: 'Tags',
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            EncodingShape get currentEncodingShape {
              return switch (this) {
                ValueTags() => EncodingShape.complex,
                ValueInt() => EncodingShape.simple,
              };
            }
          '''),
        ),
      );
    });

    test('fromJson uses decodeJsonMap for MapModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: MapModel(
              name: 'Tags',
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace('decodeJsonMap')),
      );
    });
  });

  group('with useImmutableCollections', () {
    late OneOfGenerator immutableGenerator;

    setUp(() {
      immutableGenerator = OneOfGenerator(
        nameManager: nameManager,
        package: 'example',
        stableModelSorter: StableModelSorter(),
        useImmutableCollections: true,
      );
    });

    test('variant with ListModel uses IList and no DeepCollectionEquality', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      final classes = immutableGenerator.generateClasses(model);
      final listSubclass = classes.firstWhere((c) => c.name == 'ValueList');
      final valueField = listSubclass.fields.firstWhere(
        (f) => f.name == 'value',
      );
      final typeRef = valueField.type! as TypeReference;
      expect(typeRef.symbol, 'IList');
      expect(
        typeRef.url,
        'package:fast_immutable_collections/'
        'fast_immutable_collections.dart',
      );
      expect(typeRef.types.length, 1);
      expect((typeRef.types.first as TypeReference).symbol, 'String');

      // Equality should use direct == (IList has built-in value equality)
      final generated = format(listSubclass.accept(emitter).toString());
      const expectedEquals = '''
bool operator ==(Object other) {
  if (identical(this, other)) return true;
  return other is ValueList && other.value == this.value;
}
''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedEquals)),
      );
    });
  });

  group('AnyModel in OneOf', () {
    test('subclass has Object? value field', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final anySubclass = classes.firstWhere((c) => c.name == 'ValueUnknown');
      final valueField = anySubclass.fields.firstWhere(
        (f) => f.name == 'value',
      );
      final fieldType = valueField.type!.accept(emitter).toString();

      expect(fieldType, 'Object?');
    });

    test('currentEncodingShape throws EncodingException for AnyModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            ValueUnknown() => throw EncodingException(
              r'Cannot determine encoding shape for AnyModel variant in oneOf',
            ),
          '''),
        ),
      );
    });

    test('toJson uses encodeAnyToJson for AnyModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            'ValueUnknown(:final value) => (encodeAnyToJson(value), null)',
          ),
        ),
      );
    });

    test('fromJson uses AnyModel as last-resort catch-all', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // AnyModel should be the final catch-all: wraps raw json directly
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              return ValueUnknown(json);
            }
          '''),
        ),
      );
    });

    test('fromJson with AnyModel and complex type tries complex first', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'A',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: classA),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // Complex variant should be tried first, AnyModel should be the
      // last-resort fallback
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
              factory Value.fromJson(Object? json) {
                try {
                  return ValueA(A.fromJson(json));
                } on Object catch (_) {}
                return ValueUnknown(json);
              }
            '''),
        ),
      );
    });

    test('fromSimple skips AnyModel variant', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // AnyModel is skipped — no AnyModel-specific throw in fromSimple
      expect(
        collapseWhitespace(generated),
        isNot(contains('AnyModel variant cannot be decoded')),
      );

      // The String variant is still tried
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace('return ValueString(')),
      );

      // Final fallback throw is present
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw SimpleDecodingException(r'Invalid simple value for Value')",
          ),
        ),
      );
    });

    test('fromForm skips AnyModel variant', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: AnyModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // AnyModel is skipped — no AnyModel-specific throw in fromForm
      expect(
        collapseWhitespace(generated),
        isNot(contains('AnyModel variant cannot be decoded')),
      );

      // The String variant is still tried
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace('return ValueString(')),
      );

      // Final fallback throw is present
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw SimpleDecodingException(r'Invalid form value for Value')",
          ),
        ),
      );
    });
  });

  group('NeverModel in OneOf', () {
    test('subclass has Never value field', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final neverSubclass = classes.firstWhere((c) => c.name == 'ValueUnknown');
      final valueField = neverSubclass.fields.firstWhere(
        (f) => f.name == 'value',
      );
      final fieldType = valueField.type!.accept(emitter).toString();

      expect(fieldType, 'Never');
    });

    test('subclass equality does not read a value that cannot exist', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final neverSubclass = classes.firstWhere((c) => c.name == 'ValueUnknown');

      const expected = '''
        @immutable
        class ValueUnknown extends Value {
          const ValueUnknown(this.value);

          final Never value;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is ValueUnknown;
          }

          @override
          int get hashCode => this.runtimeType.hashCode;
        }
      ''';
      expect(
        collapseWhitespace(format(neverSubclass.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
    });

    test('currentEncodingShape throws EncodingException for NeverModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            ValueUnknown() => throw EncodingException(
              r'Cannot determine encoding shape for NeverModel variant in oneOf',
            ),
          '''),
        ),
      );
    });

    test('toJson throws EncodingException for NeverModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            ValueUnknown() => throw EncodingException(
              'Cannot encode NeverModel variant to JSON.',
            ),
          '''),
        ),
      );
    });

    test('fromJson skips NeverModel (not decodable)', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace("""
            factory Value.fromJson(Object? json) {
              if (json is num) {
                return ValueInt(json.decodeJsonInt(context: r'Value'));
              }
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          """),
        ),
      );
    });

    test('fromSimple skips NeverModel variant', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      // NeverModel is skipped — no NeverModel-specific throw in fromSimple
      expect(
        collapseWhitespace(generated),
        isNot(contains('NeverModel variant cannot be decoded')),
      );

      // The String variant is still tried
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace('return ValueString(')),
      );

      // Final fallback throw is present
      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw SimpleDecodingException(r'Invalid simple value for Value')",
          ),
        ),
      );
    });
  });

  group('recursion splicing', () {
    test(r'OneOf { Tree, ClassA } splices _$encodeTree helper into toJson', () {
      final tree = MapModel(
        name: 'Tree',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      tree.valueModel = tree;
      final classA = ClassModel(
        isDeprecated: false,
        name: 'ClassA',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = OneOfModel(
        isDeprecated: false,
        name: 'TreeOrClassA',
        models: [
          (discriminatorValue: null, model: tree),
          (discriminatorValue: null, model: classA),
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
      final baseClass = classes.firstWhere((c) => c.name == 'TreeOrClassA');
      final toJson = baseClass.methods.firstWhere((m) => m.name == 'toJson');
      final actual = format(toJson.accept(emitter).toString());

      const expected = r'''
          @override
          Object? toJson() {
            late final Object? Function(Object?) _$encodeTree;
            _$encodeTree = (Object? raw) {
              if (raw is! Tree) {
                throw EncodingException(
                  r"Cannot encode value as Tree (at 'TreeOrClassA.value'); got: "
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
            };
            final (dynamic _$json, String? _$discriminator) = switch (this) {
              TreeOrClassATree(:final value) => (_$encodeTree(value), null),
              TreeOrClassAClassA(:final value) => (value.toJson(), null),
            };
            return _$json;
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test(r'OneOf { Tree, ClassA } splices _$decodeTree helper into fromJson '
        'factory for the Tree-typed primitive case', () {
      final tree = MapModel(
        name: 'Tree',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      tree.valueModel = tree;
      final classA = ClassModel(
        isDeprecated: false,
        name: 'ClassA',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = OneOfModel(
        isDeprecated: false,
        name: 'TreeOrClassA',
        models: [
          (discriminatorValue: null, model: tree),
          (discriminatorValue: null, model: classA),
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
      final baseClass = classes.firstWhere((c) => c.name == 'TreeOrClassA');
      final fromJsonCtor = baseClass.constructors.firstWhere(
        (c) => c.name == 'fromJson',
      );
      final actual = format(
        Class(
          (b) => b
            ..name = 'TreeOrClassA'
            ..constructors.add(fromJsonCtor),
        ).accept(emitter).toString(),
      );

      const expected = r'''
          class TreeOrClassA {
            factory TreeOrClassA.fromJson(Object? json) {
              late final Tree Function(Object?) _$decodeTree;
              _$decodeTree = (Object? v) => v.decodeJsonMap(
                (v) => _$decodeTree(v),
                context: r"Tree (at 'TreeOrClassA')",
              );
              try {
                return TreeOrClassAClassA(ClassA.fromJson(json));
              } on Object catch (_) {}
              try {
                return TreeOrClassATree(_$decodeTree(json));
              } on Object catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for TreeOrClassA');
            }
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('OneOf { A, B } indirect cycle splices two mutually recursive '
        'encode helpers into toJson', () {
      final a = MapModel(
        name: 'A',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final b = MapModel(
        name: 'B',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      a.valueModel = b;
      b.valueModel = a;

      final model = OneOfModel(
        isDeprecated: false,
        name: 'AOrB',
        models: [
          (discriminatorValue: null, model: a),
          (discriminatorValue: null, model: b),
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
      final baseClass = classes.firstWhere((c) => c.name == 'AOrB');
      final toJson = baseClass.methods.firstWhere((m) => m.name == 'toJson');
      final actual = format(toJson.accept(emitter).toString());

      const expected = r'''
          @override
          Object? toJson() {
            late final Object? Function(Object?) _$encodeB;
            late final Object? Function(Object?) _$encodeA;
            _$encodeB = (Object? raw) {
              if (raw is! B) {
                throw EncodingException(
                  r"Cannot encode value as B (at 'AOrB.value'); got: "
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeA(v)));
            };
            _$encodeA = (Object? raw) {
              if (raw is! A) {
                throw EncodingException(
                  r"Cannot encode value as A (at 'AOrB.value'); got: "
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeB(v)));
            };
            final (dynamic _$json, String? _$discriminator) = switch (this) {
              AOrBA(:final value) => (_$encodeA(value), null),
              AOrBB(:final value) => (_$encodeB(value), null),
            };

            return _$json;
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });
  });

  group('primitive oneOf fromJson dispatch', () {
    test('all-primitive string+integer routes integer through decode', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is num) {
                return ValueInt(json.decodeJsonInt(context: r'Value'));
              }
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('mixed integer+object routes integer through decode in try', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (
            discriminatorValue: null,
            model: ClassModel(
              name: 'Thing',
              properties: const [],
              context: context,
              isDeprecated: false,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is num) {
                return ValueInt(json.decodeJsonInt(context: r'Value'));
              }
              try {
                return ValueThing(Thing.fromJson(json));
              } on Object catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('integer+number keeps type-pattern arms without decodeJsonInt', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: NumberModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is int) {
                return ValueInt(json);
              }
              if (json is num) {
                return ValueNumber(json);
              }
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('integer+double keeps type-pattern arms without decodeJsonInt', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: DoubleModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is double) {
                return ValueDouble(json);
              }
              if (json is int) {
                return ValueInt(json);
              }
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('double+string routes double through decode for any JSON number', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: DoubleModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is num) {
                return ValueDouble(json.decodeJsonDouble(context: r'Value'));
              }
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('double+number keeps type-pattern arms without decodeJsonDouble', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: DoubleModel(context: context)),
          (discriminatorValue: null, model: NumberModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is double) {
                return ValueDouble(json);
              }
              if (json is num) {
                return ValueNumber(json);
              }
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('integer+decimal routes integer through decode', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: DecimalModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is num) {
                return ValueInt(json.decodeJsonInt(context: r'Value'));
              }
              try {
                return ValueDecimal(json.decodeJsonBigDecimal(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('integer+double+string keeps int and double arms distinct', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: DoubleModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is double) {
                return ValueDouble(json);
              }
              if (json is int) {
                return ValueInt(json);
              }
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test(
      'integer+double+decimal+string dispatches numerics then a try-each',
      () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'Value',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: DoubleModel(context: context)),
            (discriminatorValue: null, model: DecimalModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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
        final baseClass = classes.firstWhere((c) => c.name == 'Value');
        final generated = format(baseClass.accept(emitter).toString());

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is double) {
                return ValueDouble(json);
              }
              if (json is int) {
                return ValueInt(json);
              }
              try {
                return ValueDecimal(json.decodeJsonBigDecimal(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
          ),
        );
      },
    );

    test('string-encoded primitives decode before a declared plain string', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: DecimalModel(context: context)),
          (discriminatorValue: null, model: DateModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
              factory Value.fromJson(Object? json) {
                try {
                  return ValueDate(json.decodeJsonDate(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                try {
                  return ValueDecimal(json.decodeJsonBigDecimal(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                try {
                  return ValueString(json.decodeJsonString(context: r'Value'));
                } on DecodingException catch (_) {
                } on FormatException catch (_) {}
                throw JsonDecodingException(r'Invalid JSON for Value');
              }
            '''),
        ),
      );
    });

    test('date-time+string decodes both through the ordered try-each', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: DateTimeModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              try {
                return ValueDateTime(json.decodeJsonDateTime(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('date+string decodes both through the ordered try-each', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: DateModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              try {
                return ValueDate(json.decodeJsonDate(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('base64+string decodes both through the ordered try-each', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: Base64Model(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              try {
                return ValueBase64(
                  TonikFileBytes(json.decodeJsonBase64(context: r'Value')),
                );
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });

    test('boolean+string dispatches bool on runtime type then string try', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: BooleanModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            factory Value.fromJson(Object? json) {
              if (json is bool) {
                return ValueBool(json);
              }
              try {
                return ValueString(json.decodeJsonString(context: r'Value'));
              } on DecodingException catch (_) {
              } on FormatException catch (_) {}
              throw JsonDecodingException(r'Invalid JSON for Value');
            }
          '''),
        ),
      );
    });
  });
}
