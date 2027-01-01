import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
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

  EnumModel<String> color() => EnumModel<String>(
    name: 'Color',
    values: {
      const EnumEntry(value: 'red', nameOverride: null),
      const EnumEntry(value: 'blue', nameOverride: null),
    },
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    fallbackValue: null,
    isNullable: false,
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

  MapModel map(String? name, Model valueModel) => MapModel(
    name: name,
    valueModel: valueModel,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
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

  AllOfModel allOf(String name, List<Model> models) => AllOfModel(
    name: name,
    models: models,
    context: context,
    additionalPropertiesPolicy: null,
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
    AllOfModel model,
    String expected, {
    bool useImmutableCollections = false,
  }) {
    final generator = AllOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'example',
      stableModelSorter: StableModelSorter(),
      useImmutableCollections: useImmutableCollections,
    );
    final generated = generator.generateClass(model);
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

  test('merges the properties of all object members', () {
    expectToParameterValue(allOf('Pet', [object('Cat'), object('Dog')]), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          ObjectParameterValue(this.cat.parameterProperties(allowEmpty: allowEmpty)),
          ObjectParameterValue(this.dog.parameterProperties(allowEmpty: allowEmpty)),
        ], typeName: r'Pet');
      ''');
  });

  test('merges the values of all simple members', () {
    expectToParameterValue(
      allOf('Pet', [color(), StringModel(context: context)]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          PropertyValue.scalar(this.color.toJson()),
          PropertyValue.scalar(this.string),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('encodes a byte member as base64', () {
    expectToParameterValue(allOf('Pet', [Base64Model(context: context)]), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          PropertyValue.scalar(this.tonikFile.toBase64String()),
        ], typeName: r'Pet');
      ''');
  });

  test('merges the values of nested composites', () {
    expectToParameterValue(
      allOf('Pet', [
        object('Cat'),
        oneOf('Animal', {StringModel(context: context): null}),
      ]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          ObjectParameterValue(this.cat.parameterProperties(allowEmpty: allowEmpty)),
          this.animal.toParameterValue(allowEmpty: allowEmpty),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('merges map entries with object properties', () {
    expectToParameterValue(
      allOf('Pet', [
        object('Cat'),
        map('Labels', StringModel(context: context)),
      ]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          ObjectParameterValue(this.cat.parameterProperties(allowEmpty: allowEmpty)),
          ObjectParameterValue(
            this.labels.map((k, v) => MapEntry(k, PropertyValue.scalar(v))),
          ),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends the items of a list member', () {
    expectToParameterValue(
      allOf('Pet', [list('Names', StringModel(context: context))]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          PropertyValue.array(this.names),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends the items of an immutable list member', () {
    expectToParameterValue(
      allOf('Pet', [list('Names', StringModel(context: context))]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          PropertyValue.array(this.names.unlock),
        ], typeName: r'Pet');
      ''',
      useImmutableCollections: true,
    );
  });

  test('skips a nullable member that is null', () {
    expectToParameterValue(
      allOf('Pet', [object('Cat', isNullable: true), object('Dog')]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          if (this.cat case final value?) ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)),
          ObjectParameterValue(this.dog.parameterProperties(allowEmpty: allowEmpty)),
        ], typeName: r'Pet');
      ''',
    );
  });

  test('sends an empty object when all object members are null', () {
    expectToParameterValue(allOf('Pet', [object('Cat', isNullable: true)]), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          if (this.cat case final value?) ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)),
        ], typeName: r'Pet') ?? ObjectParameterValue({});
      ''');
  });

  test('throws when all simple members are null', () {
    expectToParameterValue(
      allOf('Pet', [
        EnumModel<String>(
          name: 'Color',
          values: {const EnumEntry(value: 'red', nameOverride: null)},
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isNullable: true,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      ]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => mergeAllOfValues([
          if (this.color case final value?)
            PropertyValue.scalar(value.toJson()),
        ], typeName: r'Pet') ??
        (throw EncodingException(
          r'Cannot encode Pet: all properties are null',
        ));
      ''',
    );
  });

  test('throws when a member cannot be sent', () {
    expectToParameterValue(
      allOf('Pet', [
        BinaryModel(context: context),
        StringModel(context: context),
      ]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => throw EncodingException(
          r'Cannot encode Pet: binary data cannot be sent as a parameter.',
        );
      ''',
    );
  });

  test('throws for a nullable member that cannot be sent only when it '
      'is set', () {
    final files = list('Files', BinaryModel(context: context))
      ..isNullable = true;

    expectToParameterValue(
      allOf('Pet', [list('Names', StringModel(context: context)), files]),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([
            if (this.files != null)
              throw EncodingException(
                r'Cannot encode Pet: lists with complex content cannot be sent as a parameter.',
              ),
            PropertyValue.array(this.names),
          ], typeName: r'Pet');
      ''',
    );
  });

  test('sends nothing without members', () {
    expectToParameterValue(allOf('Pet', []), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => null;
      ''');
  });
}
