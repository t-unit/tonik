import 'package:tonik_core/tonik_core.dart';

/// The object facts shared by schema and multipart value declarations.
class ObjectDeclaration._({
  required final String name,
  required final List<Property> properties,
  required final Set<String> unionKeys,
  required final List<PatternProperty> patternProperties,
  required final AdditionalPropertiesPolicy additionalPropertiesPolicy,
  required final List<Example> examples,
  required final String? description,
  required final bool isDeprecated,
  required final bool isNullable,
  required final bool isReadOnly,
  required final bool isWriteOnly,
}) {
  new fromModel(ClassModel model, String name)
    : this._(
        name: name,
        properties: model.properties,
        unionKeys: model.unionKeys,
        patternProperties: model.patternProperties,
        additionalPropertiesPolicy: model.additionalPropertiesPolicy,
        examples: model.examples,
        description: model.description,
        isDeprecated: model.isDeprecated,
        isNullable: model.isNullable,
        isReadOnly: model.isReadOnly,
        isWriteOnly: model.isWriteOnly,
      );

  /// The keys that do not belong to the maps of this object.
  Set<String> get knownWireKeys => {
    ...properties.map((p) => p.name),
    ...unionKeys,
  };
}
