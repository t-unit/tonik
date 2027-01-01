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

  AliasModel alias(String name, Model model) => AliasModel(
    name: name,
    model: model,
    isNullable: false,
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
    description: null,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  void expectImmutableListDecoder(
    Model content,
    String expected, {
    bool isRequired = true,
  }) {
    final method = Method(
      (b) => b
        ..name = 'decode'
        ..body = buildFromFormValueExpression(
          refer('value'),
          model: ListModel(
            content: content,
            isContentNullable: false,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isRequired: isRequired,
          nameManager: nameManager,
          package: 'api',
          contextProperty: 'items',
          useImmutableCollections: true,
        ).expression.returned.statement,
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  }

  test('decodes string alias items into an immutable list', () {
    expectImmutableListDecoder(alias('Tag', StringModel(context: context)), '''
      decode() {
        return IList(value.decodeFormStringList(context: r'items'));
      }
    ''');
  });

  test('decodes string alias items into an optional immutable list', () {
    expectImmutableListDecoder(
      alias('Tag', StringModel(context: context)),
      isRequired: false,
      '''
      decode() {
        return switch (value.decodeFormNullableStringList(context: r'items')) { null => null, final list => IList(list), };
      }
    ''',
    );
  });

  test('decodes items of an alias to an alias into an immutable list', () {
    expectImmutableListDecoder(
      alias('TagAlias', alias('Tag', StringModel(context: context))),
      '''
      decode() {
        return IList(value.decodeFormStringList(context: r'items'));
      }
    ''',
    );
  });

  test('decodes integer alias items into an immutable list', () {
    expectImmutableListDecoder(
      alias('Count', IntegerModel(context: context)),
      '''
      decode() {
        return IList(value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormInt(context: r'items')).toList());
      }
    ''',
    );
  });

  test('decodes date alias items into an immutable list', () {
    expectImmutableListDecoder(alias('Day', DateModel(context: context)), '''
      decode() {
        return IList(value.decodeSimpleStringList(context: r'items').map((e) => e.decodeFormDate(context: r'items')).toList());
      }
    ''');
  });
}
