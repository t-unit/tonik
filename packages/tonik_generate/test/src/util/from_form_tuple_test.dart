import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';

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
        ..body = buildFromFormValueExpression(
          refer('value'),
          model: model,
          isRequired: isRequired,
          nameManager: nameManager,
          explode: literalTrue,
          package: 'api',
          contextProperty: 'pair',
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
        return switch (value.decodeSimpleStringList(context: r'pair')) {
          [final e0, final e1, final e2, final e3, final e4, final e5, final e6, final e7, final e8, final e9, final e10, final e11, final e12, final e13, final e14, ...] => (
            e0.decodeFormString(context: r'pair[0]'),
            e1.decodeFormInt(context: r'pair[1]'),
            e2.decodeFormDouble(context: r'pair[2]'),
            e3.decodeFormDouble(context: r'pair[3]'),
            e4.decodeFormBool(context: r'pair[4]'),
            e5.decodeFormUri(context: r'pair[5]'),
            e6.decodeFormDate(context: r'pair[6]'),
            e7.decodeFormBigDecimal(context: r'pair[7]'),
            e8.decodeFormDateTime(context: r'pair[8]'),
            Color.fromForm(e9, explode: true),
            Level.fromForm(e10, explode: true),
            TonikFileBytes(e11.decodeFormBase64(context: r'pair[11]')),
            e12.decodeFormString(context: r'pair[12]'),
            e13.decodeFormDateTime(context: r'pair[13]'),
            TonikFileBytes(e14.decodeFormBinary(context: r'pair[14]')),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'pair',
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
        return switch (value.decodeSimpleStringList(context: r'pair')) {
          final List<String> list => (
            (list.elementAtOrNull(0) ?? '') == '' ? null : list.elementAtOrNull(0).decodeFormString(context: r'pair[0]'),
            list.elementAtOrNull(1).decodeFormNullableInt(context: r'pair[1]'),
            list.elementAtOrNull(2).decodeFormNullableDouble(context: r'pair[2]'),
            list.elementAtOrNull(3).decodeFormNullableDouble(context: r'pair[3]'),
            list.elementAtOrNull(4).decodeFormNullableBool(context: r'pair[4]'),
            list.elementAtOrNull(5).decodeFormNullableUri(context: r'pair[5]'),
            list.elementAtOrNull(6).decodeFormNullableDate(context: r'pair[6]'),
            list.elementAtOrNull(7).decodeFormNullableBigDecimal(context: r'pair[7]'),
            list.elementAtOrNull(8).decodeFormNullableDateTime(context: r'pair[8]'),
            (list.elementAtOrNull(9) ?? '') == '' ? null : Color.fromForm(list.elementAtOrNull(9), explode: true),
            (list.elementAtOrNull(10) ?? '') == '' ? null : Level.fromForm(list.elementAtOrNull(10), explode: true),
            (list.elementAtOrNull(11) ?? '') == '' ? null : TonikFileBytes(list.elementAtOrNull(11).decodeFormBase64(context: r'pair[11]')),
            list.elementAtOrNull(12).decodeFormNullableString(context: r'pair[12]'),
            list.elementAtOrNull(13).decodeFormNullableDateTime(context: r'pair[13]'),
            (list.elementAtOrNull(14) ?? '') == '' ? null : TonikFileBytes(list.elementAtOrNull(14).decodeFormBinary(context: r'pair[14]')),
          ),
        };
      }
    ''',
    );
  });

  test('splits the value like a list and percent-decodes each position', () {
    expectDecoder(
      tuple([
        required(IntegerModel(context: context)),
        required(StringModel(context: context)),
      ]),
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'pair')) {
          [final e0, final e1, ...] => (
            e0.decodeFormInt(context: r'pair[0]'),
            e1.decodeFormString(context: r'pair[1]'),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'pair',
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
        return switch (value.decodeSimpleNullableStringList(context: r'pair')) {
          null => null,
          [final e0, ...] => (e0.decodeFormInt(context: r'pair[0]'),),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'pair',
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
        return switch (value.decodeSimpleStringList(context: r'pair')) {
          [final e0, ...] && final List<String> list => (
            e0 == '' ? null : e0.decodeFormString(context: r'pair[0]'),
            list.elementAtOrNull(1).decodeFormNullableInt(context: r'pair[1]'),
            (list.elementAtOrNull(2) ?? '') == ''
                ? null
                : list.elementAtOrNull(2).decodeFormString(context: r'pair[2]'),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'pair',
          ),
        };
      }
    ''',
    );
  });

  test('decodes rest items into an IList with useImmutableCollections', () {
    expectDecoder(
      tuple([
        required(IntegerModel(context: context)),
      ], rest: StringModel(context: context)),
      useImmutableCollections: true,
      '''
      decode() {
        return switch (value.decodeSimpleStringList(context: r'pair')) {
          [final e0, ...final rest] => (
            e0.decodeFormInt(context: r'pair[0]'),
            rest: IList(rest.map((e) => e.decodeFormString(context: r'pair')).toList()),
          ),
          _ => throw InvalidTypeException(
            value: value.toString(),
            targetType: Pair,
            context: r'pair',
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
      final pair = tupleFixture(context, [model]);

      expect(
        formDecodingPureThrowMessage(pair),
        'Tuples with complex positions are not supported in form decoding.',
        reason: '$model',
      );
      expectDecoder(pair, '''
        decode() {
          return throw FormDecodingException(
            'Tuples with complex positions are not supported in form decoding.',
          );
        }
      ''');
    }
  });
}
