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
