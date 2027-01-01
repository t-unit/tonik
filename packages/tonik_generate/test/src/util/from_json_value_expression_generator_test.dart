import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';

void main() {
  late Context context;
  late NameManager nameManager;
  late DartEmitter emitter;
  late CorePrefixedAllocator scopedAllocator;
  late DartEmitter scopedEmitter;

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

  group('buildFromJsonValueExpression', () {
    test('generates for primitive types', () {
      expect(
        buildFromJsonValueExpression(
          'value',
          model: StringModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonString()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: IntegerModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonInt()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: NumberModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonNum()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: DoubleModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonDouble()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: DecimalModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonBigDecimal()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: BooleanModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonBool()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: DateTimeModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonDateTime()',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: BinaryModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'TonikFileBytes(value.decodeJsonBinary())',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: Base64Model(context: context),
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'TonikFileBytes(value.decodeJsonBase64())',
      );
    });

    test('generates for nullable primitive types', () {
      expect(
        buildFromJsonValueExpression(
          'value',
          model: BinaryModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
        ).accept(emitter).toString(),
        'value == null ? null : TonikFileBytes(value.decodeJsonBinary())',
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: Base64Model(context: context),
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
        ).accept(emitter).toString(),
        'value == null ? null : TonikFileBytes(value.decodeJsonBase64())',
      );
    });

    group('generates for alias types', () {
      test('generates for primitive alias', () {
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
          buildFromJsonValueExpression(
            'value',
            model: stringAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value.decodeJsonString()',
        );
      });

      test('generates for class alias', () {
        final userModel = ClassModel(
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
        final userAlias = AliasModel(
          context: context,
          name: 'UserReference',
          model: userModel,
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
          buildFromJsonValueExpression(
            'value',
            model: userAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'User.fromJson(value)',
        );
      });

      test('generates for list alias', () {
        final listModel = ListModel(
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
        final listAlias = AliasModel(
          context: context,
          name: 'StringList',
          model: listModel,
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
          buildFromJsonValueExpression(
            'value',
            model: listAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value.decodeJsonList<String>()',
        );
      });

      test('generates for nested alias', () {
        final userModel = ClassModel(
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
        final userAlias = AliasModel(
          context: context,
          name: 'UserReference',
          model: userModel,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final nestedAlias = AliasModel(
          context: context,
          name: 'NestedAlias',
          model: userAlias,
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
          buildFromJsonValueExpression(
            'value',
            model: nestedAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'User.fromJson(value)',
        );
      });

      test('generates for alias with list of classes', () {
        final userModel = ClassModel(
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
        final userListModel = ListModel(
          content: userModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final userListAlias = AliasModel(
          context: context,
          name: 'UserList',
          model: userListModel,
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
          buildFromJsonValueExpression(
            'value',
            model: userListAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          equals(
            'value.decodeJsonList<Object?>()'
            '.map(User.fromJson).toList()',
          ),
        );
      });

      test('generates for list of aliases', () {
        final userModel = ClassModel(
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
        final userAlias = AliasModel(
          context: context,
          name: 'UserReference',
          model: userModel,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final userAliasListModel = ListModel(
          content: userAlias,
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
          buildFromJsonValueExpression(
            'value',
            model: userAliasListModel,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          equals(
            'value.decodeJsonList<Object?>()'
            '.map(User.fromJson).toList()',
          ),
        );
      });
    });

    test('generates for enum types', () {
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
        buildFromJsonValueExpression(
          'value',
          model: enumModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'UserRole.fromJson(value)',
      );
    });

    test('generates for class types', () {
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
        buildFromJsonValueExpression(
          'value',
          model: classModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'User.fromJson(value)',
      );
    });

    test('generates for list of primitives', () {
      final listModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonList<String>()',
      );
      final boolListModel = ListModel(
        content: BooleanModel(context: context),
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
        buildFromJsonValueExpression(
          'value',
          model: boolListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonList<bool>()',
      );
      final dateListModel = ListModel(
        content: DateModel(context: context),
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
        buildFromJsonValueExpression(
          'value',
          model: dateListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => e.decodeJsonDate()).toList()',
        ),
      );
      final dateTimeListModel = ListModel(
        content: DateTimeModel(context: context),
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
        buildFromJsonValueExpression(
          'value',
          model: dateTimeListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => e.decodeJsonDateTime()).toList()',
        ),
      );
      final decimalListModel = ListModel(
        content: DecimalModel(context: context),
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
        buildFromJsonValueExpression(
          'value',
          model: decimalListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => e.decodeJsonBigDecimal()).toList()',
        ),
      );
      final binaryListModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: binaryListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => TonikFileBytes(e.decodeJsonBinary())).toList()',
        ),
      );
      final base64ListModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: base64ListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => TonikFileBytes(e.decodeJsonBase64())).toList()',
        ),
      );
    });

    test('generates for list of URIs', () {
      final uriListModel = ListModel(
        content: UriModel(context: context),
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
        buildFromJsonValueExpression(
          'value',
          model: uriListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<String>()'
          '.map((e) => e.decodeJsonUri()).toList()',
        ),
      );
    });

    group('list of nullable items', () {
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

      String decode(Model itemModel) => buildFromJsonValueExpression(
        'value',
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
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();

      test('string items decode to a nullable element list', () {
        expect(
          decode(StringModel(context: context)),
          'value.decodeJsonList<String?>()',
        );
      });

      test('bool items decode to a nullable element list', () {
        expect(
          decode(BooleanModel(context: context)),
          'value.decodeJsonList<bool?>()',
        );
      });

      test('int items decode to a nullable element list', () {
        expect(
          decode(IntegerModel(context: context)),
          'value.decodeJsonList<int?>()',
        );
      });

      test('double items decode to a nullable element list', () {
        expect(
          decode(DoubleModel(context: context)),
          'value.decodeJsonList<double?>()',
        );
      });

      test('num items decode to a nullable element list', () {
        expect(
          decode(NumberModel(context: context)),
          'value.decodeJsonList<num?>()',
        );
      });

      test('date items short-circuit null per element', () {
        expect(
          decode(DateModel(context: context)),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e?.decodeJsonDate()).toList()',
        );
      });

      test('date-time items short-circuit null per element', () {
        expect(
          decode(DateTimeModel(context: context)),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e?.decodeJsonDateTime()).toList()',
        );
      });

      test('decimal items short-circuit null per element', () {
        expect(
          decode(DecimalModel(context: context)),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e?.decodeJsonBigDecimal()).toList()',
        );
      });

      test('uri items short-circuit null per element', () {
        expect(
          decode(UriModel(context: context)),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e?.decodeJsonUri()).toList()',
        );
      });

      test('binary items short-circuit null per element', () {
        expect(
          decode(BinaryModel(context: context)),
          'value.decodeJsonList<Object?>().map((e) => '
          'e == null ? null : TonikFileBytes(e.decodeJsonBinary())).toList()',
        );
      });

      test('base64 items short-circuit null per element', () {
        expect(
          decode(Base64Model(context: context)),
          'value.decodeJsonList<Object?>().map((e) => '
          'e == null ? null : TonikFileBytes(e.decodeJsonBase64())).toList()',
        );
      });

      test('class items short-circuit null per element', () {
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
          decode(classModel),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e == null ? null : User.fromJson(e)).toList()',
        );
      });

      test('enum items short-circuit null per element', () {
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
          decode(enumModel),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e == null ? null : UserRole.fromJson(e)).toList()',
        );
      });

      test('composite items short-circuit null per element', () {
        final oneOfModel = OneOfModel(
          name: 'Pet',
          models: const [],
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        expect(
          decode(oneOfModel),
          'value.decodeJsonList<Object?>()'
          '.map((e) => e == null ? null : Pet.fromJson(e)).toList()',
        );
      });

      test('map items decode through the nullable map decoder', () {
        final addressModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'Address',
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
        final mapModel = MapModel(
          valueModel: addressModel,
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
          decode(mapModel),
          'value.decodeJsonList<Object?>().map((e) => '
          'e.decodeJsonNullableMap((v) => Address.fromJson(v))).toList()',
        );
      });
    });

    group('list of nullable lists', () {
      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;

      ListModel list(
        Model content, {
        bool isNullable = false,
        bool isContentNullable = false,
      }) => ListModel(
        content: content,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: isNullable,
        isContentNullable: isContentNullable,
        isReadOnly: false,
        isWriteOnly: false,
      );

      String decode(Model model, {bool useImmutableCollections = false}) {
        final method = Method(
          (b) => b
            ..name = 'decode'
            ..returns = refer('Object?', 'dart:core')
            ..requiredParameters.add(
              Parameter(
                (b) => b
                  ..name = 'value'
                  ..type = refer('Object?', 'dart:core'),
              ),
            )
            ..lambda = true
            ..body = buildFromJsonValueExpression(
              'value',
              model: model,
              nameManager: nameManager,
              package: 'my_package',
              contextClass: 'SeatingPlan',
              contextProperty: 'rows',
              useImmutableCollections: useImmutableCollections,
            ).expression.code,
        );
        final library = Library((b) => b.body.add(method));
        return format(library.accept(emitter).toString());
      }

      test('string lists decode through the nullable list decoder', () {
        const expected = '''
          Object? decode(Object? value) => value
              .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
              .map(
                (e) => e.decodeJsonNullableList<String>(
                  context: r'SeatingPlan.rows',
                ),
              )
              .toList();
        ''';
        expect(
          collapseWhitespace(
            decode(list(list(StringModel(context: context), isNullable: true))),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('string lists marked nullable by the outer list decode through the '
          'nullable list decoder', () {
        const expected = '''
          Object? decode(Object? value) => value
              .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
              .map(
                (e) => e.decodeJsonNullableList<String>(
                  context: r'SeatingPlan.rows',
                ),
              )
              .toList();
        ''';
        expect(
          collapseWhitespace(
            decode(
              list(
                list(StringModel(context: context)),
                isContentNullable: true,
              ),
            ),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('date lists decode through the nullable list decoder', () {
        const expected = '''
          Object? decode(Object? value) => value
              .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
              .map(
                (e) => e
                    .decodeJsonNullableList<String>(
                      context: r'SeatingPlan.rows',
                    )
                    ?.map((e) => e.decodeJsonDate(context: r'SeatingPlan.rows'))
                    .toList(),
              )
              .toList();
        ''';
        expect(
          collapseWhitespace(
            decode(list(list(DateModel(context: context), isNullable: true))),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('class lists decode through the nullable list decoder', () {
        final seatModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'Seat',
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
        const expected = '''
          Object? decode(Object? value) => value
              .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
              .map(
                (e) => e
                    .decodeJsonNullableList<Object?>(
                      context: r'SeatingPlan.rows',
                    )
                    ?.map(Seat.fromJson)
                    .toList(),
              )
              .toList();
        ''';
        expect(
          collapseWhitespace(decode(list(list(seatModel, isNullable: true)))),
          collapseWhitespace(format(expected)),
        );
      });

      test('nullable lists inside nullable lists decode through the nullable '
          'list decoder', () {
        const expected = '''
          Object? decode(Object? value) => value
              .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
              .map(
                (e) => e
                    .decodeJsonNullableList<Object?>(
                      context: r'SeatingPlan.rows',
                    )
                    ?.map(
                      (e) => e.decodeJsonNullableList<int>(
                        context: r'SeatingPlan.rows',
                      ),
                    )
                    .toList(),
              )
              .toList();
        ''';
        expect(
          collapseWhitespace(
            decode(
              list(
                list(
                  list(IntegerModel(context: context), isNullable: true),
                  isNullable: true,
                ),
              ),
            ),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('immutable string lists are wrapped only when not null', () {
        const expected = '''
          Object? decode(Object? value) => IList(
            value
                .decodeJsonList<Object?>(context: r'SeatingPlan.rows')
                .map(
                  (e) => e == null
                      ? null
                      : IList(
                          e.decodeJsonList<String>(
                            context: r'SeatingPlan.rows',
                          ),
                        ),
                )
                .toList(),
          );
        ''';
        expect(
          collapseWhitespace(
            decode(
              list(list(StringModel(context: context), isNullable: true)),
              useImmutableCollections: true,
            ),
          ),
          collapseWhitespace(format(expected)),
        );
      });
    });

    test('honors ListModel(isNullable: true) intrinsic nullability when the '
        'caller leaves isNullable at the default', () {
      final listModel = ListModel(
        content: StringModel(context: context),
        isNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonNullableList<String>()',
      );
    });

    test('generates for list of maps with typed values', () {
      final addressModel = ClassModel(
        isDeprecated: false,
        context: context,
        name: 'Address',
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
      final mapModel = MapModel(
        valueModel: addressModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final listModel = ListModel(
        content: mapModel,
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<Object?>()'
          '.map((e) => e.decodeJsonMap((v) => Address.fromJson(v))).toList()',
        ),
      );
    });

    test('generates for list of classes', () {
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<Object?>()'
          '.map(User.fromJson).toList()',
        ),
      );
    });

    test('generates for nested lists', () {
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
      final innerListModel = ListModel(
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
      final outerListModel = ListModel(
        content: innerListModel,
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
        buildFromJsonValueExpression(
          'value',
          model: outerListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          '''value.decodeJsonList<Object?>().map((e) => e.decodeJsonList<Object?>().map(User.fromJson).toList()).toList()''',
        ),
      );
    });

    test('generates for triple-nested lists', () {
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
      final innerListModel = ListModel(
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
      final middleListModel = ListModel(
        content: innerListModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final outerListModel = ListModel(
        content: middleListModel,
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
        buildFromJsonValueExpression(
          'value',
          model: outerListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          '''value.decodeJsonList<Object?>().map((e) => e.decodeJsonList<Object?>().map((e) => e.decodeJsonList<Object?>().map(User.fromJson).toList()).toList()).toList()''',
        ),
      );
    });

    test('generates for list of enums', () {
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
      final enumListModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: enumListModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        equals(
          'value.decodeJsonList<Object?>()'
          '.map(UserRole.fromJson).toList()',
        ),
      );
    });

    group('passes context parameter to decode methods when provided', () {
      test('passes context to StringModel', () {
        expect(
          buildFromJsonValueExpression(
            'value',
            model: StringModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            contextProperty: 'name',
          ).accept(emitter).toString(),
          "value.decodeJsonString(context: r'name')",
        );
      });

      test('passes context to IntegerModel', () {
        expect(
          buildFromJsonValueExpression(
            'value',
            model: IntegerModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            contextClass: 'Product',
          ).accept(emitter).toString(),
          "value.decodeJsonInt(context: r'Product')",
        );
      });

      test('passes context to List<IntegerModel>', () {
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
          buildFromJsonValueExpression(
            'value',
            model: intListModel,
            nameManager: nameManager,
            package: 'my_package',
            contextClass: 'Order',
            contextProperty: 'quantities',
          ).accept(emitter).toString(),
          "value.decodeJsonList<int>(context: r'Order.quantities')",
        );
      });

      test('passes context to nested List<List<IntegerModel>>', () {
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
        final nestedListModel = ListModel(
          content: intListModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final expression = buildFromJsonValueExpression(
          'value',
          model: nestedListModel,
          nameManager: nameManager,
          package: 'my_package',
          contextClass: 'Order',
          contextProperty: 'items',
        ).accept(emitter).toString();

        expect(
          expression,
          '''value.decodeJsonList<Object?>(context: r'Order.items').map((e) => e.decodeJsonList<int>(context: r'Order.items')).toList()''',
        );
      });
    });

    group('with scoped emitter', () {
      test('generates for scoped enum types', () {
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
          buildFromJsonValueExpression(
            'value',
            model: enumModel,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(scopedEmitter).toString(),
          '_i1.UserRole.fromJson(value)',
        );
      });

      test('generates for scoped list of enums', () {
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
        final enumListModel = ListModel(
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
          buildFromJsonValueExpression(
            'value',
            model: enumListModel,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(scopedEmitter).toString(),
          equals(
            'value.decodeJsonList<_i1.Object?>()'
            '.map(_i2.UserRole.fromJson).toList()',
          ),
        );
      });
    });

    group('nullable primitives', () {
      test('generates for nullable primitive types', () {
        expect(
          buildFromJsonValueExpression(
            'value',
            model: StringModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableString()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: IntegerModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableInt()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: NumberModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableNum()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: DoubleModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableDouble()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: DecimalModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableBigDecimal()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: BooleanModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableBool()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: DateTimeModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableDateTime()',
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: DateModel(context: context),
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value.decodeJsonNullableDate()',
        );
      });

      test('generates for nullable class types', () {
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
          buildFromJsonValueExpression(
            'value',
            model: classModel,
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value == null ? null : User.fromJson(value)',
        );
      });

      test('generates for nullable enum types', () {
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
          buildFromJsonValueExpression(
            'value',
            model: enumModel,
            nameManager: nameManager,
            package: 'my_package',
            isNullable: true,
          ).accept(emitter).toString(),
          'value == null ? null : UserRole.fromJson(value)',
        );
      });

      group('generates for nullable list types', () {
        test('generates for nullable list of primitives', () {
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
            buildFromJsonValueExpression(
              'value',
              model: stringListModel,
              nameManager: nameManager,
              package: 'my_package',
              isNullable: true,
            ).accept(emitter).toString(),
            'value.decodeJsonNullableList<String>()',
          );
        });

        test('generates for nullable list of classes', () {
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
          final classListModel = ListModel(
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
            buildFromJsonValueExpression(
              'value',
              model: classListModel,
              nameManager: nameManager,
              package: 'my_package',
              isNullable: true,
            ).accept(emitter).toString(),
            equals(
              'value.decodeJsonNullableList<Object?>()'
              '?.map(User.fromJson).toList()',
            ),
          );
        });

        test('generates for nullable list of BinaryModel', () {
          final binaryListModel = ListModel(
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
            buildFromJsonValueExpression(
              'value',
              model: binaryListModel,
              nameManager: nameManager,
              package: 'my_package',
              isNullable: true,
            ).accept(emitter).toString(),
            equals(
              'value.decodeJsonNullableList<String>()'
              '?.map((e) => TonikFileBytes(e.decodeJsonBinary())).toList()',
            ),
          );
        });

        test('generates for nullable list of Base64Model', () {
          final base64ListModel = ListModel(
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
            buildFromJsonValueExpression(
              'value',
              model: base64ListModel,
              nameManager: nameManager,
              package: 'my_package',
              isNullable: true,
            ).accept(emitter).toString(),
            equals(
              'value.decodeJsonNullableList<String>()'
              '?.map((e) => TonikFileBytes(e.decodeJsonBase64())).toList()',
            ),
          );
        });

        test('generates for nullable list of enums', () {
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
          final enumListModel = ListModel(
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
            buildFromJsonValueExpression(
              'value',
              model: enumListModel,
              nameManager: nameManager,
              package: 'my_package',
              isNullable: true,
            ).accept(emitter).toString(),
            equals(
              'value.decodeJsonNullableList<Object?>()'
              '?.map(UserRole.fromJson).toList()',
            ),
          );
        });
      });
    });

    group('respects model own nullability when isNullable is false', () {
      test('nullable AliasModel wrapping ClassModel produces null check', () {
        final classModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'License',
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
        final nullableAlias = AliasModel(
          context: context,
          name: 'NullableLicense',
          model: classModel,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: nullableAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value == null ? null : License.fromJson(value)',
        );
      });

      test('nested nullable AliasModel produces null check', () {
        final classModel = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'License',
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
        final innerAlias = AliasModel(
          context: context,
          name: 'InnerAlias',
          model: classModel,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final outerAlias = AliasModel(
          context: context,
          name: 'OuterAlias',
          model: innerAlias,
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
          buildFromJsonValueExpression(
            'value',
            model: outerAlias,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value == null ? null : License.fromJson(value)',
        );
      });

      test(
        'nullable AliasModel wrapping primitive produces nullable decode',
        () {
          final nullableStringAlias = AliasModel(
            context: context,
            name: 'NullableString',
            model: StringModel(context: context),
            isNullable: true,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
          expect(
            buildFromJsonValueExpression(
              'value',
              model: nullableStringAlias,
              nameManager: nameManager,
              package: 'my_package',
            ).accept(emitter).toString(),
            'value.decodeJsonNullableString()',
          );
        },
      );

      test('nullable ClassModel with isNullable false produces null check', () {
        final nullableClass = ClassModel(
          isDeprecated: false,
          context: context,
          name: 'License',
          properties: const [],
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: nullableClass,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value == null ? null : License.fromJson(value)',
        );
      });

      test('nullable EnumModel with isNullable false produces null check', () {
        final nullableEnum = EnumModel(
          isDeprecated: false,
          context: context,
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(
          buildFromJsonValueExpression(
            'value',
            model: nullableEnum,
            nameManager: nameManager,
            package: 'my_package',
          ).accept(emitter).toString(),
          'value == null ? null : Status.fromJson(value)',
        );
      });
    });
  });

  group('buildFromJsonValueExpression for MapModel', () {
    test('generates for map with string values', () {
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonMap((v) => v.decodeJsonString())',
      );
    });

    test('generates for nullable map with string values', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        isNullable: true,
        examples: const [],
        name: null,
        nameOverride: null,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonNullableMap((v) => v.decodeJsonString())',
      );
    });

    test('generates for map with isNullable parameter', () {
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
        ).accept(emitter).toString(),
        'value.decodeJsonNullableMap((v) => v.decodeJsonString())',
      );
    });

    test('generates for map with class values', () {
      final classModel = ClassModel(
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonMap((v) => User.fromJson(v))',
      );
    });

    test('generates for map with integer values', () {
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonMap((v) => v.decodeJsonInt())',
      );
    });

    test('passes context parameter to map decoder', () {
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
      final result = buildFromJsonValueExpression(
        'value',
        model: mapModel,
        nameManager: nameManager,
        package: 'my_package',
        contextClass: 'Config',
        contextProperty: 'settings',
      ).accept(emitter).toString();

      expect(
        result,
        'value.decodeJsonMap('
        "(v) => v.decodeJsonString(context: r'Config.settings'), "
        "context: r'Config.settings', )",
      );
    });

    test('generates for map with enum values', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        context: context,
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonMap((v) => Status.fromJson(v))',
      );
    });
  });

  group('buildFromJsonValueExpression for NeverModel', () {
    late Context context;
    late NameManager nameManager;
    late DartEmitter emitter;

    setUp(() {
      context = Context.initial();
      nameManager = NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      );
      emitter = DartEmitter(
        useNullSafetySyntax: true,
        allocator: Allocator.simplePrefixing(),
      );
    });

    test('generates throw JsonDecodingException for NeverModel', () {
      final result = buildFromJsonValueExpression(
        'value',
        model: NeverModel(context: context, isNullable: false),
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();
      expect(
        result,
        '''throw  _i1.JsonDecodingException('Cannot decode NeverModel - this type does not permit any value.')''',
      );
    });

    test('generates null check before throw for nullable NeverModel', () {
      final result = buildFromJsonValueExpression(
        'value',
        model: NeverModel(context: context, isNullable: false),
        nameManager: nameManager,
        package: 'my_package',
        isNullable: true,
      ).accept(emitter).toString();
      expect(
        result,
        '''value == null ? null : throw  _i1.JsonDecodingException('Cannot decode NeverModel - this type does not permit any value.')''',
      );
    });

    test('generates null check before throw for nullable NeverModel model', () {
      final result = buildFromJsonValueExpression(
        'value',
        model: NeverModel(context: context, isNullable: true),
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();
      expect(
        result,
        '''value == null ? null : throw  _i1.JsonDecodingException('Cannot decode NeverModel - this type does not permit any value.')''',
      );
    });

    test('generates throw for AliasModel wrapping NeverModel', () {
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
      final result = buildFromJsonValueExpression(
        'value',
        model: aliasModel,
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();
      expect(
        result,
        '''throw  _i1.JsonDecodingException('Cannot decode NeverModel - this type does not permit any value.')''',
      );
    });

    test('decodes List of NeverModel before rejecting elements', () {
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
      final result = buildFromJsonValueExpression(
        'value',
        model: listModel,
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();
      expect(
        result,
        '''value.decodeJsonList<Object?>().map((e) => throw  _i1.JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()''',
      );
    });

    test('decodes List of nullable NeverModel elements to null', () {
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
      final result = buildFromJsonValueExpression(
        'value',
        model: listModel,
        nameManager: nameManager,
        package: 'my_package',
      ).accept(emitter).toString();
      expect(
        result,
        '''value.decodeJsonList<Object?>().map((e) => e == null ? null : throw  _i1.JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()''',
      );
    });

    test(
      'generates null check for List of NeverModel when caller marks nullable',
      () {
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
        final result = buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
        ).accept(emitter).toString();
        expect(
          result,
          '''value.decodeJsonNullableList<Object?>()?.map((e) => throw  _i1.JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()''',
        );
      },
    );

    test(
      'generates null check for ListModel(isNullable: true) of NeverModel',
      () {
        final listModel = ListModel(
          content: NeverModel(context: context, isNullable: false),
          isNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final result = buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString();
        expect(
          result,
          '''value.decodeJsonNullableList<Object?>()?.map((e) => throw  _i1.JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()''',
        );
      },
    );
  });

  group('with useImmutableCollections', () {
    test('simple list wraps in IList constructor', () {
      final listModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        'IList(value.decodeJsonList<String>())',
      );
    });

    test('nullable list wraps in IList with null guard', () {
      final listModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        'value == null ? null : IList(value.decodeJsonList<String>())',
      );
    });

    test('simple map wraps in IMap constructor', () {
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        'IMap(value.decodeJsonMap((v) => v.decodeJsonString()))',
      );
    });

    test('nullable map wraps in IMap with null guard', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        isNullable: true,
        examples: const [],
        name: null,
        nameOverride: null,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        '''value == null ? null : IMap(value.decodeJsonMap((v) => v.decodeJsonString()))''',
      );
    });

    test('nested list wraps in IList at both levels', () {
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
      final outerList = ListModel(
        content: innerList,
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
        buildFromJsonValueExpression(
          'value',
          model: outerList,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        equals(
          '''IList(value.decodeJsonList<Object?>().map((e) => IList(e.decodeJsonList<String>())).toList())''',
        ),
      );
    });

    test('map with list values wraps in IMap and IList at both levels', () {
      final listModel = ListModel(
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
      final mapModel = MapModel(
        valueModel: listModel,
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
        buildFromJsonValueExpression(
          'value',
          model: mapModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        equals(
          'IMap(value.decodeJsonMap((v) => IList(v.decodeJsonList<String>())))',
        ),
      );
    });

    test('disabled by default does not add .lock', () {
      final listModel = ListModel(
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
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
        ).accept(emitter).toString(),
        'value.decodeJsonList<String>()',
      );
    });

    test('nullable List of NeverModel validates elements '
        'under useImmutableCollections', () {
      final listModel = ListModel(
        content: NeverModel(context: context, isNullable: false),
        isNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        '''value == null ? null : IList(value.decodeJsonList<Object?>().map((e) => throw  JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList())''',
      );
    });

    test('non-nullable List of NeverModel validates elements '
        'under useImmutableCollections', () {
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
      expect(
        buildFromJsonValueExpression(
          'value',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          useImmutableCollections: true,
        ).accept(emitter).toString(),
        '''IList(value.decodeJsonList<Object?>().map((e) => throw  JsonDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList())''',
      );
    });
  });

  group('buildFromJsonValueExpression with receiverOverride', () {
    final receiverLiteral = literalConstList(<Object?>[1, 2]);

    test('AliasModel forwards receiverOverride into the underlying recursion '
        'so the alias decoder sees the literal at the top-level receiver', () {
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
        buildFromJsonValueExpression(
          r'_$raw',
          model: stringAlias,
          nameManager: nameManager,
          package: 'my_package',
          receiverOverride: receiverLiteral,
        ).accept(emitter).toString(),
        'const [1, 2, ].decodeJsonString()',
      );
    });

    test('NeverModel with receiverOverride emits the throw directly — the '
        'receiver-null guard is skipped because the override is statically '
        'non-null', () {
      expect(
        buildFromJsonValueExpression(
          r'_$raw',
          model: NeverModel(context: context, isNullable: false),
          nameManager: nameManager,
          package: 'my_package',
          isNullable: true,
          receiverOverride: receiverLiteral,
        ).accept(emitter).toString(),
        '''throw  JsonDecodingException('Cannot decode NeverModel - this type does not permit any value.')''',
      );
    });

    test('AnyModel returns the override expression verbatim as a pass-through '
        'instead of refer(value)', () {
      expect(
        buildFromJsonValueExpression(
          r'_$raw',
          model: AnyModel(context: context),
          nameManager: nameManager,
          package: 'my_package',
          receiverOverride: receiverLiteral,
        ).accept(emitter).toString(),
        'const [1, 2, ]',
      );
    });

    test('ListModel<String> applies the override at the outer decode receiver '
        'but the inner closure parameter (`e`) is unaffected', () {
      final listModel = ListModel(
        content: DateTimeModel(context: context),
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
        buildFromJsonValueExpression(
          r'_$raw',
          model: listModel,
          nameManager: nameManager,
          package: 'my_package',
          receiverOverride: receiverLiteral,
        ).accept(emitter).toString(),
        'const [1, 2, ].decodeJsonList<String>().map((e) '
        '=> e.decodeJsonDateTime()).toList()',
      );
    });

    test(
      'ClassModel applies the override at the receiver passed to fromJson',
      () {
        final user = ClassModel(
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
          buildFromJsonValueExpression(
            r'_$raw',
            model: user,
            nameManager: nameManager,
            package: 'my_package',
            receiverOverride: literalConstMap(<Object?, Object?>{'a': 1}),
          ).accept(emitter).toString(),
          "User.fromJson(const {'a': 1})",
        );
      },
    );
  });
}
