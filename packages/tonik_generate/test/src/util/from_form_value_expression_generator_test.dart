import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';

void main() {
  group('buildFromFormValueExpression', () {
    late NameManager nameManager;
    late Context context;
    late DartEmitter scopedEmitter;

    setUp(() {
      nameManager = NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      );
      context = Context.initial();
      scopedEmitter = DartEmitter(
        useNullSafetySyntax: true,
        allocator: CorePrefixedAllocator(),
      );
    });

    group('primitive types', () {
      test('generates correct expression for StringModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['name']"),
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'name',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "values['name'].decodeFormString(context: r'TestClass.name')",
        );
      });

      test('generates correct expression for nullable StringModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['name']"),
          model: StringModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'name',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['name'].decodeFormNullableString("
            "context: r'TestClass.name')",
          ),
        );
      });

      test('generates correct expression for IntegerModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['count']"),
          model: IntegerModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'count',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "values['count'].decodeFormInt(context: r'TestClass.count')",
        );
      });

      test('generates correct expression for nullable IntegerModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['count']"),
          model: IntegerModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'count',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['count'].decodeFormNullableInt("
            "context: r'TestClass.count')",
          ),
        );
      });

      test('generates correct expression for DoubleModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['price']"),
          model: DoubleModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'price',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['price'].decodeFormDouble(context: r'TestClass.price')",
          ),
        );
      });

      test('generates correct expression for nullable DoubleModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['price']"),
          model: DoubleModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'price',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['price'].decodeFormNullableDouble("
            "context: r'TestClass.price')",
          ),
        );
      });

      test('generates correct expression for NumberModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['value']"),
          model: NumberModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'value',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['value'].decodeFormDouble(context: r'TestClass.value')",
          ),
        );
      });

      test('generates correct expression for BooleanModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['active']"),
          model: BooleanModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'active',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['active'].decodeFormBool(context: r'TestClass.active')",
          ),
        );
      });

      test('generates correct expression for nullable BooleanModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['active']"),
          model: BooleanModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'active',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['active'].decodeFormNullableBool("
            "context: r'TestClass.active')",
          ),
        );
      });

      test('generates correct expression for DateTimeModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['timestamp']"),
          model: DateTimeModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'timestamp',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['timestamp'].decodeFormDateTime("
            "context: r'TestClass.timestamp')",
          ),
        );
      });

      test('generates correct expression for nullable DateTimeModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['timestamp']"),
          model: DateTimeModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'timestamp',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['timestamp'].decodeFormNullableDateTime("
            "context: r'TestClass.timestamp')",
          ),
        );
      });

      test('generates correct expression for DateModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['date']"),
          model: DateModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'date',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals("values['date'].decodeFormDate(context: r'TestClass.date')"),
        );
      });

      test('generates correct expression for nullable DateModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['date']"),
          model: DateModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'date',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['date'].decodeFormNullableDate(context: r'TestClass.date')",
          ),
        );
      });

      test('generates correct expression for DecimalModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['amount']"),
          model: DecimalModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'amount',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['amount'].decodeFormBigDecimal("
            "context: r'TestClass.amount')",
          ),
        );
      });

      test('generates correct expression for nullable DecimalModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['amount']"),
          model: DecimalModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'amount',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['amount'].decodeFormNullableBigDecimal("
            "context: r'TestClass.amount')",
          ),
        );
      });

      test('generates correct expression for UriModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['url']"),
          model: UriModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'url',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals("values['url'].decodeFormUri(context: r'TestClass.url')"),
        );
      });

      test('generates correct expression for nullable UriModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['url']"),
          model: UriModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'url',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['url'].decodeFormNullableUri("
            "context: r'TestClass.url')",
          ),
        );
      });
    });

    group('AnyModel', () {
      test('percent-decodes required value through the form decoder', () {
        final expression = buildFromFormValueExpression(
          refer("values['note']"),
          model: AnyModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'note',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "values['note'].decodeFormString(context: r'TestClass.note')",
        );
      });

      test('percent-decodes optional value through the form decoder', () {
        final expression = buildFromFormValueExpression(
          refer("values['note']"),
          model: AnyModel(context: context),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'note',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['note'].decodeFormNullableString("
            "context: r'TestClass.note')",
          ),
        );
      });
    });

    group('context handling', () {
      test('handles context with class only', () {
        final expression = buildFromFormValueExpression(
          refer("values['name']"),
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(code, "values['name'].decodeFormString(context: r'TestClass')");
      });

      test('handles context with property only', () {
        final expression = buildFromFormValueExpression(
          refer("values['name']"),
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextProperty: 'name',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals("values['name'].decodeFormString(context: r'name')"),
        );
      });

      test('handles no context', () {
        final expression = buildFromFormValueExpression(
          refer("values['name']"),
          model: StringModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(code, "values['name'].decodeFormString()");
      });
    });

    group('complex types', () {
      test('percent-decodes AnyModel list items as strings', () {
        final expression = buildFromFormValueExpression(
          refer('value'),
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
          nameManager: nameManager,
        );

        expect(
          expression.accept(DartEmitter()).toString(),
          'value.decodeFormNullableStringList()',
        );
      });

      test('generates expression for ListModel with String content', () {
        final expression = buildFromFormValueExpression(
          refer("values['items']"),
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
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'items',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['items'].decodeFormStringList(context: r'TestClass.items')",
          ),
        );
      });

      test('generates expression for ListModel with int content', () {
        final expression = buildFromFormValueExpression(
          refer("values['numbers']"),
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
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'numbers',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            '''values['numbers'].decodeSimpleStringList(context: r'TestClass.numbers').map((e) => e.decodeFormInt(context: r'TestClass.numbers')).toList()''',
          ),
        );
      });

      test('generates expression for ClassModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['nested']"),
          model: ClassModel(
            isDeprecated: false,
            name: 'NestedClass',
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
          nameManager: nameManager,
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(code, "NestedClass.fromForm(values['nested'], explode: true, )");
      });

      test('generates expression for EnumModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['status']"),
          model: EnumModel<String>(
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
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(code, "Status.fromForm(values['status'], explode: true, )");
      });
    });

    group('AliasModel handling', () {
      test('unwraps AliasModel to underlying primitive', () {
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

        final expression = buildFromFormValueExpression(
          refer("values['userId']"),
          model: aliasModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'userId',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['userId'].decodeFormString("
            "context: r'TestClass.userId')",
          ),
        );
      });

      test('unwraps AliasModel wrapping ListModel', () {
        final aliasModel = AliasModel(
          name: 'UserList',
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

        final expression = buildFromFormValueExpression(
          refer("values['users']"),
          model: aliasModel,
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'users',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          equals(
            "values['users'].decodeFormStringList(context: r'TestClass.users')",
          ),
        );
      });
    });

    group('BinaryModel', () {
      test('splits binary alias list items without percent-decoding', () {
        final expression = buildFromFormValueExpression(
          refer('value'),
          model: ListModel(
            content: AliasModel(
              name: 'BinaryData',
              model: BinaryModel(context: context),
              context: context,
              examples: const [],
              defaultValue: null,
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
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isRequired: true,
          nameManager: nameManager,
        );

        expect(
          expression.accept(DartEmitter()).toString(),
          'value.decodeSimpleStringList().map((e) => '
          'TonikFileBytes(e.decodeFormBinary())).toList()',
        );
      });

      test('generates TonikFileBytes wrapping for required BinaryModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['file']"),
          model: BinaryModel(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'file',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "TonikFileBytes(values['file'].decodeFormBinary("
          "context: r'TestClass.file'))",
        );
      });

      test(
        'generates null-checked TonikFileBytes for optional BinaryModel',
        () {
          final expression = buildFromFormValueExpression(
            refer("values['file']"),
            model: BinaryModel(context: context),
            isRequired: false,
            nameManager: nameManager,
            package: 'test_package',
            contextClass: 'TestClass',
            contextProperty: 'file',
          );

          final code = expression.accept(DartEmitter()).toString();
          expect(
            code,
            // Strings split at function call boundary; no space possible.
            // ignore: missing_whitespace_between_adjacent_strings
            "values['file'] == null ? null : TonikFileBytes("
            "values['file'].decodeFormBinary(context: r'TestClass.file'))",
          );
        },
      );

      test(
        'generates TonikFileBytes mapping for required List<BinaryModel>',
        () {
          final expression = buildFromFormValueExpression(
            refer("values['files']"),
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
            nameManager: nameManager,
            package: 'test_package',
            contextClass: 'TestClass',
            contextProperty: 'files',
          );

          final code = expression.accept(DartEmitter()).toString();
          expect(
            code,
            "values['files'].decodeSimpleStringList("
            "context: r'TestClass.files').map((e) => "
            'TonikFileBytes(e.decodeFormBinary('
            "context: r'TestClass.files'))).toList()",
          );
        },
      );

      test('generates nullable TonikFileBytes mapping for optional '
          'List<BinaryModel>', () {
        final expression = buildFromFormValueExpression(
          refer("values['files']"),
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
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'files',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "values['files'].decodeSimpleNullableStringList("
          "context: r'TestClass.files')?.map((e) => "
          'TonikFileBytes(e.decodeFormBinary('
          "context: r'TestClass.files'))).toList()",
        );
      });
    });

    group('Base64Model', () {
      test('generates TonikFileBytes wrapping for required Base64Model', () {
        final expression = buildFromFormValueExpression(
          refer("values['file']"),
          model: Base64Model(context: context),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'file',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "TonikFileBytes(values['file'].decodeFormBase64("
          "context: r'TestClass.file'))",
        );
      });

      test(
        'generates null-checked TonikFileBytes for optional Base64Model',
        () {
          final expression = buildFromFormValueExpression(
            refer("values['file']"),
            model: Base64Model(context: context),
            isRequired: false,
            nameManager: nameManager,
            package: 'test_package',
            contextClass: 'TestClass',
            contextProperty: 'file',
          );

          final code = expression.accept(DartEmitter()).toString();
          expect(
            code,
            // Strings split at function call boundary; no space possible.
            // ignore: missing_whitespace_between_adjacent_strings
            "values['file'] == null ? null : TonikFileBytes("
            "values['file'].decodeFormBase64(context: r'TestClass.file'))",
          );
        },
      );

      test(
        'generates TonikFileBytes mapping for required List<Base64Model>',
        () {
          final expression = buildFromFormValueExpression(
            refer("values['files']"),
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
            nameManager: nameManager,
            package: 'test_package',
            contextClass: 'TestClass',
            contextProperty: 'files',
          );

          final code = expression.accept(DartEmitter()).toString();
          expect(
            code,
            "values['files'].decodeSimpleStringList("
            "context: r'TestClass.files').map((e) => "
            'TonikFileBytes(e.decodeFormBase64('
            "context: r'TestClass.files'))).toList()",
          );
        },
      );

      test('generates nullable TonikFileBytes mapping for optional '
          'List<Base64Model>', () {
        final expression = buildFromFormValueExpression(
          refer("values['files']"),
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
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'files',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          "values['files'].decodeSimpleNullableStringList("
          "context: r'TestClass.files')?.map((e) => "
          'TonikFileBytes(e.decodeFormBase64('
          "context: r'TestClass.files'))).toList()",
        );
      });
    });

    group('NeverModel', () {
      test('generates throw for required NeverModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['neverField']"),
          model: NeverModel(context: context, isNullable: false),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'neverField',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          """throw  FormDecodingException('Cannot decode NeverModel - this type does not permit any value.')""",
        );
      });

      test('generates null check before throw for optional NeverModel', () {
        final expression = buildFromFormValueExpression(
          refer("values['neverField']"),
          model: NeverModel(context: context, isNullable: false),
          isRequired: false,
          nameManager: nameManager,
          package: 'test_package',
          contextClass: 'TestClass',
          contextProperty: 'neverField',
        );

        final code = expression.accept(DartEmitter()).toString();

        expect(
          code,
          """values['neverField'] == null ? null : throw  FormDecodingException('Cannot decode NeverModel - this type does not permit any value.')""",
        );
      });
    });

    group('List of NeverModel', () {
      test('decodes required non-nullable list before rejecting elements', () {
        final expression = buildFromFormValueExpression(
          refer('formString'),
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
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          """formString.decodeFormStringList().map((e) => throw  FormDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });

      test('decodes required nullable list before rejecting elements', () {
        final expression = buildFromFormValueExpression(
          refer('formString'),
          model: ListModel(
            content: NeverModel(context: context, isNullable: false),
            isNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          """formString.decodeFormStringList().map((e) => throw  FormDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });

      test('decodes optional non-nullable list before rejecting elements', () {
        final expression = buildFromFormValueExpression(
          refer('formString'),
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
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          """formString.decodeFormNullableStringList()?.map((e) => throw  FormDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });

      test('preserves nullability when content is an AliasModel resolving to '
          'NeverModel', () {
        final expression = buildFromFormValueExpression(
          refer('formString'),
          model: ListModel(
            content: AliasModel(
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
            ),
            isNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        final code = expression.accept(DartEmitter()).toString();
        expect(
          code,
          """formString.decodeFormStringList().map((e) => throw  FormDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()""",
        );
      });
    });

    group('unsupported model types generate runtime throws', () {
      test('ClassModel in list generates runtime throw', () {
        final expression = buildFromFormValueExpression(
          refer("values['field']"),
          model: ListModel(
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
          ),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        expect(
          expression.accept(scopedEmitter).toString(),
          '''throw  _i1.FormDecodingException('ClassModel is not supported in lists for form decoding.')''',
        );
      });

      test('nested ListModel generates runtime throw', () {
        final expression = buildFromFormValueExpression(
          refer("values['field']"),
          model: ListModel(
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
          ),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        expect(
          expression.accept(scopedEmitter).toString(),
          '''throw  _i1.FormDecodingException('Nested lists are not supported in form decoding.')''',
        );
      });

      test('generates runtime throw for List with MapModel content', () {
        final expression = buildFromFormValueExpression(
          refer("values['field']"),
          model: ListModel(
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
          ),
          isRequired: true,
          nameManager: nameManager,
          package: 'test_package',
        );

        expect(
          expression.accept(scopedEmitter).toString(),
          '''throw  _i1.FormDecodingException('Unsupported model type for form decoding.')''',
        );
      });
    });
  });

  group('formDecodingPureThrowMessage', () {
    late Context context;

    setUp(() {
      context = Context.initial();
    });

    ClassModel classModel() => ClassModel(
      name: 'TestClass',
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

    MapModel mapModel() => MapModel(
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

    test('returns message for MapModel', () {
      expect(
        formDecodingPureThrowMessage(mapModel()),
        'Map types cannot be form-decoded.',
      );
    });

    test('returns message for AliasModel resolving to MapModel', () {
      expect(
        formDecodingPureThrowMessage(
          AliasModel(
            name: 'MapAlias',
            model: mapModel(),
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
        'Map types cannot be form-decoded.',
      );
    });

    test('returns message for NeverModel', () {
      expect(
        formDecodingPureThrowMessage(
          NeverModel(context: context, isNullable: false),
        ),
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    });

    test('returns message for List of ClassModel', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
            content: classModel(),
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
        'ClassModel is not supported in lists for form decoding.',
      );
    });

    test('returns message for List of AliasModel resolving to ClassModel', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
            content: AliasModel(
              name: 'ClassAlias',
              model: classModel(),
              context: context,
              examples: const [],
              defaultValue: null,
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
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
        'ClassModel is not supported in lists for form decoding.',
      );
    });

    test('returns message for nested List', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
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
          ),
        ),
        'Nested lists are not supported in form decoding.',
      );
    });

    test('returns message for List of MapModel', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
            content: mapModel(),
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
        'Unsupported model type for form decoding.',
      );
    });

    test('returns null for StringModel', () {
      expect(
        formDecodingPureThrowMessage(StringModel(context: context)),
        isNull,
      );
    });

    test('returns null for ClassModel', () {
      expect(formDecodingPureThrowMessage(classModel()), isNull);
    });

    test('returns null for List of NeverModel', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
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
        ),
        isNull,
      );
    });

    test('returns null for List of EnumModel', () {
      expect(
        formDecodingPureThrowMessage(
          ListModel(
            content: EnumModel<String>(
              name: 'Color',
              values: {
                const EnumEntry<String>(value: 'red', nameOverride: null),
                const EnumEntry<String>(value: 'green', nameOverride: null),
              },
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              context: context,
              nameOverride: null,
              description: null,
              defaultValue: null,
              fallbackValue: null,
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
        ),
        isNull,
      );
    });
  });
}
