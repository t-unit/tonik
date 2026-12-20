import 'package:tonik_core/tonik_core.dart';

/// Builds a [TupleElement] for tuple tests.
TupleElement tupleElement(
  Model model, {
  bool isNullable = false,
  bool isRequired = true,
}) =>
    TupleElement(model: model, isNullable: isNullable, isRequired: isRequired);

/// Builds a [TupleModel] for tuple tests.
TupleModel tupleModel(
  List<TupleElement> elements, {
  required Context context,
  String? name,
  Model? rest,
  bool isRestNullable = false,
  bool rejectsExtraItems = false,
  bool isNullable = false,
}) => TupleModel(
  elements: elements,
  rest: rest,
  isRestNullable: isRestNullable,
  rejectsExtraItems: rejectsExtraItems,
  context: context,
  examples: const [],
  name: name,
  nameOverride: null,
  isNullable: isNullable,
  isReadOnly: false,
  isWriteOnly: false,
);

/// Builds a plain [Property] for tuple tests.
Property tupleProperty(
  String name,
  Model model, {
  bool isRequired = true,
  bool isNullable = false,
  Object? defaultValue,
}) => Property(
  name: name,
  model: model,
  isRequired: isRequired,
  isNullable: isNullable,
  isDeprecated: false,
  examples: const [],
  defaultValue: defaultValue,
  isReadOnly: false,
  isWriteOnly: false,
  nameOverride: null,
  description: null,
);

/// Builds a [ClassModel] holding [properties] for tuple tests.
ClassModel tupleHolder(
  List<Property> properties, {
  required Context context,
  String name = 'Holder',
}) => ClassModel(
  isDeprecated: false,
  name: name,
  properties: properties,
  context: context,
  examples: const [],
  nameOverride: null,
  description: null,
  additionalPropertiesPolicy: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);
