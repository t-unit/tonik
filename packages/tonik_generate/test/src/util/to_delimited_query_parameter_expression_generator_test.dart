import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/to_delimited_query_parameter_expression_generator.dart';

import 'tuple_test_fixtures.dart';

void main() {
  group('buildToDelimitedQueryParameterCode', () {
    late Context context;
    late DartEmitter emitter;

    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;

    setUp(() {
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    String emitStatements(BuiltStatements built) {
      final method = Method(
        (b) => b
          ..name = 'test'
          ..returns = refer('void')
          ..lambda = false
          ..body = Block.of(built.statements),
      );
      return format(method.accept(emitter).toString());
    }

    QueryParameterObject createParameter({
      required String name,
      required String rawName,
      required Model model,
      required bool explode,
      required bool allowEmpty,
      bool allowReserved = false,
    }) => QueryParameterObject(
      name: name,
      rawName: rawName,
      description: null,
      model: model,
      isRequired: true,
      isDeprecated: false,
      serialization: QueryParameterStyle(
        encoding: QueryParameterEncoding.spaceDelimited,
        explode: explode,
        allowReserved: allowReserved,
      ),
      allowEmptyValue: allowEmpty,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    group('enum and integer list items', () {
      EnumModel<String> stringEnum() => EnumModel<String>(
        isDeprecated: false,
        context: context,
        values: {
          const EnumEntry(value: 'high priority', nameOverride: null),
          const EnumEntry(value: 'low priority', nameOverride: null),
        },
        isNullable: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('generates spaceDelimited enum list (non-explode)', () {
        final parameter = createParameter(
          name: 'priorities',
          rawName: 'priorities',
          model: ListModel(
            content: stringEnum(),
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

        final codes = buildToDelimitedQueryParameterCode(
          'priorities',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in priorities
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'priorities', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates spaceDelimited enum list (explode)', () {
        final parameter = createParameter(
          name: 'priorities',
          rawName: 'priorities',
          model: ListModel(
            content: stringEnum(),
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
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'priorities',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in priorities
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toSpaceDelimited(
                      explode: true,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'priorities', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates spaceDelimited integer list (non-explode)', () {
        final parameter = createParameter(
          name: 'ids',
          rawName: 'ids',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'ids',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in ids
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'ids', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates pipeDelimited enum list (non-explode)', () {
        final parameter = createParameter(
          name: 'priorities',
          rawName: 'priorities',
          model: ListModel(
            content: stringEnum(),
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

        final codes = buildToDelimitedQueryParameterCode(
          'priorities',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in priorities
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'priorities', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates pipeDelimited enum list (explode)', () {
        final parameter = createParameter(
          name: 'priorities',
          rawName: 'priorities',
          model: ListModel(
            content: stringEnum(),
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
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'priorities',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in priorities
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: true,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'priorities', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates pipeDelimited integer list (non-explode)', () {
        final parameter = createParameter(
          name: 'ids',
          rawName: 'ids',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'ids',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in ids
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'ids', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('base64 list items', () {
      test('pipeDelimited list encodes the base64 text of each item', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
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

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('spaceDelimited list encodes the base64 text of each item', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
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

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('explode list encodes the base64 text of each item', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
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
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: true,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('null items encode as empty strings', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
          model: ListModel(
            content: Base64Model(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e == null ? '' : e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('allowReserved is passed to each item', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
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
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8, allowReserved: true))
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('alias to base64 encodes the base64 text of each item', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
          model: ListModel(
            content: AliasModel(
              name: 'Hash',
              model: Base64Model(context: context),
              nameOverride: null,
              description: null,
              isDeprecated: false,
              context: context,
              examples: const [],
              defaultValue: null,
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in hashes
                    .map((e) => e.toBase64String().uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'hashes', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('nullable list content', () {
      test('null-guards each element for List<String?>', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
          model: ListModel(
            content: StringModel(context: context),
            isContentNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags
                    .map((e) => e == null ? '' : e.uriEncode(allowEmpty: true, textEncoding: utf8),)
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('null-guards each element for List<int?>', () {
        final parameter = createParameter(
          name: 'ids',
          rawName: 'ids',
          model: ListModel(
            content: IntegerModel(context: context),
            isContentNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'ids',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in ids
                    .map((e) => e == null ? '' : e.uriEncode(allowEmpty: true, textEncoding: utf8),)
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'ids', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('nullable composite list content', () {
      test('joins null oneOf items as empty strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: OneOfModel(
              isDeprecated: false,
              name: 'Choice',
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: IntegerModel(context: context),
                ),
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
            ),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: pipeDelimited encoding requires simple encoding shape',
                    );
                  }
                }
                for (final value in items
                    .map((item) => item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8),)
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'items', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('explodes null oneOf items as empty strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: OneOfModel(
              isDeprecated: false,
              name: 'Choice',
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: IntegerModel(context: context),
                ),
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
            ),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: pipeDelimited encoding requires simple encoding shape',
                    );
                  }
                  _$entries.add((
                    name: r'items',
                    value: item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8),
                  ));
                }
              }
            '''),
          ),
        );
      });

      test('joins null anyOf items as empty strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: AnyOfModel(
              isDeprecated: false,
              name: 'Choice',
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: IntegerModel(context: context),
                ),
              ],
              context: context,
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
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: spaceDelimited encoding requires simple encoding shape',
                    );
                  }
                }
                for (final value in items
                    .map((item) => item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8),)
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'items', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('explodes null allOf items as empty strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: AllOfModel(
              isDeprecated: false,
              name: 'Choice',
              models: [
                StringModel(context: context),
                StringModel(context: context),
              ],
              context: context,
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
          ),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: spaceDelimited encoding requires simple encoding shape',
                    );
                  }
                  _$entries.add((
                    name: r'items',
                    value: item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8),
                  ));
                }
              }
            '''),
          ),
        );
      });

      test('joins null items of a nullable alias as empty strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: AliasModel(
              name: 'MaybeChoice',
              model: OneOfModel(
                isDeprecated: false,
                name: 'Choice',
                models: [
                  (
                    discriminatorValue: null,
                    model: StringModel(context: context),
                  ),
                  (
                    discriminatorValue: null,
                    model: IntegerModel(context: context),
                  ),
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
              ),
              context: context,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
              isNullable: true,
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

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: pipeDelimited encoding requires simple encoding shape',
                    );
                  }
                }
                for (final value in items
                    .map((item) => item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8),)
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
                  _$entries.add((name: r'items', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('explodes null oneOf items with allowReserved', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
          model: ListModel(
            content: OneOfModel(
              isDeprecated: false,
              name: 'Choice',
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: IntegerModel(context: context),
                ),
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
            ),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item != null && item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: pipeDelimited encoding requires simple encoding shape',
                    );
                  }
                  _$entries.add((
                    name: r'items',
                    value: item == null ? '' : item.uriEncode(allowEmpty: true, textEncoding: utf8, allowReserved: true),
                  ));
                }
              }
            '''),
          ),
        );
      });
    });

    group('special characters in rawName', () {
      test('generates valid code when rawName contains single quote '
          '(non-explode)', () {
        final parameter = createParameter(
          name: 'filterParam',
          rawName: "filter's",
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'filterParam',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in filterParam.toSpaceDelimited(
                  explode: false,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'filter%27s', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('generates valid code when rawName contains single quote '
          '(explode)', () {
        final parameter = createParameter(
          name: 'filterParam',
          rawName: "filter's",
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
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'filterParam',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in filterParam.toSpaceDelimited(
                  explode: true,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'filter%27s', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('allowReserved', () {
      test('spaceDelimited string list carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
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
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toSpaceDelimited(
                  explode: false,
                  allowEmpty: true,
                  allowReserved: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('spaceDelimited string list omits allowReserved by default', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toSpaceDelimited(
                  explode: false,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('pipeDelimited string list carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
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
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toPipeDelimited(
                  explode: false,
                  allowEmpty: true,
                  allowReserved: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('pipeDelimited string list omits allowReserved by default', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toPipeDelimited(
                  explode: false,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('spaceDelimited scalar list carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'ids',
          rawName: 'ids',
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
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'ids',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value
                    in ids
                        .map(
                          (e) => e.uriEncode(
                            allowEmpty: true,
                            textEncoding: utf8,
                            allowReserved: true,
                          ),
                        )
                        .toList()
                        .toSpaceDelimited(
                          explode: false,
                          allowEmpty: true,
                          alreadyEncoded: true,
                        )) {
                  _$entries.add((name: r'ids', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('spaceDelimited nullable string list threads allowReserved '
          'through the null guard', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'a&b=c+d%20\n',
          model: ListModel(
            content: StringModel(context: context),
            isContentNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
                void test() {
                  for (final value
                      in tags
                          .map(
                            (e) => e == null
                                ? ''
                                : e.uriEncode(
                                    allowEmpty: true,
                                    textEncoding: utf8,
                                    allowReserved: true,
                                  ),
                          )
                          .toList()
                          .toSpaceDelimited(
                            explode: false,
                            allowEmpty: true,
                            alreadyEncoded: true,
                          )) {
                    _$entries.add((name: r'a%26b%3Dc%2Bd%2520%0A', value: value));
                  }
                }
              '''),
          ),
        );
      });

      test('pipeDelimited nullable string list threads allowReserved '
          'through the null guard', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
          model: ListModel(
            content: StringModel(context: context),
            isContentNullable: true,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
                void test() {
                  for (final value
                      in tags
                          .map(
                            (e) => e == null
                                ? ''
                                : e.uriEncode(
                                    allowEmpty: true,
                                    textEncoding: utf8,
                                    allowReserved: true,
                                  ),
                          )
                          .toList()
                          .toPipeDelimited(
                            explode: false,
                            allowEmpty: true,
                            alreadyEncoded: true,
                          )) {
                    _$entries.add((name: r'tags', value: value));
                  }
                }
              '''),
          ),
        );
      });

      test(
        'enum list threads allowReserved into each item uriEncode when set',
        () {
          final parameter = createParameter(
            name: 'priorities',
            rawName: 'priorities',
            model: ListModel(
              content: EnumModel<String>(
                isDeprecated: false,
                context: context,
                values: {
                  const EnumEntry(value: 'high priority', nameOverride: null),
                  const EnumEntry(value: 'low priority', nameOverride: null),
                },
                isNullable: false,
                examples: const [],
                name: null,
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
            explode: false,
            allowEmpty: true,
            allowReserved: true,
          );

          final codes = buildToDelimitedQueryParameterCode(
            'priorities',
            parameter,
            encoding: QueryParameterEncoding.spaceDelimited,
            allowReserved: true,
          );

          final code = emitStatements(codes);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
                void test() {
                  for (final value
                      in priorities
                          .map(
                            (e) => e.uriEncode(
                              allowEmpty: true,
                              textEncoding: utf8,
                              allowReserved: true,
                            ),
                          )
                          .toList()
                          .toSpaceDelimited(
                            explode: false,
                            allowEmpty: true,
                            alreadyEncoded: true,
                          )) {
                    _$entries.add((name: r'priorities', value: value));
                  }
                }
              '''),
            ),
          );
        },
      );

      test('composition list threads allowReserved into each item uriEncode '
          'when set', () {
        final parameter = createParameter(
          name: 'items',
          rawName: "a&b=c+d!'()*",
          model: ListModel(
            content: OneOfModel(
              isDeprecated: false,
              name: 'Item',
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: IntegerModel(context: context),
                ),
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
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'items',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final item in items) {
                  if (item.currentEncodingShape != EncodingShape.simple) {
                    throw EncodingException(
                      r'Parameter items: spaceDelimited encoding requires simple encoding shape',
                    );
                  }
                }
                for (final value
                    in items
                        .map(
                          (item) => item.uriEncode(
                            allowEmpty: true,
                            textEncoding: utf8,
                            allowReserved: true,
                          ),
                        )
                        .toList()
                        .toSpaceDelimited(
                          explode: false,
                          allowEmpty: true,
                          alreadyEncoded: true,
                        )) {
                  _$entries.add((name: r'a%26b%3Dc%2Bd%21%27%28%29%2A', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('object parameters', () {
      ClassModel colorClass() => ClassModel(
        name: 'Color',
        properties: const [],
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

      test('pipeDelimited object (non-explode) encodes itself', () {
        final parameter = createParameter(
          name: 'color',
          rawName: 'color',
          model: colorClass(),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'color',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  color.toPipeDelimited(r'color', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('spaceDelimited object (non-explode) encodes itself', () {
        final parameter = createParameter(
          name: 'coord',
          rawName: 'coord',
          model: colorClass(),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'coord',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  coord.toSpaceDelimited(r'coord', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('object threads allowReserved into the encoding call', () {
        final parameter = createParameter(
          name: 'color',
          rawName: 'color',
          model: colorClass(),
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'color',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  color.toPipeDelimited(
                        r'color',
                        allowEmpty: true,
                        allowReserved: true,
                      ),
                );
              }
            '''),
          ),
        );
      });

      test('explode object throws the specification-undefined exception', () {
        final parameter = createParameter(
          name: 'color',
          rawName: 'color',
          model: colorClass(),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'color',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter color: pipeDelimited encoding of objects with explode: true is not defined by the specification',
                );
              }
            '''),
          ),
        );
      });
    });

    group('tuples', () {
      void expectTuple(TupleModel model, String expected) => expect(
        collapseWhitespace(
          emitStatements(
            buildToDelimitedQueryParameterCode(
              'pair',
              createParameter(
                name: 'pair',
                rawName: 'pair',
                model: model,
                explode: false,
                allowEmpty: true,
              ),
              encoding: QueryParameterEncoding.pipeDelimited,
            ),
          ),
        ),
        collapseWhitespace(format(expected)),
        reason: '${model.elements.first.model}',
      );

      test('tuple converts each position with the encoder for its type', () {
        expectTuple(tupleFixture(context, textModels(context)), r'''
              void test() {
                for (final value in switch (pair) {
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
                    encodeUnknownFlatScalar(e12, context: r'pair'),
                    e13.toTimeZonedIso8601String(),
                  ],
                }.toPipeDelimited(explode: false, allowEmpty: true)) {
                  _$entries.add((name: r'pair', value: value));
                }
              }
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
            r'''
              void test() {
                for (final value in switch (pair) {
                  (final e0, final e1, final e2, rest: final rest) => [
                    e0.toString(),
                    if (e1 != null || e2 != null || rest.isNotEmpty)
                      e1 == null ? '' : e1.toPlainString(),
                    if (e2 != null || rest.isNotEmpty) e2 ?? '',
                    for (final e in rest) e.toString(),
                  ],
                }.toPipeDelimited(explode: false, allowEmpty: true)) {
                  _$entries.add((name: r'pair', value: value));
                }
              }
            ''',
          );
        },
      );

      test('tuple throws for every position without a text form', () {
        for (final model in modelsWithoutText(context)) {
          expectTuple(tupleFixture(context, [model]), '''
              void test() {
                throw EncodingException(
                  r'Parameter pair: pipeDelimited encoding does not support tuples with complex positions',
                );
              }
            ''');
        }
      });
    });

    group('unsupported models', () {
      test('primitive throws the array-and-object-only exception', () {
        final parameter = createParameter(
          name: 'name',
          rawName: 'name',
          model: StringModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'name',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter name: spaceDelimited encoding supports only array and object types',
                );
              }
            '''),
          ),
        );
      });

      test('enum throws the array-and-object-only exception', () {
        final parameter = createParameter(
          name: 'status',
          rawName: 'status',
          model: EnumModel<String>(
            isDeprecated: false,
            context: context,
            values: {
              const EnumEntry(value: 'active', nameOverride: null),
              const EnumEntry(value: 'inactive', nameOverride: null),
            },
            isNullable: false,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'status',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter status: pipeDelimited encoding supports only array and object types',
                );
              }
            '''),
          ),
        );
      });

      test('list of raw binary items throws the list content exception', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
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

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter hashes: pipeDelimited encoding does not support list content type',
                );
              }
            '''),
          ),
        );
      });

      test('list of objects throws the list content exception', () {
        final parameter = createParameter(
          name: 'hashes',
          rawName: 'hashes',
          model: ListModel(
            content: ClassModel(
              isDeprecated: false,
              name: 'Hash',
              properties: const [],
              patternProperties: const [],
              additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
              context: context,
              examples: const [],
              description: null,
              nameOverride: null,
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
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'hashes',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter hashes: pipeDelimited encoding does not support list content type',
                );
              }
            '''),
          ),
        );
      });
    });

    group('alias resolving to list', () {
      test('spaceDelimited alias to string list emits the list path', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
          model: AliasModel(
            name: 'TagList',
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
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toSpaceDelimited(
                  explode: false,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });

      test('pipeDelimited alias to string list emits the list path', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
          model: AliasModel(
            name: 'TagList',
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
          ),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'tags',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                for (final value in tags.toPipeDelimited(
                  explode: false,
                  allowEmpty: true,
                )) {
                  _$entries.add((name: r'tags', value: value));
                }
              }
            '''),
          ),
        );
      });
    });

    group('map parameters', () {
      test('spaceDelimited Map<String, String> flattens via '
          'buildMapPropertyValueConversion', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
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

        final codes = buildToDelimitedQueryParameterCode(
          'filter',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  filter
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                      .toSpaceDelimited(r'filter', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('pipeDelimited Map<String, int> flattens via '
          'buildMapPropertyValueConversion', () {
        final parameter = createParameter(
          name: 'counts',
          rawName: 'counts',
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

        final codes = buildToDelimitedQueryParameterCode(
          'counts',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  counts
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString())))
                      .toPipeDelimited(r'counts', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('map with complex value type throws the unsupported-complex-value '
          'exception', () {
        final parameter = createParameter(
          name: 'nested',
          rawName: 'nested',
          model: MapModel(
            valueModel: ClassModel(
              name: 'Inner',
              properties: const [],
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

        final codes = buildToDelimitedQueryParameterCode(
          'nested',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter nested: pipeDelimited encoding does not support Map types with complex values',
                );
              }
            '''),
          ),
        );
      });

      test('explode map throws the specification-undefined exception', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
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
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'filter',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter filter: pipeDelimited encoding of objects with explode: true is not defined by the specification',
                );
              }
            '''),
          ),
        );
      });
    });

    group('composite parameters', () {
      OneOfModel allSimpleOneOf() => OneOfModel(
        name: 'SimpleVariant',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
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

      OneOfModel allComplexOneOf() => OneOfModel(
        name: 'ComplexVariant',
        isDeprecated: false,
        models: [
          (
            discriminatorValue: null,
            model: ClassModel(
              name: 'ClassA',
              properties: const [],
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
            ),
          ),
          (
            discriminatorValue: null,
            model: ClassModel(
              name: 'ClassB',
              properties: const [],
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
            ),
          ),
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

      OneOfModel mixedOneOf() => OneOfModel(
        name: 'MixedVariant',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (
            discriminatorValue: null,
            model: ClassModel(
              name: 'ClassA',
              properties: const [],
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
            ),
          ),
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

      test('oneOf passes explode on (pipeDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: OneOfModel(
            name: 'Variant',
            isDeprecated: false,
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (
                discriminatorValue: null,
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
              ),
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
          ),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toPipeDelimited(
                    r'variant',
                    allowEmpty: true,
                    explode: true,
                  ),
                );
              }
            '''),
          ),
        );
      });

      test('anyOf passes explode on (spaceDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: AnyOfModel(
            name: 'Variant',
            isDeprecated: false,
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (
                discriminatorValue: null,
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
              ),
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
          ),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toSpaceDelimited(
                    r'variant',
                    allowEmpty: true,
                    explode: true,
                  ),
                );
              }
            '''),
          ),
        );
      });

      test('allOf passes explode on (pipeDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: AllOfModel(
            name: 'Variant',
            isDeprecated: false,
            models: [
              ListModel(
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
            ],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toPipeDelimited(
                    r'variant',
                    allowEmpty: true,
                    explode: true,
                  ),
                );
              }
            '''),
          ),
        );
      });

      test('all-simple oneOf encodes itself (pipeDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: allSimpleOneOf(),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toPipeDelimited(r'variant', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('all-complex oneOf encodes itself (pipeDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: allComplexOneOf(),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toPipeDelimited(r'variant', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });

      test('mixed oneOf encodes itself (spaceDelimited)', () {
        final parameter = createParameter(
          name: 'variant',
          rawName: 'variant',
          model: mixedOneOf(),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'variant',
          parameter,
          encoding: QueryParameterEncoding.spaceDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  variant.toSpaceDelimited(r'variant', allowEmpty: true),
                );
              }
            '''),
          ),
        );
      });
    });

    group('any parameters', () {
      test('pipeDelimited AnyModel dispatches to encodeAnyToPipeDelimited', () {
        final parameter = createParameter(
          name: 'data',
          rawName: 'data',
          model: AnyModel(context: context),
          explode: false,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'data',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  encodeAnyToPipeDelimited(
                    data,
                    r'data',
                    allowEmpty: true,
                  ),
                );
              }
            '''),
          ),
        );
      });

      test(
        'spaceDelimited AnyModel dispatches to encodeAnyToSpaceDelimited',
        () {
          final parameter = createParameter(
            name: 'data',
            rawName: 'data',
            model: AnyModel(context: context),
            explode: false,
            allowEmpty: true,
          );

          final codes = buildToDelimitedQueryParameterCode(
            'data',
            parameter,
            encoding: QueryParameterEncoding.spaceDelimited,
          );

          final code = emitStatements(codes);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                _$entries.addAll(
                  encodeAnyToSpaceDelimited(
                    data,
                    r'data',
                    allowEmpty: true,
                  ),
                );
              }
            '''),
            ),
          );
        },
      );

      test('AnyModel threads allowReserved into encodeAnyToPipeDelimited', () {
        final parameter = createParameter(
          name: 'data',
          rawName: 'data',
          model: AnyModel(context: context),
          explode: false,
          allowEmpty: true,
          allowReserved: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'data',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          allowReserved: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                _$entries.addAll(
                  encodeAnyToPipeDelimited(
                    data,
                    r'data',
                    allowEmpty: true,
                    allowReserved: true,
                  ),
                );
              }
            '''),
          ),
        );
      });

      test('explode AnyModel throws the specification-undefined exception', () {
        final parameter = createParameter(
          name: 'data',
          rawName: 'data',
          model: AnyModel(context: context),
          explode: true,
          allowEmpty: true,
        );

        final codes = buildToDelimitedQueryParameterCode(
          'data',
          parameter,
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: true,
        );

        final code = emitStatements(codes);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
              void test() {
                throw EncodingException(
                  r'Parameter data: pipeDelimited encoding of objects with explode: true is not defined by the specification',
                );
              }
            '''),
          ),
        );
      });
    });
  });
}
