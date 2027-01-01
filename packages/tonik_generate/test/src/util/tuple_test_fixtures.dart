import 'package:tonik_core/tonik_core.dart';

/// A tuple whose first [requiredCount] positions are required, or all of them
/// when it is left out.
TupleModel tupleFixture(
  Context context,
  List<Model> positions, {
  int? requiredCount,
  Model? rest,
}) => TupleModel(
  name: 'Pair',
  elements: [
    for (final (index, model) in positions.indexed)
      TupleElement(
        model: model,
        isNullable: false,
        isRequired: index < (requiredCount ?? positions.length),
      ),
  ],
  rest: rest,
  isRestNullable: false,
  rejectsExtraItems: false,
  context: context,
  examples: const [],
  nameOverride: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

/// One model of every type that can be written as a single text value.
List<Model> textModels(Context context) => [
  StringModel(context: context),
  IntegerModel(context: context),
  DoubleModel(context: context),
  NumberModel(context: context),
  BooleanModel(context: context),
  UriModel(context: context),
  DateModel(context: context),
  DecimalModel(context: context),
  DateTimeModel(context: context),
  _enum<String>(context, 'Color', 'red'),
  _enum<int>(context, 'Level', 1),
  Base64Model(context: context),
  AnyModel(context: context),
  AliasModel(
    name: 'Since',
    model: DateTimeModel(context: context),
    context: context,
    isNullable: false,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
    description: null,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
  ),
];

/// One model of every kind that cannot be written as a single text value.
List<Model> modelsWithoutText(Context context) => [
  BinaryModel(context: context),
  NeverModel(context: context, isNullable: false),
  tupleFixture(context, [IntegerModel(context: context)]),
  ListModel(
    content: IntegerModel(context: context),
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  ),
  MapModel(
    valueModel: IntegerModel(context: context),
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  ),
  ClassModel(
    name: 'Pet',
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
];

EnumModel<T> _enum<T>(Context context, String name, T value) => EnumModel<T>(
  name: name,
  values: {EnumEntry(value: value, nameOverride: null)},
  context: context,
  isDeprecated: false,
  isNullable: false,
  examples: const [],
  nameOverride: null,
  description: null,
  defaultValue: null,
  fallbackValue: null,
  isReadOnly: false,
  isWriteOnly: false,
);
