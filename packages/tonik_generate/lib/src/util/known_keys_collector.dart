import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/additional_properties_helpers.dart';

/// Collects all known JSON property keys for a model.
///
/// For ClassModel, these are the property names.
/// For AllOfModel, this is the union of all member known keys.
Set<String> collectKnownKeys(Model model) => switch (model) {
  ClassModel(:final properties) => properties.map((p) => p.name).toSet(),
  AllOfModel(:final models) => models.expand(collectKnownKeys).toSet(),
  OneOfModel(:final discriminator, :final models) => {
    ?discriminator,
    ...models.expand((m) => collectKnownKeys(m.model)),
  },
  AnyOfModel(:final discriminator, :final models) => {
    ?discriminator,
    ...models.expand((m) => collectKnownKeys(m.model)),
  },
  AliasModel(:final model) => collectKnownKeys(model),
  _ => <String>{},
};

/// Collects the property keys that [model] has in every variant.
///
/// Leaves out oneOf and anyOf, because only the active variant decides which
/// keys they have.
Set<String> collectCertainKeys(Model model) => switch (model) {
  ClassModel(:final properties) => properties.map((p) => p.name).toSet(),
  AllOfModel(:final models) => models.expand(collectCertainKeys).toSet(),
  AliasModel(:final model) => collectCertainKeys(model),
  _ => <String>{},
};

/// Collects the pattern properties of [model] and all its members and variants.
///
/// Each regex is returned once per compile mode.
List<PatternProperty> collectKnownPatterns(Model model) {
  Iterable<PatternProperty> collect(Model model) => switch (model) {
    ClassModel(:final patternProperties) => patternProperties,
    AllOfModel(:final models) => models.expand(collect),
    OneOfModel(:final models) => models.expand((m) => collect(m.model)),
    AnyOfModel(:final models) => models.expand((m) => collect(m.model)),
    AliasModel(:final model) => collect(model),
    _ => const [],
  };

  final seen = <(String, bool)>{};
  return [
    for (final property in collect(model))
      if (seen.add((property.pattern, property.isUnicode))) property,
  ];
}

/// Collects the property keys that at least one definition in [model] types as
/// an object.
Set<String> collectObjectKeys(Model model) => switch (model) {
  ClassModel(:final properties) => {
    for (final property in properties)
      if (canBeTypedObject(property.model)) property.name,
  },
  CompositeModel(:final containedModels) =>
    containedModels.expand(collectObjectKeys).toSet(),
  AliasModel(:final model) => collectObjectKeys(model),
  _ => <String>{},
};

/// Whether values of [model] can be objects with a known type.
bool canBeTypedObject(Model model) {
  final visited = <Model>{};
  bool check(Model model) =>
      visited.add(model) &&
      switch (model) {
        ClassModel() || MapModel() => true,
        CompositeModel(:final containedModels) => containedModels.any(check),
        AliasModel(:final model) => check(model),
        _ => false,
      };
  return check(model);
}

/// Collects all property keys whose values are arrays.
///
/// For ClassModel, these are properties whose model is a list or tuple.
/// For AllOfModel, this is the union across all members.
Set<String> collectListKeys(Model model) => switch (model) {
  ClassModel(:final properties) =>
    properties.where((p) => isArrayModel(p.model)).map((p) => p.name).toSet(),
  AllOfModel(:final models) => models.expand(collectListKeys).toSet(),
  AliasModel(:final model) => collectListKeys(model),
  _ => <String>{},
};
