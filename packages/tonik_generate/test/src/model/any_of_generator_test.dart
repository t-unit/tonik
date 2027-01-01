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

    test('generates AnyOf class extending CompositeParameterEncodable', () {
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

      expect(klass.extend?.symbol, 'CompositeParameterEncodable');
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
                unionKeys: const {},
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
        unionKeys: const {},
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
        unionKeys: const {},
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
        unionKeys: const {},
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
            unionKeys: const {},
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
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
              unionKeys: const {},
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
  });

  group('MapModel in AnyOf', () {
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
        unionKeys: const {},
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
        unionKeys: const {},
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
      unionKeys: const {},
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
        unionKeys: const {},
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
        unionKeys: const {},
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
                  r"Cannot encode value as Tree (at 'TreeAndClassA.Tree'); got: "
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
        unionKeys: const {},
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
