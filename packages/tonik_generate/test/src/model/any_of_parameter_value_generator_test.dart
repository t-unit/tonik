import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late Context context;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() => context = Context.initial());

  ClassModel object(String name, {bool isNullable = false}) => ClassModel(
    name: name,
    properties: const [],
    unionKeys: const {},
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: isNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ListModel list(
    String? name,
    Model content, {
    bool isContentNullable = false,
  }) => ListModel(
    name: name,
    content: content,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isContentNullable: isContentNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  OneOfModel oneOf(
    String name,
    Map<Model, String?> models, {
    String? discriminator,
  }) => OneOfModel(
    name: name,
    models: [
      for (final MapEntry(key: model, value: discriminatorValue)
          in models.entries)
        (discriminatorValue: discriminatorValue, model: model),
    ],
    discriminator: discriminator,
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AnyOfModel anyOf(
    String name,
    Map<Model, String?> models, {
    String? discriminator,
  }) => AnyOfModel(
    name: name,
    models: [
      for (final MapEntry(key: model, value: discriminatorValue)
          in models.entries)
        (discriminatorValue: discriminatorValue, model: model),
    ],
    discriminator: discriminator,
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  void expectToParameterValue(
    AnyOfModel model,
    String expected, {
    bool useImmutableCollections = false,
  }) {
    final generator = AnyOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'example',
      stableModelSorter: StableModelSorter(),
      useImmutableCollections: useImmutableCollections,
    );
    final generated = generator
        .generateClasses(model)
        .whereType<Class>()
        .firstWhere((c) => c.name == model.name);
    final method = generated.methods.singleWhere(
      (m) => m.name == 'toParameterValue',
    );
    final library = Library(
      (b) => b.body.add(
        Class(
          (b) => b
            ..name = generated.name
            ..methods.add(method),
        ),
      ),
    );
    expect(
      collapseWhitespace(
        format('${library.accept(DartEmitter(useNullSafetySyntax: true))}'),
      ),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  test('sends the simple members that are set', () {
    expectToParameterValue(
      anyOf('Pet', {
        StringModel(context: context): null,
        IntegerModel(context: context): null,
      }),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.int case final value?)
            (PropertyValue.scalar(value.toString()), null),
          if (this.string case final value?)
            (PropertyValue.scalar(value), null),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends an empty object when no object member is set', () {
    expectToParameterValue(
      anyOf('Pet', {object('Cat'): null, object('Dog'): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.cat case final value?) (ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)), null),
          if (this.dog case final value?) (ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)), null),
        ], typeName: r'Pet') ?? ObjectParameterValue({});
      ''',
    );
  });

  test('passes the discriminator value of each member', () {
    expectToParameterValue(
      anyOf('Pet', {
        object('Cat'): 'cat',
        StringModel(context: context): 'text',
      }, discriminator: 'type'),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.cat case final value?) (ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)), r'cat'),
          if (this.string case final value?)
            (PropertyValue.scalar(value), r'text'),
        ], typeName: r'Pet', discriminator: r'type');
      ''',
    );
  });

  test('sends the value of a nested composite', () {
    expectToParameterValue(
      anyOf('Pet', {
        oneOf('Animal', {StringModel(context: context): null}): null,
        StringModel(context: context): null,
      }),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.animal case final value?)
            (value.toParameterValue(allowEmpty: allowEmpty), null),
          if (this.string case final value?)
            (PropertyValue.scalar(value), null),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends the items of a list member', () {
    expectToParameterValue(
      anyOf('Pet', {list('Names', StringModel(context: context)): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.names case final value?) (PropertyValue.array(value), null),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends the items of an immutable list member', () {
    expectToParameterValue(
      anyOf('Pet', {list('Names', StringModel(context: context)): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.names case final value?)
            (PropertyValue.array(value.unlock), null),
        ], typeName: r'Pet');
      ''',
      useImmutableCollections: true,
    );
  });

  test('throws when a member that cannot be sent is set', () {
    expectToParameterValue(
      anyOf('Pet', {
        BinaryModel(context: context): null,
        StringModel(context: context): null,
      }),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([
          if (this.tonikFile != null)
            throw EncodingException(
              r'Cannot encode Pet: binary data cannot be sent as a parameter.',
            ),
          if (this.string case final value?)
            (PropertyValue.scalar(value), null),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends nothing without members', () {
    expectToParameterValue(anyOf('Pet', {}), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAnyOfValues([], typeName: r'Pet');
      ''');
  });
}
