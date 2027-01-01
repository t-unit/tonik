import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/to_matrix_parameter_expression_generator.dart';

import 'tuple_test_fixtures.dart';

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

  group('buildMatrixParameterExpression', () {
    void expectTuple(TupleModel model, String expected) {
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );
      expect(
        collapseWhitespace(
          format('final result = ${expression.accept(emitter)};'),
        ),
        collapseWhitespace(format(expected)),
        reason: '${model.elements.first.model}',
      );
    }

    test('tuple converts each position with the encoder for its type', () {
      expectTuple(tupleFixture(context, textModels(context)), '''
            final result = switch (value) {
              (
                    final e0, final e1, final e2, final e3, final e4,
                    final e5, final e6, final e7, final e8, final e9,
                    final e10, final e11, final e12, final e13,
                  ) => [
                    e0,
                    e1.toString(),
                    e2.toString(),
                    e3.toString(),
                    e4.toString(),
                    e5.toString(),
                    e6.toString(),
                    e7.toPlainString(),
                    e8.toTimeZonedIso8601String(),
                    e9.toJson(),
                    e10.toJson().toString(),
                    e11.toBase64String(),
                    encodeUnknownFlatScalar(e12, context: r'Pair'),
                    e13.toTimeZonedIso8601String(),
                  ],
            }.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
          ''');
    });

    test(
      'tuple leaves off missing positions at the end and appends rest items',
      () {
        expectTuple(
          tupleFixture(
            context,
            [
              IntegerModel(context: context),
              DecimalModel(context: context),
              StringModel(context: context),
            ],
            requiredCount: 1,
            rest: DateModel(context: context),
          ),
          '''
            final result = switch (value) {
              (final e0, final e1, final e2, rest: final rest) => [
                    e0.toString(),
                    if (e1 != null || e2 != null || rest.isNotEmpty)
                      e1 == null ? '' : e1.toPlainString(),
                    if (e2 != null || rest.isNotEmpty) e2 ?? '',
                    for (final e in rest) e.toString(),
                  ],
            }.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
          ''',
        );
      },
    );

    test('tuple throws for every position without a text form', () {
      for (final model in modelsWithoutText(context)) {
        expectTuple(tupleFixture(context, [model]), '''
            final result = throw EncodingException(
              'Tuples with complex positions cannot be matrix-encoded',
            );
          ''');
      }
    });

    test('generates toMatrix call for StringModel', () {
      final model = StringModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for IntegerModel', () {
      final model = IntegerModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for BooleanModel', () {
      final model = BooleanModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for DateTimeModel', () {
      final model = DateTimeModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for EnumModel', () {
      final model = EnumModel<String>(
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for ClassModel', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'id',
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
          ),
        ],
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for List<String>', () {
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map and toMatrix call for List<int>', () {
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map<String>((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              alreadyEncoded: true,
            );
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map<String>(
              (e) => e == null
                  ? ''
                  : e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
            )
            .toList()
            .toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              alreadyEncoded: true,
            );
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map<String>(
              (e) => e == null
                  ? ''
                  : e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
            )
            .toList()
            .toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              alreadyEncoded: true,
            );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-guards each element for List<Base64Model?>', () {
      final model = ListModel(
        content: Base64Model(context: context),
        isContentNullable: true,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.map<String>((e) => e?.toBase64String() ?? '').toList().toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map and toMatrix call for List<Enum>', () {
      final enumModel = EnumModel(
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map<String>((e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8))
            .toList()
            .toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              alreadyEncoded: true,
            );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates EncodingException for List<Class>', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'id',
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
          ),
        ],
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
      final model = ListModel(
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = throw EncodingException('Lists with complex content cannot be matrix-encoded');
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates EncodingException for List<List<String>>', () {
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
      final model = ListModel(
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = throw EncodingException('Lists with complex content cannot be matrix-encoded');
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for OneOfModel', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Choice',
        models: [
          (discriminatorValue: 'i', model: IntegerModel(context: context)),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates toMatrix call for AliasModel wrapping StringModel', () {
      final model = AliasModel(
        name: 'MyString',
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates map and toMatrix call for List<OneOf>', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Choice',
        models: [
          (discriminatorValue: 'i', model: IntegerModel(context: context)),
          (discriminatorValue: 's', model: StringModel(context: context)),
        ],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final model = ListModel(
        content: oneOfModel,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value
            .map<String>(
              (e) => encodeAnyToUri(e, allowEmpty: allowEmpty, textEncoding: utf8),
            )
            .toList()
            .toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
              alreadyEncoded: true,
            );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates encodeAnyToMatrix call for AnyModel', () {
      final model = AnyModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = encodeAnyToMatrix(value, paramName, explode: explode, allowEmpty: allowEmpty);
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates runtime throw for NeverModel', () {
      final model = NeverModel(context: context, isNullable: false);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      expect(
        expression.accept(scopedEmitter).toString(),
        '''throw  _i1.EncodingException('Unsupported model type for matrix encoding.')''',
      );
    });

    test('generates runtime throw for List with NeverModel content', () {
      final model = ListModel(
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      expect(
        expression.accept(scopedEmitter).toString(),
        '''throw  _i1.EncodingException('Unsupported list content type for matrix encoding.')''',
      );
    });

    test('generates toMatrix for MapModel with StringModel values', () {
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
        }
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'generates map and toMatrix for MapModel with IntegerModel values',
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
        final expression = buildMatrixParameterExpression(
          refer('value'),
          model,
          paramName: refer('paramName'),
          explode: refer('explode'),
          allowEmpty: refer('allowEmpty'),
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
              .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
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
          name: 'User',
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
            'Map with complex value types cannot be matrix-encoded.',
          );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('generates toBase64String and toMatrix for Base64Model', () {
      final model = Base64Model(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
          final result = value.toBase64String().toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('generates toBase64String list content for List<Base64Model>', () {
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>((e) => e.toBase64String())
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>(
                (e) => e
                    .map(
                      (k, v) => MapEntry(k, PropertyValue.scalar(v.toString())),
                    )
                    .toMatrix(
                      paramName,
                      explode: explode,
                      allowEmpty: allowEmpty,
                    ),
              )
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                alreadyEncoded: true,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('encodes null as an empty item for array of a nullable map', () {
      final model = ListModel(
        content: MapModel(
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: true,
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>((e) => e == null ? '' : e.map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString()))).toMatrix(paramName, explode: explode, allowEmpty: allowEmpty))
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                alreadyEncoded: true,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('encodes null as an empty item for array of a nullable oneOf', () {
      final model = ListModel(
        content: OneOfModel(
          isDeprecated: false,
          context: context,
          name: 'Value',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
          ],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: allowEmpty, textEncoding: utf8))
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                alreadyEncoded: true,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('encodes null as an empty item for array of a nullable anyOf', () {
      final model = ListModel(
        content: AnyOfModel(
          isDeprecated: false,
          context: context,
          name: 'Value',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
          ],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: allowEmpty, textEncoding: utf8))
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                alreadyEncoded: true,
              );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });

    test('encodes null as an empty item for array of a nullable allOf', () {
      final model = ListModel(
        content: AllOfModel(
          isDeprecated: false,
          context: context,
          name: 'Value',
          models: [StringModel(context: context)],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
              .map<String>((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: allowEmpty, textEncoding: utf8))
              .toList()
              .toMatrix(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                alreadyEncoded: true,
              );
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
            name: 'User',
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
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
            'List of maps with complex value types cannot be matrix-encoded.',
          );
        }
      ''');

      expect(collapseWhitespace(generated), collapseWhitespace(expected));
    });
  });

  group('nullable receiver support', () {
    test('generates null-safe toMatrix for StringModel when isNullable', () {
      final model = StringModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
        isNullable: true,
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value?.toMatrix(
          paramName,
          explode: explode,
          allowEmpty: allowEmpty,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('generates null-safe toMatrix for ClassModel when isNullable', () {
      final model = ClassModel(
        name: 'MyClass',
        properties: [],
        isDeprecated: false,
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
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
        isNullable: true,
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value?.toMatrix(
          paramName,
          explode: explode,
          allowEmpty: allowEmpty,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'generates null-safe toMatrix for ListModel<String> when isNullable',
      () {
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
        final expression = buildMatrixParameterExpression(
          refer('value'),
          model,
          paramName: refer('paramName'),
          explode: refer('explode'),
          allowEmpty: refer('allowEmpty'),
          isNullable: true,
        );

        final generated = format(
          'final result = ${expression.accept(emitter)};',
        );
        const expected = '''
          final result = value?.toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
        ''';

        expect(
          collapseWhitespace(generated),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('uses null-safe access for AliasModel when isNullable', () {
      final model = AliasModel(
        name: 'MyAlias',
        model: StringModel(context: context),
        context: context,
        isNullable: true,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
        isNullable: true,
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value?.toMatrix(
          paramName,
          explode: explode,
          allowEmpty: allowEmpty,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });

    test('does not use null-safe when isNullable is false', () {
      final model = StringModel(context: context);
      final expression = buildMatrixParameterExpression(
        refer('value'),
        model,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      final generated = format('final result = ${expression.accept(emitter)};');
      const expected = '''
        final result = value.toMatrix(
          paramName,
          explode: explode,
          allowEmpty: allowEmpty,
        );
      ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format(expected)),
      );
    });
  });
}
