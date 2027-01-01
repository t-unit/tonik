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

  ListModel listOf(Model content, {bool isContentNullable = true}) => ListModel(
    content: content,
    isContentNullable: isContentNullable,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  EnumModel<String> color({bool isNullable = false}) => EnumModel<String>(
    name: 'Color',
    values: {const EnumEntry(value: 'red', nameOverride: null)},
    isNullable: isNullable,
    isDeprecated: false,
    context: context,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    fallbackValue: null,
    isReadOnly: false,
    isWriteOnly: false,
  );

  OneOfModel union() => OneOfModel(
    name: 'Union',
    models: [
      (discriminatorValue: null, model: IntegerModel(context: context)),
      (discriminatorValue: null, model: BooleanModel(context: context)),
    ],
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

  AliasModel count({required bool isNullable}) => AliasModel(
    name: 'Count',
    model: IntegerModel(context: context),
    isNullable: isNullable,
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
    description: null,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  void expectDecoder(
    ListModel model,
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
          explode: literalFalse,
          package: 'api',
          contextProperty: 'items',
          useImmutableCollections: useImmutableCollections,
        ).expression.returned.statement,
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  }

  test('reads an empty item of a nullable string list as null', () {
    expectDecoder(listOf(StringModel(context: context)), '''
      decode() {
        return value.decodeFormStringNullableList(context: r'items');
      }
    ''');
  });

  test('reads an empty item of an optional nullable string list as null', () {
    expectDecoder(listOf(StringModel(context: context)), isRequired: false, '''
      decode() {
        return value.decodeFormNullableStringNullableList(context: r'items');
      }
    ''');
  });

  test('decodes nullable integer items with the nullable decoder', () {
    expectDecoder(listOf(IntegerModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableInt(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable number items with the nullable decoder', () {
    expectDecoder(listOf(NumberModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableDouble(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable double items with the nullable decoder', () {
    expectDecoder(listOf(DoubleModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableDouble(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable decimal items with the nullable decoder', () {
    expectDecoder(listOf(DecimalModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableBigDecimal(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable boolean items with the nullable decoder', () {
    expectDecoder(listOf(BooleanModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableBool(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable date-time items with the nullable decoder', () {
    expectDecoder(listOf(DateTimeModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableDateTime(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable date items with the nullable decoder', () {
    expectDecoder(listOf(DateModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableDate(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable uri items with the nullable decoder', () {
    expectDecoder(listOf(UriModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableUri(context: r'items')).toList();
      }
    ''');
  });

  test('reads an empty binary item as null', () {
    expectDecoder(listOf(BinaryModel(context: context)), '''
      decode() {
        return value.decodeSimpleStringNullableList(context: r'items').map((e) => e == null ? null : TonikFileBytes(e.decodeFormBinary(context: r'items'))).toList();
      }
    ''');
  });

  test('reads an empty base64 item as null', () {
    expectDecoder(listOf(Base64Model(context: context)), '''
      decode() {
        return value.decodeSimpleStringNullableList(context: r'items').map((e) => e == null ? null : TonikFileBytes(e.decodeFormBase64(context: r'items'))).toList();
      }
    ''');
  });

  test('reads an empty enum item as null', () {
    expectDecoder(listOf(color()), '''
      decode() {
        return value.decodeSimpleStringNullableList(context: r'items').map((e) => e == null ? null : Color.fromForm(e, explode: false)).toList();
      }
    ''');
  });

  test('reads an empty item as null when the enum itself is nullable', () {
    expectDecoder(listOf(color(isNullable: true), isContentNullable: false), '''
      decode() {
        return value.decodeSimpleStringNullableList(context: r'items').map((e) => e == null ? null : Color.fromForm(e, explode: false)).toList();
      }
    ''');
  });

  test('reads an empty oneOf item as null', () {
    expectDecoder(listOf(union()), '''
      decode() {
        return value.decodeSimpleStringNullableList(context: r'items').map((e) => e == null ? null : Union.fromForm(e, explode: false)).toList();
      }
    ''');
  });

  test('keeps items nullable when they reference an alias', () {
    expectDecoder(listOf(count(isNullable: false)), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableInt(context: r'items')).toList();
      }
    ''');
  });

  test('decodes items of a nullable alias with the nullable decoder', () {
    expectDecoder(listOf(count(isNullable: true), isContentNullable: false), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableInt(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable integer items of an optional list', () {
    expectDecoder(listOf(IntegerModel(context: context)), isRequired: false, '''
      decode() {
        return value.decodeSimpleNullableStringList(context: r'items')?.map((e) => e.decodeFormNullableInt(context: r'items')).toList();
      }
    ''');
  });

  test('decodes nullable enum items of an optional list', () {
    expectDecoder(listOf(color()), isRequired: false, '''
      decode() {
        return value.decodeSimpleNullableStringNullableList(context: r'items')?.map((e) => e == null ? null : Color.fromForm(e, explode: false)).toList();
      }
    ''');
  });

  test('decodes nullable integer items into an immutable list', () {
    expectDecoder(
      listOf(IntegerModel(context: context)),
      useImmutableCollections: true,
      '''
      decode() {
        return IList(value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormNullableInt(context: r'items')).toList());
      }
    ''',
    );
  });

  test('rejects an empty item of a non-nullable integer list', () {
    expectDecoder(
      listOf(IntegerModel(context: context), isContentNullable: false),
      '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormInt(context: r'items')).toList();
      }
    ''',
    );
  });

  test('rejects an empty item of a non-nullable enum list', () {
    expectDecoder(listOf(color(), isContentNullable: false), '''
      decode() {
        return value.decodeSimpleStringList(context: r'items').map((e) => Color.fromForm(e, explode: false)).toList();
      }
    ''');
  });
}
