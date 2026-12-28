import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AllOfGenerator generator;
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
    generator = AllOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  test('generates immutable map decoding for an allOf map component', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'MapComponent',
      models: [
        MapModel(
          name: 'Metadata',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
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
    final immutableGenerator = AllOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
      useImmutableCollections: true,
    );

    final generated = format(
      immutableGenerator.generateClass(model).accept(emitter).toString(),
    );

    expect(
      collapseWhitespace(generated),
      contains(
        collapseWhitespace('''
          factory MapComponent.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            return MapComponent(
              metadata: IMap(
                value.decodeSimpleMap(
                  (v) => v.decodeSimpleString(context: r'MapComponent.metadata'),
                  explode: explode,
                  context: r'MapComponent.metadata',
                  isHeader: isHeader,
                ),
              ),
            );
          }
        '''),
      ),
    );
  });

  test('generates toSimple for allOf with list of DateTime', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfDateTimeList',
      models: [
        ListModel(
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedToSimple = r'''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { final _$values = <String>{}; final _$listSimple = this.list .map( (e) => e.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ), ) .toList() .toSimple( explode: explode, allowEmpty: allowEmpty, alreadyEncoded: true, literal: literal, ); _$values.add(_$listSimple); if (_$values.length > 1) { throw EncodingException( 'Inconsistent allOf simple encoding: all values must encode to the same result', ); } return _$values.first; }
''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedToSimple)),
    );
  });

  test('generates toSimple for allOf with two lists', () {
    final oneOfModel = OneOfModel(
      isDeprecated: false,
      name: 'ArrayOneOfModel',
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

    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfDoubleList',
      models: [
        ListModel(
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
        ListModel(
          content: oneOfModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedToSimple = r'''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { final _$values = <String>{}; final _$listSimple = this.list .map( (e) => e.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ), ) .toList() .toSimple( explode: explode, allowEmpty: allowEmpty, alreadyEncoded: true, literal: literal, ); _$values.add(_$listSimple); final _$list2Simple = this.list2 .map( (e) => encodeAnyToSimple( e, explode: explode, allowEmpty: allowEmpty, literal: literal, ), ) .toList() .toSimple( explode: explode, allowEmpty: allowEmpty, alreadyEncoded: true, literal: literal, ); _$values.add(_$list2Simple); if (_$values.length > 1) { throw EncodingException( 'Inconsistent allOf simple encoding: all values must encode to the same result', ); } return _$values.first; }
''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedToSimple)),
    );
  });

  test('generates toSimple merging all class properties', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'CombinedModel',
      models: <Model>[
        ClassModel(
          isDeprecated: false,
          name: 'Base',
          properties: [
            Property(
              name: 'id',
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
        ClassModel(
          isDeprecated: false,
          name: 'Mixin',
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

    final combinedClass = generator.generateClass(model);

    const expectedToSimpleMethod = '''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return parameterProperties(allowEmpty: allowEmpty)
            .toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal);
        }
      ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedToSimpleMethod)),
    );
  });

  test('generates toSimple returning primary primitive value', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'StringDecimalModel',
      models: [
        StringModel(context: context),
        DecimalModel(context: context),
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

    final combinedClass = generator.generateClass(model);

    const expectedToSimpleMethod = '''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return this.bigDecimal.toSimple(
            explode: explode,
            allowEmpty: allowEmpty,
            literal: literal,
          );
        }
      ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedToSimpleMethod)),
    );
  });

  test(
    'generates toSimple returning enum value for enum and string models',
    () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'EnumStringModel',
        models: [
          EnumModel(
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
          ),
          StringModel(context: context),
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

      final combinedClass = generator.generateClass(model);

      const expectedToSimpleMethod = '''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return this.status.toSimple(
            explode: explode,
            allowEmpty: allowEmpty,
            literal: literal,
          );
        }
      ''';

      expect(
        collapseWhitespace(format(combinedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedToSimpleMethod)),
      );
    },
  );

  test('throws exception for mixed types in toSimple', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'MixedModel',
      models: <Model>[
        StringModel(context: context),
        ClassModel(
          isDeprecated: false,
          name: 'UserData',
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

    final combinedClass = generator.generateClass(model);

    const expectedToSimpleMethod = '''
          String toSimple({
            required bool explode,
            required bool allowEmpty,
            bool literal = false,
          }) {
            throw EncodingException(
              'Simple encoding not supported: contains complex types',
            );
          }
        ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedToSimpleMethod)),
    );
  });

  test('generates toSimple returning primary model value for primitive-only '
      'mixed types', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'MixedModel',
      models: [
        StringModel(context: context),
        EnumModel(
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

    final combinedClass = generator.generateClass(model);

    const expectedToSimpleMethod = '''
          String toSimple({
            required bool explode,
            required bool allowEmpty,
            bool literal = false,
          }) {
            return this.status.toSimple(
              explode: explode,
              allowEmpty: allowEmpty,
              literal: literal,
            );
          }
        ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedToSimpleMethod)),
    );
  });

  test('allOf with mixed anyOf and primitive validates at runtime', () {
    final anyOfModel = AnyOfModel(
      isDeprecated: false,
      name: 'FlexibleValue',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (
          discriminatorValue: null,
          model: ClassModel(
            isDeprecated: false,
            name: 'Data',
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

    final model = AllOfModel(
      isDeprecated: false,
      name: 'Combined',
      models: [
        IntegerModel(context: context),
        anyOfModel,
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedToSimpleMethod = '''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          if (this.currentEncodingShape == EncodingShape.mixed) {
            throw EncodingException(
              'Simple encoding not supported: contains complex types',
            );
          }
          return parameterProperties(allowEmpty: allowEmpty)
            .toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal);
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedToSimpleMethod)),
    );
  });

  test('allOf with mixed anyOf and primitive allows fromSimple decoding', () {
    final anyOfModel = AnyOfModel(
      isDeprecated: false,
      name: 'FlexibleValue',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (
          discriminatorValue: null,
          model: ClassModel(
            isDeprecated: false,
            name: 'Data',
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

    final model = AllOfModel(
      isDeprecated: false,
      name: 'Combined',
      models: [
        IntegerModel(context: context),
        anyOfModel,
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedFromSimpleMethod = '''
        factory Combined.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return Combined(
            flexibleValue: FlexibleValue.fromSimple( value, explode: explode, isHeader: isHeader, ),
            int: value.decodeSimpleInt(context: r'Combined.int'),
          );
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedFromSimpleMethod)),
    );
  });

  test('generates fromSimple for allOf with list of int', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfIntList',
      models: [
        ListModel(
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedFromSimple = '''
        factory AllOfIntList.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return AllOfIntList(
            list: value
              .decodeSimpleStringList( context: r'AllOfIntList.list', isHeader: isHeader, )
              .map((e) => e.decodeSimpleInt(context: r'AllOfIntList.list'))
              .toList(),
          );
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedFromSimple)),
    );
  });

  test('generates fromSimple for allOf with list of DateTime', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfDateTimeList',
      models: [
        ListModel(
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedFromSimple = '''
        factory AllOfDateTimeList.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return AllOfDateTimeList(
            list: value
              .decodeSimpleStringList( context: r'AllOfDateTimeList.list', isHeader: isHeader, )
              .map(
                (e) => e.decodeSimpleDateTime(context: r'AllOfDateTimeList.list'),
              )
              .toList(),
          );
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedFromSimple)),
    );
  });

  test('generates fromSimple for allOf with list of Date', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfDateList',
      models: [
        ListModel(
          content: DateModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedFromSimple = '''
        factory AllOfDateList.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return AllOfDateList(
            list: value
              .decodeSimpleStringList( context: r'AllOfDateList.list', isHeader: isHeader, )
              .map((e) => e.decodeSimpleDate(context: r'AllOfDateList.list'))
              .toList(),
          );
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedFromSimple)),
    );
  });

  test('generates fromSimple for allOf with two lists', () {
    final oneOfModel = OneOfModel(
      isDeprecated: false,
      name: 'ArrayOneOfModel',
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

    final model = AllOfModel(
      isDeprecated: false,
      name: 'AllOfDoubleList',
      models: [
        ListModel(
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
        ListModel(
          content: oneOfModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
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

    final combinedClass = generator.generateClass(model);
    final generated = format(combinedClass.accept(emitter).toString());

    const expectedFromSimple = '''
        factory AllOfDoubleList.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return AllOfDoubleList(
            list: value
              .decodeSimpleStringList( context: r'AllOfDoubleList.list', isHeader: isHeader, )
              .map((e) => e.decodeSimpleDateTime(context: r'AllOfDoubleList.list'))
              .toList(),
            list2: value
              .decodeSimpleStringList( context: r'AllOfDoubleList.list2', isHeader: isHeader, )
              .map((e) => ArrayOneOfModel.fromSimple(e, explode: explode))
              .toList(),
          );
        }
      ''';

    expect(
      collapseWhitespace(generated),
      contains(collapseWhitespace(expectedFromSimple)),
    );
  });

  test('generates fromSimple merging properties from single value', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'CombinedModel',
      models: <Model>[
        ClassModel(
          isDeprecated: false,
          name: 'Base',
          properties: [
            Property(
              name: 'id',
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
        ClassModel(
          isDeprecated: false,
          name: 'Mixin',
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

    final combinedClass = generator.generateClass(model);

    const expectedFromSimpleMethod = r'''
        factory CombinedModel.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return CombinedModel(
            $base: Base.fromSimple(value, explode: explode, isHeader: isHeader),
            $mixin: Mixin.fromSimple(value, explode: explode, isHeader: isHeader),
          );
        }
      ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedFromSimpleMethod)),
    );
  });

  test('generates fromSimple validating single value against all primitive '
      'types', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'StringDecimalModel',
      models: <Model>[
        StringModel(context: context),
        DecimalModel(context: context),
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

    final combinedClass = generator.generateClass(model);

    const expectedFromSimpleMethod = '''
        factory StringDecimalModel.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return StringDecimalModel(
            bigDecimal: value.decodeSimpleBigDecimal(
              context: r'StringDecimalModel.bigDecimal',
            ),
            string: value.decodeSimpleString(context: r'StringDecimalModel.string'),
          );
        }
      ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedFromSimpleMethod)),
    );
  });

  test(
    'generates fromSimple validating single value against enum and string',
    () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'EnumStringModel',
        models: [
          EnumModel(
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
          ),
          StringModel(context: context),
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

      final combinedClass = generator.generateClass(model);

      const expectedFromSimpleMethod = '''
        factory EnumStringModel.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return EnumStringModel(
            status: Status.fromSimple(value, explode: explode),
            string: value.decodeSimpleString(context: r'EnumStringModel.string'),
          );
        }
      ''';

      expect(
        collapseWhitespace(format(combinedClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedFromSimpleMethod)),
      );
    },
  );

  test('generates fromSimple for mixed types attempting decode', () {
    final model = AllOfModel(
      isDeprecated: false,
      name: 'MixedModel',
      models: [
        StringModel(context: context),
        EnumModel(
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
        ),
        ClassModel(
          isDeprecated: false,
          name: 'UserData',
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

    final combinedClass = generator.generateClass(model);

    const expectedFromSimpleMethod = '''
        factory MixedModel.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return MixedModel(
            userData: UserData.fromSimple( value, explode: explode, isHeader: isHeader, ),
            status: Status.fromSimple(value, explode: explode),
            string: value.decodeSimpleString(context: r'MixedModel.string'),
          );
        }
      ''';

    expect(
      collapseWhitespace(format(combinedClass.accept(emitter).toString())),
      contains(collapseWhitespace(expectedFromSimpleMethod)),
    );
  });
}
