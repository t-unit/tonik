import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/to_form_query_parameter_expression_generator.dart';

void main() {
  group('buildToFormQueryParameterCode', () {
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

    QueryParameterObject createParameter({
      required String name,
      required String rawName,
      required Model model,
      required bool explode,
      required bool allowEmpty,
    }) => QueryParameterObject(
      name: name,
      rawName: rawName,
      description: null,
      model: model,
      isRequired: true,
      isDeprecated: false,
      serialization: QueryParameterStyle(
        encoding: QueryParameterEncoding.form,
        explode: explode,
        allowReserved: false,
      ),
      allowEmptyValue: allowEmpty,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    String emitCodes(BuiltStatements codes) {
      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = Block.of(codes.statements),
      );
      return format(method.accept(scopedEmitter).toString());
    }

    group('rawName with special characters', () {
      test('generates valid code when rawName contains single quote', () {
        final parameter = createParameter(
          name: 'filterParam',
          rawName: "filter's",
          model: StringModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('filterParam', parameter);

        final method = Method(
          (b) => b
            ..name = 'test'
            ..body = Block.of(codes.statements),
        );

        // Should not throw when formatting (valid Dart syntax)
        final generated = format(method.accept(emitter).toString());
        expect(generated, contains("filter's"));
      });

      test('generates valid code when rawName contains double quote', () {
        final parameter = createParameter(
          name: 'filterParam',
          rawName: 'filter"s',
          model: StringModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('filterParam', parameter);

        final method = Method(
          (b) => b
            ..name = 'test'
            ..body = Block.of(codes.statements),
        );

        final generated = format(method.accept(emitter).toString());
        expect(generated, contains('filter"s'));
      });
    });

    group('MapModel', () {
      test('generates form encoding for MapModel with StringModel values', () {
        final parameter = createParameter(
          name: 'mapParam',
          rawName: 'mapParam',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('mapParam', parameter);

        final generated = emitCodes(codes);
        final expected = format(r'''
          test() {
            _$entries.addAll(
              mapParam
                  .map(
                    (k, v) => _i1.MapEntry(
                      k,
                      _i2.PropertyValue.scalar(v)
                    )
                  )
                  .toForm(r'mapParam', explode: false, allowEmpty: true, textEncoding: _i3.utf8,),
            );
          }
        ''');

        expect(collapseWhitespace(generated), collapseWhitespace(expected));
      });

      test('generates form encoding for MapModel with IntegerModel values', () {
        final parameter = createParameter(
          name: 'mapParam',
          rawName: 'mapParam',
          model: MapModel(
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('mapParam', parameter);

        final generated = emitCodes(codes);
        final expected = format(r'''
          test() {
            _$entries.addAll(
              mapParam
                  .map(
                    (k, v) => _i1.MapEntry(
                      k,
                      _i2.PropertyValue.scalar(v.toString())
                    )
                  )
                  .toForm(r'mapParam', explode: false, allowEmpty: true, textEncoding: _i3.utf8,),
            );
          }
        ''');

        expect(collapseWhitespace(generated), collapseWhitespace(expected));
      });

      test(
        'generates encoding exception for MapModel with ClassModel values',
        () {
          final parameter = createParameter(
            name: 'mapParam',
            rawName: 'mapParam',
            model: MapModel(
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
            explode: false,
            allowEmpty: true,
          );

          final codes = buildToFormQueryParameterCode('mapParam', parameter);

          final generated = emitCodes(codes);
          final expected = format('''
          test() {
            throw _i1.EncodingException(
              r'ClassModel values have no flat representation for form query parameter mapParam',
            );
          }
        ''');

          expect(collapseWhitespace(generated), collapseWhitespace(expected));
        },
      );
    });

    group('unsupported model types generate runtime throws', () {
      test('Base64Model generates toBase64String form encoding', () {
        final parameter = createParameter(
          name: 'base64Param',
          rawName: 'base64Param',
          model: Base64Model(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('base64Param', parameter);

        final generated = emitCodes(codes);
        final expected = format(r'''
          test() {
            _$entries.addAll(
              base64Param.toBase64String().toForm(
                r'base64Param',
                explode: false,
                allowEmpty: true,
              textEncoding: _i1.utf8,),
            );
          }
        ''');

        expect(collapseWhitespace(generated), collapseWhitespace(expected));
      });

      test('AnyModel appends entries via encodeAnyToFormEntries', () {
        final parameter = createParameter(
          name: 'anyParam',
          rawName: 'anyParam',
          model: AnyModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('anyParam', parameter);

        final generated = emitCodes(codes);
        final expected = format(r'''
          test() {
            _$entries.addAll(
              _i1.encodeAnyToFormEntries(
                anyParam,
                name: r'anyParam',
                explode: false,
                allowEmpty: true,
              textEncoding: _i2.utf8,),
            );
          }
        ''');

        expect(collapseWhitespace(generated), collapseWhitespace(expected));
      });

      test('BinaryModel generates encoding exception', () {
        final parameter = createParameter(
          name: 'binaryParam',
          rawName: 'binaryParam',
          model: BinaryModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('binaryParam', parameter);

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException('Binary data cannot be form-encoded.')''',
            ),
          ),
        );
      });

      test('NeverModel generates encoding exception', () {
        final parameter = createParameter(
          name: 'neverParam',
          rawName: 'neverParam',
          model: NeverModel(context: context, isNullable: false),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('neverParam', parameter);

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException( 'Cannot encode NeverModel - this type does not permit any value.', );''',
            ),
          ),
        );
      });

      test('List with BinaryModel content generates encoding exception', () {
        final parameter = createParameter(
          name: 'binaryListParam',
          rawName: 'binaryListParam',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode(
          'binaryListParam',
          parameter,
        );

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException('Binary data cannot be form-encoded.')''',
            ),
          ),
        );
      });

      test(
        'List with Base64Model content generates toBase64String encoding',
        () {
          final parameter = createParameter(
            name: 'base64ListParam',
            rawName: 'base64ListParam',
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
            explode: false,
            allowEmpty: true,
          );

          final codes = buildToFormQueryParameterCode(
            'base64ListParam',
            parameter,
          );

          final generated = emitCodes(codes);
          final expected = format(r'''
            test() {
              _$entries.addAll(
                base64ListParam
                    .map((e) => e.toBase64String())
                    .toList()
                    .toForm(r'base64ListParam', explode: false, allowEmpty: true, textEncoding: _i1.utf8,),
              );
            }
          ''');

          expect(collapseWhitespace(generated), collapseWhitespace(expected));
        },
      );

      test('List with NeverModel content generates encoding exception', () {
        final parameter = createParameter(
          name: 'neverListParam',
          rawName: 'neverListParam',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode(
          'neverListParam',
          parameter,
        );

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException( 'Cannot encode List<NeverModel> - this type does not permit any value.', );''',
            ),
          ),
        );
      });

      test('AliasModel wrapping BinaryModel generates encoding exception', () {
        final parameter = createParameter(
          name: 'aliasParam',
          rawName: 'aliasParam',
          model: AliasModel(
            name: 'MyAlias',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('aliasParam', parameter);

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException( 'Unsupported model type for form query encoding.', );''',
            ),
          ),
        );
      });

      test('AliasModel wrapping ListModel with BinaryModel content '
          'generates encoding exception', () {
        final parameter = createParameter(
          name: 'aliasListParam',
          rawName: 'aliasListParam',
          model: AliasModel(
            name: 'MyAlias',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode(
          'aliasListParam',
          parameter,
        );

        final generated = emitCodes(codes);

        expect(
          collapseWhitespace(generated),
          contains(
            collapseWhitespace(
              '''throw _i1.EncodingException( 'Unsupported model type for form query encoding.', );''',
            ),
          ),
        );
      });
    });

    group('nullable list content', () {
      test('generates e?.toForm for exploded list '
          'with nullable content model', () {
        final parameter = createParameter(
          name: 'queryType',
          rawName: 'queryType',
          model: ListModel(
            content: AliasModel(
              name: 'NullableType',
              model: EnumModel<String>(
                name: 'MyEnum',
                values: {const EnumEntry(value: 'a', nameOverride: null)},
                isNullable: false,
                isDeprecated: false,
                context: context,
                examples: const [],
                nameOverride: null,
                description: null,
                defaultValue: null,
                fallbackValue: null,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              context: context,
              isNullable: true,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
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
          explode: true,
          allowEmpty: false,
        );

        final codes = buildToFormQueryParameterCode(
          'queryType',
          parameter,
          explode: true,
          allowEmpty: false,
        );

        final generated = emitCodes(codes);

        const expectedBody = r'''
            test() {
              _$entries.addAll(
                queryType
                    .map( (e) => e == null ? '' : e.uriEncode(allowEmpty: false, textEncoding: _i1.utf8), )
                    .toList()
                    .toForm(
                      r'queryType',
                      explode: true,
                      allowEmpty: false,
                      textEncoding: _i1.utf8, alreadyEncoded: true,
                    ),
              );
            }
          ''';

        expect(collapseWhitespace(generated), collapseWhitespace(expectedBody));
      });

      test('generates e.toForm for exploded list '
          'with non-nullable content model', () {
        final parameter = createParameter(
          name: 'values',
          rawName: 'values',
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
          explode: true,
          allowEmpty: false,
        );

        final codes = buildToFormQueryParameterCode(
          'values',
          parameter,
          explode: true,
          allowEmpty: false,
        );

        final generated = emitCodes(codes);

        const expectedBody = r'''
            test() {
              _$entries.addAll(
                values
                    .map((e) => e.uriEncode(allowEmpty: false, textEncoding: _i1.utf8))
                    .toList()
                    .toForm(
                      r'values',
                      explode: true,
                      allowEmpty: false,
                      textEncoding: _i1.utf8, alreadyEncoded: true,
                    ),
              );
            }
          ''';

        expect(collapseWhitespace(generated), collapseWhitespace(expectedBody));
      });
    });

    group('non-exploded list with nullable alias content', () {
      test('generates nullable map expression for list with nullable alias '
          'wrapping IntegerModel', () {
        final parameter = createParameter(
          name: 'ids',
          rawName: 'ids',
          model: ListModel(
            content: AliasModel(
              name: 'NullableInt',
              model: IntegerModel(context: context),
              context: context,
              isNullable: true,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToFormQueryParameterCode('ids', parameter);

        final generated = emitCodes(codes);

        const expectedBody = r'''
            test() {
              _$entries.addAll(
                ids
                    .map( (e) => e == null ? '' : e.uriEncode(allowEmpty: true, textEncoding: _i1.utf8), )
                    .toList()
                    .toForm( r'ids', explode: false, allowEmpty: true, textEncoding: _i1.utf8, alreadyEncoded: true, ),
              );
            }
          ''';

        expect(collapseWhitespace(generated), collapseWhitespace(expectedBody));
      });
    });
  });
}
