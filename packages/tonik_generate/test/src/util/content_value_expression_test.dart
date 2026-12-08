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
}
