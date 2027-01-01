import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  group('ClassGenerator fromForm parsing logic', () {
    late ClassGenerator generator;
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
      generator = ClassGenerator(nameManager: nameManager, package: 'example');
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    test('fromForm constructor exists with correct signature', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'TestModel',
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
          Property(
            name: 'count',
            model: IntegerModel(context: context),
            isRequired: false,
            isNullable: true,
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

      final result = generator.generateClass(model);
      final fromFormConstructor = result.constructors.firstWhere(
        (c) => c.name == 'fromForm',
      );

      expect(fromFormConstructor.factory, isTrue);
      expect(fromFormConstructor.requiredParameters.length, 1);
      expect(fromFormConstructor.requiredParameters.first.name, 'value');
      expect(
        fromFormConstructor.requiredParameters.first.type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromFormConstructor.optionalParameters.length, 1);
      expect(fromFormConstructor.optionalParameters.first.name, 'explode');
      expect(fromFormConstructor.optionalParameters.first.required, isTrue);
    });

    test('generates complete fromForm method with parsing logic', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'TestModel',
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
          Property(
            name: 'count',
            model: IntegerModel(context: context),
            isRequired: false,
            isNullable: true,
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

      final result = generator.generateClass(model);
      final generatedCode = format(result.accept(emitter).toString());

      const expectedFromFormMethod = r'''
        factory TestModel.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'name', r'count'},
            listKeys: {},
            context: r'TestModel',
          );
          return TestModel(
            name: _$values[r'name'].decodeFormString(context: r'TestModel.name'),
            count: _$values[r'count'].decodeFormNullableInt(
              context: r'TestModel.count',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedFromFormMethod)),
      );
    });

    test('generates fromForm method with all property types', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'ComplexForm',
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
          Property(
            name: 'age',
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
          Property(
            name: 'email',
            model: StringModel(context: context),
            isRequired: false,
            isNullable: true,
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

      final result = generator.generateClass(model);
      final generatedCode = format(result.accept(emitter).toString());

      const expectedFromFormMethod = r'''
        factory ComplexForm.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'name', r'age', r'email'},
            listKeys: {},
            context: r'ComplexForm',
          );
          return ComplexForm(
            name: _$values[r'name'].decodeFormString(context: r'ComplexForm.name'),
            age: _$values[r'age'].decodeFormInt(context: r'ComplexForm.age'),
            email: _$values[r'email'].decodeFormNullableString(
              context: r'ComplexForm.email',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedFromFormMethod)),
      );
    });

    test('decodes a required any property with the nullable form decoder', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'FormAny',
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
          Property(
            name: 'anyValue',
            model: AnyModel(context: context),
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

      final result = generator.generateClass(model);
      final generatedCode = format(result.accept(emitter).toString());

      const expectedFromFormMethod = r'''
        factory FormAny.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'name', r'anyValue'},
            listKeys: {},
            context: r'FormAny',
          );
          return FormAny(
            name: _$values[r'name'].decodeFormString(context: r'FormAny.name'),
            anyValue: _$values[r'anyValue'].decodeFormNullableString(
              context: r'FormAny.anyValue',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedFromFormMethod)),
      );
    });

    test('generates fromForm for mixed OneOf that attempts decoding', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'DynamicValue',
        models: [
          (discriminatorValue: 'str', model: StringModel(context: context)),
          (
            discriminatorValue: 'class',
            model: ClassModel(
              isDeprecated: false,
              name: 'ComplexData',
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
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'Wrapper',
        properties: [
          Property(
            name: 'data',
            model: oneOfModel,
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

      final result = generator.generateClass(model);
      final generatedCode = format(result.accept(emitter).toString());

      const expectedFromFormMethod = r'''
          factory Wrapper.fromForm(String? value, {required bool explode}) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: '&',
              expectedKeys: {r'data'},
              listKeys: {},
              context: r'Wrapper',
            );
            return Wrapper(
              data: DynamicValue.fromForm(_$values[r'data'], explode: explode),
            );
          }
        ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedFromFormMethod)),
      );
    });
  });
}
