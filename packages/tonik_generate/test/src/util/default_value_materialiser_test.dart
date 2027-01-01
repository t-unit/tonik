import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/default_value_materialiser.dart';

void main() {
  late Context context;
  late NameManager nameManager;
  const package = 'example';
  final formatter = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  );

  String renderExpression(Expression expression) {
    final method = Method(
      (b) => b
        ..name = '_render'
        ..lambda = true
        ..body = expression.code,
    );
    final source = '${method.accept(DartEmitter())};';
    return formatter.format(source);
  }

  String formatBody(String body) => formatter.format('_render() => $body;');

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  group('materialiseConstDefault — primitives', () {
    test('StringModel + String literal materialises as a raw literal', () {
      final result = materialiseConstDefault(
        jsonValue: 'anon',
        targetModel: StringModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("r'anon'")),
      );
    });

    test(r'StringModel + String containing $ is escaped as raw string', () {
      final result = materialiseConstDefault(
        jsonValue: r'Hello $world',
        targetModel: StringModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody(r"r'Hello $world'")),
      );
    });

    test('IntegerModel + int materialises as literalNum', () {
      final result = materialiseConstDefault(
        jsonValue: 0,
        targetModel: IntegerModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('0')),
      );
    });

    test('DoubleModel + num materialises as double literal', () {
      final result = materialiseConstDefault(
        jsonValue: 1.5,
        targetModel: DoubleModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('1.5')),
      );
    });

    test('DoubleModel + int promotes via toDouble()', () {
      final result = materialiseConstDefault(
        jsonValue: 2,
        targetModel: DoubleModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('2.0')),
      );
    });

    test('NumberModel + int materialises as literalNum', () {
      final result = materialiseConstDefault(
        jsonValue: 3,
        targetModel: NumberModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('3')),
      );
    });

    test('BooleanModel + bool materialises as literalBool', () {
      final result = materialiseConstDefault(
        jsonValue: true,
        targetModel: BooleanModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('true')),
      );
    });
  });

  group('materialiseConstDefault — type mismatches', () {
    test('StringModel + int returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 42,
        targetModel: StringModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('IntegerModel + String returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 'no',
        targetModel: IntegerModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('IntegerModel + double returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 1.5,
        targetModel: IntegerModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('BooleanModel + String returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 'true',
        targetModel: BooleanModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });
  });

  group('materialiseConstDefault — null jsonValue returns null', () {
    test('null + non-nullable primitive returns null', () {
      final result = materialiseConstDefault(
        jsonValue: null,
        targetModel: StringModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('null + alias-wrapped nullable primitive returns null', () {
      final alias = AliasModel(
        name: 'NullableString',
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        isNullable: true,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final result = materialiseConstDefault(
        jsonValue: null,
        targetModel: alias,
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });
  });

  group('materialiseConstDefault — alias resolution', () {
    test('AliasModel wrapping a primitive routes to the primitive branch', () {
      final alias = AliasModel(
        name: 'Tagged',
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

      final result = materialiseConstDefault(
        jsonValue: 'hi',
        targetModel: alias,
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("r'hi'")),
      );
    });

    test('AliasModel chain ending in IntegerModel resolves correctly', () {
      final inner = AliasModel(
        name: 'InnerAlias',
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
      final outer = AliasModel(
        name: 'OuterAlias',
        model: inner,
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

      final result = materialiseConstDefault(
        jsonValue: 7,
        targetModel: outer,
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('7')),
      );
    });
  });

  group('materialiseConstDefault — non-primitive targets return null', () {
    test('ClassModel returns null', () {
      final result = materialiseConstDefault(
        jsonValue: <String, Object?>{},
        targetModel: ClassModel(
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
        ),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('DateTimeModel returns null', () {
      final result = materialiseConstDefault(
        jsonValue: '2024-01-01T00:00:00Z',
        targetModel: DateTimeModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('null jsonValue on AnyModel returns null', () {
      final result = materialiseConstDefault(
        jsonValue: null,
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });
  });

  group('materialiseConstDefault — enums', () {
    EnumModel<String> stringEnum({
      String? name = 'Status',
      List<EnumEntry<String>>? values,
      EnumEntry<String>? fallbackValue,
    }) {
      final entries =
          values ??
          [
            const EnumEntry<String>(value: 'active', nameOverride: null),
            const EnumEntry<String>(value: 'inactive', nameOverride: null),
          ];
      return EnumModel<String>(
        name: name,
        values: entries.toSet(),
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        fallbackValue: fallbackValue,
        nameOverride: null,
        description: null,
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
    }

    EnumModel<int> intEnum({
      String? name = 'Tier',
      List<EnumEntry<int>>? values,
      EnumEntry<int>? fallbackValue,
    }) {
      final entries =
          values ??
          [
            const EnumEntry<int>(value: 1, nameOverride: null),
            const EnumEntry<int>(value: 2, nameOverride: null),
            const EnumEntry<int>(value: 3, nameOverride: null),
          ];
      return EnumModel<int>(
        name: name,
        values: entries.toSet(),
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        fallbackValue: fallbackValue,
        nameOverride: null,
        description: null,
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
    }

    test('String enum value match emits MyEnum.variant reference', () {
      final result = materialiseConstDefault(
        jsonValue: 'active',
        targetModel: stringEnum(),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Status.active')),
      );
    });

    test('int enum value match emits MyEnum.variant reference', () {
      final result = materialiseConstDefault(
        jsonValue: 2,
        targetModel: intEnum(),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Tier.two')),
      );
    });

    test('type mismatch (int default on String enum) returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 42,
        targetModel: stringEnum(),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('value not in enum values returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 'archived',
        targetModel: stringEnum(),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('value matches fallbackValue but is NOT in values — returns null '
        '(fallback never auto-selected)', () {
      final result = materialiseConstDefault(
        jsonValue: 'unknown',
        targetModel: stringEnum(
          fallbackValue: const EnumEntry<String>(
            value: 'unknown',
            nameOverride: null,
          ),
        ),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('nameOverride on matched entry controls the variant name', () {
      final result = materialiseConstDefault(
        jsonValue: 'active',
        targetModel: stringEnum(
          values: const [
            EnumEntry<String>(value: 'active', nameOverride: 'Activated'),
            EnumEntry<String>(value: 'inactive', nameOverride: 'Deactivated'),
          ],
        ),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Status.activated')),
      );
    });

    test('matched variant name is stable when fallbackValue nameOverride '
        'collides with an entry nameOverride', () {
      final result = materialiseConstDefault(
        jsonValue: 'active',
        targetModel: stringEnum(
          values: const [
            EnumEntry<String>(value: 'active', nameOverride: 'Activated'),
            EnumEntry<String>(value: 'inactive', nameOverride: null),
          ],
          fallbackValue: const EnumEntry<String>(
            value: 'unknown',
            nameOverride: 'Activated',
          ),
        ),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Status.activated')),
      );
    });

    test('alias chain to EnumModel routes via targetModel.resolved', () {
      final enumModel = stringEnum();
      final inner = AliasModel(
        name: 'StatusAlias',
        model: enumModel,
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
      final outer = AliasModel(
        name: 'StatusOuter',
        model: inner,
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

      final result = materialiseConstDefault(
        jsonValue: 'inactive',
        targetModel: outer,
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Status.inactive')),
      );
    });

    test('value present in both values AND fallbackValue resolves to the '
        'values entry (matched index is the values entry)', () {
      final result = materialiseConstDefault(
        jsonValue: 'inactive',
        targetModel: stringEnum(
          fallbackValue: const EnumEntry<String>(
            value: 'inactive',
            nameOverride: null,
          ),
        ),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('Status.inactive')),
      );
    });

    test('nullable enum with a value in the enum returns null because const '
        'variant access through the nullable typedef is not yet wired up', () {
      final nullableStatus = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry<String>(value: 'active', nameOverride: null),
          const EnumEntry<String>(value: 'inactive', nameOverride: null),
        },
        isNullable: true,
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

      final result = materialiseConstDefault(
        jsonValue: 'active',
        targetModel: nullableStatus,
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });
  });

  group('materialiseConstDefault — collections', () {
    ListModel listOf(Model content) => ListModel(
      content: content,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    MapModel mapOf(Model valueModel) => MapModel(
      valueModel: valueModel,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    test('ListModel<StringModel> + list of strings yields const list', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>['a', 'b'],
        targetModel: listOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const <String>[r'a', r'b']")),
      );
    });

    test('ListModel<IntegerModel> + list of ints yields const list', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>[1, 2, 3],
        targetModel: listOf(IntegerModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('const <int>[1, 2, 3]')),
      );
    });

    test('ListModel<EnumModel> + list of enum values yields const list', () {
      final statusEnum = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry<String>(value: 'active', nameOverride: null),
          const EnumEntry<String>(value: 'inactive', nameOverride: null),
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

      final result = materialiseConstDefault(
        jsonValue: const <Object?>['active'],
        targetModel: listOf(statusEnum),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('const <Status>[Status.active]')),
      );
    });

    test(
      'ListModel<DateTimeModel> returns null (composite leaf bubbles up)',
      () {
        final result = materialiseConstDefault(
          jsonValue: const <Object?>['2024-01-01T00:00:00Z'],
          targetModel: listOf(DateTimeModel(context: context)),
          nameManager: nameManager,
          package: package,
        );

        expect(result, isNull);
      },
    );

    test('ListModel<ClassModel> returns null (composite leaf bubbles up)', () {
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

      final result = materialiseConstDefault(
        jsonValue: const <Object?>[<String, Object?>{}],
        targetModel: listOf(classModel),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('ListModel + non-List JSON returns null', () {
      final result = materialiseConstDefault(
        jsonValue: 'not-a-list',
        targetModel: listOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('MapModel<StringModel> + map of strings yields const map', () {
      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{'a': 'b'},
        targetModel: mapOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const <String, String>{r'a': r'b'}")),
      );
    });

    test('MapModel<IntegerModel> + map of ints yields const map', () {
      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{'x': 1, 'y': 2},
        targetModel: mapOf(IntegerModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const <String, int>{r'x': 1, r'y': 2}")),
      );
    });

    test('MapModel<ClassModel> returns null (composite leaf bubbles up)', () {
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

      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{'a': <String, Object?>{}},
        targetModel: mapOf(classModel),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test(
      'MapModel<DateTimeModel> returns null (composite leaf bubbles up)',
      () {
        final result = materialiseConstDefault(
          jsonValue: const <String, Object?>{'a': '2024-01-01T00:00:00Z'},
          targetModel: mapOf(DateTimeModel(context: context)),
          nameManager: nameManager,
          package: package,
        );

        expect(result, isNull);
      },
    );

    test('MapModel with non-String key returns null (no throw)', () {
      final result = materialiseConstDefault(
        jsonValue: <Object?, Object?>{1: 'one'},
        targetModel: mapOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('MapModel + non-Map JSON returns null', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>['a', 'b'],
        targetModel: mapOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('useImmutableCollections: true wraps ListModel<StringModel> in '
        'IListConst', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>['a'],
        targetModel: listOf(StringModel(context: context)),
        nameManager: nameManager,
        package: package,
        useImmutableCollections: true,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const IListConst(<String>[r'a'])")),
      );
    });

    test('useImmutableCollections: true wraps MapModel<IntegerModel> in '
        'IMapConst', () {
      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{'a': 1},
        targetModel: mapOf(IntegerModel(context: context)),
        nameManager: nameManager,
        package: package,
        useImmutableCollections: true,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(
          formatBody("const IMapConst(<String, int>{r'a': 1})"),
        ),
      );
    });

    test('ListModel<ListModel<StringModel>> nests const list', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>[
          <Object?>['a', 'b'],
          <Object?>['c'],
        ],
        targetModel: listOf(listOf(StringModel(context: context))),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(
          formatBody(
            "const <List<String>>[<String>[r'a', r'b'], <String>[r'c']]",
          ),
        ),
      );
    });
  });

  group('materialiseConstDefault — tuples', () {
    TupleElement required(Model model, {bool isNullable = false}) =>
        TupleElement(model: model, isNullable: isNullable, isRequired: true);

    TupleElement optional(Model model) =>
        TupleElement(model: model, isNullable: false, isRequired: false);

    TupleModel tuple(
      List<TupleElement> elements, {
      Model? rest,
      bool rejectsExtraItems = false,
    }) => TupleModel(
      name: 'Pair',
      elements: elements,
      rest: rest,
      isRestNullable: false,
      rejectsExtraItems: rejectsExtraItems,
      context: context,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    Expression? materialise(
      TupleModel model,
      Object? jsonValue, {
      bool useImmutableCollections = false,
    }) => materialiseConstDefault(
      jsonValue: jsonValue,
      targetModel: model,
      nameManager: nameManager,
      package: package,
      useImmutableCollections: useImmutableCollections,
    );

    void expectConst(Expression? result, String expected) => expect(
      collapseWhitespace(renderExpression(result!)),
      collapseWhitespace(formatBody(expected)),
    );

    late TupleElement integer;
    late TupleElement string;

    setUp(() {
      integer = required(IntegerModel(context: context));
      string = required(StringModel(context: context));
    });

    test('yields a const record', () {
      expectConst(
        materialise(tuple([integer, string]), const <Object?>[1, 'a']),
        "const (1, r'a')",
      );
    });

    test('fills missing optional positions with null', () {
      final model = tuple([integer, optional(StringModel(context: context))]);

      expectConst(materialise(model, const <Object?>[1]), 'const (1, null)');
    });

    test('keeps null for a position with a nullable schema', () {
      final model = tuple([
        integer,
        required(StringModel(context: context), isNullable: true),
      ]);

      expectConst(
        materialise(model, const <Object?>[1, null]),
        'const (1, null)',
      );
    });

    test('collects items after the last position in rest', () {
      final model = tuple([integer], rest: NumberModel(context: context));

      expectConst(
        materialise(model, const <Object?>[1, 2.5, 3]),
        'const (1, rest: <num>[2.5, 3])',
      );
      expectConst(
        materialise(model, const <Object?>[1]),
        'const (1, rest: <num>[])',
      );
    });

    test('wraps the rest in IListConst with useImmutableCollections', () {
      expectConst(
        materialise(
          tuple([integer], rest: NumberModel(context: context)),
          const <Object?>[1, 2.5],
          useImmutableCollections: true,
        ),
        'const (1, rest: IListConst(<num>[2.5]))',
      );
    });

    test('drops extra items unless they are rejected', () {
      expectConst(
        materialise(tuple([integer]), const <Object?>[1, 'x']),
        'const (1,)',
      );
      expect(
        materialise(tuple([integer], rejectsExtraItems: true), const <Object?>[
          1,
          'x',
        ]),
        isNull,
      );
    });

    test('returns null when the default does not match the tuple', () {
      final pair = tuple([integer, string]);

      for (final invalid in <Object?>[
        'not a list',
        <Object?>[1],
        <Object?>[1, 2],
        <Object?>[1, null],
      ]) {
        expect(materialise(pair, invalid), isNull, reason: '$invalid');
      }
    });

    test('returns null when a rest item does not match', () {
      final model = tuple([integer], rest: NumberModel(context: context));

      expect(materialise(model, const <Object?>[1, 'x']), isNull);
    });
  });

  group('materialiseConstDefault — AnyModel', () {
    test('AnyModel + bool literal yields literal bool', () {
      final result = materialiseConstDefault(
        jsonValue: true,
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('true')),
      );
    });

    test('AnyModel + int literal yields literal num', () {
      final result = materialiseConstDefault(
        jsonValue: 42,
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('42')),
      );
    });

    test('AnyModel + double literal yields literal num', () {
      final result = materialiseConstDefault(
        jsonValue: 1.5,
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody('1.5')),
      );
    });

    test('AnyModel + String yields literal string', () {
      final result = materialiseConstDefault(
        jsonValue: 'hello',
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("r'hello'")),
      );
    });

    test('AnyModel + list of primitives yields const list<Object?>', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>[1, true, 'x'],
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const <Object?>[1, true, r'x']")),
      );
    });

    test('AnyModel + list containing null yields const list with null', () {
      final result = materialiseConstDefault(
        jsonValue: const <Object?>[1, null, 'x'],
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(formatBody("const <Object?>[1, null, r'x']")),
      );
    });

    test('AnyModel + map of primitives yields const map<String, Object?>', () {
      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{'a': 1, 'b': true},
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(
          formatBody("const <String, Object?>{r'a': 1, r'b': true}"),
        ),
      );
    });

    test('AnyModel + nested map and list yields nested const literal', () {
      final result = materialiseConstDefault(
        jsonValue: const <String, Object?>{
          'any': 'value',
          'nested': <Object?>[1, 2, 3],
        },
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNotNull);
      expect(
        collapseWhitespace(renderExpression(result!)),
        collapseWhitespace(
          formatBody(
            "const <String, Object?>{r'any': r'value', "
            "r'nested': <Object?>[1, 2, 3]}",
          ),
        ),
      );
    });

    test('AnyModel + map with non-String key returns null', () {
      final result = materialiseConstDefault(
        jsonValue: <Object?, Object?>{1: 'one'},
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });

    test('AnyModel + nested map with non-String inner key returns null', () {
      final result = materialiseConstDefault(
        jsonValue: <String, Object?>{
          'outer': <Object?, Object?>{2: 'two'},
        },
        targetModel: AnyModel(context: context),
        nameManager: nameManager,
        package: package,
      );

      expect(result, isNull);
    });
  });
}
