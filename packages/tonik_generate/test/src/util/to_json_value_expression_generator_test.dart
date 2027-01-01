import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';

void main() {
  late Context context;
  late DartEmitter emitter;
  late DartEmitter scopedEmitter;
  late NameManager nameManager;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
    scopedEmitter = DartEmitter(
      useNullSafetySyntax: true,
      allocator: CorePrefixedAllocator(),
    );
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  String emit(BuiltExpression built) =>
      built.expression.accept(emitter).toString();

  String scopedEmit(BuiltExpression built) =>
      built.expression.accept(scopedEmitter).toString();

  group('buildToJsonValueExpression', () {
    test('for String property', () {
      final property = Property(
        name: 'testName',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('testName'),
            property,
            nameManager: nameManager,
          ),
        ),
        'testName',
      );
    });

    test('for nullable String property', () {
      final property = Property(
        name: 'testName',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('testName'),
            property,
            nameManager: nameManager,
          ),
        ),
        'testName',
      );
    });

    test('for Integer property', () {
      final property = Property(
        name: 'testAge',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('testAge'),
            property,
            nameManager: nameManager,
          ),
        ),
        'testAge',
      );
    });

    test('for DateTime property', () {
      final property = Property(
        name: 'startTime',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('startTime'),
            property,
            nameManager: nameManager,
          ),
        ),
        'startTime.toTimeZonedIso8601String()',
      );
    });

    test('for nullable Date property', () {
      final property = Property(
        name: 'dueDate',
        model: DateModel(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('dueDate'),
            property,
            nameManager: nameManager,
          ),
        ),
        'dueDate?.toJson()',
      );
    });

    test('for Decimal property', () {
      final property = Property(
        name: 'price',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('price'),
            property,
            nameManager: nameManager,
          ),
        ),
        'price.toPlainString()',
      );
    });

    test('for nullable Decimal property', () {
      final property = Property(
        name: 'discountPrice',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('discountPrice'),
            property,
            nameManager: nameManager,
          ),
        ),
        'discountPrice?.toPlainString()',
      );
    });

    test('for Binary property', () {
      final property = Property(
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
      );
      // Binary data: toBytes() then decode to String for JSON.
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('thumbnail'),
            property,
            nameManager: nameManager,
          ),
        ),
        'thumbnail.toBytes().decodeToString()',
      );
    });

    test('for nullable Binary property', () {
      final property = Property(
        name: 'data',
        model: BinaryModel(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('data'),
            property,
            nameManager: nameManager,
          ),
        ),
        'data?.toBytes().decodeToString()',
      );
    });

    test('for Base64 property', () {
      final property = Property(
        name: 'thumbnail',
        model: Base64Model(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      // Base64 data: toBytes() then encode to base64 string for JSON.
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('thumbnail'),
            property,
            nameManager: nameManager,
          ),
        ),
        'thumbnail.toBytes().encodeToBase64String()',
      );
    });

    test('for nullable Base64 property', () {
      final property = Property(
        name: 'data',
        model: Base64Model(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('data'),
            property,
            nameManager: nameManager,
          ),
        ),
        'data?.toBytes().encodeToBase64String()',
      );
    });

    test('for Enum property', () {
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
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('status'),
            property,
            nameManager: nameManager,
          ),
        ),
        'status.toJson()',
      );
    });

    test('for nullable Enum property', () {
      final enumModel = EnumModel<String>(
        isDeprecated: false,
        name: 'Priority',
        values: {
          const EnumEntry(value: 'high', nameOverride: null),
          const EnumEntry(value: 'low', nameOverride: null),
        },
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'priority',
        model: enumModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('priority'),
            property,
            nameManager: nameManager,
          ),
        ),
        'priority?.toJson()',
      );
    });

    test('for required property with nullable Enum type', () {
      final enumModel = EnumModel<String>(
        isDeprecated: false,
        name: 'Priority',
        values: {
          const EnumEntry(value: 'high', nameOverride: null),
          const EnumEntry(value: 'low', nameOverride: null),
        },
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'priority',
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
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('priority'),
            property,
            nameManager: nameManager,
          ),
        ),
        'priority?.toJson()',
      );
    });

    test('for required property with nullable ClassModel type', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Metadata',
        properties: const [],
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'metadata',
        model: classModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('metadata'),
            property,
            nameManager: nameManager,
          ),
        ),
        'metadata?.toJson()',
      );
    });

    test('for required property with nullable AllOfModel type', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'Combined',
        models: const [],
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final property = Property(
        name: 'combined',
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
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('combined'),
            property,
            nameManager: nameManager,
          ),
        ),
        'combined?.toJson()',
      );
    });

    test('for required property with nullable OneOfModel type', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: const [],
        discriminator: 'petType',
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final property = Property(
        name: 'pet',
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
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('pet'),
            property,
            nameManager: nameManager,
          ),
        ),
        'pet?.toJson()',
      );
    });

    test('for required property with nullable AnyOfModel type', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'Content',
        models: const [],
        discriminator: 'contentType',
        isNullable: true,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final property = Property(
        name: 'content',
        model: anyOfModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('content'),
            property,
            nameManager: nameManager,
          ),
        ),
        'content?.toJson()',
      );
    });

    test('for List<String> property', () {
      final property = Property(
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
      );
      // List<primitive> is handled directly
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
          ),
        ),
        'tags',
      );
    });

    test('for List<DateTime> property', () {
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('meetingTimes'),
            property,
            nameManager: nameManager,
          ),
        ),
        'meetingTimes.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('for List<Binary> property', () {
      final property = Property(
        name: 'images',
        model: ListModel(
          content: BinaryModel(context: context),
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
      );
      // List of binary needs each element's bytes decoded to string
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('images'),
            property,
            nameManager: nameManager,
          ),
        ),
        'images.map((e) => e.toBytes().decodeToString()).toList()',
      );
    });

    test('for List<Base64> property', () {
      final property = Property(
        name: 'images',
        model: ListModel(
          content: Base64Model(context: context),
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
      );
      // List of base64 needs each element's bytes base64-encoded
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('images'),
            property,
            nameManager: nameManager,
          ),
        ),
        'images.map((e) => e.toBytes().encodeToBase64String()).toList()',
      );
    });

    test('for List<ClassModel> property', () {
      final addressModel = ClassModel(
        name: 'Address',
        isDeprecated: false,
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
      final property = Property(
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addresses'),
            property,
            nameManager: nameManager,
          ),
        ),
        'addresses.map((e) => e.toJson()).toList()',
      );
    });

    group('for list of nullable items', () {
      AliasModel nullableItem(Model model) => AliasModel(
        model: model,
        context: context,
        isNullable: true,
        defaultValue: null,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      String encode(Model itemModel) => emit(
        buildToJsonPropertyExpression(
          refer('items'),
          Property(
            name: 'items',
            model: ListModel(
              content: nullableItem(itemModel),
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
          nameManager: nameManager,
        ),
      );

      test('string items pass through preserving null elements', () {
        expect(encode(StringModel(context: context)), 'items');
      });

      test('date-time items null-safe encode each element', () {
        expect(
          encode(DateTimeModel(context: context)),
          'items.map((e) => e?.toTimeZonedIso8601String()).toList()',
        );
      });

      test('int items pass through preserving null elements', () {
        expect(encode(IntegerModel(context: context)), 'items');
      });

      test('enum items null-safe encode each element', () {
        final enumModel = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(encode(enumModel), 'items.map((e) => e?.toJson()).toList()');
      });

      test('base64 items null-safe encode each element', () {
        expect(
          encode(Base64Model(context: context)),
          'items.map((e) => e?.toBytes().encodeToBase64String()).toList()',
        );
      });

      test('class items null-safe encode each element', () {
        final classModel = ClassModel(
          name: 'Address',
          isDeprecated: false,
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
        expect(encode(classModel), 'items.map((e) => e?.toJson()).toList()');
      });
    });

    test('for nullable List<DecimalModel> property', () {
      final property = Property(
        name: 'lineItems',
        model: ListModel(
          content: DecimalModel(context: context),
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('lineItems'),
            property,
            nameManager: nameManager,
          ),
        ),
        'lineItems?.map((e) => e.toPlainString()).toList()',
      );
    });

    test('for AliasModel property (String)', () {
      final aliasModel = AliasModel(
        name: 'UserID',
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
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('id'),
            property,
            nameManager: nameManager,
          ),
        ),
        'id',
      );
    });

    test('for AliasModel property (DateTime)', () {
      final aliasModel = AliasModel(
        name: 'Timestamp',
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
      final property = Property(
        name: 'createdAt',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('createdAt'),
            property,
            nameManager: nameManager,
          ),
        ),
        'createdAt.toTimeZonedIso8601String()',
      );
    });

    test('for nullable AliasModel property (DateTime)', () {
      final aliasModel = AliasModel(
        name: 'Timestamp',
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
      final property = Property(
        name: 'updatedAt',
        model: aliasModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('updatedAt'),
            property,
            nameManager: nameManager,
          ),
        ),
        'updatedAt?.toTimeZonedIso8601String()',
      );
    });

    test('for AliasModel property (Class)', () {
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
      final aliasModel = AliasModel(
        name: 'PrimaryAddress',
        model: addressModel,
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
      final property = Property(
        name: 'address',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('address'),
            property,
            nameManager: nameManager,
          ),
        ),
        'address.toJson()',
      );
    });

    test('for nullable AliasModel property (Class)', () {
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
      final aliasModel = AliasModel(
        name: 'PrimaryAddress',
        model: addressModel,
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
      final property = Property(
        name: 'address',
        model: aliasModel,
        isRequired: false, // optional
        isNullable: true, // nullable
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('address'),
            property,
            nameManager: nameManager,
          ),
        ),
        'address?.toJson()',
      );
    });

    test('for ClassModel property', () {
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
      final property = Property(
        name: 'homeAddress',
        model: addressModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('homeAddress'),
            property,
            nameManager: nameManager,
          ),
        ),
        'homeAddress.toJson()',
      );
    });

    test('for nullable ClassModel property', () {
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
      final property = Property(
        name: 'workAddress',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('workAddress'),
            property,
            nameManager: nameManager,
          ),
        ),
        'workAddress?.toJson()',
      );
    });

    test('for AllOfModel property', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'Combined',
        models: const [],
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
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('combinedData'),
            property,
            nameManager: nameManager,
          ),
        ),
        'combinedData.toJson()',
      );
    });

    test('for nullable AllOfModel property', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'Combined',
        models: const [],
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
      final property = Property(
        name: 'combinedData',
        model: allOfModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('combinedData'),
            property,
            nameManager: nameManager,
          ),
        ),
        'combinedData?.toJson()',
      );
    });

    test('for OneOfModel property', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: const [],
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
      final property = Property(
        name: 'pet',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('pet'),
            property,
            nameManager: nameManager,
          ),
        ),
        'pet.toJson()',
      );
    });

    test('for nullable OneOfModel property', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: const [],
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
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('pet'),
            property,
            nameManager: nameManager,
          ),
        ),
        'pet?.toJson()',
      );
    });

    test('for AnyOfModel property', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'Content',
        models: const [],
        discriminator: 'contentType',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final property = Property(
        name: 'content',
        model: anyOfModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('content'),
            property,
            nameManager: nameManager,
          ),
        ),
        'content.toJson()',
      );
    });
    test('for nullable AnyOfModel property', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'Content',
        models: const [],
        discriminator: 'contentType',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final property = Property(
        name: 'content',
        model: anyOfModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('content'),
            property,
            nameManager: nameManager,
          ),
        ),
        'content?.toJson()',
      );
    });

    test('for required property with nullable AliasModel type (Class)', () {
      final classModel = ClassModel(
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
      final aliasModel = AliasModel(
        name: 'PrimaryAddress',
        model: classModel,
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
      final property = Property(
        name: 'address',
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
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('address'),
            property,
            nameManager: nameManager,
          ),
        ),
        'address?.toJson()',
      );
    });

    test('for required property with nullable AliasModel type (DateTime)', () {
      final aliasModel = AliasModel(
        name: 'Timestamp',
        model: DateTimeModel(context: context),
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
      final property = Property(
        name: 'createdAt',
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
      );

      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('createdAt'),
            property,
            nameManager: nameManager,
          ),
        ),
        'createdAt?.toTimeZonedIso8601String()',
      );
    });

    test('for Alias to List<DateTime>', () {
      final aliasModel = AliasModel(
        name: 'TimestampList',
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
      final property = Property(
        name: 'meetingTimes',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('meetingTimes'),
            property,
            nameManager: nameManager,
          ),
        ),
        'meetingTimes.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('for nullable Alias to List<DateTime>', () {
      final aliasModel = AliasModel(
        name: 'TimestampList',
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
      final property = Property(
        name: 'meetingTimes',
        model: aliasModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('meetingTimes'),
            property,
            nameManager: nameManager,
          ),
        ),
        'meetingTimes?.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('for Alias to List<ClassModel>', () {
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
      final aliasModel = AliasModel(
        name: 'AddressList',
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
      final property = Property(
        name: 'addresses',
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addresses'),
            property,
            nameManager: nameManager,
          ),
        ),
        'addresses.map((e) => e.toJson()).toList()',
      );
    });

    test('for nullable Alias to List<ClassModel>', () {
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
      final aliasModel = AliasModel(
        name: 'AddressList',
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
      final property = Property(
        name: 'addresses',
        model: aliasModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addresses'),
            property,
            nameManager: nameManager,
          ),
        ),
        'addresses?.map((e) => e.toJson()).toList()',
      );
    });
  });

  group('buildToJsonPropertyExpression for MapModel', () {
    test('for Map<String, String> passes through without transformation', () {
      final mapModel = MapModel(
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
      final property = Property(
        name: 'metadata',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('metadata'),
            property,
            nameManager: nameManager,
          ),
        ),
        'metadata',
      );
    });

    test('for Map<String, int> passes through without transformation', () {
      final mapModel = MapModel(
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
      final property = Property(
        name: 'counts',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('counts'),
            property,
            nameManager: nameManager,
          ),
        ),
        'counts',
      );
    });

    test('for Map<String, ClassModel> transforms values via .map()', () {
      final classModel = ClassModel(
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
      final mapModel = MapModel(
        valueModel: classModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'addresses',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('addresses'),
          property,
          nameManager: nameManager,
        ),
      );
      expect(result, 'addresses.map((k, v, ) => MapEntry(k, v.toJson(), ))');
    });

    test('for nullable Map<String, ClassModel> uses null-safe map', () {
      final classModel = ClassModel(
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
      final mapModel = MapModel(
        valueModel: classModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'addresses',
        model: mapModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('addresses'),
          property,
          nameManager: nameManager,
        ),
      );
      expect(result, 'addresses?.map((k, v, ) => MapEntry(k, v.toJson(), ))');
    });

    test('for nullable MapModel uses null-safe map', () {
      final classModel = ClassModel(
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
      final mapModel = MapModel(
        valueModel: classModel,
        context: context,
        isNullable: true,
        examples: const [],
        name: null,
        nameOverride: null,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'addresses',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('addresses'),
          property,
          nameManager: nameManager,
        ),
      );
      expect(result, 'addresses?.map((k, v, ) => MapEntry(k, v.toJson(), ))');
    });

    test('for Map<String, DateTime> transforms values', () {
      final mapModel = MapModel(
        valueModel: DateTimeModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'timestamps',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('timestamps'),
          property,
          nameManager: nameManager,
        ),
      );
      expect(
        result,
        'timestamps.map((k, v, ) => '
        'MapEntry(k, v.toTimeZonedIso8601String(), ))',
      );
    });

    test('for Map<String, EnumModel> transforms values', () {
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
      final mapModel = MapModel(
        valueModel: enumModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'statuses',
        model: mapModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('statuses'),
          property,
          nameManager: nameManager,
        ),
      );
      expect(result, 'statuses.map((k, v, ) => MapEntry(k, v.toJson(), ))');
    });

    test('for Map<String, ClassModel> with forceNonNullReceiver uses !', () {
      final classModel = ClassModel(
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
      final mapModel = MapModel(
        valueModel: classModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'addresses',
        model: mapModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final result = emit(
        buildToJsonPropertyExpression(
          refer('addresses'),
          property,
          nameManager: nameManager,
          forceNonNullReceiver: true,
        ),
      );
      expect(result, 'addresses!.map((k, v, ) => MapEntry(k, v.toJson(), ))');
    });
  });

  group('buildToJsonPathParameterExpression', () {
    test('for String parameter', () {
      final parameter = PathParameterObject(
        name: 'testName',
        rawName: 'testName',
        description: 'Test name parameter',
        model: StringModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonPathParameterExpression(
            'testName',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'testName',
      );
    });

    test('for Integer parameter', () {
      final parameter = PathParameterObject(
        name: 'testAge',
        rawName: 'testAge',
        description: 'Test age parameter',
        model: IntegerModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonPathParameterExpression(
            'testAge',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'testAge',
      );
    });

    test('for DateTime parameter', () {
      final parameter = PathParameterObject(
        name: 'startTime',
        rawName: 'startTime',
        description: 'Test start time parameter',
        model: DateTimeModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonPathParameterExpression(
            'startTime',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'startTime.toTimeZonedIso8601String()',
      );
    });

    test('for Enum parameter', () {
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
      final parameter = PathParameterObject(
        name: 'status',
        rawName: 'status',
        description: 'Test status parameter',
        model: enumModel,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonPathParameterExpression(
            'status',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'status.toJson()',
      );
    });
  });

  group('buildToJsonQueryParameterExpression', () {
    test('for String parameter', () {
      final parameter = QueryParameterObject(
        name: 'testName',
        rawName: 'testName',
        description: 'Test name parameter',
        model: StringModel(context: context),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonQueryParameterExpression(
            'testName',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'testName',
      );
    });

    test('for Integer parameter', () {
      final parameter = QueryParameterObject(
        name: 'testAge',
        rawName: 'testAge',
        description: 'Test age parameter',
        model: IntegerModel(context: context),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonQueryParameterExpression(
            'testAge',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'testAge',
      );
    });

    test('for DateTime parameter', () {
      final parameter = QueryParameterObject(
        name: 'startTime',
        rawName: 'startTime',
        description: 'Test start time parameter',
        model: DateTimeModel(context: context),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonQueryParameterExpression(
            'startTime',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'startTime.toTimeZonedIso8601String()',
      );
    });

    test('for Enum parameter', () {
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
      final parameter = QueryParameterObject(
        name: 'status',
        rawName: 'status',
        description: 'Test status parameter',
        model: enumModel,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToJsonQueryParameterExpression(
            'status',
            parameter,
            nameManager: nameManager,
          ),
        ),
        'status.toJson()',
      );
    });
  });

  group('buildToJsonPropertyExpression for NeverModel', () {
    test('for NeverModel property throws EncodingException', () {
      final property = Property(
        name: 'forbidden',
        model: NeverModel(context: context, isNullable: false),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbidden'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });

    test('for nullable NeverModel property encodes null before throwing', () {
      final property = Property(
        name: 'forbidden',
        model: NeverModel(context: context, isNullable: false),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbidden'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''forbidden == null ? null : throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });

    test('for NeverModel property with nullable model encodes null '
        'before throwing', () {
      final property = Property(
        name: 'forbidden',
        model: NeverModel(context: context, isNullable: true),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbidden'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''forbidden == null ? null : throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });

    test('for List of NeverModel property throws EncodingException', () {
      final listModel = ListModel(
        content: NeverModel(context: context, isNullable: false),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'forbiddenList',
        model: listModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbiddenList'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''forbiddenList.map((e) => throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')).toList()''',
      );
    });

    test('for List of nullable NeverModel property encodes null elements', () {
      final listModel = ListModel(
        content: NeverModel(context: context, isNullable: true),
        isContentNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final property = Property(
        name: 'forbiddenList',
        model: listModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbiddenList'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''forbiddenList.map((e) => e == null ? null : throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')).toList()''',
      );
    });

    test('for AliasModel wrapping NeverModel throws EncodingException', () {
      final aliasModel = AliasModel(
        name: 'ForbiddenAlias',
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
      final property = Property(
        name: 'forbiddenAlias',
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
      );
      expect(
        scopedEmit(
          buildToJsonPropertyExpression(
            refer('forbiddenAlias'),
            property,
            nameManager: nameManager,
          ),
        ),
        '''throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });
  });

  group('buildToJsonPathParameterExpression for NeverModel', () {
    test('for NeverModel path parameter throws EncodingException', () {
      final parameter = PathParameterObject(
        name: 'forbidden',
        rawName: 'forbidden',
        description: 'Test path parameter',
        model: NeverModel(context: context, isNullable: false),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        context: context,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        scopedEmit(
          buildToJsonPathParameterExpression(
            'forbidden',
            parameter,
            nameManager: nameManager,
          ),
        ),
        '''throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });
  });

  group('buildToJsonQueryParameterExpression for NeverModel', () {
    test('for NeverModel query parameter throws EncodingException', () {
      final parameter = QueryParameterObject(
        name: 'forbidden',
        rawName: 'forbidden',
        description: 'Test query parameter',
        model: NeverModel(context: context, isNullable: false),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        scopedEmit(
          buildToJsonQueryParameterExpression(
            'forbidden',
            parameter,
            nameManager: nameManager,
          ),
        ),
        '''throw  _i1.EncodingException('Cannot encode NeverModel - this type does not permit any value.')''',
      );
    });
  });

  group('buildToJsonPropertyExpression for BinaryModel with forceNonNull', () {
    test('generates force non-null toBytes for Binary property', () {
      final property = Property(
        name: 'avatar',
        model: BinaryModel(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('avatar'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
          ),
        ),
        'avatar!.toBytes().decodeToString()',
      );
    });
  });

  group('buildToJsonPropertyExpression for Base64Model with forceNonNull', () {
    test('generates force non-null toBytes for Base64 property', () {
      final property = Property(
        name: 'avatar',
        model: Base64Model(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('avatar'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
          ),
        ),
        'avatar!.toBytes().encodeToBase64String()',
      );
    });
  });

  group('buildToJsonPropertyExpression for AnyModel', () {
    test('generates encodeAnyToJson call for AnyModel property', () {
      final property = Property(
        name: 'data',
        model: AnyModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('data'),
            property,
            nameManager: nameManager,
          ),
        ),
        'encodeAnyToJson(data)',
      );
    });

    test('generates encodeAnyToJson call for nullable AnyModel property', () {
      final property = Property(
        name: 'data',
        model: AnyModel(context: context),
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('data'),
            property,
            nameManager: nameManager,
          ),
        ),
        'encodeAnyToJson(data)',
      );
    });
  });

  group('buildToJsonPropertyExpression for Any collections', () {
    test('list of Any maps elements through encodeAnyToJson', () {
      final property = Property(
        name: 'items',
        model: ListModel(
          content: AnyModel(context: context),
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('items'),
            property,
            nameManager: nameManager,
          ),
        ),
        'items.map((e) => encodeAnyToJson(e)).toList()',
      );
    });

    test('nullable list of Any maps elements through encodeAnyToJson', () {
      final property = Property(
        name: 'items',
        model: ListModel(
          content: AnyModel(context: context),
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('items'),
            property,
            nameManager: nameManager,
          ),
        ),
        'items?.map((e) => encodeAnyToJson(e)).toList()',
      );
    });

    test('map of Any maps values through encodeAnyToJson', () {
      final property = Property(
        name: 'lookup',
        model: MapModel(
          valueModel: AnyModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('lookup'),
            property,
            nameManager: nameManager,
          ),
        ),
        'lookup.map((k, v, ) => MapEntry(k, encodeAnyToJson(v), ))',
      );
    });
  });

  group('with useImmutableCollections', () {
    test('simple list produces .unlock', () {
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'tags.unlock',
      );
    });

    test('nullable simple list produces ?.unlock', () {
      final property = Property(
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
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'tags?.unlock',
      );
    });

    test('list with complex content produces .unlock.map(...).toList()', () {
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('meetingTimes'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'meetingTimes.unlock.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('simple map produces .unlock', () {
      final property = Property(
        name: 'metadata',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('metadata'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'metadata.unlock',
      );
    });

    test('nullable simple map produces ?.unlock', () {
      final property = Property(
        name: 'metadata',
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
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('metadata'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'metadata?.unlock',
      );
    });

    test('map with complex content produces .unlock.map(...)', () {
      final classModel = ClassModel(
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
      final property = Property(
        name: 'addresses',
        model: MapModel(
          valueModel: classModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addresses'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'addresses.unlock.map((k, v, ) => MapEntry(k, v.toJson(), ))',
      );
    });

    test('nested list produces inner .unlock via transformation', () {
      final innerList = ListModel(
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
      final property = Property(
        name: 'matrix',
        model: ListModel(
          content: innerList,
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('matrix'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'matrix.unlock.map((e) => e.unlock).toList()',
      );
    });

    test('disabled by default does not add .unlock', () {
      final property = Property(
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
          ),
        ),
        'tags',
      );
    });

    test('forceNonNullReceiver simple list produces !.unlock', () {
      final property = Property(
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
        isWriteOnly: true,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
            useImmutableCollections: true,
          ),
        ),
        'tags!.unlock',
      );
    });

    test('forceNonNullReceiver list with complex content '
        'produces !.unlock.map(...).toList()', () {
      final property = Property(
        name: 'times',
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
        isWriteOnly: true,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('times'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
            useImmutableCollections: true,
          ),
        ),
        'times!.unlock.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('nullable list with complex content produces ?.unlock.map', () {
      final property = Property(
        name: 'times',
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
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('times'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'times?.unlock.map((e) => e.toTimeZonedIso8601String()).toList()',
      );
    });

    test('forceNonNullReceiver simple map produces !.unlock', () {
      final property = Property(
        name: 'meta',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        isWriteOnly: true,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('meta'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
            useImmutableCollections: true,
          ),
        ),
        'meta!.unlock',
      );
    });

    test('forceNonNullReceiver map with complex content '
        'produces !.unlock.map(...)', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Addr',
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
      final property = Property(
        name: 'addrs',
        model: MapModel(
          valueModel: classModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        isWriteOnly: true,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addrs'),
            property,
            nameManager: nameManager,
            forceNonNullReceiver: true,
            useImmutableCollections: true,
          ),
        ),
        'addrs!.unlock.map((k, v, ) => MapEntry(k, v.toJson(), ))',
      );
    });

    test('nullable map with complex content produces ?.unlock.map', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'Addr',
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
      final property = Property(
        name: 'addrs',
        model: MapModel(
          valueModel: classModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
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
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('addrs'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'addrs?.unlock.map((k, v, ) => MapEntry(k, v.toJson(), ))',
      );
    });

    test('alias wrapping list uses immutable transformation', () {
      final alias = AliasModel(
        name: 'TagList',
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
      final property = Property(
        name: 'tags',
        model: alias,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      expect(
        emit(
          buildToJsonPropertyExpression(
            refer('tags'),
            property,
            nameManager: nameManager,
            useImmutableCollections: true,
          ),
        ),
        'tags.unlock',
      );
    });
  });
}
