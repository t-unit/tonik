import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/typedef_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  group('TypedefGenerator', () {
    late TypedefGenerator generator;
    late NameManager nameManager;
    late NameGenerator nameGenerator;
    late Context context;
    late DartEmitter emitter;
    const package = 'test_package';

    setUp(() {
      nameGenerator = NameGenerator();
      nameManager = NameManager(
        generator: nameGenerator,
        stableModelSorter: StableModelSorter(),
      );
      generator = TypedefGenerator(nameManager: nameManager, package: package);
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    test('generates typedef for primitive types', () {
      final model = AliasModel(
        name: 'UserId',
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

      final result = generator.generateAlias(model);
      final typedef = generator.generateAliasTypedef(model);

      expect(result.filename, 'user_id.dart');
      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef UserId = String;',
      );
    });

    test('generates typedef for NeverModel', () {
      final model = AliasModel(
        name: 'Forbidden',
        model: NeverModel(context: context, isNullable: false),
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

      final typedef = generator.generateAliasTypedef(model);

      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef Forbidden = Never;',
      );
    });

    test('generates nullable typedef for nullable NeverModel', () {
      final model = AliasModel(
        name: 'Nothing',
        model: NeverModel(context: context, isNullable: true),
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

      final typedef = generator.generateAliasTypedef(model);

      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef Nothing = Never?;',
      );
    });

    test('generates typedef for list types', () {
      final model = AliasModel(
        name: 'UserIds',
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

      final result = generator.generateAlias(model);
      final typedef = generator.generateAliasTypedef(model);

      expect(result.filename, 'user_ids.dart');
      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef UserIds = List<String>;',
      );
    });

    test('generates typedef for named models', () {
      final userModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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

      final model = AliasModel(
        name: 'UserReference',
        model: userModel,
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

      final result = generator.generateAlias(model);
      final typedef = generator.generateAliasTypedef(model);

      expect(result.filename, 'user_reference.dart');
      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef UserReference = User;',
      );
    });

    test('generates typedef for nested list types', () {
      final model = AliasModel(
        name: 'Matrix',
        model: ListModel(
          content: ListModel(
            content: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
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

      final result = generator.generateAlias(model);
      final typedef = generator.generateAliasTypedef(model);

      expect(result.filename, 'matrix.dart');
      expect(
        typedef.accept(emitter).toString().trim(),
        'typedef Matrix = List<List<int>>;',
      );
    });

    test('generates typedef for all primitive types', () {
      final primitiveTypes = [
        (model: StringModel(context: context), expectedType: 'String'),
        (model: IntegerModel(context: context), expectedType: 'int'),
        (model: DoubleModel(context: context), expectedType: 'double'),
        (model: NumberModel(context: context), expectedType: 'num'),
        (model: BooleanModel(context: context), expectedType: 'bool'),
        (model: DateTimeModel(context: context), expectedType: 'DateTime'),
        (model: DateModel(context: context), expectedType: 'Date'),
        (model: DecimalModel(context: context), expectedType: 'BigDecimal'),
        (model: UriModel(context: context), expectedType: 'Uri'),
      ];

      for (final (index, type) in primitiveTypes.indexed) {
        final model = AliasModel(
          name: 'TestType$index',
          model: type.model,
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

        final typedef = generator.generateAliasTypedef(model);
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef TestType$index = ${type.expectedType};',
        );
      }
    });

    group('Uri typedef generation', () {
      test('generates typedef for Uri type', () {
        final model = AliasModel(
          name: 'ApiEndpoint',
          model: UriModel(context: context),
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

        final result = generator.generateAlias(model);
        final typedef = generator.generateAliasTypedef(model);

        expect(result.filename, 'api_endpoint.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef ApiEndpoint = Uri;',
        );
      });

      test('generates typedef for required Uri type', () {
        final model = AliasModel(
          name: 'RequiredEndpoint',
          model: UriModel(context: context),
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RequiredEndpoint = Uri;',
        );
      });

      test('generates typedef for list of URIs', () {
        final model = AliasModel(
          name: 'EndpointList',
          model: ListModel(
            content: UriModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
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

        final result = generator.generateAlias(model);
        final typedef = generator.generateAliasTypedef(model);

        expect(result.filename, 'endpoint_list.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef EndpointList = List<Uri>;',
        );
      });

      test('generates typedef for nested list of URIs', () {
        final model = AliasModel(
          name: 'EndpointMatrix',
          model: ListModel(
            content: ListModel(
              content: UriModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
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

        final result = generator.generateAlias(model);
        final typedef = generator.generateAliasTypedef(model);

        expect(result.filename, 'endpoint_matrix.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef EndpointMatrix = List<List<Uri>>;',
        );
      });
    });

    group('generateFromList', () {
      test('generates typedef for list of primitive types', () {
        final model = ListModel(
          name: 'StringList',
          content: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateList(model);
        final typedef = generator.generateListTypedef(model);

        expect(result.filename, 'string_list.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef StringList = List<String>;',
        );
      });

      test('generates typedef for list of lists', () {
        final model = ListModel(
          name: 'Matrix',
          content: ListModel(
            content: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateList(model);
        final typedef = generator.generateListTypedef(model);

        expect(result.filename, 'matrix.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef Matrix = List<List<int>>;',
        );
      });

      test('generates typedef for list of named models', () {
        final userModel = ClassModel(
          name: 'User',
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
        );

        final model = ListModel(
          name: 'UserList',
          content: userModel,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateList(model);
        final typedef = generator.generateListTypedef(model);

        expect(result.filename, 'user_list.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserList = List<User>;',
        );
      });

      test('uses Anonymous when no name is provided', () {
        final model = ListModel(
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

        final result = generator.generateList(model);
        final typedef = generator.generateListTypedef(model);

        expect(result.filename, 'anonymous_model.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef AnonymousModel = List<String>;',
        );
      });

      test('generates typedef for list of URIs', () {
        final model = ListModel(
          name: 'UriList',
          content: UriModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateList(model);
        final typedef = generator.generateListTypedef(model);

        expect(result.filename, 'uri_list.dart');
        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UriList = List<Uri>;',
        );
      });
    });

    group('nullable typedef generation', () {
      test('generates nullable typedef for nullable AliasModel', () {
        final model = AliasModel(
          name: 'NullableTimestamp',
          model: DateTimeModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableTimestamp = DateTime?;',
        );
      });

      test('generates non-nullable typedef for non-nullable AliasModel', () {
        final model = AliasModel(
          name: 'RegularTimestamp',
          model: DateTimeModel(context: context),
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularTimestamp = DateTime;',
        );
      });

      test('generates nullable typedef for nullable ListModel', () {
        final model = ListModel(
          name: 'NullableTagList',
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateListTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableTagList = List<String>?;',
        );
      });

      test('generates non-nullable typedef for non-nullable ListModel', () {
        final model = ListModel(
          name: 'RegularTagList',
          content: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateListTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularTagList = List<String>;',
        );
      });

      test('generates nullable typedef for all primitive types', () {
        final primitiveTypes = [
          (model: StringModel(context: context), expectedType: 'String'),
          (model: IntegerModel(context: context), expectedType: 'int'),
          (model: DoubleModel(context: context), expectedType: 'double'),
          (model: NumberModel(context: context), expectedType: 'num'),
          (model: BooleanModel(context: context), expectedType: 'bool'),
          (model: DateTimeModel(context: context), expectedType: 'DateTime'),
          (model: DateModel(context: context), expectedType: 'Date'),
          (model: DecimalModel(context: context), expectedType: 'BigDecimal'),
          (model: UriModel(context: context), expectedType: 'Uri'),
        ];

        for (final (index, type) in primitiveTypes.indexed) {
          final model = AliasModel(
            name: 'NullableType$index',
            model: type.model,
            context: context,
            isNullable: true,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final typedef = generator.generateAliasTypedef(model);
          expect(
            typedef.accept(emitter).toString().trim(),
            'typedef NullableType$index = ${type.expectedType}?;',
            reason: 'Failed for ${type.expectedType}',
          );
        }
      });

      test('generates correct filename for nullable models', () {
        final model = AliasModel(
          name: 'NullableUserId',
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
        );

        final result = generator.generateAlias(model);

        expect(result.filename, 'nullable_user_id.dart');
      });

      test('generates nullable typedef for nullable AllOfModel', () {
        final allOfModel = AllOfModel(
          name: 'ExtendedUser',
          models: [
            ClassModel(
              name: 'User',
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
          ],
          context: context,
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'NullableExtendedUser',
          model: allOfModel,
          context: context,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableExtendedUser = ExtendedUser?;',
        );
      });

      test('generates non-nullable typedef for non-nullable AllOfModel', () {
        final allOfModel = AllOfModel(
          name: 'ExtendedUser',
          models: [
            ClassModel(
              name: 'User',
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
          ],
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'RegularExtendedUser',
          model: allOfModel,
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularExtendedUser = ExtendedUser;',
        );
      });

      test('generates nullable typedef for nullable OneOfModel', () {
        final oneOfModel = OneOfModel(
          name: 'Pet',
          models: [
            (
              discriminatorValue: 'cat',
              model: ClassModel(
                name: 'Cat',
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
            (
              discriminatorValue: 'dog',
              model: ClassModel(
                name: 'Dog',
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
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'NullablePet',
          model: oneOfModel,
          context: context,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullablePet = Pet?;',
        );
      });

      test('generates non-nullable typedef for non-nullable OneOfModel', () {
        final oneOfModel = OneOfModel(
          name: 'Pet',
          models: [
            (
              discriminatorValue: 'cat',
              model: ClassModel(
                name: 'Cat',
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
            (
              discriminatorValue: 'dog',
              model: ClassModel(
                name: 'Dog',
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
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'RegularPet',
          model: oneOfModel,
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularPet = Pet;',
        );
      });

      test('generates nullable typedef for nullable AnyOfModel', () {
        final anyOfModel = AnyOfModel(
          name: 'Response',
          models: [
            (
              discriminatorValue: 'success',
              model: ClassModel(
                name: 'Success',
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
            (
              discriminatorValue: 'error',
              model: ClassModel(
                name: 'Error',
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
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'NullableResponse',
          model: anyOfModel,
          context: context,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableResponse = Response?;',
        );
      });

      test('generates non-nullable typedef for non-nullable AnyOfModel', () {
        final anyOfModel = AnyOfModel(
          name: 'Response',
          models: [
            (
              discriminatorValue: 'success',
              model: ClassModel(
                name: 'Success',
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
            (
              discriminatorValue: 'error',
              model: ClassModel(
                name: 'Error',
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
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AliasModel(
          name: 'RegularResponse',
          model: anyOfModel,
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularResponse = Response;',
        );
      });
    });

    group('generateMapTypedef', () {
      test('generates typedef for map with string values', () {
        final model = MapModel(
          name: 'StringMap',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef StringMap = Map<String,String>;',
        );
      });

      test('generates typedef for map with integer values', () {
        final model = MapModel(
          name: 'IntMap',
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef IntMap = Map<String,int>;',
        );
      });

      test('generates typedef for map with class values', () {
        final userModel = ClassModel(
          name: 'User',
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
        );

        final model = MapModel(
          name: 'UserMap',
          valueModel: userModel,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserMap = Map<String,User>;',
        );
      });

      test('generates nullable typedef for nullable map', () {
        final model = MapModel(
          name: 'NullableStringMap',
          valueModel: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableStringMap = Map<String,String>?;',
        );
      });

      test('generates non-nullable typedef for non-nullable map', () {
        final model = MapModel(
          name: 'RegularMap',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef RegularMap = Map<String,String>;',
        );
      });

      test('generates correct filename via generateMap', () {
        final model = MapModel(
          name: 'UserSettings',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateMap(model);

        expect(result.filename, 'user_settings.dart');
      });

      test('generates typedef for map with enum values', () {
        final enumModel = EnumModel(
          isDeprecated: false,
          name: 'Status',
          values: {const EnumEntry(value: 'active', nameOverride: null)},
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

        final model = MapModel(
          name: 'StatusMap',
          valueModel: enumModel,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef StatusMap = Map<String,Status>;',
        );
      });

      test('generates typedef for map with alias values', () {
        final aliasModel = AliasModel(
          name: 'UserId',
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

        final model = MapModel(
          name: 'UserIdMap',
          valueModel: aliasModel,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);
        final result = typedef.accept(emitter).toString().trim();

        expect(result, contains('typedef UserIdMap = Map<String,'));
        expect(result, contains('UserId'));
      });
    });

    group('description and deprecated', () {
      test('generates typedef with description', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          description: 'A unique identifier for a user.',
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// A unique identifier for a user.\ntypedef UserId = String;',
        );
      });

      test('generates typedef with multiline description', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          description: 'A unique identifier for a user.\nUsed across the API.',
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// A unique identifier for a user.\n'
          '/// Used across the API.\n'
          'typedef UserId = String;',
        );
      });

      test('generates typedef with deprecated annotation', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          isDeprecated: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          "@Deprecated('This typedef is deprecated.') typedef UserId = String;",
        );
      });

      test('generates typedef with both description and deprecated', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          description: 'A unique identifier for a user.',
          isDeprecated: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// A unique identifier for a user.\n'
          "@Deprecated('This typedef is deprecated.') typedef UserId = String;",
        );
      });

      test('generates typedef without description when null', () {
        final model = AliasModel(
          name: 'UserId',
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserId = String;',
        );
      });

      test('generates typedef without deprecated when false', () {
        final model = AliasModel(
          name: 'UserId',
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

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserId = String;',
        );
      });

      test('renders examples on alias typedef', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: 'abc-123',
            ),
          ],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// **Example**:\n'
          '/// ```\n'
          '/// abc-123\n'
          '/// ```\n'
          'typedef UserId = String;',
        );
      });

      test('appends examples after description on alias typedef', () {
        final model = AliasModel(
          name: 'UserId',
          model: StringModel(context: context),
          context: context,
          description: 'A user id.',
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: 'abc-123',
            ),
          ],
          defaultValue: null,
          nameOverride: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// A user id.\n'
          '///\n'
          '/// **Example**:\n'
          '/// ```\n'
          '/// abc-123\n'
          '/// ```\n'
          'typedef UserId = String;',
        );
      });

      test('renders examples on list typedef', () {
        final model = ListModel(
          name: 'Tags',
          content: StringModel(context: context),
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: ['red', 'green'],
            ),
          ],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateListTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// **Example**:\n'
          '/// ```json\n'
          '/// [\n'
          '///   "red",\n'
          '///   "green"\n'
          '/// ]\n'
          '/// ```\n'
          'typedef Tags = List<String>;',
        );
      });

      test('renders examples on map typedef', () {
        final model = MapModel(
          name: 'Scores',
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: {'a': 1},
            ),
          ],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = generator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          '/// **Example**:\n'
          '/// ```json\n'
          '/// {\n'
          '///   "a": 1\n'
          '/// }\n'
          '/// ```\n'
          'typedef Scores = Map<String,int>;',
        );
      });
    });

    group('useImmutableCollections', () {
      late TypedefGenerator immutableGenerator;

      setUp(() {
        immutableGenerator = TypedefGenerator(
          nameManager: nameManager,
          package: package,
          useImmutableCollections: true,
        );
      });

      test('generates IList typedef for list type', () {
        final model = AliasModel(
          name: 'UserIds',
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

        final typedef = immutableGenerator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserIds = IList<String>;',
        );
      });

      test('generates IList typedef via generateListTypedef', () {
        final model = ListModel(
          name: 'StringList',
          content: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = immutableGenerator.generateListTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef StringList = IList<String>;',
        );
      });

      test('generates IMap typedef via generateMapTypedef', () {
        final model = MapModel(
          name: 'StringMap',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = immutableGenerator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef StringMap = IMap<String,String>;',
        );
      });

      test('generates nested IList<IList<int>> for nested lists', () {
        final model = AliasModel(
          name: 'Matrix',
          model: ListModel(
            content: ListModel(
              content: IntegerModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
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

        final typedef = immutableGenerator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef Matrix = IList<IList<int>>;',
        );
      });

      test('does not affect primitive alias typedefs', () {
        final model = AliasModel(
          name: 'UserId',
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

        final typedef = immutableGenerator.generateAliasTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef UserId = String;',
        );
      });

      test('generates nullable IList typedef', () {
        final model = ListModel(
          name: 'NullableList',
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = immutableGenerator.generateListTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableList = IList<String>?;',
        );
      });

      test('generates nullable IMap typedef', () {
        final model = MapModel(
          name: 'NullableMap',
          valueModel: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final typedef = immutableGenerator.generateMapTypedef(model);

        expect(
          typedef.accept(emitter).toString().trim(),
          'typedef NullableMap = IMap<String,String>?;',
        );
      });
    });

    group('recursive typedef fallback to Object?', () {
      test(
        'self-referential MapModel erases recursive value type to Object?',
        () {
          final tree = MapModel(
            name: 'Tree',
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          tree.valueModel = tree;

          final typedef = generator.generateMapTypedef(tree);

          expect(
            typedef.accept(emitter).toString().trim(),
            'typedef Tree = Map<String,Object?>;',
          );
        },
      );

      test(
        'self-referential ListModel erases recursive content type to Object?',
        () {
          final forest = ListModel(
            name: 'Forest',
            content: StringModel(context: context),
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          forest.content = forest;

          final typedef = generator.generateListTypedef(forest);

          expect(
            typedef.accept(emitter).toString().trim(),
            'typedef Forest = List<Object?>;',
          );
        },
      );

      test('MapModel whose value reaches a separate recursive typedef erases '
          'to Object?', () {
        final a = MapModel(
          name: 'AMap',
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
          name: 'BMap',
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

        final aTypedef = generator.generateMapTypedef(a);
        expect(
          aTypedef.accept(emitter).toString().trim(),
          'typedef AMap = Map<String,Object?>;',
        );
      });

      test(
        'ListModel whose content reaches a separate recursive typedef erases '
        'to Object?',
        () {
          final aList = ListModel(
            name: 'AList',
            content: AnyModel(context: context),
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          final bList = ListModel(
            name: 'BList',
            content: AnyModel(context: context),
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          aList.content = bList;
          bList.content = aList;

          final aTypedef = generator.generateListTypedef(aList);
          expect(
            aTypedef.accept(emitter).toString().trim(),
            'typedef AList = List<Object?>;',
          );
        },
      );

      test(
        'AliasModel chain resolving to a recursive MapModel erases the outer '
        'typedef RHS to Object?',
        () {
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

          final inner = AliasModel(
            model: tree,
            context: context,
            examples: const [],
            defaultValue: null,
            name: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          final alias = AliasModel(
            name: 'MyAlias',
            model: inner,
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

          final outer = MapModel(
            name: 'WrappedAlias',
            valueModel: alias,
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final typedef = generator.generateMapTypedef(outer);
          expect(
            typedef.accept(emitter).toString().trim(),
            'typedef WrappedAlias = Map<String,Object?>;',
          );
        },
      );

      test('self-referential MapModel with an inline list value erases only '
          'the item type to Object?', () {
        final branches = MapModel(
          name: 'Branches',
          valueModel: AnyModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
        );
        branches.valueModel = ListModel(
          content: branches,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          generator
              .generateMapTypedef(branches)
              .accept(emitter)
              .toString()
              .trim(),
          'typedef Branches = Map<String,List<Object?>?>;',
        );
      });

      test(
        'unnamed inline MapModel wrapping a self-referential Tree erases only '
        'its value type to Object?',
        () {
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

          final wrapped = MapModel(
            valueModel: tree,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          final outer = MapModel(
            name: 'WrappedTree',
            valueModel: wrapped,
            context: context,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final typedef = generator.generateMapTypedef(outer);
          expect(
            typedef.accept(emitter).toString().trim(),
            'typedef WrappedTree = Map<String,Map<String,Object?>>;',
          );
        },
      );
    });

    group('generateTupleTypedef', () {
      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;

      String emitUnit(TypeDef typedef) => format(
        Library((b) => b.body.add(typedef)).accept(emitter).toString(),
      );

      TupleElement required(Model model) =>
          TupleElement(model: model, isNullable: false, isRequired: true);

      TupleModel tuple({
        required String? name,
        required List<TupleElement> elements,
        Model? rest,
        bool isNullable = false,
      }) => TupleModel(
        name: name,
        elements: elements,
        rest: rest,
        isRestNullable: false,
        rejectsExtraItems: false,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: isNullable,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('emits a positional record for required positions', () {
        final model = tuple(
          name: 'Pair',
          elements: [
            required(IntegerModel(context: context)),
            required(StringModel(context: context)),
          ],
        );

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace('typedef Pair = (int, String);'),
        );
      });

      test('makes optional positions and nullable-schema positions nullable '
          'and adds a named rest field', () {
        final model = tuple(
          name: 'Row',
          elements: [
            required(IntegerModel(context: context)),
            TupleElement(
              model: StringModel(context: context),
              isNullable: true,
              isRequired: true,
            ),
            TupleElement(
              model: BooleanModel(context: context),
              isNullable: false,
              isRequired: false,
            ),
          ],
          rest: NumberModel(context: context),
        );

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace(
            'typedef Row = (int, String?, bool?, {List<num> rest});',
          ),
        );
      });

      test('emits a trailing comma for a single-position record', () {
        final model = tuple(
          name: 'Single',
          elements: [required(IntegerModel(context: context))],
        );

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace('typedef Single = (int,);'),
        );
      });

      test('makes a position nullable when its model is a nullable class', () {
        final owner = ClassModel(
          isDeprecated: false,
          name: 'Owner',
          properties: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final model = tuple(
          name: 'Ownership',
          elements: [
            required(owner),
            required(IntegerModel(context: context)),
          ],
        );

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace('typedef Ownership = (Owner?, int);'),
        );
      });

      test('emits a nullable record for a nullable tuple', () {
        final model = tuple(
          name: 'MaybePair',
          elements: [
            required(IntegerModel(context: context)),
            required(StringModel(context: context)),
          ],
          isNullable: true,
        );

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace('typedef MaybePair = (int, String)?;'),
        );
      });

      test('erases a position that is its own tuple to Object?', () {
        final node = tuple(name: 'Node', elements: const []);
        node.elements = [
          required(IntegerModel(context: context)),
          required(node),
        ];

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(node))),
          collapseWhitespace('typedef Node = (int, Object?);'),
        );
      });

      test('erases only the item type of a list position that reaches back to '
          'its own tuple', () {
        final node = tuple(name: 'Node', elements: const []);
        final children = ListModel(
          content: node,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        node.elements = [
          required(children),
          TupleElement(model: children, isNullable: false, isRequired: false),
        ];

        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(node))),
          collapseWhitespace('typedef Node = (List<Object?>, List<Object?>?);'),
        );
      });

      test('uses IList for list positions and the rest field with '
          'useImmutableCollections', () {
        final immutableGenerator = TypedefGenerator(
          nameManager: nameManager,
          package: package,
          useImmutableCollections: true,
        );
        final tags = ListModel(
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
        final model = tuple(
          name: 'Tagged',
          elements: [required(tags)],
          rest: IntegerModel(context: context),
        );

        expect(
          collapseWhitespace(
            emitUnit(immutableGenerator.generateTupleTypedef(model)),
          ),
          collapseWhitespace(
            'typedef Tagged = (IList<String>, {IList<int> rest});',
          ),
        );
      });

      test('names the typedef file after an unnamed tuple', () {
        final model = tuple(
          name: null,
          elements: [
            required(IntegerModel(context: context)),
            required(StringModel(context: context)),
          ],
        );

        expect(generator.generateTuple(model).filename, 'anonymous_model.dart');
        expect(
          collapseWhitespace(emitUnit(generator.generateTupleTypedef(model))),
          collapseWhitespace('typedef AnonymousModel = (int, String);'),
        );
      });
    });
  });
}
