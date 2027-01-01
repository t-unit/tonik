import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/to_form_value_expression_generator.dart';

void main() {
  late Context context;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(
      useNullSafetySyntax: true,
      allocator: CorePrefixedAllocator(),
    );
  });

  String bodyOf(BuiltExpression built) {
    final method = Method(
      (b) => b
        ..name = 'test'
        ..body = built.expression.statement,
    );
    return format(method.accept(emitter).toString());
  }

  group('buildToFormValueExpression', () {
    test('nullable object body binds a non-null receiver before encoding', () {
      final model = ClassModel(
        name: 'Form',
        isNullable: true,
        isDeprecated: false,
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final result = buildToFormValueExpression(
        refer('value').property('value'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.latin1,
        explodeLiteral: false,
        allowEmptyLiteral: false,
      );
      final expected = format(r"""
        test() {
          () {
            final formValue = value.value;
            if (formValue == null) return '';
            return formValue
              .toForm('', explode: false, allowEmpty: false, useQueryComponent: true, textEncoding: _i1.latin1,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
          }();
        }
      """);
      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('alias inherits nullability from its object model', () {
      final model = AliasModel(
        name: 'FormAlias',
        model: ClassModel(
          name: 'Form',
          isNullable: true,
          isDeprecated: false,
          properties: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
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
      );
      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );
      final expected = format(r"""
        test() {
          () {
            final formValue = body;
            if (formValue == null) return '';
            return formValue
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
          }();
        }
      """);
      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('promoted nullable object uses the existing non-null receiver', () {
      final model = ClassModel(
        name: 'Form',
        isNullable: true,
        isDeprecated: false,
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
        receiverIsPromotedNonNull: true,
      );
      final expected = format(r"""
        test() {
          body
            .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
            .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
            .join('&');
        }
      """);
      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('nullable unsupported binary body preserves its encoding error', () {
      final result = buildToFormValueExpression(
        refer('body'),
        AliasModel(
          name: 'NullableBinary',
          model: BinaryModel(context: context),
          isNullable: true,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );
      final expected = format("""
        test() {
          throw _i1.EncodingException('Binary data cannot be form-encoded.');
        }
      """);
      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body expands entries to a joined key=value string', () {
      final model = ClassModel(
        name: 'Form',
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body threads a fieldEncodings map for flagged '
        'properties', () {
      final reserved = Property(
        name: 'reserved',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final plain = Property(
        name: 'plain',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [reserved, plain],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          reserved: const FieldEncoding(
            allowReserved: true,
            style: null,
            explode: null,
          ),
          plain: const FieldEncoding(
            allowReserved: false,
            style: null,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i1.utf8,fieldEncodings: <_i2.String, _i3.FormFieldEncoding>{
                  r'reserved': const  _i3.FormFieldEncoding(allowReserved: true),
                },
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits fieldEncodings when no property opts in', () {
      final plain = Property(
        name: 'plain',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [plain],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          plain: const FieldEncoding(
            allowReserved: false,
            style: null,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body excludes a read-only property from '
        'fieldEncodings', () {
      final hidden = Property(
        name: 'hidden',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isReadOnly: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [hidden],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          hidden: const FieldEncoding(
            allowReserved: true,
            style: null,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body threads a merged allowReserved and explode '
        'descriptor for a flagged array property', () {
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          tags: const FieldEncoding(
            allowReserved: true,
            style: null,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i1.utf8,fieldEncodings: <_i2.String, _i3.FormFieldEncoding>{
                  r'tags': const  _i3.FormFieldEncoding(
                    allowReserved: true,
                    explode: true,
                  ),
                },
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body explodes union arrays with mixed item schemas and no '
        'spec encoding', () {
      final tags = Property(
        name: 'tags',
        model: OneOfModel(
          name: 'Tags',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (
              discriminatorValue: null,
              model: ListModel(
                content: OneOfModel(
                  name: 'Tag',
                  models: [
                    (
                      discriminatorValue: null,
                      model: StringModel(context: context),
                    ),
                    (
                      discriminatorValue: null,
                      model: ClassModel(
                        name: 'TagObject',
                        properties: [],
                        context: context,
                        examples: const [],
                        isDeprecated: false,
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
                  isDeprecated: false,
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
            ),
          ],
          context: context,
          examples: const [],
          isDeprecated: false,
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i1.utf8,fieldEncodings: <_i2.String, _i3.FormFieldEncoding>{
                  r'tags': const  _i3.FormFieldEncoding(explode: true),
                },
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body explodes a tuple property like an array', () {
      Property tupleProperty(String name) => Property(
        name: name,
        model: TupleModel(
          name: 'Pair',
          elements: [
            TupleElement(
              model: IntegerModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
            TupleElement(
              model: StringModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
          ],
          rest: null,
          isRestNullable: false,
          rejectsExtraItems: false,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final exploded = tupleProperty('exploded');
      final joined = tupleProperty('joined');

      final result = buildToFormValueExpression(
        refer('body'),
        ClassModel(
          name: 'Form',
          isDeprecated: false,
          properties: [exploded, joined],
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
        useQueryComponent: true,
        encoding: {
          joined: const FieldEncoding(
            allowReserved: false,
            style: null,
            explode: false,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i1.utf8,fieldEncodings: <_i2.String, _i3.FormFieldEncoding>{
                  r'exploded': const  _i3.FormFieldEncoding(explode: true),
                },
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits explode for an array property with explicit '
        'explode false', () {
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          tags: const FieldEncoding(
            allowReserved: false,
            style: EncodingStyle.form,
            explode: false,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits explode for a spaceDelimited array property '
        'with explode unset', () {
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          tags: const FieldEncoding(
            allowReserved: false,
            style: EncodingStyle.spaceDelimited,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits explode for a pipeDelimited array property '
        'with explode unset', () {
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        encoding: {
          tags: const FieldEncoding(
            allowReserved: false,
            style: EncodingStyle.pipeDelimited,
            explode: null,
          ),
        },
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits explode for an array property with '
        'composite content', () {
      final item = ClassModel(
        name: 'Item',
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
      final tags = Property(
        name: 'tags',
        model: ListModel(
          content: item,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body omits explode for a scalar property', () {
      final name = Property(
        name: 'name',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [name],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ClassModel body excludes a read-only array property from explode '
        'descriptors', () {
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isReadOnly: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final model = ClassModel(
        name: 'Form',
        isDeprecated: false,
        properties: [tags],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('allOf body emits explode true for a member array property', () {
      final label = Property(
        name: 'label',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final tags = Property(
        name: 'tags',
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
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );
      final base = ClassModel(
        name: 'Base',
        isDeprecated: false,
        properties: [label],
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
      final tagged = ClassModel(
        name: 'Tagged',
        isDeprecated: false,
        properties: [tags],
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
      final model = AllOfModel(
        name: 'Form',
        models: [base, tagged],
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i1.utf8,fieldEncodings: <_i2.String, _i3.FormFieldEncoding>{
                  r'tags': const  _i3.FormFieldEncoding(explode: true),
                },
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('AnyModel body renders directly via encodeAnyToForm', () {
      final result = buildToFormValueExpression(
        refer('body'),
        AnyModel(context: context),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          _i1.encodeAnyToForm(
            body,
            explode: true,
            allowEmpty: true,
            useQueryComponent: true,
          textEncoding: _i2.utf8,);
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('AnyModel body omits useQueryComponent when false', () {
      final result = buildToFormValueExpression(
        refer('body'),
        AnyModel(context: context),
        useQueryComponent: false,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          _i1.encodeAnyToForm(body, explode: true, allowEmpty: true, textEncoding: _i2.utf8,);
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('string map body encodes each entry as a key=value pair', () {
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .map((k, v) => _i1.MapEntry(k, _i2.PropertyValue.scalar(v)))
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i3.utf8,
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('nullable string map body binds a non-null receiver before '
        'encoding', () {
      final model = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: true,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final result = buildToFormValueExpression(
        refer('value').property('value'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r"""
        test() {
          () {
            final formValue = value.value;
            if (formValue == null) return '';
            return formValue
                .map((k, v) => _i1.MapEntry(k, _i2.PropertyValue.scalar(v)))
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: _i3.utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&');
          }();
        }
      """);

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('immutable string map body is unlocked before encoding', () {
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
        useImmutableCollections: true,
      );

      final expected = format(r'''
        test() {
          body.unlock
              .map((k, v) => _i1.MapEntry(k, _i2.PropertyValue.scalar(v)))
              .toForm(
                '',
                explode: true,
                allowEmpty: true,
                useQueryComponent: true,
                textEncoding: _i3.utf8,
              )
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('map of lists body throws an encoding exception', () {
      final model = MapModel(
        valueModel: ListModel(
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
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          throw _i1.EncodingException('Unsupported model type for form encoding.');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('BinaryModel body throws an encoding exception', () {
      final result = buildToFormValueExpression(
        refer('body'),
        BinaryModel(context: context),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          throw _i1.EncodingException('Binary data cannot be form-encoded.');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('NeverModel body throws an encoding exception', () {
      final result = buildToFormValueExpression(
        refer('body'),
        NeverModel(context: context, isNullable: false),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          throw _i1.EncodingException(
            'Cannot encode NeverModel - this type does not permit any value.',
          );
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('list with complex content throws an unsupported encoding '
        'exception', () {
      final model = ListModel(
        content: ClassModel(
          name: 'Item',
          properties: const [],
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format('''
        test() {
          throw _i1.EncodingException(
            'Unsupported model type for form encoding.',
          );
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('StringModel body renders the bare value without a key', () {
      final result = buildToFormValueExpression(
        refer('body'),
        StringModel(context: context),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('IntegerModel body renders the bare value without a key', () {
      final result = buildToFormValueExpression(
        refer('body'),
        IntegerModel(context: context),
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('EnumModel body renders the bare value without a key', () {
      final model = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry<String>(value: 'active', nameOverride: null),
          const EnumEntry<String>(value: 'inactive', nameOverride: null),
        },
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
      );

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });

    test('ListModel body renders comma-joined values without a key', () {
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

      final result = buildToFormValueExpression(
        refer('body'),
        model,
        useQueryComponent: true,
        textEncoding: TextEncoding.utf8,
      );

      final expected = format(r'''
        test() {
          body
              .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: _i1.utf8,)
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''');

      expect(collapseWhitespace(bodyOf(result)), collapseWhitespace(expected));
    });
  });
}
