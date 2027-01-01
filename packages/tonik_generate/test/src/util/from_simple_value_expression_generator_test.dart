import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';

void main() {
  late Context context;
  late NameManager nameManager;
  late DartEmitter emitter;
  late CorePrefixedAllocator scopedAllocator;
  late DartEmitter scopedEmitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    emitter = DartEmitter(useNullSafetySyntax: true);
    scopedAllocator = CorePrefixedAllocator();
    scopedEmitter = DartEmitter(
      useNullSafetySyntax: true,
      allocator: scopedAllocator,
    );
  });

  group('buildSimpleValueExpression', () {
    test('generates for primitive types', () {
      final value = refer('value');
      expect(
        buildSimpleValueExpression(
          value,
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleString()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: StringModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableString()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: IntegerModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleInt()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: IntegerModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableInt()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: BooleanModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleBool()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: BooleanModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableBool()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: DateTimeModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleDateTime()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: DateTimeModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableDateTime()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: DecimalModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleBigDecimal()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: DecimalModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableBigDecimal()',
      );
    });

    test('generates for enum types with explode false', () {
      final value = refer('value');
      final enumModel = EnumModel(
        isDeprecated: false,
        context: context,
        name: 'UserRole',
        values: {
          const EnumEntry(value: 'admin', nameOverride: null),
          const EnumEntry(value: 'user', nameOverride: null),
        },
        isNullable: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: enumModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'UserRole.fromSimple(value, explode: false, )',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: enumModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value == null ? null : UserRole.fromSimple(value, explode: false, )',
      );
    });

    test('generates for enum types with explode true', () {
      final value = refer('value');
      final enumModel = EnumModel(
        isDeprecated: false,
        context: context,
        name: 'UserRole',
        values: {
          const EnumEntry(value: 'admin', nameOverride: null),
          const EnumEntry(value: 'user', nameOverride: null),
        },
        isNullable: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: enumModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(true),
        ).accept(emitter).toString(),
        'UserRole.fromSimple(value, explode: true, )',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: enumModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(true),
        ).accept(emitter).toString(),
        'value == null ? null : UserRole.fromSimple(value, explode: true, )',
      );
    });

    test('generates for class types with explode false', () {
      final value = refer('value');
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'User',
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

      expect(
        buildSimpleValueExpression(
          value,
          model: classModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'User.fromSimple(value, explode: false, )',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: classModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value == null ? null : User.fromSimple(value, explode: false, )',
      );
    });

    test('generates for class types with explode true', () {
      final value = refer('value');
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'User',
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

      expect(
        buildSimpleValueExpression(
          value,
          model: classModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(true),
        ).accept(emitter).toString(),
        'User.fromSimple(value, explode: true, )',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: classModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(true),
        ).accept(emitter).toString(),
        'value == null ? null : User.fromSimple(value, explode: true, )',
      );
    });

    test('generates for list types', () {
      final value = refer('value');
      final stringListModel = ListModel(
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

      expect(
        buildSimpleValueExpression(
          value,
          model: stringListModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleStringList()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: stringListModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableStringList()',
      );

      final intListModel = ListModel(
        content: IntegerModel(context: context),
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
        buildSimpleValueExpression(
          value,
          model: intListModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleStringList()'
        '.map((e) => e.decodeSimpleInt()).toList()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: intListModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableStringList()'
        '?.map((e) => e.decodeSimpleInt()).toList()',
      );
    });

    test('wraps a required list for immutable collections', () {
      expect(
        buildSimpleValueExpression(
          refer('value'),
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
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        'IList(value.decodeSimpleStringList()'
        '.map((e) => e.decodeSimpleInt()).toList())',
      );
    });

    test('keeps an optional list null for immutable collections', () {
      expect(
        collapseWhitespace(
          buildSimpleValueExpression(
            refer('value'),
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
            isRequired: false,
            nameManager: nameManager,
            package: 'tonik_core',
            explode: literalBool(false),
            useImmutableCollections: true,
          ).accept(emitter).toString(),
        ),
        'switch ( value.decodeSimpleNullableStringList() ) '
        '{ null => null, final list => IList(list) , }',
      );
    });

    test('generates empty-to-null decoder for nullable-item string lists', () {
      final value = refer('value');
      final nullableItemStringListModel = ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        isContentNullable: true,
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: nullableItemStringListModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleStringNullableList()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: nullableItemStringListModel,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableStringNullableList()',
      );
    });

    test('generates for alias types', () {
      final value = refer('value');
      final stringAlias = AliasModel(
        context: context,
        name: 'UserId',
        model: StringModel(context: context),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: stringAlias,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleString()',
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: stringAlias,
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        'value.decodeSimpleNullableString()',
      );
    });

    test('passes context parameter to decode methods when provided', () {
      final value = refer('value');

      expect(
        buildSimpleValueExpression(
          value,
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          contextProperty: 'name',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        "value.decodeSimpleString(context: r'name')",
      );

      expect(
        buildSimpleValueExpression(
          value,
          model: IntegerModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'tonik_core',
          contextClass: 'Product',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        "value.decodeSimpleNullableInt(context: r'Product')",
      );

      // List type with context
      final intListModel = ListModel(
        content: IntegerModel(context: context),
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
        buildSimpleValueExpression(
          value,
          model: intListModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'tonik_core',
          contextClass: 'Order',
          contextProperty: 'quantities',
          explode: literalBool(false),
        ).accept(emitter).toString(),
        '''value.decodeSimpleStringList(context: r'Order.quantities').map((e) => e.decodeSimpleInt(context: r'Order.quantities')).toList()''',
      );
    });

    group('with scoped emitter', () {
      test('generates for scoped enum types with explode false', () {
        final value = refer('value');
        final enumModel = EnumModel(
          isDeprecated: false,
          context: context,
          name: 'UserRole',
          values: {
            const EnumEntry(value: 'admin', nameOverride: null),
            const EnumEntry(value: 'user', nameOverride: null),
          },
          isNullable: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          buildSimpleValueExpression(
            value,
            model: enumModel,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          '_i1.UserRole.fromSimple(value, explode: false, )',
        );
      });

      test('generates for scoped class types with explode false', () {
        final value = refer('value');
        final classModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'User',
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

        expect(
          buildSimpleValueExpression(
            value,
            model: classModel,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          '_i1.User.fromSimple(value, explode: false, )',
        );
      });

      test('generates for scoped list of enums with explode false', () {
        final value = refer('value');
        final enumModel = EnumModel(
          isDeprecated: false,
          context: context,
          name: 'UserRole',
          values: {
            const EnumEntry(value: 'admin', nameOverride: null),
            const EnumEntry(value: 'user', nameOverride: null),
          },
          isNullable: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final listModel = ListModel(
          content: enumModel,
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          equals(
            'value.decodeSimpleStringList()'
            '.map((e) => _i1.UserRole.fromSimple(e, explode: false, '
            ')).toList()',
          ),
        );
      });

      test('generates for scoped list of enums with explode true', () {
        final value = refer('value');
        final enumModel = EnumModel(
          isDeprecated: false,
          context: context,
          name: 'UserRole',
          values: {
            const EnumEntry(value: 'admin', nameOverride: null),
            const EnumEntry(value: 'user', nameOverride: null),
          },
          isNullable: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final listModel = ListModel(
          content: enumModel,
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(true),
          ).accept(scopedEmitter).toString(),
          equals(
            'value.decodeSimpleStringList()'
            '.map((e) => _i1.UserRole.fromSimple(e, explode: true, )).toList()',
          ),
        );
      });
    });

    group('MapModel', () {
      test('generates required exploded string map decoding', () {
        final model = MapModel(
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(getSimpleDecodingUnsupportedReason(model), isNull);
        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(true),
          ).accept(emitter).toString(),
          'value.decodeSimpleMap((v) => v.decodeSimpleString(), '
          'explode: true, )',
        );
      });

      test('generates optional non-exploded typed maps with context', () {
        final model = MapModel(
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: false,
            nameManager: nameManager,
            contextProperty: 'X-Counts',
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleNullableMap((v) => '
          "v.decodeSimpleInt(context: r'X-Counts'), "
          "explode: false, context: r'X-Counts', )",
        );
      });

      test('unwraps aliases for the map and its values', () {
        final model = AliasModel(
          model: MapModel(
            valueModel: AliasModel(
              model: BooleanModel(context: context),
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
            ),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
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

        expect(getSimpleDecodingUnsupportedReason(model), isNull);
        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(true),
          ).accept(emitter).toString(),
          'value.decodeSimpleMap((v) => v.decodeSimpleBool(), explode: true, )',
        );
      });

      test('honors nullable map values', () {
        final model = MapModel(
          valueModel: IntegerModel(context: context),
          isValueNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleMap((v) => v.decodeSimpleNullableInt(), '
          'explode: false, )',
        );
      });

      test('decodes nullable oneOf map values via fromSimple', () {
        final model = MapModel(
          valueModel: OneOfModel(
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (discriminatorValue: null, model: BooleanModel(context: context)),
            ],
            context: context,
            isDeprecated: false,
            examples: const [],
            name: 'FieldValue',
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          isValueNullable: false,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleMap((v) => FieldValue.fromSimple(v, '
          'explode: false, ), explode: false, )',
        );
      });

      test('decodes enum map values marked nullable via fromSimple', () {
        final model = MapModel(
          valueModel: EnumModel(
            isDeprecated: false,
            context: context,
            name: 'UserRole',
            values: {
              const EnumEntry(value: 'admin', nameOverride: null),
              const EnumEntry(value: 'user', nameOverride: null),
            },
            isNullable: false,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isValueNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleMap((v) => UserRole.fromSimple(v, '
          'explode: false, ), explode: false, )',
        );
      });

      test('wraps nullable base64 map values in TonikFileBytes', () {
        final model = MapModel(
          valueModel: Base64Model(context: context),
          isValueNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final method = Method(
          (b) => b
            ..name = 'decode'
            ..body = buildSimpleValueExpression(
              refer('value'),
              model: model,
              isRequired: true,
              nameManager: nameManager,
              explode: literalBool(false),
            ).expression.returned.statement,
        );

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(
            format('''
            decode() {
              return value.decodeSimpleMap(
                (v) => TonikFileBytes(v.decodeSimpleBase64()),
                explode: false,
              );
            }
          '''),
          ),
        );
      });

      test('wraps nullable binary map values in TonikFileBytes', () {
        final model = MapModel(
          valueModel: BinaryModel(context: context),
          isValueNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final method = Method(
          (b) => b
            ..name = 'decode'
            ..body = buildSimpleValueExpression(
              refer('value'),
              model: model,
              isRequired: true,
              nameManager: nameManager,
              explode: literalBool(false),
            ).expression.returned.statement,
        );

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(
            format('''
            decode() {
              return value.decodeSimpleMap(
                (v) => TonikFileBytes(v.decodeSimpleBinary()),
                explode: false,
              );
            }
          '''),
          ),
        );
      });

      test('wraps map values of a nullable base64 alias in TonikFileBytes', () {
        final model = MapModel(
          valueModel: AliasModel(
            name: 'Checksum',
            model: Base64Model(context: context),
            isNullable: true,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isValueNullable: false,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final method = Method(
          (b) => b
            ..name = 'decode'
            ..body = buildSimpleValueExpression(
              refer('value'),
              model: model,
              isRequired: true,
              nameManager: nameManager,
              explode: literalBool(false),
            ).expression.returned.statement,
        );

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(
            format('''
            decode() {
              return value.decodeSimpleMap(
                (v) => TonikFileBytes(v.decodeSimpleBase64()),
                explode: false,
              );
            }
          '''),
          ),
        );
      });

      test('rejects nested maps before recursively generating decoders', () {
        final model = MapModel(
          valueModel: MapModel(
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
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          getSimpleDecodingUnsupportedReason(model),
          'Map values must be scalar in simple encoding',
        );
        expect(
          buildSimpleValueExpression(
            refer('value'),
            model: model,
            isRequired: true,
            nameManager: nameManager,
            explode: literalBool(true),
          ).accept(emitter).toString(),
          "throw  SimpleDecodingException('Map values must be scalar "
          "in simple encoding.')",
        );
      });

      test('rejects list values', () {
        final model = MapModel(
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
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          getSimpleDecodingUnsupportedReason(model),
          'Map values must be scalar in simple encoding',
        );
      });
    });

    group('BinaryModel', () {
      test('generates TonikFileBytes wrapping for required BinaryModel', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: BinaryModel(context: context),
            isRequired: true,
            nameManager: nameManager,
            package: 'tonik_core',
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'TonikFileBytes(value.decodeSimpleBinary())',
        );
      });

      test(
        'generates null-checked TonikFileBytes for optional BinaryModel',
        () {
          final value = refer('value');
          expect(
            buildSimpleValueExpression(
              value,
              model: BinaryModel(context: context),
              isRequired: false,
              nameManager: nameManager,
              package: 'tonik_core',
              explode: literalBool(false),
            ).accept(emitter).toString(),
            'value == null ? null : '
            'TonikFileBytes(value.decodeSimpleBinary())',
          );
        },
      );

      test(
        'generates TonikFileBytes mapping for required List<BinaryModel>',
        () {
          final value = refer('value');
          final listModel = ListModel(
            content: BinaryModel(context: context),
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
            buildSimpleValueExpression(
              value,
              model: listModel,
              isRequired: true,
              nameManager: nameManager,
              package: 'tonik_core',
              explode: literalBool(false),
            ).accept(emitter).toString(),
            'value.decodeSimpleStringList()'
            '.map((e) => TonikFileBytes(e.decodeSimpleBinary())).toList()',
          );
        },
      );

      test('generates nullable TonikFileBytes mapping for optional '
          'List<BinaryModel>', () {
        final value = refer('value');
        final listModel = ListModel(
          content: BinaryModel(context: context),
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: false,
            nameManager: nameManager,
            package: 'tonik_core',
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleNullableStringList()'
          '?.map((e) => TonikFileBytes(e.decodeSimpleBinary())).toList()',
        );
      });
    });

    group('Base64Model', () {
      test('generates TonikFileBytes wrapping for required Base64Model', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: Base64Model(context: context),
            isRequired: true,
            nameManager: nameManager,
            package: 'tonik_core',
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'TonikFileBytes(value.decodeSimpleBase64())',
        );
      });

      test(
        'generates null-checked TonikFileBytes for optional Base64Model',
        () {
          final value = refer('value');
          expect(
            buildSimpleValueExpression(
              value,
              model: Base64Model(context: context),
              isRequired: false,
              nameManager: nameManager,
              package: 'tonik_core',
              explode: literalBool(false),
            ).accept(emitter).toString(),
            'value == null ? null : '
            'TonikFileBytes(value.decodeSimpleBase64())',
          );
        },
      );

      test(
        'generates TonikFileBytes mapping for required List<Base64Model>',
        () {
          final value = refer('value');
          final listModel = ListModel(
            content: Base64Model(context: context),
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
            buildSimpleValueExpression(
              value,
              model: listModel,
              isRequired: true,
              nameManager: nameManager,
              package: 'tonik_core',
              explode: literalBool(false),
            ).accept(emitter).toString(),
            'value.decodeSimpleStringList()'
            '.map((e) => TonikFileBytes(e.decodeSimpleBase64())).toList()',
          );
        },
      );

      test('generates nullable TonikFileBytes mapping for optional '
          'List<Base64Model>', () {
        final value = refer('value');
        final listModel = ListModel(
          content: Base64Model(context: context),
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: false,
            nameManager: nameManager,
            package: 'tonik_core',
            explode: literalBool(false),
          ).accept(emitter).toString(),
          'value.decodeSimpleNullableStringList()'
          '?.map((e) => TonikFileBytes(e.decodeSimpleBase64())).toList()',
        );
      });
    });

    group('List<ClassModel>', () {
      test('generates SimpleDecodingException throw for required '
          'List<ClassModel>', () {
        final value = refer('value');
        final classModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'User',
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
        final listModel = ListModel(
          content: classModel,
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """throw  _i1.SimpleDecodingException('ClassModel is not supported in lists for simple decoding.')""",
        );
      });

      test('generates SimpleDecodingException throw for nullable '
          'List<ClassModel>', () {
        final value = refer('value');
        final classModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'User',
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
        final listModel = ListModel(
          content: classModel,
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
          buildSimpleValueExpression(
            value,
            model: listModel,
            isRequired: false,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """throw  _i1.SimpleDecodingException('ClassModel is not supported in lists for simple decoding.')""",
        );
      });
    });

    group('NeverModel', () {
      test('generates throw for required NeverModel', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: NeverModel(context: context, isNullable: false),
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """throw  _i1.SimpleDecodingException('Cannot decode NeverModel - this type does not permit any value.')""",
        );
      });

      test('generates null check before throw for optional NeverModel', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: NeverModel(context: context, isNullable: false),
            isRequired: false,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """value == null ? null : throw  _i1.SimpleDecodingException('Cannot decode NeverModel - this type does not permit any value.')""",
        );
      });

      test('decodes required List<Never> before rejecting elements', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: ListModel(
              content: NeverModel(context: context, isNullable: false),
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
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """value.decodeSimpleStringList().map((e) => throw  _i1.SimpleDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });

      test('decodes optional List<Never> before rejecting elements', () {
        final value = refer('value');
        expect(
          buildSimpleValueExpression(
            value,
            model: ListModel(
              content: NeverModel(context: context, isNullable: false),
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
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          """value.decodeSimpleNullableStringList()?.map((e) => throw  _i1.SimpleDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });
    });

    group('unsupported model types generate runtime throws', () {
      test('ClassModel in list generates runtime throw', () {
        final value = refer('value');
        final model = ListModel(
          content: ClassModel(
            name: 'TestClass',
            properties: [],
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
          buildSimpleValueExpression(
            value,
            model: model,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          '''throw  _i1.SimpleDecodingException('ClassModel is not supported in lists for simple decoding.')''',
        );
      });

      test('nested ListModel generates runtime throw', () {
        final value = refer('value');
        final model = ListModel(
          content: ListModel(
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
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(
          buildSimpleValueExpression(
            value,
            model: model,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          '''throw  _i1.SimpleDecodingException('Nested lists are not supported in simple decoding.')''',
        );
      });

      test('MapModel in list generates runtime throw', () {
        final value = refer('value');
        final model = ListModel(
          content: MapModel(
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
          buildSimpleValueExpression(
            value,
            model: model,
            isRequired: true,
            nameManager: nameManager,
            package: 'my_package',
            explode: literalBool(false),
          ).accept(scopedEmitter).toString(),
          '''throw  _i1.SimpleDecodingException('Unsupported model type for simple decoding.')''',
        );
      });
    });
  });
}
