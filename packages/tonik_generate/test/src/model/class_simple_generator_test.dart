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

  group('ClassGenerator fromSimple generation', () {
    test('generates fromSimple for all supported primitive types', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Sample',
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
          Property(
            name: 'count',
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
          Property(
            name: 'created',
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
            name: 'amount',
            model: DecimalModel(context: context),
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
            name: 'thumbnail',
            model: BinaryModel(context: context),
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory Sample.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {
              r'flag',
              r'count',
              r'label',
              r'created',
              r'amount',
              r'thumbnail',
            },
            listKeys: {},
            context: r'Sample',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return Sample(
            flag: _$values[r'flag'].decodeSimpleBool(context: r'Sample.flag'),
            count: _$values[r'count'].decodeSimpleInt(context: r'Sample.count'),
            label: _$values[r'label'].decodeSimpleString(context: r'Sample.label'),
            created: _$values[r'created'].decodeSimpleDateTime(
              context: r'Sample.created',
            ),
            amount: _$values[r'amount'].decodeSimpleBigDecimal(
              context: r'Sample.amount',
            ),
            thumbnail: TonikFileBytes(
              _$values[r'thumbnail'].decodeSimpleBinary(context: r'Sample.thumbnail'),
            ),
          );
        }
      ''';
      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for enum property', () {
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'Order',
        properties: [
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory Order.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'status'},
            listKeys: {},
            context: r'Order',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return Order(
            status: Status.fromSimple(_$values[r'status'], explode: explode),
          );
        }
      ''';
      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for all nullable primitive types', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'NullableSample',
        properties: [
          Property(
            name: 'flag',
            model: BooleanModel(context: context),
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
          Property(
            name: 'label',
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
          Property(
            name: 'created',
            model: DateTimeModel(context: context),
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
            name: 'amount',
            model: DecimalModel(context: context),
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory NullableSample.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'flag', r'count', r'label', r'created', r'amount'},
            listKeys: {},
            context: r'NullableSample',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return NullableSample(
            flag: _$values[r'flag'].decodeSimpleNullableBool(
              context: r'NullableSample.flag',
            ),
            count: _$values[r'count'].decodeSimpleNullableInt(
              context: r'NullableSample.count',
            ),
            label: _$values[r'label'].decodeSimpleNullableString(
              context: r'NullableSample.label',
            ),
            created: _$values[r'created'].decodeSimpleNullableDateTime(
              context: r'NullableSample.created',
            ),
            amount: _$values[r'amount'].decodeSimpleNullableBigDecimal(
              context: r'NullableSample.amount',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'generates fromSimple for OneOf model with all supported primitive types',
      () {
        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'PrimitiveOneOf',
          models: [
            (discriminatorValue: 'int', model: IntegerModel(context: context)),
            (discriminatorValue: 'bool', model: BooleanModel(context: context)),
            (discriminatorValue: 'str', model: StringModel(context: context)),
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
          name: 'Container',
          properties: [
            Property(
              name: 'value',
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
        final generatedClass = generator.generateClass(model);
        final fromSimpleConstructor = generatedClass.constructors.firstWhere(
          (c) => c.name == 'fromSimple',
        );

        expect(fromSimpleConstructor.factory, isTrue);
        expect(fromSimpleConstructor.requiredParameters.length, 1);
        expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
        expect(
          fromSimpleConstructor.requiredParameters[0].type
              ?.accept(emitter)
              .toString(),
          'String?',
        );
        expect(fromSimpleConstructor.optionalParameters.length, 2);
        expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
        expect(
          fromSimpleConstructor.optionalParameters[0].type
              ?.accept(emitter)
              .toString(),
          'bool',
        );
        expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

        final classCode = format(generatedClass.accept(emitter).toString());
        const expectedMethod = r'''
          factory Container.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: ',',
              expectedKeys: {r'value'},
              listKeys: {},
              context: r'Container',
            isHeader: isHeader,
            percentDecodeKeys: false,
            );
            return Container(
              value: PrimitiveOneOf.fromSimple( _$values[r'value'], explode: explode, isHeader: isHeader, ),
            );
          }
        ''';
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test(
      'generates fromSimple for OneOf model with mixed types attempting decode',
      () {
        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'MixedOneOf',
          models: [
            (discriminatorValue: 'int', model: IntegerModel(context: context)),
            (
              discriminatorValue: 'class',
              model: ClassModel(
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
          name: 'Container',
          properties: [
            Property(
              name: 'value',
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
        final generatedClass = generator.generateClass(model);
        final fromSimpleConstructor = generatedClass.constructors.firstWhere(
          (c) => c.name == 'fromSimple',
        );

        expect(fromSimpleConstructor.factory, isTrue);
        expect(fromSimpleConstructor.requiredParameters.length, 1);
        expect(fromSimpleConstructor.optionalParameters.length, 2);
        expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');

        final classCode = format(generatedClass.accept(emitter).toString());
        const expectedMethod = r'''
          factory Container.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: ',',
              expectedKeys: {r'value'},
              listKeys: {},
              context: r'Container',
            isHeader: isHeader,
            percentDecodeKeys: false,
            );
            return Container(
              value: MixedOneOf.fromSimple( _$values[r'value'], explode: explode, isHeader: isHeader, ),
            );
          }
        ''';

        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test('generates fromSimple for mixed OneOf that attempts decoding', () {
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

      final generatedClass = generator.generateClass(model);

      const expectedFromSimpleMethod = r'''
          factory Wrapper.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: ',',
              expectedKeys: {r'data'},
              listKeys: {},
              context: r'Wrapper',
            isHeader: isHeader,
            percentDecodeKeys: false,
            );
            return Wrapper(
              data: DynamicValue.fromSimple( _$values[r'data'], explode: explode, isHeader: isHeader, ),
            );
          }
        ''';

      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedFromSimpleMethod)),
      );
    });

    test('generates fromSimple for Alias targeting primitive type', () {
      final aliasModel = AliasModel(
        name: 'UserId',
        model: IntegerModel(context: context),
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'UserIdHolder',
        properties: [
          Property(
            name: 'id',
            model: aliasModel,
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory UserIdHolder.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'UserIdHolder',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return UserIdHolder(
            id: _$values[r'id'].decodeSimpleInt(context: r'UserIdHolder.id'),
          );
        }
      ''';
      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for Alias targeting OneOf with primitives', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'PrimitiveOneOf',
        models: [
          (discriminatorValue: 'int', model: IntegerModel(context: context)),
          (discriminatorValue: 'bool', model: BooleanModel(context: context)),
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
      final aliasModel = AliasModel(
        name: 'MyAlias',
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'AliasHolder',
        properties: [
          Property(
            name: 'value',
            model: aliasModel,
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory AliasHolder.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'value'},
            listKeys: {},
            context: r'AliasHolder',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return AliasHolder(
            value: PrimitiveOneOf.fromSimple( _$values[r'value'], explode: explode, isHeader: isHeader, ),
          );
        }
      ''';
      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple that throws for Alias targeting class', () {
      final aliasModel = AliasModel(
        name: 'UserAlias',
        model: ClassModel(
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'AliasHolder',
        properties: [
          Property(
            name: 'user',
            model: aliasModel,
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = '''
          factory AliasHolder.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            throw SimpleDecodingException(
              r'Simple encoding not supported for AliasHolder: contains complex types',
            );
          }
        ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for Alias targeting a scalar list', () {
      final aliasModel = AliasModel(
        name: 'StringListAlias',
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
      final model = ClassModel(
        isDeprecated: false,
        name: 'AliasHolder',
        properties: [
          Property(
            name: 'list',
            model: aliasModel,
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
      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory AliasHolder.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'list'},
            listKeys: {r'list'},
            context: r'AliasHolder',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return AliasHolder(
            list: _$values[r'list'].decodeSimpleStringList(
              context: r'AliasHolder.list',
              isHeader: isHeader,
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple throws for mixed simple and complex properties', () {
      final complexModel = ClassModel(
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
          Property(
            name: 'address',
            model: complexModel,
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );
      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');

      const expectedMethod = '''
        factory User.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          throw SimpleDecodingException(
            r'Simple encoding not supported for User: contains complex types',
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for Uri property', () {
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

      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'endpoint'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return Resource(
            endpoint: _$values[r'endpoint'].decodeSimpleUri(
              context: r'Resource.endpoint',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for nullable Uri property', () {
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

      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'callback'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return Resource(
            callback: _$values[r'callback'].decodeSimpleNullableUri(
              context: r'Resource.callback',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates fromSimple for mixed Uri and primitive properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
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
            name: 'port',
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

      final generatedClass = generator.generateClass(model);
      final fromSimpleConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );

      expect(fromSimpleConstructor.factory, isTrue);
      expect(fromSimpleConstructor.requiredParameters.length, 1);
      expect(fromSimpleConstructor.requiredParameters[0].name, 'value');
      expect(
        fromSimpleConstructor.requiredParameters[0].type
            ?.accept(emitter)
            .toString(),
        'String?',
      );
      expect(fromSimpleConstructor.optionalParameters.length, 2);
      expect(fromSimpleConstructor.optionalParameters[0].name, 'explode');
      expect(
        fromSimpleConstructor.optionalParameters[0].type
            ?.accept(emitter)
            .toString(),
        'bool',
      );
      expect(fromSimpleConstructor.optionalParameters[0].required, isTrue);

      final classCode = format(generatedClass.accept(emitter).toString());
      const expectedMethod = r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'name', r'endpoint', r'port', r'callback'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return Resource(
            name: _$values[r'name'].decodeSimpleString(context: r'Resource.name'),
            endpoint: _$values[r'endpoint'].decodeSimpleUri(
              context: r'Resource.endpoint',
            ),
            port: _$values[r'port'].decodeSimpleInt(context: r'Resource.port'),
            callback: _$values[r'callback'].decodeSimpleNullableUri(
              context: r'Resource.callback',
            ),
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('ClassGenerator toSimple generation', () {
    test('inherits toSimple for class with only simple properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'SimpleClass',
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

      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });

    test('inherits toSimple for class with complex properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'ComplexClass',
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
          Property(
            name: 'address',
            model: ClassModel(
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

      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });

    test('inherits toSimple for empty class', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'EmptyClass',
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

      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });
  });
}
