import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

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

  group('Method signatures', () {
    test('fromForm constructor has correct signature', () {
      final model = AnyOfModel(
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

      final klass = generator.generateClass(model);
      final fromFormConstructor = klass.constructors.firstWhere(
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

    test('currentEncodingShape getter has correct signature', () {
      final model = AnyOfModel(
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

      final klass = generator.generateClass(model);
      final getter = klass.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );

      expect(getter.type, MethodType.getter);
      expect(getter.returns?.accept(emitter).toString(), 'EncodingShape');
    });
  });

  group('currentEncodingShape getter generation', () {
    test('primitive-only anyOf returns dynamic shape', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Flexible',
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

    test('complex-only anyOf returns dynamic shape', () {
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Combined',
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
          if (this.a != null) {
            _$shapes.add(this.a!.currentEncodingShape);
          }
          if (this.b != null) {
            _$shapes.add(this.b!.currentEncodingShape);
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

    test('mixed primitive and complex anyOf returns dynamic shape', () {
      final classA = ClassModel(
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
        name: 'Flexible',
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

  group('fromForm constructor generation', () {
    test('primitive-only anyOf tries all variants independently', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Flexible',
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

      const expectedMethod = r'''
        factory Flexible.fromForm(String? value, {required bool explode}) {
          int? _$decodedint;
          try {
            _$decodedint = value.decodeFormInt(context: r'Flexible');
          } on Object catch (_) {
            _$decodedint = null;
          }

          String? _$decodedstring;
          try {
            _$decodedstring = value.decodeFormString(context: r'Flexible');
          } on Object catch (_) {
            _$decodedstring = null;
          }

          if (_$decodedint == null && _$decodedstring == null) {
            throw FormDecodingException(
              r'Invalid form value for Flexible: all variants failed to decode',
            );
          }
          return Flexible(int: _$decodedint, string: _$decodedstring);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('complex-only anyOf tries all variants', () {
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Choice',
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

      const expectedMethod = r'''
        factory Choice.fromForm(String? value, {required bool explode}) {
          A? _$decodeda;
          try {
            _$decodeda = A.fromForm(value, explode: explode);
          } on Object catch (_) {
            _$decodeda = null;
          }

          B? _$decodedb;
          try {
            _$decodedb = B.fromForm(value, explode: explode);
          } on Object catch (_) {
            _$decodedb = null;
          }

          if (_$decodeda == null && _$decodedb == null) {
            throw FormDecodingException(
              r'Invalid form value for Choice: all variants failed to decode',
            );
          }
          return Choice(a: _$decodeda, b: _$decodedb);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('mixed primitive and complex tries all', () {
      final classA = ClassModel(
        isDeprecated: false,
        name: 'User',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'SearchKey',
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

      final klass = generator.generateClass(model);
      final generated = format(klass.accept(emitter).toString());

      const expectedMethod = r'''
        factory SearchKey.fromForm(String? value, {required bool explode}) {
          User? _$decodeduser;
          try {
            _$decodeduser = User.fromForm(value, explode: explode);
          } on Object catch (_) {
            _$decodeduser = null;
          }

          String? _$decodedstring;
          try {
            _$decodedstring = value.decodeFormString(context: r'SearchKey');
          } on Object catch (_) {
            _$decodedstring = null;
          }

          if (_$decodeduser == null && _$decodedstring == null) {
            throw FormDecodingException(
              r'Invalid form value for SearchKey: all variants failed to decode',
            );
          }
          return SearchKey(user: _$decodeduser, string: _$decodedstring);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'anyOf with complex lists and simple type tries decodable variants',
      () {
        final classA = ClassModel(
          isDeprecated: false,
          name: 'ClassA',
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

        final classB = ClassModel(
          isDeprecated: false,
          name: 'ClassB',
          properties: [
            Property(
              name: 'value',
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

        final listA = ListModel(
          content: classA,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final listB = ListModel(
          content: classB,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'MixedAnyOf',
          models: [
            (discriminatorValue: null, model: listA),
            (discriminatorValue: null, model: listB),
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
        final generated = format(klass.accept(emitter).toString());

        const expectedMethod = r'''
      factory MixedAnyOf.fromForm(String? value, {required bool explode}) {
        String? _$decodedstring;
        try {
          _$decodedstring = value.decodeFormString(context: r'MixedAnyOf');
        } on Object catch (_) {
          _$decodedstring = null;
        }

        if (_$decodedstring == null) {
          throw FormDecodingException(
            r'Invalid form value for MixedAnyOf: all variants failed to decode',
          );
        }
        return MixedAnyOf(list: null, list2: null, string: _$decodedstring);
      }
    ''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );
  });

  group('Edge cases', () {
    test('nested anyOf properly delegates to inner fromForm', () {
      final innerAnyOf = AnyOfModel(
        isDeprecated: false,
        name: 'Inner',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Outer',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: innerAnyOf),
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

      const expectedMethod = r'''
        factory Outer.fromForm(String? value, {required bool explode}) {
          Inner? _$decodedinner;
          try {
            _$decodedinner = Inner.fromForm(value, explode: explode);
          } on Object catch (_) {
            _$decodedinner = null;
          }

          String? _$decodedstring;
          try {
            _$decodedstring = value.decodeFormString(context: r'Outer');
          } on Object catch (_) {
            _$decodedstring = null;
          }

          if (_$decodedinner == null && _$decodedstring == null) {
            throw FormDecodingException(
              r'Invalid form value for Outer: all variants failed to decode',
            );
          }
          return Outer(inner: _$decodedinner, string: _$decodedstring);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
