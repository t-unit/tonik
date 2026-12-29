import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/src/model/additional_properties_policy.dart';
import 'package:tonik_core/src/model/effective_default.dart';
import 'package:tonik_core/src/model/example.dart';
import 'package:tonik_core/src/model/pattern_property.dart';
import 'package:tonik_core/src/util/context.dart';
import 'package:tonik_util/tonik_util.dart';

final Logger _aliasModelLog = Logger('AliasModel');

sealed class Model({required final Context context}) {
  EncodingShape get encodingShape;

  /// The terminal model after resolving through any [AliasModel] chains.
  ///
  /// For non-alias models this returns `this`. For [AliasModel] it walks
  /// the chain until a non-alias model is reached.
  Model get resolved => this; // ignore: avoid_returning_this

  /// Whether this model produces a nullable Dart type, including through
  /// typedef/alias chains.
  bool get isEffectivelyNullable => switch (this) {
    AliasModel(:final isNullable, :final model) =>
      isNullable || model.isEffectivelyNullable,
    ClassModel(:final isNullable) => isNullable,
    EnumModel(:final isNullable) => isNullable,
    ListModel(:final isNullable) => isNullable,
    MapModel(:final isNullable) => isNullable,
    TupleModel(:final isNullable) => isNullable,
    AllOfModel(:final isNullable) => isNullable,
    OneOfModel(:final isNullable) => isNullable,
    AnyOfModel(:final isNullable) => isNullable,
    NeverModel(:final isNullable) => isNullable,
    _ => false,
  };

  /// Whether this model is read-only, including through alias chains.
  bool get isEffectivelyReadOnly {
    final visited = <Model>{};
    var current = this;
    while (current is AliasModel) {
      if (current.isReadOnly) return true;
      if (!visited.add(current)) return false;
      current = current.model;
    }
    return switch (current) {
      ClassModel(:final isReadOnly) ||
      ListModel(:final isReadOnly) ||
      MapModel(:final isReadOnly) ||
      TupleModel(:final isReadOnly) ||
      EnumModel(:final isReadOnly) ||
      AllOfModel(:final isReadOnly) ||
      OneOfModel(:final isReadOnly) ||
      AnyOfModel(:final isReadOnly) => isReadOnly,
      _ => false,
    };
  }

  /// Short non-recursive label for use in other models' [toString] output.
  String get _ref => switch (this) {
    AliasModel(:final name) => 'AliasModel($name)',
    ListModel(:final name) => 'ListModel($name)',
    MapModel(:final name) => 'MapModel($name)',
    TupleModel(:final name) => 'TupleModel($name)',
    ClassModel(:final name) => 'ClassModel($name)',
    DateTimeEnumModel(:final name) => 'DateTimeEnumModel($name)',
    EnumModel(:final name) => 'EnumModel($name)',
    AllOfModel(:final name) => 'AllOfModel($name)',
    OneOfModel(:final name) => 'OneOfModel($name)',
    AnyOfModel(:final name) => 'AnyOfModel($name)',
    IntegerModel() => 'IntegerModel',
    DoubleModel() => 'DoubleModel',
    NumberModel() => 'NumberModel',
    StringModel() => 'StringModel',
    BooleanModel() => 'BooleanModel',
    DateTimeModel() => 'DateTimeModel',
    DateModel() => 'DateModel',
    DecimalModel() => 'DecimalModel',
    UriModel() => 'UriModel',
    BinaryModel() => 'BinaryModel',
    Base64Model() => 'Base64Model',
    AnyModel() => 'AnyModel',
    NeverModel() => 'NeverModel',
    _ => 'Model',
  };
}

EncodingShape _resolveEncodingShape(Model model, Set<Model> visiting) {
  if (!visiting.add(model)) return EncodingShape.mixed;
  try {
    switch (model) {
      case AliasModel(:final model):
        return _resolveEncodingShape(model, visiting);
      case CompositeModel(:final containedModels):
        final shapes = containedModels
            .map((member) => _resolveEncodingShape(member, visiting))
            .toSet();
        return shapes.length == 1 ? shapes.first : EncodingShape.mixed;
      default:
        return model.encodingShape;
    }
  } finally {
    visiting.remove(model);
  }
}

mixin NamedModel on Model {
  String? get name;
  String? get nameOverride;
  set nameOverride(String? value);
}

mixin CompositeModel on Model {
  List<Model> get containedModels;

  /// The enclosing schema's default; defaults on members are not inherited.
  Object? get defaultValue;

  /// Cyclic composite or alias paths conservatively have mixed encoding.
  @override
  EncodingShape get encodingShape =>
      _resolveEncodingShape(this, Set<Model>.identity());

  /// Returns true if any contained model has simple encoding shape.
  bool get hasSimpleTypes => containedModels.any(
    (model) => model.encodingShape == EncodingShape.simple,
  );

  /// Returns true if any contained model has complex encoding shape.
  bool get hasComplexTypes => containedModels.any(
    (model) => model.encodingShape == EncodingShape.complex,
  );

  /// Returns true if any contained model has mixed encoding shape.
  bool get hasMixedTypes => containedModels.any(
    (model) => model.encodingShape == EncodingShape.mixed,
  );

  /// Returns true if the combination of contained models cannot be simply
  /// encoded. This happens when there are mixed types, or both simple and
  /// complex types.
  bool get cannotBeSimplyEncoded =>
      hasMixedTypes || (hasComplexTypes && hasSimpleTypes);
}

class MapModel({
  required var Model valueModel,
  required super.context,
  required var List<Example> examples,
  @override required var String? name,
  @override required var String? nameOverride,
  required var bool isNullable,

  /// Describes the value, not the map itself, so it does not affect
  /// [isEffectivelyNullable] — mirrors [Property.isNullable].
  required var bool isValueNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  @override
  EncodingShape get encodingShape => EncodingShape.complex;

  @override
  String toString() =>
      'MapModel{name: $name, nameOverride: $nameOverride, '
      'valueModel: ${valueModel._ref}, isValueNullable: $isValueNullable, '
      'examples: $examples}';
}

class AliasModel._({
  required var Model model,
  required super.context,
  required var List<Example> examples,
  required final Object? _localDefault,
  @override required var String? name,
  @override required var String? nameOverride,
  required var String? description,
  required var bool isDeprecated,
  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  new({
    required Model model,
    required Context context,
    required List<Example> examples,
    required Object? defaultValue,
    required String? name,
    required String? nameOverride,
    required String? description,
    required bool isDeprecated,
    required bool isNullable,
    required bool isReadOnly,
    required bool isWriteOnly,
  }) : this._(
         model: model,
         context: context,
         examples: examples,
         localDefault: defaultValue,
         name: name,
         nameOverride: nameOverride,
         description: description,
         isDeprecated: isDeprecated,
         isNullable: isNullable,
         isReadOnly: isReadOnly,
         isWriteOnly: isWriteOnly,
       );

  /// The locally declared default if set, otherwise the first one found
  /// while walking nested [AliasModel]s and their terminal model.
  Object? get defaultValue => _resolveDefault(this, <AliasModel>{});

  static Object? _resolveDefault(AliasModel alias, Set<AliasModel> visited) {
    if (!visited.add(alias)) {
      _aliasModelLog.warning(
        'Cycle detected resolving default on alias chain rooted at '
        '${alias.name ?? '(unnamed)'}; returning null.',
      );
      return null;
    }
    if (alias._localDefault != null) return alias._localDefault;
    final inner = alias.model;
    if (inner is AliasModel) return _resolveDefault(inner, visited);
    return effectiveDefault(null, inner);
  }

  @override
  Model get resolved => _resolveResolved(this, <AliasModel>{});

  static Model _resolveResolved(AliasModel alias, Set<AliasModel> visited) {
    if (!visited.add(alias)) {
      _aliasModelLog.warning(
        'Cycle detected resolving terminal model on alias chain rooted at '
        '${alias.name ?? '(unnamed)'}; returning current alias.',
      );
      return alias;
    }
    final inner = alias.model;
    if (inner is AliasModel) return _resolveResolved(inner, visited);
    return inner;
  }

  @override
  EncodingShape get encodingShape =>
      _resolveEncodingShape(this, Set<Model>.identity());

  @override
  String toString() =>
      'AliasModel{name: $name, nameOverride: $nameOverride, '
      'model: ${model._ref}, description: $description, '
      'isDeprecated: $isDeprecated, defaultValue: $defaultValue, '
      'examples: $examples}';
}

class ListModel({
  required var Model content,
  required super.context,
  required var List<Example> examples,
  @override required var String? name,
  @override required var String? nameOverride,
  required var bool isNullable,

  /// Describes the item, not the list itself, so it does not affect
  /// [isEffectivelyNullable] — mirrors [Property.isNullable].
  required var bool isContentNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  @override
  EncodingShape get encodingShape => EncodingShape.complex;

  bool get hasSimpleContent => content.encodingShape == EncodingShape.simple;

  @override
  String toString() =>
      'ListModel{name: $name, nameOverride: $nameOverride, '
      'content: ${content._ref}, isContentNullable: $isContentNullable, '
      'examples: $examples}';
}

/// An array whose leading positions each have their own schema.
class TupleModel({
  required var List<TupleElement> elements,

  /// The model of every item after [elements], or `null` when the schema
  /// does not describe further items.
  required var Model? rest,
  required var bool isRestNullable,

  /// Whether items after [elements] are forbidden rather than ignored.
  required var bool rejectsExtraItems,
  required super.context,
  required var List<Example> examples,
  @override required var String? name,
  @override required var String? nameOverride,
  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  @override
  EncodingShape get encodingShape => EncodingShape.complex;

  /// The models of all positions, followed by [rest] when present.
  List<Model> get itemModels => [
    for (final element in elements) element.model,
    ?rest,
  ];

  /// The items after [elements] as a list of their own, or `null` when there
  /// is no [rest].
  ListModel? get restList => switch (rest) {
    null => null,
    final rest => ListModel(
      content: rest,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: isRestNullable,
      isReadOnly: false,
      isWriteOnly: false,
    ),
  };

  @override
  String toString() =>
      'TupleModel{name: $name, nameOverride: $nameOverride, '
      'elements: $elements, rest: ${rest?._ref}, '
      'isRestNullable: $isRestNullable, '
      'rejectsExtraItems: $rejectsExtraItems, examples: $examples}';
}

/// A single position of a [TupleModel].
class TupleElement({
  required var Model model,
  required var bool isNullable,

  /// Whether the array must be long enough to contain this position.
  required var bool isRequired,
}) {
  /// Whether this position can be `null` in Dart, because it is missing or
  /// because its schema allows it.
  bool get isEffectivelyNullable =>
      isNullable || !isRequired || model.isEffectivelyNullable;

  @override
  String toString() =>
      'TupleElement{model: ${model._ref}, isNullable: $isNullable, '
      'isRequired: $isRequired}';
}

class ClassModel({
  required var List<Property> properties,

  /// In document order. A key belongs to every pattern it matches.
  required var List<PatternProperty> patternProperties,
  required super.context,
  required var bool isDeprecated,
  required var List<Example> examples,
  @override required final String? name,
  @override required var String? nameOverride,
  required var String? description,
  required AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  this {
    this.additionalPropertiesPolicy =
        additionalPropertiesPolicy ??
        AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.implicitDefault,
        );
  }

  late AdditionalPropertiesPolicy additionalPropertiesPolicy;
  @override
  EncodingShape get encodingShape => EncodingShape.complex;

  @override
  String toString() =>
      'ClassModel{name: $name, nameOverride: $nameOverride, '
      'properties: [${properties.map((p) => p.name).join(', ')}], '
      'patternProperties: $patternProperties, '
      'additionalPropertiesPolicy: $additionalPropertiesPolicy, '
      'description: $description, isDeprecated: $isDeprecated, '
      'examples: $examples}';
}

/// Represents an individual value within an enum, with optional name override.
@immutable
class const EnumEntry<T>({
  required final T value,
  required final String? nameOverride,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EnumEntry<T> &&
          runtimeType == other.runtimeType &&
          value == other.value &&
          nameOverride == other.nameOverride;

  @override
  int get hashCode => Object.hash(value, nameOverride);

  @override
  String toString() =>
      'EnumEntry<$T>{value: $value, nameOverride: $nameOverride}';
}

class EnumModel<T>({
  required var Set<EnumEntry<T>> values,
  required var bool isNullable,
  required super.context,
  required var bool isDeprecated,
  required var List<Example> examples,
  @override required final String? name,
  @override required var String? nameOverride,
  required var String? description,

  /// The enclosing schema's raw default, validated during generation.
  required final Object? defaultValue,

  /// Optional fallback value if no other value matches.
  required var EnumEntry<T>? fallbackValue,
  required var bool isReadOnly,
  required var bool isWriteOnly,
}) extends Model with NamedModel {
  @override
  EncodingShape get encodingShape => EncodingShape.simple;

  @override
  String toString() =>
      'EnumModel<$T>{name: $name, nameOverride: $nameOverride, '
      'values: $values, isNullable: $isNullable, description: $description, '
      'isDeprecated: $isDeprecated, fallbackValue: $fallbackValue, '
      'examples: $examples}';
}

/// An enum of exact string literals with date-time conversion support.
///
/// Values keep their original spelling for identity and serialization.
/// Date-time parsing is a separate conversion and never determines membership.
class DateTimeEnumModel({
  required super.values,
  required super.isNullable,
  required super.context,
  required super.isDeprecated,
  required super.examples,
  required super.name,
  required super.nameOverride,
  required super.description,
  required super.defaultValue,
  required super.fallbackValue,
  required super.isReadOnly,
  required super.isWriteOnly,
}) extends EnumModel<String> {
  @override
  String toString() =>
      'DateTimeEnumModel{name: $name, nameOverride: $nameOverride, '
      'values: $values, isNullable: $isNullable, description: $description, '
      'isDeprecated: $isDeprecated, fallbackValue: $fallbackValue, '
      'examples: $examples}';
}

class AllOfModel({
  required var List<Model> models,
  required super.context,
  required var bool isDeprecated,
  required var List<Example> examples,
  @override required final String? name,
  @override required var String? nameOverride,
  required var String? description,
  required AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
  @override required var Object? defaultValue,
}) extends Model with NamedModel, CompositeModel {
  this {
    this.additionalPropertiesPolicy =
        additionalPropertiesPolicy ??
        AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.implicitDefault,
        );
  }

  late AdditionalPropertiesPolicy additionalPropertiesPolicy;
  @override
  List<Model> get containedModels => models;

  @override
  String toString() =>
      'AllOfModel{name: $name, nameOverride: $nameOverride, '
      'models: {${models.map((m) => m._ref).join(', ')}}, '
      'additionalPropertiesPolicy: $additionalPropertiesPolicy, '
      'description: $description, isDeprecated: $isDeprecated, '
      'examples: $examples}';
}

typedef DiscriminatedModel = ({String? discriminatorValue, Model model});

class OneOfModel({
  required var List<DiscriminatedModel> models,
  required super.context,
  required var bool isDeprecated,
  required var List<Example> examples,
  @override required final String? name,
  @override required var String? nameOverride,
  required var String? description,
  required var String? discriminator,

  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
  @override required var Object? defaultValue,

  /// Additional payload values mapped to each member's canonical value.
  var Map<String, String> discriminatorAliases = const {},
}) extends Model with NamedModel, CompositeModel {
  @override
  List<Model> get containedModels => models.map((m) => m.model).toList();

  @override
  String toString() =>
      'OneOfModel{name: $name, nameOverride: $nameOverride, '
      'models: {${models.map((m) => m.model._ref).join(', ')}}, '
      'discriminator: $discriminator, description: $description, '
      'isDeprecated: $isDeprecated, examples: $examples}';
}

class AnyOfModel({
  required var List<DiscriminatedModel> models,
  required super.context,
  required var bool isDeprecated,
  required var List<Example> examples,
  @override required final String? name,
  @override required var String? nameOverride,
  required var String? description,
  required var String? discriminator,

  required var bool isNullable,
  required var bool isReadOnly,
  required var bool isWriteOnly,
  @override required var Object? defaultValue,

  /// Additional payload values mapped to each member's canonical value.
  var Map<String, String> discriminatorAliases = const {},
}) extends Model with NamedModel, CompositeModel {
  @override
  List<Model> get containedModels => models.map((m) => m.model).toList();

  @override
  String toString() =>
      'AnyOfModel{name: $name, nameOverride: $nameOverride, '
      'models: {${models.map((m) => m.model._ref).join(', ')}}, '
      'discriminator: $discriminator, description: $description, '
      'isDeprecated: $isDeprecated, examples: $examples}';
}

sealed class PrimitiveModel({required super.context}) extends Model {
  @override
  EncodingShape get encodingShape => EncodingShape.simple;
}

class IntegerModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'IntegerModel';
}

class DoubleModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'DoubleModel';
}

class NumberModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'NumberModel';
}

class StringModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'StringModel';
}

class BooleanModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'BooleanModel';
}

class DateTimeModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'DateTimeModel';
}

class DateModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'DateModel';
}

class DecimalModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'DecimalModel';
}

class UriModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'UriModel';
}

class BinaryModel({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'BinaryModel';
}

class Base64Model({required super.context}) extends PrimitiveModel {
  @override
  String toString() => 'Base64Model';
}

class AnyModel({required super.context}) extends Model {
  @override
  EncodingShape get encodingShape => EncodingShape.mixed;

  @override
  String toString() => 'AnyModel';
}

class NeverModel({required super.context, required final bool isNullable})
    extends Model {
  @override
  EncodingShape get encodingShape => EncodingShape.simple;

  @override
  String toString() => 'NeverModel';
}

class Property({
  required final String name,
  required var Model model,
  required var bool isRequired,
  required var bool isNullable,
  required var bool isDeprecated,
  required var List<Example> examples,
  required var Object? defaultValue,
  required var bool isReadOnly,
  required var bool isWriteOnly,
  required var String? nameOverride,
  required var String? description,
}) {
  /// The property's own [defaultValue] when set, otherwise the default
  /// carried by its [model], following aliases to an enclosing schema default.
  Object? get effectiveDefaultValue => effectiveDefault(defaultValue, model);

  @override
  String toString() =>
      'Property{name: $name, nameOverride: $nameOverride, '
      'model: ${model._ref}, isRequired: $isRequired, '
      'isNullable: $isNullable, isDeprecated: $isDeprecated, '
      'isReadOnly: $isReadOnly, isWriteOnly: $isWriteOnly, '
      'description: $description, defaultValue: $defaultValue, '
      'examples: $examples}';
}

/// A property that a schema only declares in `then` or `else`.
class BranchProperty({
  required super.name,
  required super.model,
  required super.isRequired,
  required super.isNullable,
  required super.isDeprecated,
  required super.examples,
  required super.defaultValue,
  required super.isReadOnly,
  required super.isWriteOnly,
  required super.nameOverride,
  required super.description,
}) extends Property {
  /// Always null, because the branch may not apply.
  @override
  Object? get effectiveDefaultValue => null;
}
