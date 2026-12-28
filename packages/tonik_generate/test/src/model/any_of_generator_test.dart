import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late AnyOfGenerator generator;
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
    generator = AnyOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  test('resolves collection aliases for equality and encoding shape', () {
    final list = ListModel(
      content: StringModel(context: context),
      context: context,
      examples: const [],
      name: 'Strings',
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final alias = AliasModel(
      model: list,
      context: context,
      examples: const [],
      defaultValue: null,
      name: 'StringsAlias',
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final model = AnyOfModel(
      isDeprecated: false,
      name: 'CollectionChoice',
      models: [
        (discriminatorValue: null, model: alias),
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

    final klass = generator.generateClass(model);
    final equality = klass.methods.firstWhere((m) => m.name == 'operator ==');
    final hashCode = klass.methods.firstWhere((m) => m.name == 'hashCode');
    final shape = klass.methods.firstWhere(
      (m) => m.name == 'currentEncodingShape',
    );

    expect(
      equality.accept(emitter).toString(),
      contains('DeepCollectionEquality'),
    );
    expect(
      hashCode.accept(emitter).toString(),
      contains('DeepCollectionEquality'),
    );
    expect(shape.accept(emitter).toString(), contains('EncodingShape.complex'));
    expect(
      shape.accept(emitter).toString(),
      isNot(contains('stringsAlias!.currentEncodingShape')),
    );
  });

  test(
    'unsupported-only collection aliases throw from parameter factories',
    () {
      final map = MapModel(
        name: 'Tags',
        valueModel: StringModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final alias = AliasModel(
        name: 'TagsAlias',
        model: map,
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
      final model = AnyOfModel(
        name: 'Unsupported',
        models: [(discriminatorValue: null, model: alias)],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final klass = generator.generateClass(model);
      final simple = klass.constructors.singleWhere(
        (c) => c.name == 'fromSimple',
      );
      final form = klass.constructors.singleWhere((c) => c.name == 'fromForm');

      final constructors = Class(
        (b) => b
          ..name = 'Unsupported'
          ..constructors.addAll([simple, form]),
      );
      const expected = '''
        class Unsupported {
          factory Unsupported.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
            throw SimpleDecodingException(
              r'Invalid simple value for Unsupported: all variants failed to decode',
            );
          }
          factory Unsupported.fromForm(String? value, {required bool explode}) {
            throw FormDecodingException(
              r'Invalid form value for Unsupported: all variants failed to decode',
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(format(constructors.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
    },
  );

  group('AnyOfGenerator basic structure', () {
    test('generates AnyOf class with nullable fields for each model', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleModel',
        models: [
          (discriminatorValue: 'id', model: IntegerModel(context: context)),
          (discriminatorValue: 'name', model: StringModel(context: context)),
          (
            discriminatorValue: 'details',
            model: ClassModel(
              isDeprecated: false,
              name: 'Details',
              properties: const [],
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

      final klass = generator.generateClass(model);

      expect(klass.name, 'FlexibleModel');

      final ctor = klass.constructors.firstWhere((c) => c.name == null);
      expect(ctor.constant, isTrue);
      expect(ctor.name, isNull);

      final fieldNames = klass.fields.map((f) => f.name).toList();
      expect(fieldNames, containsAll(['int', 'string', 'details']));

      final intField = klass.fields.firstWhere((f) => f.name == 'int');
      expect(intField.type?.accept(emitter).toString(), 'int?');
      expect(intField.modifier, FieldModifier.final$);

      final stringField = klass.fields.firstWhere((f) => f.name == 'string');
      expect(stringField.type?.accept(emitter).toString(), 'String?');
      expect(stringField.modifier, FieldModifier.final$);

      final detailsField = klass.fields.firstWhere((f) => f.name == 'details');
      expect(detailsField.type?.accept(emitter).toString(), 'Details?');
      expect(detailsField.modifier, FieldModifier.final$);

      final ctorParams = ctor.optionalParameters;
      expect(
        ctorParams.map((p) => p.name),
        containsAll(['int', 'string', 'details']),
      );
      expect(ctorParams.every((p) => p.named), isTrue);
      expect(ctorParams.every((p) => !p.required), isTrue);
      expect(ctorParams.every((p) => p.toThis), isTrue);
    });

    test('generates AnyOf class extending ObjectParameterEncodable', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleModel',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      final klass = generator.generateClass(model);

      expect(klass.extend?.symbol, 'ObjectParameterEncodable');
      expect(klass.extend?.url, 'package:tonik_util/tonik_util.dart');
      expect(klass.implements, isEmpty);
    });

    test('default constructor passes the class name to the base class', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleModel',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      final constructor = generator
          .generateClass(model)
          .constructors
          .singleWhere((c) => c.name == null);
      final library = Library(
        (b) => b.body.add(
          Class(
            (c) => c
              ..name = 'FlexibleModel'
              ..constructors.add(constructor),
          ),
        ),
      );

      expect(format(library.accept(emitter).toString()), '''
class FlexibleModel {
  const FlexibleModel({this.int, this.string}) : super(r'FlexibleModel');
}
''');
    });

    group('doc comments', () {
      test('generates class with doc comment from description', () {
        final model = AnyOfModel(
          isDeprecated: false,
          description: 'A flexible model that can have multiple values',
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, [
          '/// A flexible model that can have multiple values',
        ]);
      });

      test('generates class with multiline doc comment', () {
        final model = AnyOfModel(
          isDeprecated: false,
          description: 'A flexible model.\nSupports multiple types.',
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, [
          '/// A flexible model.',
          '/// Supports multiple types.',
        ]);
      });

      test('generates class without doc comment when description is null', () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, isEmpty);
      });

      test('generates class without doc comment when description is empty', () {
        final model = AnyOfModel(
          isDeprecated: false,
          description: '',
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, isEmpty);
      });

      test('renders class-level examples', () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, [
          '/// **Example**:',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('appends examples after description', () {
        final model = AnyOfModel(
          isDeprecated: false,
          description: 'A flexible model',
          name: 'FlexibleModel',
          models: [
            (discriminatorValue: null, model: IntegerModel(context: context)),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.docs, [
          '/// A flexible model',
          '///',
          '/// **Example**:',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });
    });

    test(
      'generates AnyOf class when discriminatorValue is absent for all entries',
      () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'AnonymousChoices',
          models: [
            (
              discriminatorValue: null,
              model: ClassModel(
                isDeprecated: false,
                name: 'User',
                properties: const [],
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

        final klass = generator.generateClass(model);

        expect(klass.name, 'AnonymousChoices');
        final defaultCtor = klass.constructors.firstWhere(
          (c) => c.name == null,
        );
        expect(defaultCtor.constant, isTrue);

        final fieldNames = klass.fields.map((f) => f.name).toList();
        expect(fieldNames, containsAll(['user', 'string', 'int']));

        final userField = klass.fields.firstWhere((f) => f.name == 'user');
        expect(userField.type?.accept(emitter).toString(), 'User?');
        expect(userField.modifier, FieldModifier.final$);

        final stringField = klass.fields.firstWhere((f) => f.name == 'string');
        expect(stringField.type?.accept(emitter).toString(), 'String?');
        expect(stringField.modifier, FieldModifier.final$);

        final intField = klass.fields.firstWhere((f) => f.name == 'int');
        expect(intField.type?.accept(emitter).toString(), 'int?');
        expect(intField.modifier, FieldModifier.final$);

        final ctor = klass.constructors.first;
        final ctorParams = ctor.optionalParameters.map((p) => p.name).toList();
        expect(ctorParams, containsAll(['user', 'string', 'int']));
      },
    );

    test(
      'generates AnyOf class with enum, date, dateTime, bool, decimal fields',
      () {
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'VariousTypes',
          models: [
            (discriminatorValue: null, model: enumModel),
            (discriminatorValue: null, model: DateModel(context: context)),
            (discriminatorValue: null, model: DateTimeModel(context: context)),
            (discriminatorValue: null, model: BooleanModel(context: context)),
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

        final klass = generator.generateClass(model);

        expect(klass.name, 'VariousTypes');
        final defaultCtor = klass.constructors.firstWhere(
          (c) => c.name == null,
        );
        expect(defaultCtor.constant, isTrue);

        final fieldNames = klass.fields.map((f) => f.name).toList();
        expect(
          fieldNames,
          containsAll(['status', 'date', 'dateTime', 'bool', 'bigDecimal']),
        );

        expect(
          klass.fields
              .firstWhere((f) => f.name == 'status')
              .type
              ?.accept(emitter)
              .toString(),
          'Status?',
        );
        expect(
          klass.fields
              .firstWhere((f) => f.name == 'date')
              .type
              ?.accept(emitter)
              .toString(),
          'Date?',
        );
        expect(
          klass.fields
              .firstWhere((f) => f.name == 'dateTime')
              .type
              ?.accept(emitter)
              .toString(),
          'DateTime?',
        );
        expect(
          klass.fields
              .firstWhere((f) => f.name == 'bool')
              .type
              ?.accept(emitter)
              .toString(),
          'bool?',
        );
        expect(
          klass.fields
              .firstWhere((f) => f.name == 'bigDecimal')
              .type
              ?.accept(emitter)
              .toString(),
          'BigDecimal?',
        );

        expect(
          klass.fields.every((f) => f.modifier == FieldModifier.final$),
          isTrue,
        );

        final ctor = klass.constructors.first;
        final ctorParams = ctor.optionalParameters.map((p) => p.name).toList();
        expect(
          ctorParams,
          containsAll(['status', 'date', 'dateTime', 'bool', 'bigDecimal']),
        );
        expect(ctor.optionalParameters.every((p) => p.named), isTrue);
        expect(ctor.optionalParameters.every((p) => !p.required), isTrue);
      },
    );
  });

  group('equals, hashCode, copyWith', () {
    test('generates equals and hashCode methods that compare all fields', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'ValueChoice',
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

      final klass = generator.generateClass(model);

      // equals method
      final equalsMethod = klass.methods.firstWhere(
        (m) => m.name == 'operator ==',
      );
      expect(equalsMethod.returns?.accept(emitter).toString(), 'bool');

      // hashCode getter
      final hashGetter = klass.methods.firstWhere((m) => m.name == 'hashCode');
      expect(hashGetter.returns?.accept(emitter).toString(), 'int');
      final generated = format(klass.accept(emitter).toString());

      const expectedEquals = '''
        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is ValueChoice &&
              other.string == this.string &&
              other.int == this.int;
        }
      ''';

      const expectedHash = '''
        @override
        int get hashCode {
          return Object.hashAll([this.string, this.int]);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedEquals)),
      );
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedHash)),
      );
    });

    test('generates copyWith getter returning a typed function', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'ValueChoice',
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

      final klass = generator.generateClass(model);

      final copyWith = klass.methods.firstWhere((m) => m.name == 'copyWith');
      expect(copyWith.type, MethodType.getter);
      final functionType = copyWith.returns! as FunctionType;
      expect(functionType.returnType?.symbol, 'ValueChoice');
      expect(functionType.namedParameters.keys, ['string', 'int']);
      expect(
        functionType.namedParameters.values.map(
          (type) => type.accept(emitter).toString(),
        ),
        ['String?', 'int?'],
      );
    });
  });

  group('currentEncodingShape with multiple fields of same shape', () {
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;

    test('anyOf with multiple primitives returns simple shape', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'StringOrInt',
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.int != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('anyOf with multiple complex types returns complex shape', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'UserProfile',
        properties: const [],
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
        name: 'AdminProfile',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Profile',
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.adminProfile != null) {
            _$shapes.add(this.adminProfile!.currentEncodingShape);
          }
          if (this.userProfile != null) {
            _$shapes.add(this.userProfile!.currentEncodingShape);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('anyOf with primitive and complex type returns mixed shape', () {
      final classModel = ClassModel(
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
      );

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleData',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.data != null) {
            _$shapes.add(this.data!.currentEncodingShape);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });
  });

  group('AnyOfGenerator discriminator handling', () {
    test(
      'anyOf with discriminator includes discriminator in toSimple for complex',
      () {
        final personModel = ClassModel(
          isDeprecated: false,
          name: 'Person',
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

        final companyModel = ClassModel(
          isDeprecated: false,
          name: 'Company',
          properties: [
            Property(
              name: 'companyName',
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'EntityChoice',
          models: [
            (discriminatorValue: 'person', model: personModel),
            (discriminatorValue: 'company', model: companyModel),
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

        final klass = generator.generateClass(model);
        final toSimpleMethod = klass.methods.firstWhere(
          (m) => m.name == 'toSimple',
        );
        expect(toSimpleMethod.name, 'toSimple');
        expect(toSimpleMethod.returns?.accept(emitter).toString(), 'String');
        expect(toSimpleMethod.optionalParameters.length, 3);
        expect(
          toSimpleMethod.optionalParameters.any((p) => p.name == 'explode'),
          isTrue,
        );
        expect(
          toSimpleMethod.optionalParameters.any((p) => p.name == 'allowEmpty'),
          isTrue,
        );
        expect(
          toSimpleMethod.optionalParameters.any((p) => p.name == 'literal'),
          isTrue,
        );

        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(toSimpleMethod.accept(emitter).toString());

        const expectedMethod = r'''
@override
String toSimple({
  required bool explode,
  required bool allowEmpty,
  bool literal = false,
}) {
  final _$mapValues = <Map<String, PropertyValue>>[];
  String? _$discriminatorValue;
  if (this.company != null) {
    final _$companySimple = this.company!.parameterProperties(
      allowEmpty: allowEmpty,
    );
    _$mapValues.add(_$companySimple);
    _$discriminatorValue ??= r'company';
  }
  if (this.person != null) {
    final _$personSimple = this.person!.parameterProperties(allowEmpty: allowEmpty);
    _$mapValues.add(_$personSimple);
    _$discriminatorValue ??= r'person';
  }
  final _$map = <String, PropertyValue>{};
  for (final _$m in _$mapValues) {
    _$map.addAll(_$m);
  }
  final _$discValue = _$discriminatorValue;
  if (_$discValue != null) {
    _$map.putIfAbsent(r'type', () => PropertyValue.scalar(_$discValue));
  }
  return _$map.toSimple(
    explode: explode,
    allowEmpty: allowEmpty,
    literal: literal,
  );
}
''';

        expect(generated.trim(), format(expectedMethod).trim());
      },
    );

    test(
      'anyOf with discriminator includes discriminator in toForm for complex',
      () {
        final personModel = ClassModel(
          isDeprecated: false,
          name: 'Person',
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

        final companyModel = ClassModel(
          isDeprecated: false,
          name: 'Company',
          properties: [
            Property(
              name: 'companyName',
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'EntityChoice',
          models: [
            (discriminatorValue: 'person', model: personModel),
            (discriminatorValue: 'company', model: companyModel),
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

        final klass = generator.generateClass(model);

        // Test method exists and has correct signature
        final toFormMethod = klass.methods.firstWhere(
          (m) => m.name == 'toForm',
        );
        expect(toFormMethod.name, 'toForm');
        expect(
          toFormMethod.returns?.accept(emitter).toString(),
          'List<ParameterEntry>',
        );
        expect(toFormMethod.optionalParameters.length, 6);
        expect(
          toFormMethod.optionalParameters.any((p) => p.name == 'explode'),
          isTrue,
        );
        expect(
          toFormMethod.optionalParameters.any((p) => p.name == 'allowEmpty'),
          isTrue,
        );
        expect(
          toFormMethod.optionalParameters.any(
            (p) => p.name == 'useQueryComponent',
          ),
          isTrue,
        );
        expect(
          toFormMethod.optionalParameters.any((p) => p.name == 'allowReserved'),
          isTrue,
        );

        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(toFormMethod.accept(emitter).toString());

        const expectedMethod = r'''
          @override
          List<ParameterEntry> toForm(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
            required Encoding textEncoding,
            bool useQueryComponent = false,
            bool allowReserved = false,
            Map<String, FormFieldEncoding> fieldEncodings = const {},
          }) {
            final _$mapValues = <Map<String, PropertyValue>>[];
            String? _$discriminatorValue;
            if (this.company != null) {
              final _$companyForm = this.company!.parameterProperties(allowEmpty: allowEmpty);
              _$mapValues.add(_$companyForm);
              _$discriminatorValue ??= r'company';
            }
            if (this.person != null) {
              final _$personForm = this.person!.parameterProperties(allowEmpty: allowEmpty);
              _$mapValues.add(_$personForm);
              _$discriminatorValue ??= r'person';
            }
            final _$map = <String, PropertyValue>{};
            for (final _$m in _$mapValues) {
              _$map.addAll(_$m);
            }
            final _$discValue = _$discriminatorValue;
            if (_$discValue != null) {
              _$map.putIfAbsent(r'type', () => PropertyValue.scalar(_$discValue));
            }
            return _$map.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              fieldEncodings: fieldEncodings,
              textEncoding: textEncoding,
            );
          }
        ''';

        expect(generated.trim(), format(expectedMethod).trim());
      },
    );

    test(
      'anyOf with discriminator does NOT include discriminator for simple only',
      () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'SimpleChoice',
          models: [
            (
              discriminatorValue: 'string',
              model: StringModel(context: context),
            ),
            (discriminatorValue: 'int', model: IntegerModel(context: context)),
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

        final klass = generator.generateClass(model);
        final toSimpleMethod = klass.methods.firstWhere(
          (m) => m.name == 'toSimple',
        );
        expect(toSimpleMethod.name, 'toSimple');
        expect(toSimpleMethod.returns?.accept(emitter).toString(), 'String');
        expect(toSimpleMethod.optionalParameters.length, 3);

        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(toSimpleMethod.accept(emitter).toString());

        const expectedMethod = r'''
@override
String toSimple({
  required bool explode,
  required bool allowEmpty,
  bool literal = false,
}) {
  final _$values = <String>{};
  if (this.int != null) {
    final _$intSimple = this.int!.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
    _$values.add(_$intSimple);
  }
  if (this.string != null) {
    final _$stringSimple = this.string!.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
    _$values.add(_$stringSimple);
  }
  if (_$values.isEmpty) return '';
  return _$values.first;
}
      ''';

        expect(generated.trim(), format(expectedMethod).trim());
      },
    );

    test(
      'anyOf with discriminator handles mixed simple and complex correctly',
      () {
        final classModel = ClassModel(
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
        );

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'MixedChoice',
          models: [
            (
              discriminatorValue: 'string',
              model: StringModel(context: context),
            ),
            (discriminatorValue: 'data', model: classModel),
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

        final klass = generator.generateClass(model);
        final toSimpleMethod = klass.methods.firstWhere(
          (m) => m.name == 'toSimple',
        );
        expect(toSimpleMethod.name, 'toSimple');
        expect(toSimpleMethod.returns?.accept(emitter).toString(), 'String');

        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(toSimpleMethod.accept(emitter).toString());

        const expectedMethod = r'''
@override
String toSimple({
  required bool explode,
  required bool allowEmpty,
  bool literal = false,
}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  String? _$discriminatorValue;
  if (this.data != null) {
    final _$dataSimple = this.data!.parameterProperties(allowEmpty: allowEmpty);
    _$mapValues.add(_$dataSimple);
    _$discriminatorValue ??= r'data';
  }
  if (this.string != null) {
    final _$stringSimple = this.string!.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
    _$values.add(_$stringSimple);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf simple encoding for MixedChoice: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    final _$discValue = _$discriminatorValue;
    if (_$discValue != null) {
      _$map.putIfAbsent(r'type', () => PropertyValue.scalar(_$discValue));
    }
    return _$map.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
  }
}
''';

        expect(generated.trim(), format(expectedMethod).trim());
      },
    );
  });

  group('parameterProperties', () {
    test('method exists with correct signature for anyOf', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleChoice',
        models: [
          (
            discriminatorValue: 'user',
            model: ClassModel(
              isDeprecated: false,
              name: 'User',
              properties: const [],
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
          (
            discriminatorValue: 'admin',
            model: ClassModel(
              isDeprecated: false,
              name: 'Admin',
              properties: const [],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
        orElse: () => throw StateError('parameterProperties method not found'),
      );

      expect(method.name, 'parameterProperties');
      expect(
        method.returns?.accept(emitter).toString().replaceAll(' ', ''),
        'Map<String,PropertyValue>',
      );
      expect(method.optionalParameters.length, 1);

      final allowEmptyParam = method.optionalParameters.firstWhere(
        (p) => p.name == 'allowEmpty',
      );
      expect(allowEmptyParam.named, isTrue);
      expect(allowEmptyParam.required, isFalse);
      expect(allowEmptyParam.defaultTo?.accept(emitter).toString(), 'true');
    });

    test('generates complete method for single complex variant', () {
      final userModel = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleChoice',
        models: [(discriminatorValue: 'user', model: userModel)],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.user != null) { _$mapValues.add(this.user!.parameterProperties(allowEmpty: allowEmpty)); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method for multiple complex variants', () {
      final user = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final admin = ClassModel(
        isDeprecated: false,
        name: 'Admin',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'MultiChoice',
        models: [
          (discriminatorValue: 'user', model: user),
          (discriminatorValue: 'admin', model: admin),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.admin != null) { _$mapValues.add(this.admin!.parameterProperties(allowEmpty: allowEmpty)); } if (this.user != null) { _$mapValues.add(this.user!.parameterProperties(allowEmpty: allowEmpty)); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method with discriminator', () {
      final classModel = ClassModel(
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
      );

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'DiscriminatedChoice',
        models: [(discriminatorValue: 'data', model: classModel)],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; String? _$discriminatorValue; if (this.data != null) { _$mapValues.add(this.data!.parameterProperties(allowEmpty: allowEmpty)); _$discriminatorValue ??= r'data'; } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } final _$discValue = _$discriminatorValue; if (_$discValue != null) { _$map.putIfAbsent(r'type', () => PropertyValue.scalar(_$discValue)); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method for anyOf with dynamic encoding shape', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'InnerChoice',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (
            discriminatorValue: 'data',
            model: ClassModel(
              isDeprecated: false,
              name: 'Data',
              properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'MixedChoice',
        models: [(discriminatorValue: 'inner', model: anyOfModel)],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.innerChoice != null) {
    switch (this.innerChoice!.currentEncodingShape) {
      case EncodingShape.simple:
        throw EncodingException(
          'Cannot encode simple type to map in parameterProperties',
        );
      case EncodingShape.complex:
        _$mapValues.add(
          this.innerChoice!.parameterProperties(allowEmpty: allowEmpty),
        );
        break;
      case EncodingShape.mixed:
        throw EncodingException(
          'Cannot encode field with mixed encoding shape',
        );
    }
  }
  final _$map = <String, PropertyValue>{};
  for (final _$m in _$mapValues) {
    _$map.addAll(_$m);
  }
  return _$map;
}
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method for anyOf with dynamic encoding shape '
        'and discriminator', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'InnerChoice',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (
            discriminatorValue: 'data',
            model: ClassModel(
              isDeprecated: false,
              name: 'Data',
              properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'MixedChoice',
        models: [(discriminatorValue: 'inner', model: anyOfModel)],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; String? _$discriminatorValue; if (this.innerChoice != null) { switch (this.innerChoice!.currentEncodingShape) { case EncodingShape.simple: throw EncodingException( 'Cannot encode simple type to map in parameterProperties', ); case EncodingShape.complex: _$mapValues.add( this.innerChoice!.parameterProperties(allowEmpty: allowEmpty), ); _$discriminatorValue ??= r'inner'; break; case EncodingShape.mixed: throw EncodingException( 'Cannot encode field with mixed encoding shape', ); } } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } final _$discValue = _$discriminatorValue; if (_$discValue != null) { _$map.putIfAbsent(r'type', () => PropertyValue.scalar(_$discValue)); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method for anyOf with simple composite and '
        'complex class', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'InnerChoice',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (discriminatorValue: 'number', model: IntegerModel(context: context)),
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

      final classModel = ClassModel(
        isDeprecated: false,
        name: 'ComplexData',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'MixedChoice',
        models: [
          (discriminatorValue: 'inner', model: anyOfModel),
          (discriminatorValue: 'complex', model: classModel),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.complexData != null) { _$mapValues.add(this.complexData!.parameterProperties(allowEmpty: allowEmpty)); } if (this.innerChoice != null) { throw EncodingException( 'Cannot encode anyOf with simple type to map in parameterProperties', ); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates complete method for anyOf with mixed simple and complex '
        'at top level', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'ComplexData',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'MixedTopLevel',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (discriminatorValue: 'complex', model: classModel),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.complexData != null) { _$mapValues.add(this.complexData!.parameterProperties(allowEmpty: allowEmpty)); } if (this.string != null) { throw EncodingException( 'Cannot encode anyOf with simple type to map in parameterProperties', ); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits parameterProperties for anyOf with only simple types', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'SimpleChoice',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (discriminatorValue: 'number', model: IntegerModel(context: context)),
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

      final klass = generator.generateClass(model);

      expect(klass.methods.map((m) => m.name), [
        'currentEncodingShape',
        'toJson',
        'toSimple',
        'toForm',
        'toLabel',
        'toMatrix',
        'uriEncode',
        'operator ==',
        'hashCode',
        'copyWith',
      ]);
    });

    test('merges parameterProperties from nested complex types', () {
      final user = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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
      final admin = ClassModel(
        isDeprecated: false,
        name: 'Admin',
        properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleChoice',
        models: [
          (discriminatorValue: 'user', model: user),
          (discriminatorValue: 'admin', model: admin),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.admin != null) { _$mapValues.add(this.admin!.parameterProperties(allowEmpty: allowEmpty)); } if (this.user != null) { _$mapValues.add(this.user!.parameterProperties(allowEmpty: allowEmpty)); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('throws when anyOf contains list model', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'ChoiceWithList',
        models: [
          (
            discriminatorValue: 'list',
            model: ListModel(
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.list != null) { throw EncodingException('Lists are not supported in parameterProperties'); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map; }
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('merges parameterProperties from a nested mixed-encoding anyOf', () {
      final innerAnyOf = AnyOfModel(
        isDeprecated: false,
        name: 'InnerChoice',
        models: [
          (
            discriminatorValue: 'data',
            model: ClassModel(
              isDeprecated: false,
              name: 'Data',
              properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OuterChoice',
        models: [(discriminatorValue: 'inner', model: innerAnyOf)],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.innerChoice != null) {
    switch (this.innerChoice!.currentEncodingShape) {
      case EncodingShape.simple:
        throw EncodingException(
          'Cannot encode simple type to map in parameterProperties',
        );
      case EncodingShape.complex:
        _$mapValues.add(
          this.innerChoice!.parameterProperties(allowEmpty: allowEmpty),
        );
        break;
      case EncodingShape.mixed:
        throw EncodingException(
          'Cannot encode field with mixed encoding shape',
        );
    }
  }
  final _$map = <String, PropertyValue>{};
  for (final _$m in _$mapValues) {
    _$map.addAll(_$m);
  }
  return _$map;
}
''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  group('AnyOfGenerator with nested composite models', () {
    test('handles AllOfModel with simple encoding shape correctly', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'SimpleAllOf',
        models: [
          StringModel(context: context),
          EnumModel<String>(
            isDeprecated: false,
            values: {
              const EnumEntry(value: 'value1', nameOverride: null),
              const EnumEntry(value: 'value2', nameOverride: null),
            },
            isNullable: false,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        ownMember: null,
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TestAnyOf',
        models: [
          (discriminatorValue: 'simple', model: allOfModel),
          (discriminatorValue: 'string', model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      expect(allOfModel.encodingShape, EncodingShape.simple);

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.simpleAllOf != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('handles AllOfModel with complex encoding shape correctly', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'ComplexAllOf',
        models: [
          ClassModel(
            isDeprecated: false,
            name: 'Model1',
            properties: const [],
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
          ClassModel(
            isDeprecated: false,
            name: 'Model2',
            properties: const [],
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
        ],
        ownMember: null,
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TestAnyOf',
        models: [
          (discriminatorValue: 'complex', model: allOfModel),
          (discriminatorValue: 'string', model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      expect(allOfModel.encodingShape, EncodingShape.complex);

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.complexAllOf != null) {
            _$shapes.add(this.complexAllOf!.currentEncodingShape);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('handles AllOfModel with mixed encoding shape correctly', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'MixedAllOf',
        models: [
          StringModel(context: context),
          ClassModel(
            isDeprecated: false,
            name: 'Model1',
            properties: const [],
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
        ],
        ownMember: null,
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TestAnyOf',
        models: [
          (discriminatorValue: 'mixed', model: allOfModel),
          (discriminatorValue: 'string', model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      expect(allOfModel.encodingShape, EncodingShape.mixed);

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.mixedAllOf != null) {
            _$shapes.add(this.mixedAllOf!.currentEncodingShape);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('handles OneOfModel with simple encoding shape correctly', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'SimpleOneOf',
        models: [
          (discriminatorValue: 'str', model: StringModel(context: context)),
          (discriminatorValue: 'int', model: IntegerModel(context: context)),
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TestAnyOf',
        models: [
          (discriminatorValue: 'oneof', model: oneOfModel),
          (discriminatorValue: 'string', model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      expect(oneOfModel.encodingShape, EncodingShape.simple);

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.simpleOneOf != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });

    test('handles nested AnyOfModel with complex encoding shape correctly', () {
      final nestedAnyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'NestedAnyOf',
        models: [
          (
            discriminatorValue: 'class',
            model: ClassModel(
              isDeprecated: false,
              name: 'Model1',
              properties: const [],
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TestAnyOf',
        models: [
          (discriminatorValue: 'nested', model: nestedAnyOfModel),
          (discriminatorValue: 'string', model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      expect(nestedAnyOfModel.encodingShape, EncodingShape.complex);

      const expectedGetter = r'''
        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.nestedAnyOf != null) {
            _$shapes.add(this.nestedAnyOf!.currentEncodingShape);
          }
          if (this.string != null) {
            _$shapes.add(EncodingShape.simple);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedGetter)),
      );
    });
  });

  group('nullable anyOf', () {
    test('generates Raw-prefixed class for nullable anyOf', () {
      final model = AnyOfModel(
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

      final klass = generator.generateClass(model);

      expect(klass.name, r'$RawPet');
    });

    test('generates normal class for non-nullable anyOf', () {
      final model = AnyOfModel(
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

      final klass = generator.generateClass(model);

      expect(klass.name, 'Pet');
    });

    test('generate method creates typedef for nullable anyOf', () {
      final model = AnyOfModel(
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

    test('generate method does not create typedef for non-nullable anyOf', () {
      final model = AnyOfModel(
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

    test('encoding methods have @override annotation', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleModel',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      final klass = generator.generateClass(model);

      final encodingMethods = [
        'toJson',
        'toSimple',
        'toForm',
        'toLabel',
        'toMatrix',
      ];
      for (final methodName in encodingMethods) {
        final method = klass.methods.firstWhere(
          (m) => m.name == methodName,
          orElse: () => throw StateError('Method $methodName not found'),
        );
        expect(
          method.annotations,
          hasLength(1),
          reason: '$methodName should have @override annotation',
        );
        expect(
          method.annotations.first.accept(emitter).toString(),
          'override',
          reason: '$methodName should have @override annotation',
        );
      }
    });
  });

  group('uriEncode', () {
    test('generates uriEncode method with useQueryComponent parameter', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'StringAndNumber',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (discriminatorValue: 'number', model: IntegerModel(context: context)),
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
        requestBodies: const <RequestBody>[],
        responses: const <Response>[],
        operations: const <Operation>[],
        tags: const <Tag>[],
        servers: const <Server>[],
      );

      final generatedClass = generator.generateClass(model);
      final uriEncodeMethod = generatedClass.methods.firstWhere(
        (m) => m.name == 'uriEncode',
      );

      expect(uriEncodeMethod.optionalParameters, hasLength(4));

      final allowReservedParam = uriEncodeMethod.optionalParameters.firstWhere(
        (p) => p.name == 'allowReserved',
      );
      expect(allowReservedParam.named, isTrue);
      expect(allowReservedParam.required, isFalse);

      final allowEmptyParam = uriEncodeMethod.optionalParameters.firstWhere(
        (p) => p.name == 'allowEmpty',
      );
      expect(allowEmptyParam.type?.accept(DartEmitter()).toString(), 'bool');
      expect(allowEmptyParam.named, isTrue);
      expect(allowEmptyParam.required, isTrue);

      final useQueryComponentParam = uriEncodeMethod.optionalParameters
          .firstWhere((p) => p.name == 'useQueryComponent');
      expect(
        useQueryComponentParam.type?.accept(DartEmitter()).toString(),
        'bool',
      );
      expect(useQueryComponentParam.named, isTrue);
      expect(useQueryComponentParam.required, isFalse);
      expect(
        useQueryComponentParam.defaultTo?.accept(DartEmitter()).toString(),
        'false',
      );
    });
  });

  group('toForm', () {
    test('generates toForm method with useQueryComponent parameter', () {
      final model = AnyOfModel(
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

      final klass = generator.generateClass(model);

      final toFormMethod = klass.methods.firstWhere((m) => m.name == 'toForm');

      expect(toFormMethod.optionalParameters.length, 6);

      final allowReservedParam = toFormMethod.optionalParameters.firstWhere(
        (p) => p.name == 'allowReserved',
      );
      expect(allowReservedParam.named, isTrue);
      expect(allowReservedParam.required, isFalse);

      final fieldEncodingsParam = toFormMethod.optionalParameters.firstWhere(
        (p) => p.name == 'fieldEncodings',
      );
      expect(fieldEncodingsParam.named, isTrue);
      expect(fieldEncodingsParam.required, isFalse);

      final explodeParam = toFormMethod.optionalParameters.firstWhere(
        (p) => p.name == 'explode',
      );
      expect(explodeParam.type?.accept(DartEmitter()).toString(), 'bool');
      expect(explodeParam.named, isTrue);
      expect(explodeParam.required, isTrue);

      final allowEmptyParam = toFormMethod.optionalParameters.firstWhere(
        (p) => p.name == 'allowEmpty',
      );
      expect(allowEmptyParam.type?.accept(DartEmitter()).toString(), 'bool');
      expect(allowEmptyParam.named, isTrue);
      expect(allowEmptyParam.required, isTrue);

      final useQueryComponentParam = toFormMethod.optionalParameters.firstWhere(
        (p) => p.name == 'useQueryComponent',
      );
      expect(
        useQueryComponentParam.type?.accept(DartEmitter()).toString(),
        'bool',
      );
      expect(useQueryComponentParam.named, isTrue);
      expect(useQueryComponentParam.required, isFalse);
      expect(
        useQueryComponentParam.defaultTo?.accept(DartEmitter()).toString(),
        'false',
      );
    });
  });

  group('MapModel in AnyOf', () {
    test('generates encoding exception for MapModel in toSimple', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toSimple');

      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw EncodingException('Map types cannot be simple-encoded')",
          ),
        ),
      );
    });

    test('toForm dispatches on encoding shape for MapModel', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toForm');

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
        @override
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          final _$entryLists = <List<ParameterEntry>>[];
          final _$values = <String>{};
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.map != null) {
            throw EncodingException('Map types cannot be form-encoded');
          }
          if (this.string != null) {
            final _$stringForm = this.string!.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              textEncoding: textEncoding,
            );
            _$entryLists.add(_$stringForm);
            _$values.add(_$stringForm.map((e) => e.value).join(','));
          }
          if (_$values.isEmpty && _$mapValues.isEmpty) {
            return const <ParameterEntry>[];
          }
          if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
            throw EncodingException(
              r'Ambiguous anyOf form encoding for FlexValue: mixing simple and complex values',
            );
          }
          if (_$values.isNotEmpty) {
            return _$entryLists.first;
          } else {
            final _$map = <String, PropertyValue>{};
            for (final _$m in _$mapValues) {
              _$map.addAll(_$m);
            }
            return _$map.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              fieldEncodings: fieldEncodings,
              textEncoding: textEncoding,
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('toForm threads useQueryComponent into simple-list variant', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toForm');

      final generated = format(method.accept(emitter).toString());

      const expectedMethod = r'''
        @override
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding, bool useQueryComponent = false,
          bool allowReserved = false, Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          final _$entryLists = <List<ParameterEntry>>[];
          final _$values = <String>{};
          if (this.list != null) {
            final _$listForm = this.list!.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent, textEncoding: textEncoding,
            );
            _$entryLists.add(_$listForm);
            _$values.add(_$listForm.map((e) => e.value).join(','));
          }
          if (this.string != null) {
            final _$stringForm = this.string!.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved, textEncoding: textEncoding,
            );
            _$entryLists.add(_$stringForm);
            _$values.add(_$stringForm.map((e) => e.value).join(','));
          }
          if (_$values.isEmpty) {
            return const <ParameterEntry>[];
          }
          return _$entryLists.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates encoding exception for MapModel in toLabel', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toLabel');

      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw EncodingException('Map types cannot be label-encoded')",
          ),
        ),
      );
    });

    test('generates encoding exception for MapModel '
        'in parameterProperties', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );

      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw EncodingException('Map types cannot be parameter encoded')",
          ),
        ),
      );
    });

    test('generates encoding exception for MapModel in toMatrix', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toMatrix');

      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            "throw EncodingException('Map types cannot be matrix-encoded')",
          ),
        ),
      );
    });

    test('treats MapModel as non-decodable from string encodings', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      // MapModel should NOT be attempted in fromSimple decoding
      expect(collapseWhitespace(generated), isNot(contains('decodeSimpleMap')));
    });

    test('currentEncodingShape returns complex for MapModel property', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexValue',
        models: [
          (
            discriminatorValue: 'map',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );

      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace('EncodingShape.complex')),
      );
    });
  });

  group('special characters in discriminator', () {
    test('toJson escapes discriminator value containing single quote', () {
      final personModel = ClassModel(
        isDeprecated: false,
        name: 'Person',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'EntityChoice',
        models: [(discriminatorValue: "it's-a-person", model: personModel)],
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedMethod = r'''
Object? toJson() {
  final _$values = <Object?>{};
  final _$mapValues = <Map<String, Object?>>[];
  String? _$discriminatorValue;
  if (this.person != null) {
    final Object? _$personJson = this.person!.toJson();
    if (_$personJson is Map<String, Object?>) {
      _$mapValues.add(_$personJson);
      _$discriminatorValue ??= r"it's-a-person";
    } else {
      _$values.add(_$personJson);
    }
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return null;
  if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
    throw EncodingException(
      r'Mixed encoding not supported for EntityChoice: cannot encode both simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  }
  if (_$mapValues.isNotEmpty) {
    final _$map = <String, Object?>{};
    for (final _$m in _$mapValues) {
      mergeJsonObject(_$map, _$m);
    }
    final _$discValue = _$discriminatorValue;
    if (_$discValue != null) {
      _$map.putIfAbsent(r'type', () => _$discValue);
    }
    return _$map;
  }
  return null;
}
''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('toJson escapes discriminator field name containing single quote', () {
      final personModel = ClassModel(
        isDeprecated: false,
        name: 'Person',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'EntityChoice',
        models: [(discriminatorValue: 'person', model: personModel)],
        discriminator: "it's-a-type",
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedMethod = r'''
    final _$discValue = _$discriminatorValue;
    if (_$discValue != null) {
      _$map.putIfAbsent(r"it's-a-type", () => _$discValue);
    }
    return _$map;
''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('with useImmutableCollections', () {
    late AnyOfGenerator immutableGenerator;

    setUp(() {
      immutableGenerator = AnyOfGenerator(
        nameManager: nameManager,
        package: 'example',
        stableModelSorter: StableModelSorter(),
        useImmutableCollections: true,
      );
    });

    test('variant with ListModel uses IList and no DeepCollectionEquality', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'FlexibleModel',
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

      final klass = immutableGenerator.generateClass(model);
      final listField = klass.fields.firstWhere((f) => f.name == 'iList');
      final typeRef = listField.type! as TypeReference;
      expect(typeRef.symbol, 'IList');
      expect(
        typeRef.url,
        'package:fast_immutable_collections/'
        'fast_immutable_collections.dart',
      );
      expect(typeRef.types.length, 1);
      expect((typeRef.types.first as TypeReference).symbol, 'String');

      // Equality should use direct == (IList has built-in value equality)
      final generated = format(klass.accept(emitter).toString());
      const expectedEquals = '''
bool operator ==(Object other) {
  if (identical(this, other)) return true;
  return other is FlexibleModel &&
      other.iList == this.iList &&
      other.int == this.int;
}
''';
      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedEquals)),
      );
    });
  });

  group('Base64Model in AnyOf', () {
    test('toSimple converts Base64Model field via toBase64String', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Text',
        properties: [
          Property(
            name: 'content',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'AnyOfBase64',
        models: [
          (discriminatorValue: null, model: classModel),
          (discriminatorValue: null, model: Base64Model(context: context)),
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

      final klass = generator.generateClass(model);
      final toSimpleMethod = klass.methods.firstWhere(
        (m) => m.name == 'toSimple',
      );
      final generated = format(toSimpleMethod.accept(emitter).toString());

      const expectedMethod = r'''
@override
String toSimple({
  required bool explode,
  required bool allowEmpty,
  bool literal = false,
}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.tonikFile != null) {
    final _$tonikFileSimple = this.tonikFile!.toBase64String().toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
    _$values.add(_$tonikFileSimple);
  }
  if (this.text != null) {
    final _$textSimple = this.text!.parameterProperties(allowEmpty: allowEmpty);
    _$mapValues.add(_$textSimple);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf simple encoding for AnyOfBase64: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    return _$map.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
  }
}
''';

      expect(generated.trim(), format(expectedMethod).trim());
    });

    test('toForm converts Base64Model field via toBase64String', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Text',
        properties: [
          Property(
            name: 'content',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'AnyOfBase64',
        models: [
          (discriminatorValue: null, model: classModel),
          (discriminatorValue: null, model: Base64Model(context: context)),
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

      final klass = generator.generateClass(model);
      final toFormMethod = klass.methods.firstWhere((m) => m.name == 'toForm');
      final generated = format(toFormMethod.accept(emitter).toString());

      const expectedMethod = r'''
          @override
          List<ParameterEntry> toForm(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
            required Encoding textEncoding,
            bool useQueryComponent = false,
            bool allowReserved = false,
            Map<String, FormFieldEncoding> fieldEncodings = const {},
          }) {
            final _$entryLists = <List<ParameterEntry>>[];
            final _$values = <String>{};
            final _$mapValues = <Map<String, PropertyValue>>[];
            if (this.tonikFile != null) {
              final _$tonikFileForm = this.tonikFile!.toBase64String().toForm(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
                textEncoding: textEncoding,
              );
              _$entryLists.add(_$tonikFileForm);
              _$values.add(_$tonikFileForm.map((e) => e.value).join(','));
            }
            if (this.text != null) {
              final _$textForm = this.text!.parameterProperties(allowEmpty: allowEmpty);
              _$mapValues.add(_$textForm);
            }
            if (_$values.isEmpty && _$mapValues.isEmpty) {
              return const <ParameterEntry>[];
            }
            if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
              throw EncodingException(
                r'Ambiguous anyOf form encoding for AnyOfBase64: mixing simple and complex values',
              );
            }
            if (_$values.isNotEmpty) {
              return _$entryLists.first;
            } else {
              final _$map = <String, PropertyValue>{};
              for (final _$m in _$mapValues) {
                _$map.addAll(_$m);
              }
              return _$map.toForm(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
                fieldEncodings: fieldEncodings,
                textEncoding: textEncoding,
              );
            }
          }
        ''';

      expect(generated.trim(), format(expectedMethod).trim());
    });

    test('toLabel converts Base64Model field via toBase64String', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Text',
        properties: [
          Property(
            name: 'content',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'AnyOfBase64',
        models: [
          (discriminatorValue: null, model: classModel),
          (discriminatorValue: null, model: Base64Model(context: context)),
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

      final klass = generator.generateClass(model);
      final toLabelMethod = klass.methods.firstWhere(
        (m) => m.name == 'toLabel',
      );
      final generated = format(toLabelMethod.accept(emitter).toString());

      const expectedMethod = r'''
@override
String toLabel({required bool explode, required bool allowEmpty}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.tonikFile != null) {
    final _$tonikFileLabel = this.tonikFile!.toBase64String().toLabel(
      explode: explode,
      allowEmpty: allowEmpty,
    );
    _$values.add(_$tonikFileLabel);
  }
  if (this.text != null) {
    final _$textLabel = this.text!.parameterProperties(allowEmpty: allowEmpty);
    _$mapValues.add(_$textLabel);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf label encoding for AnyOfBase64: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    return _$map.toLabel(explode: explode, allowEmpty: allowEmpty);
  }
}
''';

      expect(generated.trim(), format(expectedMethod).trim());
    });

    test('uriEncode converts Base64Model variant via toBase64String', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Text',
        properties: [
          Property(
            name: 'content',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'AnyOfBase64',
        models: [
          (discriminatorValue: null, model: classModel),
          (discriminatorValue: null, model: Base64Model(context: context)),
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

      final klass = generator.generateClass(model);
      final uriEncodeMethod = klass.methods.firstWhere(
        (m) => m.name == 'uriEncode',
      );
      final generated = format(uriEncodeMethod.accept(emitter).toString());

      const expectedMethod = '''
          @override
          String uriEncode({
            required bool allowEmpty,
            required Encoding textEncoding,
            bool useQueryComponent = false,
            bool allowReserved = false,
          }) {
            if (this.tonikFile != null) {
              return this.tonikFile!.toBase64String().uriEncode(
                allowEmpty: allowEmpty,
                textEncoding: textEncoding,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
              );
            }
            if (this.text != null) {
              throw EncodingException(
                r'Cannot uriEncode AnyOfBase64: contains complex type',
              );
            }
            throw EncodingException(r'Cannot uriEncode AnyOfBase64: no value set');
          }
        ''';

      expect(generated.trim(), format(expectedMethod).trim());
    });
  });

  group('AnyModel in AnyOf', () {
    ClassModel makeDetailedFilter() => ClassModel(
      isDeprecated: false,
      name: 'DetailedFilter',
      properties: [
        Property(
          name: 'name',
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
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    AnyOfModel makeMixedFilter() => AnyOfModel(
      isDeprecated: false,
      name: 'MixedFilter',
      models: [
        (discriminatorValue: null, model: makeDetailedFilter()),
        (discriminatorValue: null, model: AnyModel(context: context)),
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

    test('generates Object? field for AnyModel variant', () {
      final klass = generator.generateClass(makeMixedFilter());

      final fieldNames = klass.fields.map((f) => f.name).toList();
      expect(fieldNames, containsAll(['object', 'detailedFilter']));

      final objectField = klass.fields.firstWhere((f) => f.name == 'object');
      expect(objectField.type?.accept(emitter).toString(), 'Object?');
    });

    test(
      'currentEncodingShape throws EncodingException for AnyModel field',
      () {
        final klass = generator.generateClass(makeMixedFilter());
        final method = klass.methods.firstWhere(
          (m) => m.name == 'currentEncodingShape',
        );
        final generated = format(method.accept(emitter).toString());

        const expected = r'''
EncodingShape get currentEncodingShape {
  final _$shapes = <EncodingShape>{};
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of MixedFilter cannot determine encoding shape',
    );
  }
  if (this.detailedFilter != null) {
    _$shapes.add(this.detailedFilter!.currentEncodingShape);
  }
  if (_$shapes.isEmpty) {
    throw StateError('At least one field must be non-null in anyOf');
  }
  if (_$shapes.length > 1) return EncodingShape.mixed;
  return _$shapes.first;
}
''';

        expect(generated.trim(), format(expected).trim());
      },
    );

    test('parameterProperties throws EncodingException for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
      );
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of MixedFilter cannot be parameter encoded',
    );
  }
  if (this.detailedFilter != null) {
    _$mapValues.add(
      this.detailedFilter!.parameterProperties(allowEmpty: allowEmpty),
    );
  }
  final _$map = <String, PropertyValue>{};
  for (final _$m in _$mapValues) {
    _$map.addAll(_$m);
  }
  return _$map;
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toSimple throws EncodingException for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'toSimple');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
String toSimple({
  required bool explode,
  required bool allowEmpty,
  bool literal = false,
}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of MixedFilter cannot be simple-encoded',
    );
  }
  if (this.detailedFilter != null) {
    final _$detailedFilterSimple = this.detailedFilter!.parameterProperties(
      allowEmpty: allowEmpty,
    );
    _$mapValues.add(_$detailedFilterSimple);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf simple encoding for MixedFilter: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    return _$map.toSimple(
      explode: explode,
      allowEmpty: allowEmpty,
      literal: literal,
    );
  }
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toForm dispatches on encoding shape for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'toForm');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
        @override
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          final _$entryLists = <List<ParameterEntry>>[];
          final _$values = <String>{};
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.object != null) {
            throw EncodingException(
              r'AnyModel variant of MixedFilter cannot be form-encoded',
            );
          }
          if (this.detailedFilter != null) {
            final _$detailedFilterForm = this.detailedFilter!.parameterProperties(
              allowEmpty: allowEmpty,
            );
            _$mapValues.add(_$detailedFilterForm);
          }
          if (_$values.isEmpty && _$mapValues.isEmpty) {
            return const <ParameterEntry>[];
          }
          if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
            throw EncodingException(
              r'Ambiguous anyOf form encoding for MixedFilter: mixing simple and complex values',
            );
          }
          if (_$values.isNotEmpty) {
            return _$entryLists.first;
          } else {
            final _$map = <String, PropertyValue>{};
            for (final _$m in _$mapValues) {
              _$map.addAll(_$m);
            }
            return _$map.toForm(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              useQueryComponent: useQueryComponent,
              allowReserved: allowReserved,
              fieldEncodings: fieldEncodings,
              textEncoding: textEncoding,
            );
          }
        }
      ''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toLabel throws EncodingException for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'toLabel');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
String toLabel({required bool explode, required bool allowEmpty}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of MixedFilter cannot be label-encoded',
    );
  }
  if (this.detailedFilter != null) {
    final _$detailedFilterLabel = this.detailedFilter!.parameterProperties(
      allowEmpty: allowEmpty,
    );
    _$mapValues.add(_$detailedFilterLabel);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf label encoding for MixedFilter: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    return _$map.toLabel(explode: explode, allowEmpty: allowEmpty);
  }
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toMatrix throws EncodingException for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'toMatrix');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
String toMatrix(
  String paramName, {
  required bool explode,
  required bool allowEmpty,
}) {
  final _$values = <String>{};
  final _$mapValues = <Map<String, PropertyValue>>[];
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of MixedFilter cannot be matrix-encoded',
    );
  }
  if (this.detailedFilter != null) {
    final _$detailedFilterMatrix = this.detailedFilter!.parameterProperties(
      allowEmpty: allowEmpty,
    );
    _$mapValues.add(_$detailedFilterMatrix);
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return '';
  if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
    throw EncodingException(
      r'Ambiguous anyOf matrix encoding for MixedFilter: mixing simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  } else {
    final _$map = <String, PropertyValue>{};
    for (final _$m in _$mapValues) {
      _$map.addAll(_$m);
    }
    return _$map.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
  }
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('uriEncode throws EncodingException for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'uriEncode');
      final generated = format(method.accept(emitter).toString());

      const expected = '''
        @override
        String uriEncode({
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
        }) {
          if (this.object != null) {
            throw EncodingException(
              r'AnyModel variant of MixedFilter cannot be URI encoded',
            );
          }
          if (this.detailedFilter != null) {
            throw EncodingException(
              r'Cannot uriEncode MixedFilter: contains complex type',
            );
          }
          throw EncodingException(r'Cannot uriEncode MixedFilter: no value set');
        }
      ''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toJson uses the unknown-value codec for AnyModel field', () {
      final klass = generator.generateClass(makeMixedFilter());
      final method = klass.methods.firstWhere((m) => m.name == 'toJson');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
Object? toJson() {
  final _$values = <Object?>{};
  final _$mapValues = <Map<String, Object?>>[];
  if (this.object != null) {
    final Object? _$objectJson = encodeUnknownJson(
      this.object!,
      context: r'MixedFilter.Object',
    );
    if (_$objectJson is Map<String, Object?>) {
      _$mapValues.add(_$objectJson);
    } else {
      _$values.add(_$objectJson);
    }
  }
  if (this.detailedFilter != null) {
    final Object? _$detailedFilterJson = this.detailedFilter!.toJson();
    if (_$detailedFilterJson is Map<String, Object?>) {
      _$mapValues.add(_$detailedFilterJson);
    } else {
      _$values.add(_$detailedFilterJson);
    }
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return null;
  if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
    throw EncodingException(
      r'Mixed encoding not supported for MixedFilter: cannot encode both simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  }
  if (_$mapValues.isNotEmpty) {
    final _$map = <String, Object?>{};
    for (final _$m in _$mapValues) {
      mergeJsonObject(_$map, _$m);
    }
    return _$map;
  }
  return null;
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('fromJson assigns AnyModel field as catch-all', () {
      final klass = generator.generateClass(makeMixedFilter());
      final ctor = klass.constructors.firstWhere((c) => c.name == 'fromJson');
      final wrapped = Method(
        (b) => b
          ..name = 'wrap'
          ..returns = refer('void')
          ..body = ctor.body,
      );
      final body = format(wrapped.accept(emitter).toString());

      const expected = r'''
void wrap() {
  DetailedFilter? _$decodeddetailedFilter;

  try {
    _$decodeddetailedFilter = DetailedFilter.fromJson(json);
  } on Object catch (_) {
    _$decodeddetailedFilter = null;
  }

  Object? _$decodedobject;
  if (_$decodeddetailedFilter == null) {
    _$decodedobject = json;
  }
  if (_$decodeddetailedFilter == null && _$decodedobject == null) {
    throw JsonDecodingException(
      r'Invalid JSON for MixedFilter: all variants failed to decode',
    );
  }
  return MixedFilter(object: _$decodedobject, detailedFilter: _$decodeddetailedFilter);
}
''';

      expect(body.trim(), format(expected).trim());
    });

    test('fromSimple skips AnyModel field — passes null to constructor', () {
      final klass = generator.generateClass(makeMixedFilter());
      final ctor = klass.constructors.firstWhere((c) => c.name == 'fromSimple');
      final wrapped = Method(
        (b) => b
          ..name = 'wrap'
          ..returns = refer('void')
          ..body = ctor.body,
      );
      final body = format(wrapped.accept(emitter).toString());

      const expected = r'''
void wrap() {
  DetailedFilter? _$decodeddetailedFilter;

  try {
    _$decodeddetailedFilter = DetailedFilter.fromSimple(
      value, explode: explode, isHeader: isHeader,
    );
  } on Object catch (_) {
    _$decodeddetailedFilter = null;
  }

  if (_$decodeddetailedFilter == null) {
    throw SimpleDecodingException(
      r'Invalid simple value for MixedFilter: all variants failed to decode',
    );
  }
  return MixedFilter(object: null, detailedFilter: _$decodeddetailedFilter);
}
''';

      expect(body.trim(), format(expected).trim());
    });

    test('fromForm skips AnyModel field — passes null to constructor', () {
      final klass = generator.generateClass(makeMixedFilter());
      final ctor = klass.constructors.firstWhere((c) => c.name == 'fromForm');
      final wrapped = Method(
        (b) => b
          ..name = 'wrap'
          ..returns = refer('void')
          ..body = ctor.body,
      );
      final body = format(wrapped.accept(emitter).toString());

      const expected = r'''
void wrap() {
  DetailedFilter? _$decodeddetailedFilter;

  try {
    _$decodeddetailedFilter = DetailedFilter.fromForm(value, explode: explode);
  } on Object catch (_) {
    _$decodeddetailedFilter = null;
  }

  if (_$decodeddetailedFilter == null) {
    throw FormDecodingException(
      r'Invalid form value for MixedFilter: all variants failed to decode',
    );
  }
  return MixedFilter(object: null, detailedFilter: _$decodeddetailedFilter);
}
''';

      expect(body.trim(), format(expected).trim());
    });
  });

  group('NeverModel in AnyOf', () {
    test('NeverModel variant produces no field on the generated class', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'DetailedFilter',
        properties: [
          Property(
            name: 'name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'NeverFilter',
        models: [
          (discriminatorValue: null, model: classModel),
          (
            discriminatorValue: null,
            model: NeverModel(context: context, isNullable: false),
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

      final klass = generator.generateClass(model);
      final fieldNames = klass.fields.map((f) => f.name).toList();

      expect(fieldNames, ['detailedFilter']);
      expect(fieldNames.contains('never'), isFalse);
    });
  });

  group('AnyOf with only AnyModel (degenerate)', () {
    test('generates Object? field and constructs without validation', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OnlyAny',
        models: [(discriminatorValue: null, model: AnyModel(context: context))],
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

      final klass = generator.generateClass(model);
      final fieldNames = klass.fields.map((f) => f.name).toList();
      expect(fieldNames, ['object']);
      final objectField = klass.fields.firstWhere((f) => f.name == 'object');
      expect(objectField.type?.accept(emitter).toString(), 'Object?');
    });

    test('fromJson assigns json directly to AnyModel field', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OnlyAny',
        models: [(discriminatorValue: null, model: AnyModel(context: context))],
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

      final klass = generator.generateClass(model);
      final ctor = klass.constructors.firstWhere((c) => c.name == 'fromJson');
      final wrapped = Method(
        (b) => b
          ..name = 'wrap'
          ..returns = refer('void')
          ..body = ctor.body,
      );
      final body = format(wrapped.accept(emitter).toString());

      const expected = r'''
void wrap() {
  Object? _$decodedobject;
  _$decodedobject = json;

  return OnlyAny(object: _$decodedobject);
}
''';

      expect(body.trim(), format(expected).trim());
    });

    test('currentEncodingShape throws on AnyModel field, '
        'StateError if all null', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OnlyAny',
        models: [(discriminatorValue: null, model: AnyModel(context: context))],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
EncodingShape get currentEncodingShape {
  final _$shapes = <EncodingShape>{};
  if (this.object != null) {
    throw EncodingException(
      r'AnyModel variant of OnlyAny cannot determine encoding shape',
    );
  }
  if (_$shapes.isEmpty) {
    throw StateError('At least one field must be non-null in anyOf');
  }
  if (_$shapes.length > 1) return EncodingShape.mixed;
  return _$shapes.first;
}
''';

      expect(generated.trim(), format(expected).trim());
    });

    test('toJson encodes AnyModel field via the unknown-value codec', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OnlyAny',
        models: [(discriminatorValue: null, model: AnyModel(context: context))],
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

      final klass = generator.generateClass(model);
      final method = klass.methods.firstWhere((m) => m.name == 'toJson');
      final generated = format(method.accept(emitter).toString());

      const expected = r'''
@override
Object? toJson() {
  final _$values = <Object?>{};
  final _$mapValues = <Map<String, Object?>>[];
  if (this.object != null) {
    final Object? _$objectJson = encodeUnknownJson(
      this.object!,
      context: r'OnlyAny.Object',
    );
    if (_$objectJson is Map<String, Object?>) {
      _$mapValues.add(_$objectJson);
    } else {
      _$values.add(_$objectJson);
    }
  }
  if (_$values.isEmpty && _$mapValues.isEmpty) return null;
  if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
    throw EncodingException(
      r'Mixed encoding not supported for OnlyAny: cannot encode both simple and complex values',
    );
  }
  if (_$values.isNotEmpty) {
    return _$values.first;
  }
  if (_$mapValues.isNotEmpty) {
    final _$map = <String, Object?>{};
    for (final _$m in _$mapValues) {
      mergeJsonObject(_$map, _$m);
    }
    return _$map;
  }
  return null;
}
''';

      expect(generated.trim(), format(expected).trim());
    });
  });

  group('recursion splicing', () {
    test(r'AnyOf { Tree, ClassA } splices _$encodeTree into toJson', () {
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TreeAndClassA',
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

      final clazz = generator.generateClass(model);
      final toJson = clazz.methods.firstWhere((m) => m.name == 'toJson');
      final actual = format(toJson.accept(emitter).toString());

      const expected = r'''
          @override
          Object? toJson() {
            late final Object? Function(Object?) _$encodeTree;
            _$encodeTree = (Object? raw) {
              if (raw is! Tree) {
                throw EncodingException(
                  'Cannot encode value as Tree (at \'TreeAndClassA.Tree\'); got: '
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
            };
            final _$values = <Object?>{};
            final _$mapValues = <Map<String, Object?>>[];
            if (this.classA != null) {
              final Object? _$classAJson = this.classA!.toJson();
              if (_$classAJson is Map<String, Object?>) {
                _$mapValues.add(_$classAJson);
              } else {
                _$values.add(_$classAJson);
              }
            }
            if (this.tree != null) {
              final Object? _$treeJson = _$encodeTree(this.tree!);
              if (_$treeJson is Map<String, Object?>) {
                _$mapValues.add(_$treeJson);
              } else {
                _$values.add(_$treeJson);
              }
            }
            if (_$values.isEmpty && _$mapValues.isEmpty) return null;
            if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
              throw EncodingException(
                r'Mixed encoding not supported for TreeAndClassA: cannot encode both simple and complex values',
              );
            }
            if (_$values.isNotEmpty) {
              return _$values.first;
            }
            if (_$mapValues.isNotEmpty) {
              final _$map = <String, Object?>{};
              for (final _$m in _$mapValues) {
                mergeJsonObject(_$map, _$m);
              }
              return _$map;
            }
            return null;
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test(r'AnyOf { Tree, ClassA } splices _$decodeTree into fromJson', () {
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'TreeAndClassA',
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

      final clazz = generator.generateClass(model);
      final fromJsonCtor = clazz.constructors.firstWhere(
        (c) => c.name == 'fromJson',
      );
      final actual = format(
        Class(
          (b) => b
            ..name = 'TreeAndClassA'
            ..constructors.add(fromJsonCtor),
        ).accept(emitter).toString(),
      );

      const expected = r'''
          class TreeAndClassA {
            factory TreeAndClassA.fromJson(Object? json) {
              late final Tree Function(Object?) _$decodeTree;
              _$decodeTree = (Object? v) => v.decodeJsonMap(
                (v) => _$decodeTree(v),
                context: r"Tree (at 'TreeAndClassA')",
              );
              ClassA? _$decodedclassA;
              try {
                _$decodedclassA = ClassA.fromJson(json);
              } on Object catch (_) {
                _$decodedclassA = null;
              }
              Tree? _$decodedtree;
              try {
                _$decodedtree = _$decodeTree(json);
              } on Object catch (_) {
                _$decodedtree = null;
              }
              if (_$decodedclassA == null && _$decodedtree == null) {
                throw JsonDecodingException(
                  r'Invalid JSON for TreeAndClassA: all variants failed to decode',
                );
              }
              return TreeAndClassA(classA: _$decodedclassA, tree: _$decodedtree);
            }
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('AnyOf { A, B } indirect cycle splices two mutually recursive '
        'decode helpers into fromJson', () {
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'AAndB',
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

      final clazz = generator.generateClass(model);
      final fromJsonCtor = clazz.constructors.firstWhere(
        (c) => c.name == 'fromJson',
      );
      final actual = format(
        Class(
          (b) => b
            ..name = 'AAndB'
            ..constructors.add(fromJsonCtor),
        ).accept(emitter).toString(),
      );

      const expected = r'''
          class AAndB {
            factory AAndB.fromJson(Object? json) {
              late final B Function(Object?) _$decodeB;
              late final A Function(Object?) _$decodeA;
              _$decodeB = (Object? v) =>
                  v.decodeJsonMap((v) => _$decodeA(v), context: r'B');
              _$decodeA = (Object? v) =>
                  v.decodeJsonMap((v) => _$decodeB(v), context: r"A (at 'AAndB')");
              A? _$decodeda;
              try {
                _$decodeda = _$decodeA(json);
              } on Object catch (_) {
                _$decodeda = null;
              }
              B? _$decodedb;
              try {
                _$decodedb = _$decodeB(json);
              } on Object catch (_) {
                _$decodedb = null;
              }
              if (_$decodeda == null && _$decodedb == null) {
                throw JsonDecodingException(
                  r'Invalid JSON for AAndB: all variants failed to decode',
                );
              }
              return AAndB(a: _$decodeda, b: _$decodedb);
            }
          }
        ''';

      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });
  });
}
