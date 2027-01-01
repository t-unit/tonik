import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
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

  MapModel map(String name, Model valueModel, {bool isNullable = false}) =>
      MapModel(
        name: name,
        valueModel: valueModel,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: isNullable,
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
    OneOfModel model,
    String expected, {
    bool useImmutableCollections = false,
  }) {
    final generator = OneOfGenerator(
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

  test('sends the value of each simple variant', () {
    expectToParameterValue(
      oneOf('Pet', {
        StringModel(context: context): null,
        IntegerModel(context: context): null,
        color(): null,
      }),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetString(:final value) => PropertyValue.scalar(value),
          PetInt(:final value) => PropertyValue.scalar(value.toString()),
          PetColor(:final value) => PropertyValue.scalar(value.toJson()),
        };
      ''',
    );
  });

  test('sends the properties of an object variant', () {
    expectToParameterValue(
      oneOf('Pet', {object('Cat'): null, object('Dog'): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetCat(:final value) => ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)),
          PetDog(:final value) => ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)),
        };
      ''',
    );
  });

  test('adds the discriminator to object variants only', () {
    expectToParameterValue(
      oneOf('Pet', {
        object('Cat'): 'cat',
        StringModel(context: context): 'text',
      }, discriminator: 'type'),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetCat(:final value) => ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)).withDiscriminator(r'type', r'cat'),
          PetText(:final value) => PropertyValue.scalar(value),
        };
      ''',
    );
  });

  test('adds the discriminator to a map variant', () {
    expectToParameterValue(
      oneOf('Pet', {
        map('Labels', StringModel(context: context)): 'labels',
      }, discriminator: 'type'),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetLabels(:final value) => ObjectParameterValue(
            value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))),
          ).withDiscriminator(r'type', r'labels'),
        };
      ''',
    );
  });

  test('adds the discriminator to a nullable map variant unless it is '
      'null', () {
    expectToParameterValue(
      oneOf('Pet', {
        map('Labels', StringModel(context: context), isNullable: true):
            'labels',
      }, discriminator: 'type'),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetLabels(:final value) => value == null
              ? null
              : ObjectParameterValue(
                  value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))),
                ).withDiscriminator(r'type', r'labels'),
        };
      ''',
    );
  });

  test('adds the discriminator to the value of a nested composite', () {
    expectToParameterValue(
      oneOf('Pet', {
        anyOf('Animal', {object('Cat'): null}): 'animal',
      }, discriminator: 'type'),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetAnimal(:final value) => value
              .toParameterValue(allowEmpty: allowEmpty)
              ?.withDiscriminator(r'type', r'animal'),
        };
      ''',
    );
  });

  test('sends nothing for a null variant', () {
    expectToParameterValue(
      oneOf('Pet', {object('Cat', isNullable: true): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetCat(:final value) => value == null ? null : ObjectParameterValue(value.parameterProperties(allowEmpty: allowEmpty)),
        };
      ''',
    );
  });

  test('sends the items of a list variant', () {
    expectToParameterValue(
      oneOf('Pet', {list('Names', StringModel(context: context)): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetNames(:final value) => PropertyValue.array(value),
        };
      ''',
    );
  });

  test('sends the items of an immutable list variant', () {
    expectToParameterValue(
      oneOf('Pet', {list('Names', StringModel(context: context)): null}),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetNames(:final value) => PropertyValue.array(value.unlock),
        };
      ''',
      useImmutableCollections: true,
    );
  });

  test('throws only for the variant that cannot be sent', () {
    expectToParameterValue(
      oneOf('Pet', {
        AnyModel(context: context): null,
        BinaryModel(context: context): null,
        list('Cats', object('Cat')): null,
        StringModel(context: context): null,
      }),
      '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => switch (this) {
          PetUnknown() => throw EncodingException(
            r'Cannot encode Pet: values of any type cannot be sent as a parameter.',
          ),
          PetBinary() => throw EncodingException(
            r'Cannot encode Pet: binary data cannot be sent as a parameter.',
          ),
          PetCats() => throw EncodingException(
            r'Cannot encode Pet: lists with complex content cannot be sent as a parameter.',
          ),
          PetString(:final value) => PropertyValue.scalar(value),
        };
      ''',
    );
  });

  test('throws when there are no variants', () {
    expectToParameterValue(oneOf('Pet', {}), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) => throw EncodingException(r'Pet has no variants and cannot be encoded.');
      ''');
  });

  test('sends nothing for a null nested composite', () {
    final animal = anyOf('Animal', {StringModel(context: context): null})
      ..isNullable = true;

    expectToParameterValue(oneOf('Pet', {animal: null}), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          switch (this) {
            PetAnimal(:final value) =>
              value?.toParameterValue(allowEmpty: allowEmpty),
          };
      ''');
  });

  test('throws for a tuple with an object position', () {
    final pair = TupleModel(
      name: 'Pair',
      elements: [
        TupleElement(model: object('Cat'), isNullable: false, isRequired: true),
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
    );

    expectToParameterValue(oneOf('Pet', {pair: null}), '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          switch (this) {
            PetPair() => throw EncodingException(
              r'Cannot encode Pet: tuples with complex positions cannot be sent as a parameter.',
            ),
          };
      ''');
  });
}
