import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';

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
        ..body = buildSimpleValueExpression(
          refer('value'),
          model: model,
          isRequired: isRequired,
          nameManager: nameManager,
          explode: literalFalse,
          package: 'api',
          useImmutableCollections: true,
        ).expression.returned.statement,
    );
    return collapseWhitespace(format(method.accept(emitter).toString()));
  }

  test('wraps a required always-empty list', () {
    expect(
      decodeMethod(listOf(NeverModel(context: context, isNullable: false))),
      collapseWhitespace(
        format('''
          decode() {
            return IList(value.decodeSimpleStringList().map((e) => throw SimpleDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList());
          }
        '''),
      ),
    );
  });

  test('wraps an optional always-empty list and keeps null', () {
    expect(
      decodeMethod(
        listOf(NeverModel(context: context, isNullable: false)),
        isRequired: false,
      ),
      collapseWhitespace(
        format('''
          decode() {
            return switch (value.decodeSimpleNullableStringList()?.map((e) => throw SimpleDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList()) { null => null, final list => IList(list), };
          }
        '''),
      ),
    );
  });

  test('wraps an always-empty list with a named item schema once', () {
    expect(
      decodeMethod(
        listOf(aliasOf(NeverModel(context: context, isNullable: false))),
      ),
      collapseWhitespace(
        format('''
          decode() {
            return IList(value.decodeSimpleStringList().map((e) => throw SimpleDecodingException('Cannot decode List<NeverModel> - this type does not permit any value.')).toList());
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for a list of objects', () {
    expect(
      decodeMethod(listOf(lineItem())),
      collapseWhitespace(
        format('''
          decode() {
            return throw SimpleDecodingException('ClassModel is not supported in lists for simple decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for a list of aliased objects', () {
    expect(
      decodeMethod(listOf(aliasOf(lineItem()))),
      collapseWhitespace(
        format('''
          decode() {
            return throw SimpleDecodingException('ClassModel is not supported in lists for simple decoding.');
          }
        '''),
      ),
    );
  });

  test('throws a decoding exception for a list of always-empty lists', () {
    expect(
      decodeMethod(
        listOf(listOf(NeverModel(context: context, isNullable: false))),
      ),
      collapseWhitespace(
        format('''
          decode() {
            return throw SimpleDecodingException('Nested lists are not supported in simple decoding.');
          }
        '''),
      ),
    );
  });
}
