import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/content_value_expression.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';

void main() {
  late Context context;
  late DartEmitter emitter;
  late NameManager nameManager;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  String emitEncodeMethod(BuiltExpression built) {
    final method = Method(
      (b) => b
        ..name = 'encode'
        ..returns = refer('String', 'dart:core')
        ..body = Block.of([
          ...spliceInlineHelpers(built.inlineFunctions),
          built.unsafeRawBody.returned.statement,
        ]),
    );
    final clazz = Class(
      (b) => b
        ..name = 'Temp'
        ..methods.add(method),
    );
    final library = Library((b) => b..body.add(clazz));
    return format(library.accept(emitter).toString());
  }

  BuiltExpression build(
    Model model,
    ContentSerialization content, {
    required bool allowEmpty,
  }) => buildContentUriValueExpression(
    refer('filter'),
    model,
    content,
    allowEmpty: allowEmpty,
    nameManager: nameManager,
    package: 'api',
    helperContext: InlineHelperContext(nameManager: nameManager),
    contextClass: 'listItems',
    contextProperty: 'filter',
    receiverIsPromotedNonNull: false,
  );

  test('json content serializes via toJson then percent-encodes as utf8', () {
    final model = ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
      examples: const [],
      name: 'Filter',
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final actual = emitEncodeMethod(
      build(
        model,
        const ContentSerialization(
          contentType: ContentType.json,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
        allowEmpty: false,
      ),
    );

    const expected = '''
      class Temp {
        String encode() {
          return jsonEncode(filter.toJson()).uriEncode(
            allowEmpty: false,
            textEncoding: utf8,
          );
        }
      }
    ''';
    expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
  });

  test('json content of a nullable model serializes null-aware', () {
    final model = AliasModel(
      name: null,
      model: ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: 'Filter',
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
      isNullable: true,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final actual = emitEncodeMethod(
      build(
        model,
        const ContentSerialization(
          contentType: ContentType.json,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
        allowEmpty: true,
      ),
    );

    const expected = '''
      class Temp {
        String encode() {
          return jsonEncode(filter?.toJson()).uriEncode(
            allowEmpty: true,
            textEncoding: utf8,
          );
        }
      }
    ''';
    expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
  });

  test('json content of an AnyModel names the parameter in errors', () {
    final actual = emitEncodeMethod(
      build(
        AnyModel(context: context),
        const ContentSerialization(
          contentType: ContentType.json,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
        allowEmpty: true,
      ),
    );

    const expected = '''
      class Temp {
        String encode() {
          return jsonEncode(
            encodeUnknownJson(filter, context: r'listItems.filter'),
          ).uriEncode(allowEmpty: true, textEncoding: utf8);
        }
      }
    ''';
    expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
  });

  test('text content percent-encodes with the declared charset', () {
    final actual = emitEncodeMethod(
      build(
        StringModel(context: context),
        const ContentSerialization(
          contentType: ContentType.text,
          textEncoding: TextEncoding.latin1,
          formEncoding: null,
        ),
        allowEmpty: true,
      ),
    );

    const expected = '''
      class Temp {
        String encode() {
          return filter.uriEncode(allowEmpty: true, textEncoding: latin1);
        }
      }
    ''';
    expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
  });

  group('form content', () {
    Property stringProperty(String name) => Property(
      name: name,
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

    ClassModel filterModel(List<Property> properties) => ClassModel(
      isDeprecated: false,
      context: context,
      properties: properties,
      examples: const [],
      name: 'Filter',
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    test('passes per-property encoding to the form string', () {
      final reserved = stringProperty('reserved');
      final actual = emitEncodeMethod(
        build(
          filterModel([reserved]),
          ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: {
              reserved: const FieldEncoding(
                allowReserved: true,
                style: null,
                explode: null,
              ),
            },
          ),
          allowEmpty: true,
        ),
      );

      const expected = r'''
        class Temp {
          String encode() {
            return filter
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                  fieldEncodings: <String, FormFieldEncoding>{
                    r'reserved': const FormFieldEncoding(allowReserved: true),
                  },
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&')
                .uriEncode(allowEmpty: true, textEncoding: utf8);
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('builds the form string in the declared charset and percent-encodes '
        'it as utf8', () {
      final actual = emitEncodeMethod(
        build(
          filterModel(const []),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.latin1,
            formEncoding: null,
          ),
          allowEmpty: false,
        ),
      );

      const expected = r'''
        class Temp {
          String encode() {
            return filter
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: latin1,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&')
                .uriEncode(allowEmpty: false, textEncoding: utf8);
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('sends the form string as a literal header value', () {
      final actual = emitEncodeMethod(
        buildContentHeaderValueExpression(
          refer('filter'),
          filterModel(const []),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          nameManager: nameManager,
          package: 'api',
          helperContext: InlineHelperContext(nameManager: nameManager),
          contextClass: 'listItems',
          contextProperty: 'filter',
          receiverIsPromotedNonNull: false,
        ),
      );

      const expected = r'''
        class Temp {
          String encode() {
            return filter
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&');
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    MapModel stringMap() => MapModel(
      name: null,
      valueModel: StringModel(context: context),
      context: context,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    ListModel listOf(Model content) => ListModel(
      content: content,
      context: context,
      name: null,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    test('percent-encodes the form string of a string map', () {
      final actual = emitEncodeMethod(
        build(
          stringMap(),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          allowEmpty: true,
        ),
      );

      const expected = r'''
        class Temp {
          String encode() {
            return filter
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&')
                .uriEncode(allowEmpty: true, textEncoding: utf8);
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('throws for a list of maps', () {
      final actual = emitEncodeMethod(
        build(
          listOf(stringMap()),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          allowEmpty: true,
        ),
      );

      const expected = '''
        class Temp {
          String encode() {
            return (throw EncodingException('Unsupported model type for form encoding.'));
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('throws for a list of lists', () {
      final actual = emitEncodeMethod(
        build(
          listOf(listOf(StringModel(context: context))),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          allowEmpty: true,
        ),
      );

      const expected = '''
        class Temp {
          String encode() {
            return (throw EncodingException('Unsupported model type for form encoding.'));
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });

    test('throws for a list of objects', () {
      final actual = emitEncodeMethod(
        build(
          listOf(filterModel(const [])),
          const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
          allowEmpty: true,
        ),
      );

      const expected = '''
        class Temp {
          String encode() {
            return (throw EncodingException('Unsupported model type for form encoding.'));
          }
        }
      ''';
      expect(collapseWhitespace(actual), collapseWhitespace(format(expected)));
    });
  });
}
