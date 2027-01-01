import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/uri_encode_expression_generator.dart';

void main() {
  late Context context;
  late DartEmitter emitter;
  late DartEmitter scopedEmitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
    scopedEmitter = DartEmitter(
      useNullSafetySyntax: true,
      allocator: CorePrefixedAllocator(),
    );
  });

  group('buildUriEncodeExpression', () {
    test('generates uriEncode call for StringModel', () {
      final model = StringModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('adds allowReserved for StringModel when set', () {
      final model = StringModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,
          allowReserved: true,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('adds allowReserved for EnumModel when set', () {
      final model = EnumModel<String>(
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
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,
          allowReserved: true,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('threads allowReserved through AliasModel to its target', () {
      final model = AliasModel(
        name: 'Filter',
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,
          allowReserved: true,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for IntegerModel', () {
      final model = IntegerModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for BooleanModel', () {
      final model = BooleanModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for DateTimeModel', () {
      final model = DateTimeModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for DecimalModel', () {
      final model = DecimalModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for EnumModel', () {
      final model = EnumModel<String>(
        name: 'TestEnum',
        values: {
          const EnumEntry(value: 'value1', nameOverride: null),
          const EnumEntry(value: 'value2', nameOverride: null),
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call for BinaryModel', () {
      final model = BinaryModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('base64-encodes Base64Model before uriEncode', () {
      final model = Base64Model(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toBase64String().uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('base64-encodes Base64Model with useQueryComponent', () {
      final model = Base64Model(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        useQueryComponent: refer('useQueryComponent'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toBase64String().uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,useQueryComponent: useQueryComponent,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates uriEncode call with useQueryComponent', () {
      final model = StringModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        useQueryComponent: refer('useQueryComponent'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,useQueryComponent: useQueryComponent,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates encodeAnyToUri call for AnyModel', () {
      final model = AnyModel(context: context);
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = encodeAnyToUri(value, allowEmpty: allowEmpty, textEncoding: utf8,);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'generates encodeAnyToUri call for AnyModel with useQueryComponent',
      () {
        final model = AnyModel(context: context);
        final expression = buildUriEncodeExpression(
          refer('value'),
          model,
          allowEmpty: refer('allowEmpty'),
          useQueryComponent: refer('useQueryComponent'),
          textEncoding: refer('utf8', 'dart:convert'),
        );

        final generated = format(
          'final result = ${expression.accept(emitter)};',
        );
        const expected = '''
        final result = encodeAnyToUri(
          value,
          allowEmpty: allowEmpty,
          textEncoding: utf8,useQueryComponent: useQueryComponent,
        );
      ''';

        expect(
          collapseWhitespace(generated),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('resolves AliasModel and generates correct expression', () {
      final aliasModel = AliasModel(
        name: 'StringAlias',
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        aliasModel,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates runtime throw for ClassModel', () {
      final model = ClassModel(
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
      );

      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      expect(
        expression.accept(scopedEmitter).toString(),
        '''throw  _i1.EncodingException('Unsupported model type for URI encoding.')''',
      );
    });
  });

  group('buildUriEncodeExpression for ListModel', () {
    test('generates uriEncode call for List<String>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('threads allowReserved into the whole-list encode for '
        'List<String> when set', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.uriEncode(
          allowEmpty: allowEmpty,
          textEncoding: utf8,
          allowReserved: true,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<int>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('threads allowReserved into both element and whole-list encode for '
        'List<int> when set', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map(
              (e) => e.uriEncode(
                allowEmpty: allowEmpty,
                textEncoding: utf8,
                allowReserved: true,
              ),
            )
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8, allowReserved: true);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<bool>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<DateTime>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<Enum>', () {
      final enumModel = EnumModel<String>(
        name: 'TestEnum',
        values: {
          const EnumEntry(value: 'value1', nameOverride: null),
          const EnumEntry(value: 'value2', nameOverride: null),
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
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<BinaryModel>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('base64-encodes each element for List<Base64Model>', () {
      final model = ListModel(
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.toBase64String().uriEncode(allowEmpty: allowEmpty, textEncoding: utf8,),)
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map expression for List<AnyModel>', () {
      final model = ListModel(
        content: AnyModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => encodeAnyToUri(e, allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('threads allowReserved into encodeAnyToUri and the whole-list '
        'encode for List<AnyModel> when set', () {
      final model = ListModel(
        content: AnyModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map(
              (e) => encodeAnyToUri(
                e,
                allowEmpty: allowEmpty,
                textEncoding: utf8,
                allowReserved: true,
              ),
            )
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8, allowReserved: true);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'generates map expression for List<AnyModel> with useQueryComponent',
      () {
        final model = ListModel(
          content: AnyModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final expression = buildUriEncodeExpression(
          refer('value'),
          model,
          allowEmpty: refer('allowEmpty'),
          useQueryComponent: refer('useQueryComponent'),
          textEncoding: refer('utf8', 'dart:convert'),
        );

        final generated = format(
          'final result = ${expression.accept(emitter)};',
        );
        const expected = '''
        final result = value
            .map((e) => encodeAnyToUri(
                  e,
                  allowEmpty: allowEmpty,
                  textEncoding: utf8,useQueryComponent: useQueryComponent,
                ),)
            .toList()
            .uriEncode(
              allowEmpty: allowEmpty,
              textEncoding: utf8,useQueryComponent: useQueryComponent,
            );
      ''';

        expect(
          collapseWhitespace(generated),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('resolves AliasModel content and generates correct expression', () {
      final aliasModel = AliasModel(
        name: 'IntAlias',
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
      final model = ListModel(
        content: aliasModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-guards each element for List<String?>', () {
      final model = ListModel(
        content: StringModel(context: context),
        isContentNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e ?? '')
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-guards each element for List<int?>', () {
      final model = ListModel(
        content: IntegerModel(context: context),
        isContentNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e == null ? '' : e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),)
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-guards each element for List<Enum?>', () {
      final enumModel = EnumModel<String>(
        name: 'TestEnum',
        values: {
          const EnumEntry(value: 'value1', nameOverride: null),
          const EnumEntry(value: 'value2', nameOverride: null),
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
      final model = ListModel(
        content: enumModel,
        isContentNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map((e) => e == null ? '' : e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),)
            .toList()
            .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates runtime throw for List<ClassModel>', () {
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

      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      expect(
        expression.accept(scopedEmitter).toString(),
        '''throw  _i1.EncodingException('Unsupported list content type for URI encoding.')''',
      );
    });
  });

  group('buildUriEncodeExpression for MapModel', () {
    test('generates uriEncode for MapModel with StringModel values', () {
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('''
        test() {
          final result = ${expression.accept(emitter)};
        }
      ''');
      const expected = '''
        test() {
          final result = value
              .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
              .toUri(allowEmpty: allowEmpty, textEncoding: utf8);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('threads allowReserved into the map uriEncode when set', () {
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final generated = format('''
        test() {
          final result = ${expression.accept(emitter)};
        }
      ''');
      const expected = '''
        test() {
          final result = value
              .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
              .toUri(allowEmpty: allowEmpty, textEncoding: utf8,allowReserved: true);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'generates map and uriEncode for MapModel with IntegerModel values',
      () {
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
        final expression = buildUriEncodeExpression(
          refer('value'),
          model,
          allowEmpty: refer('allowEmpty'),
          textEncoding: refer('utf8', 'dart:convert'),
        );

        final method = Method(
          (b) => b
            ..name = 'test'
            ..body = declareFinal('result')
                .assign(expression.expression)
                .statement,
        );

        final generated = format(method.accept(emitter).toString());
        final expected = format('''
        test() {
          final result = value
              .map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString())))
              .toUri(allowEmpty: allowEmpty, textEncoding: utf8);
        }
      ''');

        expect(
          collapseWhitespace(generated),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('generates runtime throw for MapModel with ClassModel values', () {
      final model = MapModel(
        valueModel: ClassModel(
          isDeprecated: false,
          name: 'TestClass',
          properties: [],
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
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = declareFinal('result')
              .assign(expression.expression)
              .statement,
      );

      final generated = format(method.accept(scopedEmitter).toString());
      final expected = format('''
        test() {
          final result = throw _i1.EncodingException(
            'Map with complex value types cannot be URI-encoded.',
          );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });
  });

  group('buildUriEncodeExpression for list-of-map content', () {
    test('generates list-of-map encoding for List<Map<String, int>>', () {
      final model = ListModel(
        content: MapModel(
          valueModel: IntegerModel(context: context),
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = declareFinal('result')
              .assign(expression.expression)
              .statement,
      );

      final generated = format(method.accept(emitter).toString());
      final expected = format('''
        test() {
          final result = value
              .map(
                (e) => e
                    .map(
                      (k, v) => MapEntry(k, PropertyValue.scalar(v.toString()))
                    )
                    .toUri(allowEmpty: allowEmpty, textEncoding: utf8),
              )
              .toList()
              .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8);
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('threads allowReserved into inner-map and whole-list encode for '
        'List<Map<String, int>> when set', () {
      final model = ListModel(
        content: MapModel(
          valueModel: IntegerModel(context: context),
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        allowReserved: literalBool(true),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = declareFinal('result')
              .assign(expression.expression)
              .statement,
      );

      final generated = format(method.accept(emitter).toString());
      final expected = format('''
        test() {
          final result = value
              .map(
                (e) => e
                    .map(
                      (k, v) => MapEntry(k, PropertyValue.scalar(v.toString()))
                    )
                    .toUri(allowEmpty: allowEmpty, textEncoding: utf8,allowReserved: true,),
              )
              .toList()
              .uriEncode(allowEmpty: allowEmpty, textEncoding: utf8,allowReserved: true,);
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('generates runtime throw for List<Map<String, ClassModel>> '
        '(unsupported)', () {
      final model = ListModel(
        content: MapModel(
          valueModel: ClassModel(
            isDeprecated: false,
            name: 'TestClass',
            properties: [],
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
      final expression = buildUriEncodeExpression(
        refer('value'),
        model,
        allowEmpty: refer('allowEmpty'),
        textEncoding: refer('utf8', 'dart:convert'),
      );

      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = declareFinal('result')
              .assign(expression.expression)
              .statement,
      );

      final generated = format(method.accept(scopedEmitter).toString());
      final expected = format('''
        test() {
          final result = throw _i1.EncodingException(
            'List of maps with complex value types cannot be URI-encoded.',
          );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });
  });
}
