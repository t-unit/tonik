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

  ListModel listOf(Model content) => ListModel(
    content: content,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ClassModel lineItem() => ClassModel(
    name: 'LineItem',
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
  );

  AliasModel aliasOf(Model model) => AliasModel(
    name: 'Entry',
    model: model,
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

  String decodeMethod(ListModel model, {bool isRequired = true}) {
    final method = Method(
      (b) => b
        ..name = 'decode'
        ..body = buildFromFormValueExpression(
          refer('value'),
          model: model,
          isRequired: isRequired,
          nameManager: nameManager,
          package: 'api',
          useImmutableCollections: true,
        ).expression.returned.statement,
    );
    return collapseWhitespace(format(method.accept(emitter).toString()));
  }

  test('throws a decoding exception for an immutable list of objects', () {
    expect(
      decodeMethod(listOf(lineItem())),
      collapseWhitespace(
        format('''
          decode() {
            return throw FormDecodingException('ClassModel is not supported in lists for form decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for an optional immutable list of '
      'objects', () {
    expect(
      decodeMethod(listOf(lineItem()), isRequired: false),
      collapseWhitespace(
        format('''
          decode() {
            return throw FormDecodingException('ClassModel is not supported in lists for form decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for an immutable list of aliased '
      'objects', () {
    expect(
      decodeMethod(listOf(aliasOf(lineItem()))),
      collapseWhitespace(
        format('''
          decode() {
            return throw FormDecodingException('ClassModel is not supported in lists for form decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for an immutable list of lists', () {
    expect(
      decodeMethod(listOf(listOf(StringModel(context: context)))),
      collapseWhitespace(
        format('''
          decode() {
            return throw FormDecodingException('Nested lists are not supported in form decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for an immutable list of maps', () {
    final map = MapModel(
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

    expect(
      decodeMethod(listOf(map)),
      collapseWhitespace(
        format('''
          decode() {
            return throw FormDecodingException('Unsupported model type for form decoding.');
          }
        '''),
      ),
    );
  });
}
