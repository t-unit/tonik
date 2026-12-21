import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';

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

  test('throws for a position that is not a single value', () {
    final nested = tuple([
      required(tuple([required(IntegerModel(context: context))])),
    ]);

    expect(
      formDecodingPureThrowMessage(nested),
      'Tuples with complex positions are not supported in form decoding.',
    );
    expectDecoder(nested, '''
      decode() {
        return throw FormDecodingException(
          'Tuples with complex positions are not supported in form decoding.',
        );
      }
    ''');
  });
}
