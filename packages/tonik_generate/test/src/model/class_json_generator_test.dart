import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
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

  group('ClassGenerator toJson generation', () {
    test('generates toJson method for simple string property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      const expectedMethod = '''
        Object? toJson() => {r'name': this.name};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates typed empty map toJson for class with no properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Empty',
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

      const expectedMethod = '''
        Object? toJson() => <String, Object?>{};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method for multiple primitive properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
            name: 'isActive',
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
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      const expectedMethod = '''
        Object? toJson() => {r'name': this.name, r'age': this.age, r'isActive': this.isActive};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with nullable properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
            name: 'bio',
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

      const expectedMethod = '''
        Object? toJson() => {r'name': this.name, r'bio': this.bio};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with optional non-nullable properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
            name: 'nickname',
            model: StringModel(context: context),
            isRequired: false,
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

      const expectedMethod = '''
        Object? toJson() => {
          r'name': this.name,
          r'nickname': ?this.nickname,
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates null-aware entry for optional class property', () {
      final addressModel = ClassModel(
        isDeprecated: false,
        name: 'Address',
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'address',
            model: addressModel,
            isRequired: false,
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

      const expectedMethod = '''
        Object? toJson() => {r'address': ?this.address?.toJson()};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    group('optional property whose toJson can return null keeps the '
        'null check on the field', () {
      late AnyOfModel anyOfModel;

      setUp(() {
        anyOfModel = AnyOfModel(
          isDeprecated: false,
          name: 'Contact',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
          ],
          discriminator: null,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
      });

      ClassModel userWithOptionalProperty(Model propertyModel) => ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'contact',
            model: propertyModel,
            isRequired: false,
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

      test('anyOf property', () {
        const expectedMethod = '''
          Object? toJson() => {
            if (this.contact != null) r'contact': this.contact?.toJson(),
          };
          ''';

        final generatedClass = generator.generateClass(
          userWithOptionalProperty(anyOfModel),
        );
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('alias of an anyOf property', () {
        final alias = AliasModel(
          name: 'ContactAlias',
          model: anyOfModel,
          isNullable: false,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = '''
          Object? toJson() => {
            if (this.contact != null) r'contact': this.contact?.toJson(),
          };
          ''';

        final generatedClass = generator.generateClass(
          userWithOptionalProperty(alias),
        );
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('oneOf property with an anyOf member', () {
        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'ContactChoice',
          models: [
            (discriminatorValue: null, model: anyOfModel),
            (discriminatorValue: null, model: BooleanModel(context: context)),
          ],
          discriminator: null,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        const expectedMethod = '''
          Object? toJson() => {
            if (this.contact != null) r'contact': this.contact?.toJson(),
          };
          ''';

        final generatedClass = generator.generateClass(
          userWithOptionalProperty(oneOfModel),
        );
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('any-typed property', () {
        const expectedMethod = '''
          Object? toJson() => {
            if (this.contact != null)
              r'contact': encodeUnknownJson(this.contact, context: r'User.contact'),
          };
          ''';

        final generatedClass = generator.generateClass(
          userWithOptionalProperty(AnyModel(context: context)),
        );
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });
    });

    test('generates toJson method with raw property names', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: '_id',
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
            name: 'user-name',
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

      const expectedMethod = '''
        Object? toJson() => {r'_id': this.id, r'user-name': this.userName};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with mixed property types', () {
      final enumModel = EnumModel<String>(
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

      final addressModel = ClassModel(
        isDeprecated: false,
        name: 'Address',
        properties: [
          Property(
            name: 'street',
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

      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
            name: 'createdAt',
            model: DateTimeModel(context: context),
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
            name: 'status',
            model: enumModel,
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
            name: 'homeAddress',
            model: addressModel,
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

      const expectedMethod = '''
        Object? toJson() => {
          r'name': this.name,
          r'createdAt': this.createdAt.toTimeZonedIso8601String(),
          r'status': this.status.toJson(),
          r'homeAddress': this.homeAddress?.toJson(),
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with List of various types', () {
      final addressModel = ClassModel(
        isDeprecated: false,
        name: 'Address',
        properties: [
          Property(
            name: 'street',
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

      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'tags',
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
            name: 'meetingTimes',
            model: ListModel(
              content: DateTimeModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
            name: 'addresses',
            model: ListModel(
              content: addressModel,
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      const expectedMethod = '''
        Object? toJson() => {
          r'tags': this.tags,
          r'meetingTimes': this.meetingTimes
              .map((e) => e.toTimeZonedIso8601String())
              .toList(),
          r'addresses': this.addresses?.map((e) => e.toJson()).toList(),
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson passing through a list of nullable strings', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Profile',
        properties: [
          Property(
            name: 'nicknames',
            model: ListModel(
              content: StringModel(context: context),
              isContentNullable: true,
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      const expectedMethod = '''
        Object? toJson() => {r'nicknames': this.nicknames};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with polymorphic model types', () {
      final baseModel = ClassModel(
        isDeprecated: false,
        name: 'Base',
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
      final mixinModel = ClassModel(
        isDeprecated: false,
        name: 'Mixin',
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
        name: 'Combined',
        models: [baseModel, mixinModel],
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

      final catModel = ClassModel(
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
      );
      final dogModel = ClassModel(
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
      );

      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: [
          (discriminatorValue: 'cat', model: catModel),
          (discriminatorValue: 'dog', model: dogModel),
        ],
        discriminator: 'petType',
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
        name: 'Container',
        properties: [
          Property(
            name: 'combinedData',
            model: allOfModel,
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
            name: 'pet',
            model: oneOfModel,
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

      const expectedMethod = '''
        Object? toJson() => {
          r'combinedData': this.combinedData.toJson(),
          r'pet': this.pet?.toJson(),
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method with polymorphic model types', () {
      final baseModel = ClassModel(
        isDeprecated: false,
        name: 'Base',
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
      final mixinModel = ClassModel(
        isDeprecated: false,
        name: 'Mixin',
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
        name: 'Combined',
        models: [baseModel, mixinModel],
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

      final catModel = ClassModel(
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
      );
      final dogModel = ClassModel(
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
      );

      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: [
          (discriminatorValue: 'cat', model: catModel),
          (discriminatorValue: 'dog', model: dogModel),
        ],
        discriminator: 'petType',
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
        name: 'Container',
        properties: [
          Property(
            name: 'combinedData',
            model: allOfModel,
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
            name: 'pet',
            model: oneOfModel,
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

      const expectedMethod = '''
        Object? toJson() => {
          r'combinedData': this.combinedData.toJson(),
          r'pet': this.pet?.toJson(),
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method for Uri property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'endpoint',
            model: UriModel(context: context),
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

      const expectedMethod = '''
        Object? toJson() => {r'endpoint': this.endpoint.toString()};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method for nullable Uri property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'callback',
            model: UriModel(context: context),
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

      const expectedMethod = '''
        Object? toJson() => {r'callback': this.callback?.toString()};
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toJson method for multiple Uri properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'endpoint',
            model: UriModel(context: context),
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
            name: 'callback',
            model: UriModel(context: context),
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
          Property(
            name: 'webhook',
            model: UriModel(context: context),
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

      const expectedMethod = '''
        Object? toJson() => {
          r'endpoint': this.endpoint.toString(),
          r'callback': this.callback?.toString(),
          r'webhook': this.webhook.toString(),
        };
        ''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });
  });

  group('ClassGenerator fromJson generation', () {
    test(
      'generates fromJson method with type validation for simple properties',
      () {
        final model = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'User',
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
          ],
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

        const expectedMethod = r'''
  factory User.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'User');
    return User(
      name: _$map[r'name'].decodeJsonString(context: r'User.name'),
      age: _$map[r'age'].decodeJsonInt(context: r'User.age'),
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test('generates fromJson method with nullable properties', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'User',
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
            name: 'bio',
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

      const expectedMethod = r'''
  factory User.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'User');
    return User(
      name: _$map[r'name'].decodeJsonString(context: r'User.name'),
      bio: _$map[r'bio'].decodeJsonNullableString(context: r'User.bio'),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson decoding a list of nullable strings', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'Profile',
        properties: [
          Property(
            name: 'nicknames',
            model: ListModel(
              content: StringModel(context: context),
              isContentNullable: true,
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      const expectedMethod = r'''
  factory Profile.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Profile');
    return Profile(
      nicknames: _$map[r'nicknames'].decodeJsonList<String?>(
        context: r'Profile.nicknames',
      ),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson method with required nullable properties', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'User',
        properties: [
          Property(
            name: 'name',
            model: StringModel(context: context),
            isRequired: true,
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

      const expectedMethod = r'''
  factory User.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'User');
    return User(
      name: _$map[r'name'].decodeJsonNullableString(context: r'User.name'),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson method with property name normalization', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'User',
        properties: [
          Property(
            name: 'first-name',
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
            name: '_id',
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

      const expectedMethod = r'''
  factory User.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'User');
    return User(
      firstName: _$map[r'first-name'].decodeJsonString(
        context: r'User.first-name',
      ),
      id: _$map[r'_id'].decodeJsonString(context: r'User._id'),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson method with properties named json and map', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'Test',
        properties: [
          Property(
            name: 'json',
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
            name: 'map',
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

      const expectedMethod = r'''
  factory Test.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Test');
    return Test(
      json: _$map[r'json'].decodeJsonString(context: r'Test.json'),
      map: _$map[r'map'].decodeJsonString(context: r'Test.map'),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson method for class without properties', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'EmptyClass',
        properties: const [],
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

      const expectedMethod = '''
  factory EmptyClass.fromJson(Object? json) {
    return EmptyClass();
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson with null check for required property '
        'referencing nullable ClassModel', () {
      // ClassModel with isNullable=true produces `typedef Foo = $RawFoo?`,
      // so fromJson must use the nullable decoder.
      final nullableClass = ClassModel(
        isDeprecated: false,
        name: 'NullableLicense',
        properties: [
          Property(
            name: 'key',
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

      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'Repo',
        properties: [
          Property(
            name: 'license',
            model: nullableClass,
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

      const expectedMethod = r'''
  factory Repo.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Repo');
    return Repo(
      license: _$map[r'license'] == null
          ? null
          : NullableLicense.fromJson(_$map[r'license']),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromJson with null check for required property '
        'referencing nullable AliasModel', () {
      // AliasModel wrapping a string with isNullable=true
      final nullableAlias = AliasModel(
        name: 'NullableDescription',
        model: StringModel(context: context),
        isNullable: true,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'Item',
        properties: [
          Property(
            name: 'description',
            model: nullableAlias,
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

      const expectedMethod = r'''
  factory Item.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Item');
    return Item(
      description: _$map[r'description'].decodeJsonNullableString(
        context: r'Item.description',
      ),
    );
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple method for class without properties', () {
      final model = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'EmptyClass',
        properties: const [],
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

      const expectedMethod = '''
  factory EmptyClass.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    return EmptyClass();
  }''';

      final generatedClass = generator.generateClass(model);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('ClassGenerator additionalProperties', () {
    group('unrestricted additionalProperties', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Config',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AnyModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('generates fromJson with AP collection', () {
        const expectedMethod = r'''
  factory Config.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Config');
    const _$knownKeys = {r'name'};
    final _$additional = <String, Object?>{};
    for (final _$entry in _$map.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value;
      }
    }
    return Config(
      name: _$map[r'name'].decodeJsonString(context: r'Config.name'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates toJson with collision rejection and recursive Any '
          'encoding', () {
        const expectedMethod = r'''
  Object? toJson() {
    final _$map = <String, Object?>{r'name': this.name};
    const _$knownKeys = {r'name'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of Config',
        );
      }
    }
    _$map.addAll(
      this.additionalProperties.map(
        (k, v) => MapEntry(
          k,
          encodeUnknownJson(v, context: r'Config.additionalProperties'),
        ),
      ),
    );
    return _$map;
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('generates toJson keeping required write-only null checks '
          'alongside the AP encode', () {
        final writeOnlyModel = ClassModel(
          isDeprecated: false,
          name: 'Draft',
          properties: [
            Property(
              name: 'secret',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              isWriteOnly: true,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AnyModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  Object? toJson() {
    if (this.secret == null) {
      throw EncodingException(r'Required property secret is null.');
    }
    final _$map = <String, Object?>{r'secret': this.secret!};
    const _$knownKeys = {r'secret'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of Draft',
        );
      }
    }
    _$map.addAll(
      this.additionalProperties.map(
        (k, v) => MapEntry(
          k,
          encodeUnknownJson(v, context: r'Draft.additionalProperties'),
        ),
      ),
    );
    return _$map;
  }''';

        final generatedClass = generator.generateClass(writeOnlyModel);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('generates fromSimple with AP capture', () {
        const expectedMethod = r'''
  factory Config.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'name'},
      listKeys: {},
      context: r'Config',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'name'};
    final _$additional = <String, Object?>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value;
      }
    }
    return Config(
      name: _$values[r'name'].decodeSimpleString(context: r'Config.name'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates fromForm with AP capture', () {
        const expectedMethod = r'''
  factory Config.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'name'},
      listKeys: {},
      context: r'Config',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'name'};
    final _$additional = <String, Object?>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeFormString(
          context: r'Config.additionalProperties',
        );
      }
    }
    return Config(
      name: _$values[r'name'].decodeFormString(context: r'Config.name'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates parameterProperties with AP loop', () {
        const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$result = <String, PropertyValue>{}; _$result[r'name'] = PropertyValue.scalar(this.name); const _$knownKeys = {r'name'}; for (final _$e in this.additionalProperties.entries) { if (_$knownKeys.contains(_$e.key)) { throw EncodingException( r'Additional property keys must not collide with declared wire keys of Config', ); } final _$v = _$e.value; if (_$v == null) continue; _$result[_$e.key] = PropertyValue.scalar( encodeUnknownFlatScalar(_$v, context: r'Config.additionalProperties'), ); } return _$result; }
''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });
    });

    group('typed additionalProperties with string values', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Labels',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: StringModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('generates fromJson decoding string AP values', () {
        const expectedMethod = r'''
  factory Labels.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Labels');
    const _$knownKeys = {r'id'};
    final _$additional = <String, String>{};
    for (final _$entry in _$map.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeJsonString(
          context: r'Labels.additionalProperties',
        );
      }
    }
    return Labels(
      id: _$map[r'id'].decodeJsonInt(context: r'Labels.id'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates toJson adding typed AP after collision rejection', () {
        const expectedMethod = r'''
  Object? toJson() {
    final _$map = <String, Object?>{r'id': this.id};
    const _$knownKeys = {r'id'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of Labels',
        );
      }
    }
    _$map.addAll(this.additionalProperties);
    return _$map;
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('generates fromSimple decoding string AP values', () {
        const expectedMethod = r'''
  factory Labels.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id'},
      listKeys: {},
      context: r'Labels',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'id'};
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeSimpleString(
          context: r'Labels.additionalProperties',
        );
      }
    }
    return Labels(
      id: _$values[r'id'].decodeSimpleInt(context: r'Labels.id'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates fromForm decoding string AP values', () {
        const expectedMethod = r'''
  factory Labels.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id'},
      listKeys: {},
      context: r'Labels',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'id'};
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeFormString(
          context: r'Labels.additionalProperties',
        );
      }
    }
    return Labels(
      id: _$values[r'id'].decodeFormInt(context: r'Labels.id'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('additionalProperties without any property', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Labels',
          properties: const [],
          context: context,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: StringModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('are decoded in fromSimple', () {
        const expectedMethod = r'''
  factory Labels.fromSimple(
    String? value, {
    required bool explode,
    bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {},
      listKeys: {},
      context: r'Labels',
      isHeader: isHeader,
      percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      _$additional[_$entry.key] = _$entry.value.decodeSimpleString(
        context: r'Labels.additionalProperties',
      );
    }
    return Labels(additionalProperties: _$additional);
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('are decoded in fromForm', () {
        const expectedMethod = r'''
  factory Labels.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {},
      listKeys: {},
      context: r'Labels',
      captureAdditionalKeys: true,
    );
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      _$additional[_$entry.key] = _$entry.value.decodeFormString(
        context: r'Labels.additionalProperties',
      );
    }
    return Labels(additionalProperties: _$additional);
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('typed additionalProperties with complex values', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'WidgetMap',
          properties: [
            Property(
              name: 'version',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: ClassModel(
              isDeprecated: false,
              name: 'Widget',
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
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('generates fromJson decoding complex AP values', () {
        const expectedMethod = r'''
  factory WidgetMap.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'WidgetMap');
    const _$knownKeys = {r'version'};
    final _$additional = <String, Widget>{};
    for (final _$entry in _$map.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = Widget.fromJson(_$entry.value);
      }
    }
    return WidgetMap(
      version: _$map[r'version'].decodeJsonInt(context: r'WidgetMap.version'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates toJson encoding complex AP values', () {
        const expectedMethod = r'''
  Object? toJson() {
    final _$map = <String, Object?>{r'version': this.version};
    const _$knownKeys = {r'version'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of WidgetMap',
        );
      }
    }
    _$map.addAll(this.additionalProperties.map((k, v) => MapEntry(k, v.toJson())));
    return _$map;
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });

      test('generates fromSimple rejecting unknown keys', () {
        const expectedMethod = r'''
  factory WidgetMap.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'version'},
      listKeys: {},
      context: r'WidgetMap',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'version'};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        throw SimpleDecodingException(
          r'ClassModel values cannot be decoded from a flat value at WidgetMap.additionalProperties',
        );
      }
    }
    return WidgetMap(
      version: _$values[r'version'].decodeSimpleInt(
        context: r'WidgetMap.version',
      ),
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('typed additionalProperties with list-of-string values', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Serie0',
          properties: [
            Property(
              name: 'timestamps',
              model: ListModel(
                content: DateTimeModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: ListModel(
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
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('generates toJson adding list-of-string AP after collision '
          'rejection', () {
        const expectedMethod = r'''
  Object? toJson() {
    final _$map = <String, Object?>{
      r'timestamps': this.timestamps
          .map((e) => e.toTimeZonedIso8601String())
          .toList(),
    };
    const _$knownKeys = {r'timestamps'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of Serie0',
        );
      }
    }
    _$map.addAll(this.additionalProperties);
    return _$map;
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });
    });

    group('typed additionalProperties with list-of-complex values', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'WidgetGroups',
          properties: [
            Property(
              name: 'version',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: ListModel(
              content: ClassModel(
                isDeprecated: false,
                name: 'Widget',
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
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
      });

      test('generates toJson mapping list-of-complex AP values', () {
        const expectedMethod = r'''
  Object? toJson() {
    final _$map = <String, Object?>{r'version': this.version};
    const _$knownKeys = {r'version'};
    for (final _$k in this.additionalProperties.keys) {
      if (_$knownKeys.contains(_$k)) {
        throw EncodingException(
          r'Additional property keys must not collide with declared wire keys of WidgetGroups',
        );
      }
    }
    _$map.addAll(
      this.additionalProperties.map(
        (k, v) => MapEntry(k, v.map((e) => e.toJson()).toList()),
      ),
    );
    return _$map;
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      });
    });

    group('forbidden additionalProperties', () {
      test('generates fromJson without AP logic', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Strict',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory Strict.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Strict');
    return Strict(
      name: _$map[r'name'].decodeJsonString(context: r'Strict.name'),
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('AP field name collision', () {
      test('renames AP field to additionalProperties2', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Collision',
          properties: [
            Property(
              name: 'additionalProperties',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AnyModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory Collision.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'Collision');
    const _$knownKeys = {r'additionalProperties'};
    final _$additional = <String, Object?>{};
    for (final _$entry in _$map.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value;
      }
    }
    return Collision(
      additionalProperties: _$map[r'additionalProperties'].decodeJsonString(
        context: r'Collision.additionalProperties',
      ),
      additionalProperties2: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('nullable typed additionalProperties', () {
      test('generates fromJson with nullable AP value decoding', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'MixedNullable',
          properties: [
            Property(
              name: 'name',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AliasModel(
              name: 'NullableString',
              model: StringModel(context: context),
              context: context,
              isNullable: true,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory MixedNullable.fromJson(Object? json) {
    final _$map = json.decodeMap(context: r'MixedNullable');
    const _$knownKeys = {r'name'};
    final _$additional = <String, NullableString>{};
    for (final _$entry in _$map.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeJsonNullableString(
          context: r'MixedNullable.additionalProperties',
        );
      }
    }
    return MixedNullable(
      name: _$map[r'name'].decodeJsonNullableString(
        context: r'MixedNullable.name',
      ),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('typed primitive AP captures in fromSimple/fromForm', () {
      test('generates fromSimple with AP capture for int values', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'IntTyped',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: IntegerModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory IntTyped.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'name'},
      listKeys: {},
      context: r'IntTyped',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'name'};
    final _$additional = <String, int>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeSimpleInt(
          context: r'IntTyped.additionalProperties',
        );
      }
    }
    return IntTyped(
      name: _$values[r'name'].decodeSimpleString(context: r'IntTyped.name'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates fromForm with AP capture for int values', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'IntTyped',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: IntegerModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory IntTyped.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'name'},
      listKeys: {},
      context: r'IntTyped',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'name'};
    final _$additional = <String, int>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeFormInt(
          context: r'IntTyped.additionalProperties',
        );
      }
    }
    return IntTyped(
      name: _$values[r'name'].decodeFormString(context: r'IntTyped.name'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates fromSimple with AP capture for bool values', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'BoolTyped',
          properties: [
            Property(
              name: 'label',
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
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: BooleanModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        const expectedMethod = r'''
  factory BoolTyped.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'label'},
      listKeys: {},
      context: r'BoolTyped',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'label'};
    final _$additional = <String, bool>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeSimpleBool(
          context: r'BoolTyped.additionalProperties',
        );
      }
    }
    return BoolTyped(
      label: _$values[r'label'].decodeSimpleString(context: r'BoolTyped.label'),
      additionalProperties: _$additional,
    );
  }''';

        final generatedClass = generator.generateClass(model);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });
  });
}
