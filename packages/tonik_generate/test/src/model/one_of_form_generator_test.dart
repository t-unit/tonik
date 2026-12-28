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

  group('toForm', () {
    test('toForm delegates to active variant value', () {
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
      final baseClass = classes.firstWhere((c) => c.name == 'Result');

      const expectedMethod = '''
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          return switch (this) {
            ResultSuccess(:final value) => value.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              textEncoding: textEncoding,
            ),
            ResultError(:final value) => value.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              textEncoding: textEncoding,
            ),
          };
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toForm injects discriminator for complex variants', () {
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
          (discriminatorValue: 'message', model: StringModel(context: context)),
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
      final baseClass = classes.firstWhere((c) => c.name == 'Response');

      const expectedMethod = '''
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          return switch (this) {
            ResponseUser(:final value) =>
              {
                ...value.parameterProperties(allowEmpty: allowEmpty),
                r'type': PropertyValue.scalar(r'user'),
              }.toForm(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
                fieldEncodings: fieldEncodings,
                textEncoding: textEncoding,
              ),
            ResponseMessage(:final value) => value.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              textEncoding: textEncoding,
            ),
          };
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toForm method has correct signature', () {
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
      final toFormMethod = baseClass.methods.firstWhere(
        (m) => m.name == 'toForm',
      );

      expect(
        toFormMethod.returns?.accept(emitter).toString(),
        'List<ParameterEntry>',
      );
      expect(toFormMethod.requiredParameters.single.name, 'paramName');
      expect(toFormMethod.optionalParameters, hasLength(6));
      expect(
        toFormMethod.optionalParameters.map((p) => p.name),
        containsAll([
          'explode',
          'allowEmpty',
          'useQueryComponent',
          'allowReserved',
          'fieldEncodings',
          'textEncoding',
        ]),
      );
      expect(
        toFormMethod.optionalParameters.take(2).every((p) => p.required),
        isTrue,
      );
      expect(toFormMethod.optionalParameters.last.required, isFalse);
    });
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

    test('toForm handles mixed-encoded variant without discriminator', () {
      final innerOneOf = OneOfModel(
        isDeprecated: false,
        name: 'Inner',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Data',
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

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Outer',
        models: [(discriminatorValue: null, model: innerOneOf)],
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

      const expectedMethod = '''
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          return switch (this) {
            OuterInner(:final value) => value.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              fieldEncodings: fieldEncodings,
              textEncoding: textEncoding,
            ),
          };
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('toForm handles mixed-encoded variant with discriminator', () {
      final innerOneOf = OneOfModel(
        isDeprecated: false,
        name: 'Inner',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              name: 'Data',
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

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Outer',
        models: [(discriminatorValue: 'inner', model: innerOneOf)],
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
      final baseClass = classes.firstWhere((c) => c.name == 'Outer');

      const expectedMethod = '''
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          return switch (this) {
            OuterInner(:final value) =>
              value.currentEncodingShape == EncodingShape.complex
                  ? {
                      ...value.parameterProperties(allowEmpty: allowEmpty),
                      r'type': PropertyValue.scalar(r'inner'),
                    }.toForm(
                      paramName,
                      explode: explode,
                      allowEmpty: allowEmpty,
                      useQueryComponent: useQueryComponent,
                      allowReserved: allowReserved,
                      fieldEncodings: fieldEncodings,
                      textEncoding: textEncoding,
                    )
                  : value.toForm(
                      paramName,
                      explode: explode,
                      allowEmpty: allowEmpty,
                      useQueryComponent: useQueryComponent,
                      allowReserved: allowReserved,
                      fieldEncodings: fieldEncodings,
                      textEncoding: textEncoding,
                    ),
          };
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test(
      'toForm handles multiple mixed-encoded variants with discriminator',
      () {
        final innerOneOfA = OneOfModel(
          isDeprecated: false,
          name: 'InnerA',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (
              discriminatorValue: null,
              model: ClassModel(
                isDeprecated: false,
                name: 'DataA',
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

        final innerOneOfB = OneOfModel(
          isDeprecated: false,
          name: 'InnerB',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (
              discriminatorValue: null,
              model: ClassModel(
                isDeprecated: false,
                name: 'DataB',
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

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Outer',
          models: [
            (discriminatorValue: 'a', model: innerOneOfA),
            (discriminatorValue: 'b', model: innerOneOfB),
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
        final baseClass = classes.firstWhere((c) => c.name == 'Outer');

        const expectedMethod = '''
          List<ParameterEntry> toForm(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
            required Encoding textEncoding,
            bool useQueryComponent = false,
            bool allowReserved = false,
            Map<String, FormFieldEncoding> fieldEncodings = const {},
          }) {
            return switch (this) {
              OuterInnerA(:final value) =>
                value.currentEncodingShape == EncodingShape.complex
                    ? {
                        ...value.parameterProperties(allowEmpty: allowEmpty),
                        r'type': PropertyValue.scalar(r'a'),
                      }.toForm(
                        paramName,
                        explode: explode,
                        allowEmpty: allowEmpty,
                        useQueryComponent: useQueryComponent,
                        allowReserved: allowReserved,
                        fieldEncodings: fieldEncodings,
                        textEncoding: textEncoding,
                      )
                    : value.toForm(
                        paramName,
                        explode: explode,
                        allowEmpty: allowEmpty,
                        useQueryComponent: useQueryComponent,
                        allowReserved: allowReserved,
                        fieldEncodings: fieldEncodings,
                        textEncoding: textEncoding,
                      ),
              OuterInnerB(:final value) =>
                value.currentEncodingShape == EncodingShape.complex
                    ? {
                        ...value.parameterProperties(allowEmpty: allowEmpty),
                        r'type': PropertyValue.scalar(r'b'),
                      }.toForm(
                        paramName,
                        explode: explode,
                        allowEmpty: allowEmpty,
                        useQueryComponent: useQueryComponent,
                        allowReserved: allowReserved,
                        fieldEncodings: fieldEncodings,
                        textEncoding: textEncoding,
                      )
                    : value.toForm(
                        paramName,
                        explode: explode,
                        allowEmpty: allowEmpty,
                        useQueryComponent: useQueryComponent,
                        allowReserved: allowReserved,
                        fieldEncodings: fieldEncodings,
                        textEncoding: textEncoding,
                      ),
            };
          }
        ''';

        expect(
          collapseWhitespace(format(baseClass.accept(emitter).toString())),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      },
    );

    test(
      'toForm throws for the binary variant and encodes the text variant',
      () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'WithBinary',
          models: [
            (
              discriminatorValue: 'binary',
              model: BinaryModel(context: context),
            ),
            (discriminatorValue: 'text', model: StringModel(context: context)),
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
        final baseClass = classes.firstWhere((c) => c.name == 'WithBinary');
        final generated = format(baseClass.accept(emitter).toString());

        const expectedMethod = '''
          List<ParameterEntry> toForm(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
            required Encoding textEncoding,
            bool useQueryComponent = false,
            bool allowReserved = false,
            Map<String, FormFieldEncoding> fieldEncodings = const {},
          }) {
            return switch (this) {
              WithBinaryBinary() => throw EncodingException(
                'Binary data cannot be form-encoded',
              ),
              WithBinaryText(:final value) => value.toForm(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
                textEncoding: textEncoding,
              ),
            };
          }
        ''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );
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
