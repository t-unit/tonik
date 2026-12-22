import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';

import 'tuple_test_fixtures.dart';

void main() {
  late Context context;
  late NameManager nameManager;
  late DartEmitter emitter;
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
  });

  TupleElement required(Model model, {bool isNullable = false}) =>
      TupleElement(model: model, isNullable: isNullable, isRequired: true);

  TupleElement optional(Model model) =>
      TupleElement(model: model, isNullable: false, isRequired: false);

  TupleModel tuple(
    List<TupleElement> elements, {
    Model? rest,
    bool isRestNullable = false,
    bool rejectsExtraItems = false,
  }) => TupleModel(
    name: 'Pair',
    elements: elements,
    rest: rest,
    isRestNullable: isRestNullable,
    rejectsExtraItems: rejectsExtraItems,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  void expectDecoder(
    TupleModel model,
    String expected, {
    bool isRequired = true,
    bool useImmutableCollections = false,
  }) {
    final method = Method(
      (b) => b
        ..name = 'decode'
        ..body = buildSimpleValueExpression(
          refer('value'),
          model: model,
          isRequired: isRequired,
          nameManager: nameManager,
          explode: literalFalse,
          package: 'api',
          contextProperty: 'X-Pair',
          isHeader: literalTrue,
          useImmutableCollections: useImmutableCollections,
        ).expression.returned.statement,
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  }

  test('decodes each position with the decoder for its type', () {
    expectDecoder(
      tupleFixture(context, [
        ...textModels(context),
        BinaryModel(context: context),
      ]),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0, final e1, final e2, final e3, final e4, final e5, final e6, final e7, final e8, final e9, final e10, final e11, final e12, final e13, final e14, ...] => (
            e0.decodeSimpleString(context: r'X-Pair[0]'),
            e1.decodeSimpleInt(context: r'X-Pair[1]'),
            e2.decodeSimpleDouble(context: r'X-Pair[2]'),
            e3.decodeSimpleDouble(context: r'X-Pair[3]'),
            e4.decodeSimpleBool(context: r'X-Pair[4]'),
            e5.decodeSimpleUri(context: r'X-Pair[5]'),
            e6.decodeSimpleDate(context: r'X-Pair[6]'),
            e7.decodeSimpleBigDecimal(context: r'X-Pair[7]'),
            e8.decodeSimpleDateTime(context: r'X-Pair[8]'),
            Color.fromSimple(e9, explode: false),
            Level.fromSimple(e10, explode: false),
            TonikFileBytes(e11.decodeSimpleBase64(context: r'X-Pair[11]')),
            e12,
            e13.decodeSimpleDateTime(context: r'X-Pair[13]'),
            TonikFileBytes(e14.decodeSimpleBinary(context: r'X-Pair[14]')),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('decodes each optional position with the nullable decoder for its '
      'type', () {
    expectDecoder(
      tupleFixture(context, [
        ...textModels(context),
        BinaryModel(context: context),
      ], requiredCount: 0),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          final List<String> list => (
            list.elementAtOrNull(0) == '' ? null : list.elementAtOrNull(0),
            list.elementAtOrNull(1).decodeSimpleNullableInt(context: r'X-Pair[1]'),
            list.elementAtOrNull(2).decodeSimpleNullableDouble(context: r'X-Pair[2]'),
            list.elementAtOrNull(3).decodeSimpleNullableDouble(context: r'X-Pair[3]'),
            list.elementAtOrNull(4).decodeSimpleNullableBool(context: r'X-Pair[4]'),
            list.elementAtOrNull(5).decodeSimpleNullableUri(context: r'X-Pair[5]'),
            list.elementAtOrNull(6).decodeSimpleNullableDate(context: r'X-Pair[6]'),
            list.elementAtOrNull(7).decodeSimpleNullableBigDecimal(context: r'X-Pair[7]'),
            list.elementAtOrNull(8).decodeSimpleNullableDateTime(context: r'X-Pair[8]'),
            (list.elementAtOrNull(9) ?? '') == '' ? null : Color.fromSimple(list.elementAtOrNull(9), explode: false),
            (list.elementAtOrNull(10) ?? '') == '' ? null : Level.fromSimple(list.elementAtOrNull(10), explode: false),
            (list.elementAtOrNull(11) ?? '') == '' ? null : TonikFileBytes(list.elementAtOrNull(11).decodeSimpleBase64(context: r'X-Pair[11]')),
            list.elementAtOrNull(12),
            list.elementAtOrNull(13).decodeSimpleNullableDateTime(context: r'X-Pair[13]'),
            (list.elementAtOrNull(14) ?? '') == '' ? null : TonikFileBytes(list.elementAtOrNull(14).decodeSimpleBinary(context: r'X-Pair[14]')),
          ),
        };
      }
    ''',
    );
  });

  test('decodes each position of a required value', () {
    expectDecoder(
      tuple([
        required(IntegerModel(context: context)),
        required(StringModel(context: context)),
      ]),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0, final e1, ...] => (
            e0.decodeSimpleInt(context: r'X-Pair[0]'),
            e1.decodeSimpleString(context: r'X-Pair[1]'),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('returns null when an optional value is missing', () {
    expectDecoder(
      tuple([required(IntegerModel(context: context))]),
      isRequired: false,
      '''
      decode() {
        return switch (value.decodeSimpleNullableStringList(context: r'X-Pair', isHeader: true)) {
          null => null,
          [final e0, ...] => (e0.decodeSimpleInt(context: r'X-Pair[0]'),),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('reads an empty or missing nullable position as null', () {
    expectDecoder(
      tuple([
        required(StringModel(context: context), isNullable: true),
        optional(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ]),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0, ...] && final List<String> list => (
            e0 == '' ? null : e0,
            list.elementAtOrNull(1).decodeSimpleNullableInt(context: r'X-Pair[1]'),
            list.elementAtOrNull(2) == '' ? null : list.elementAtOrNull(2),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('reads an empty or missing nullable enum position as null', () {
    final color = EnumModel<String>(
      name: 'Color',
      values: {const EnumEntry(value: 'red', nameOverride: null)},
      context: context,
      isDeprecated: false,
      isNullable: false,
      examples: const [],
      nameOverride: null,
      description: null,
      defaultValue: null,
      fallbackValue: null,
      isReadOnly: false,
      isWriteOnly: false,
    );

    expectDecoder(
      tuple([required(color, isNullable: true), optional(color)]),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0, ...] && final List<String> list => (
            e0 == '' ? null : Color.fromSimple(e0, explode: false),
            (list.elementAtOrNull(1) ?? '') == ''
                ? null
                : Color.fromSimple(list.elementAtOrNull(1), explode: false),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('has no fallback when every position is optional', () {
    expectDecoder(tuple([optional(IntegerModel(context: context))]), '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          final List<String> list => (
            list.elementAtOrNull(0).decodeSimpleNullableInt(context: r'X-Pair[0]'),
          ),
        };
      }
    ''');
  });

  test('rejects extra items', () {
    expectDecoder(
      tuple([
        required(IntegerModel(context: context)),
      ], rejectsExtraItems: true),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0] => (e0.decodeSimpleInt(context: r'X-Pair[0]'),),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('decodes rest items', () {
    expectDecoder(
      tuple([
        required(IntegerModel(context: context)),
      ], rest: BooleanModel(context: context)),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          [final e0, ...final rest] => (
            e0.decodeSimpleInt(context: r'X-Pair[0]'),
            rest: rest.map((e) => e.decodeSimpleBool(context: r'X-Pair')).toList(),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'X-Pair',
          ),
        };
      }
    ''',
    );
  });

  test('decodes nullable rest items after optional positions into an IList '
      'with useImmutableCollections', () {
    expectDecoder(
      tuple(
        [optional(IntegerModel(context: context))],
        rest: StringModel(context: context),
        isRestNullable: true,
      ),
      useImmutableCollections: true,
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          final List<String> list => (
            list.elementAtOrNull(0).decodeSimpleNullableInt(context: r'X-Pair[0]'),
            rest: IList(list.skip(1).map((e) => e == '' ? null : e).toList()),
          ),
        };
      }
    ''',
    );
  });

  test('is unsupported when a position is not a single value', () {
    final nested = tuple([
      required(tuple([required(IntegerModel(context: context))])),
    ]);

    expect(
      getSimpleDecodingUnsupportedReason(nested),
      'Tuples with complex positions are not supported in simple encoding',
    );
    expect(
      getSimpleDecodingUnsupportedReason(
        tuple([required(IntegerModel(context: context))]),
      ),
      isNull,
    );
  });

  test('keeps string rest items after optional positions as they are', () {
    expectDecoder(
      tuple([
        optional(IntegerModel(context: context)),
      ], rest: StringModel(context: context)),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'X-Pair', isHeader: true)) {
          final List<String> list => (
            list.elementAtOrNull(0).decodeSimpleNullableInt(context: r'X-Pair[0]'),
            rest: list.skip(1).toList(),
          ),
        };
      }
    ''',
    );
  });

  test('throws for every position that is not a single value', () {
    for (final model in modelsWithoutText(context)) {
      // Unlike the encoders, the decoders can read a binary position.
      if (model is BinaryModel) continue;

      expectDecoder(tupleFixture(context, [model]), '''
        decode() {
          return throw SimpleDecodingException(
            'Tuples with complex positions are not supported in simple encoding',
          );
        }
      ''');
    }
  });

  test('is unsupported in a list', () {
    final list = ListModel(
      content: tuple([required(IntegerModel(context: context))]),
      context: context,
      name: null,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    expect(
      getSimpleDecodingUnsupportedReason(list),
      'Lists of tuples are not supported in simple encoding',
    );
  });
}
