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

  group('fromForm', () {
    test('fromForm constructor has correct signature', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Test',
        models: [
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
      final baseClass = classes.firstWhere((c) => c.name == 'Test');
      final fromFormConstructor = baseClass.constructors.firstWhere(
        (c) => c.name == 'fromForm',
      );

      expect(fromFormConstructor.factory, isTrue);
      expect(fromFormConstructor.requiredParameters.length, 1);
      expect(fromFormConstructor.requiredParameters[0].name, 'value');
      expect(
        fromFormConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromFormConstructor.optionalParameters.length, 1);
      expect(fromFormConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromFormConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromFormConstructor.optionalParameters[0].required, isTrue);
    });

    test('fromForm tries variants in declaration order (primitive-only)', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (discriminatorValue: 'error', model: IntegerModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Result');

      const expectedMethod = '''
        factory Result.fromForm(String? value, {required bool explode}) {
          try {
            return ResultError(value.decodeFormInt(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          try {
            return ResultSuccess(value.decodeFormString(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Result');
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm tries complex variants using fromForm with explode', () {
      final userModel = ClassModel(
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

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Response',
        models: [
          (discriminatorValue: 'user', model: userModel),
          (discriminatorValue: 'msg', model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Response');

      const expectedMethod = '''
        factory Response.fromForm(String? value, {required bool explode}) {
          try {
            return ResponseMsg(value.decodeFormString(context: r'Response'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return ResponseUser(User.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Response');
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'fromForm uses discriminator for fast-path routing with explode=true',
      () {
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

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Choice',
          models: [
            (discriminatorValue: 'a', model: classA),
            (discriminatorValue: 'b', model: classB),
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
        final baseClass = classes.firstWhere((c) => c.name == 'Choice');

        const expectedMethod = r'''
          factory Choice.fromForm(String? value, {required bool explode}) {
            if (explode && value != null && value.isNotEmpty) {
              final _$pairs = value.split('&');
              String? _$discriminator;
              for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final String _$key;
                  try {
                    _$key = Uri.decodeQueryComponent(pair.substring(0, _$separator));
                    // ignore: avoid_catching_errors
                  } on ArgumentError catch (_) {
                    continue;
                  } on FormatException catch (_) {
                    continue;
                  }
                  if (_$key == r'type') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
              if (_$discriminator == r'a') {
                return ChoiceA(A.fromForm(value, explode: explode));
              }
              if (_$discriminator == r'b') {
                return ChoiceB(B.fromForm(value, explode: explode));
              }
            }
            try {
              return ChoiceA(A.fromForm(value, explode: explode));
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            try {
              return ChoiceB(B.fromForm(value, explode: explode));
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid form value for Choice');
          }
        ''';

        expect(
          collapseWhitespace(format(baseClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test('fromForm tries variants declared after a map variant', () {
      final mapVariant = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        name: 'Tags',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        context: context.push('inline'),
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
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: mapVariant),
          (discriminatorValue: null, model: person),
          (
            discriminatorValue: null,
            model: StringModel(context: context.push('inline')),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromForm(String? value, {required bool explode}) {
          try {
            return PayloadPerson(Person.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PayloadString(value.decodeFormString(context: r'Payload'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(
            r'Map types cannot be decoded from form encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm tries variants declared after a complex list variant', () {
      final item = ClassModel(
        isDeprecated: false,
        name: 'Item',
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
      );

      final listVariant = ListModel(
        content: item,
        context: context,
        name: 'Items',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        context: context.push('inline'),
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
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: listVariant),
          (discriminatorValue: null, model: person),
          (
            discriminatorValue: null,
            model: StringModel(context: context.push('inline')),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromForm(String? value, {required bool explode}) {
          try {
            return PayloadPerson(Person.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PayloadString(value.decodeFormString(context: r'Payload'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(
            r'List types with complex content cannot be decoded from form encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm reports the first of several undecodable variants', () {
      final item = ClassModel(
        isDeprecated: false,
        name: 'Item',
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
      );

      final listVariant = ListModel(
        content: item,
        context: context,
        name: 'Items',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final mapVariant = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        name: 'Tags',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: listVariant),
          (discriminatorValue: null, model: mapVariant),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromForm(String? value, {required bool explode}) {
          throw SimpleDecodingException(
            r'List types with complex content cannot be decoded from form encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('with alias-to-primitive types', () {
    test('fromForm uses decode extension for alias-to-primitive', () {
      final aliasModel = AliasModel(
        name: 'ErrorCode',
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
        name: 'Result',
        models: [
          (discriminatorValue: null, model: aliasModel),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Result');
      final generatedCode = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        factory Result.fromForm(String? value, {required bool explode}) {
          try {
            return ResultErrorCode(value.decodeFormString(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          try {
            return ResultInt(value.decodeFormInt(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Result');
        }
      ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
