import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/parameter_value_expression_builder.dart';

void main() {
  late Context context;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() => context = Context.initial());

  Expression? build(Model model, {bool useImmutableCollections = false}) =>
      buildParameterValueExpression(
        refer('value'),
        model,
        context: 'Pet',
        useImmutableCollections: useImmutableCollections,
      );

  void expectValue(Expression? actual, String expected) {
    final library = Library(
      (b) => b.body.add(
        Class(
          (b) => b
            ..name = 'Pet'
            ..methods.add(
              Method(
                (b) => b
                  ..name = 'encode'
                  ..lambda = true
                  ..body = actual!.code,
              ),
            ),
        ),
      ),
    );
    expect(
      collapseWhitespace(
        format('${library.accept(DartEmitter(useNullSafetySyntax: true))}'),
      ),
      collapseWhitespace(format('class Pet { encode() => $expected; }')),
    );
  }

  ClassModel object() => ClassModel(
    name: 'Cat',
    properties: const [],
    unionKeys: const {},
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ListModel list(Model content, {bool isContentNullable = false}) => ListModel(
    name: null,
    content: content,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isContentNullable: isContentNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  MapModel map(Model valueModel) => MapModel(
    name: null,
    valueModel: valueModel,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  test('sends a null list item as empty text', () {
    expectValue(
      build(list(IntegerModel(context: context), isContentNullable: true)),
      """
      PropertyValue.array(
        value.map((e) => e == null ? '' : e.toString()).toList(),
      )""",
    );
  });

  test('sends byte list items as base64', () {
    expectValue(
      build(list(Base64Model(context: context))),
      'PropertyValue.array(value.map((e) => e.toBase64String()).toList())',
    );
  });

  test('unlocks an immutable map', () {
    expectValue(
      build(map(StringModel(context: context)), useImmutableCollections: true),
      '''
      ObjectParameterValue(
        value.unlock.map((k, v) => MapEntry(k, PropertyValue.scalar(v))),
      )''',
    );
  });

  test('cannot send values of any type', () {
    expect(build(AnyModel(context: context)), isNull);
  });

  test('cannot send a value that is never allowed', () {
    expect(build(NeverModel(context: context, isNullable: false)), isNull);
  });

  test('cannot send binary data', () {
    expect(build(BinaryModel(context: context)), isNull);
  });

  test('cannot send a list of objects', () {
    expect(build(list(object())), isNull);
  });

  test('cannot send a map of objects', () {
    expect(build(map(object())), isNull);
  });

  test('has no error for a value that can be sent', () {
    expect(
      () => buildUnsupportedParameterValueExpression(
        StringModel(context: context),
        className: 'Pet',
      ),
      throwsArgumentError,
    );
  });
}
