import 'package:meta/meta.dart';
import 'package:tonik_core/src/model/effective_default.dart';
import 'package:tonik_core/tonik_core.dart';

/// Encoding styles supported for path parameters.
enum PathParameterEncoding() {
  /// Comma-separated values. Default style.
  /// Example: /users/3,4,5
  simple,

  /// Dot-prefixed values (.param).
  /// Example: /users/.3,4,5
  label,

  /// Semicolon-prefixed values (;param).
  /// Example: /users/;id=3,4,5
  matrix,
}

sealed class const PathParameter({required final Context context}) {
  /// The description of the parameter.
  /// For aliases, this may override the referenced parameter's description.
  String? get description;

  PathParameterObject resolve({
    String? name,
    String? nameOverride,
    String? description,
  }) {
    switch (this) {
      case final PathParameterObject param:
        return PathParameterObject(
          name: name ?? param.name,
          nameOverride: nameOverride ?? param.nameOverride,
          rawName: param.rawName,
          description: description ?? param.description,
          isRequired: param.isRequired,
          isDeprecated: param.isDeprecated,
          allowEmptyValue: param.allowEmptyValue,
          explode: param.explode,
          model: param.model,
          encoding: param.encoding,
          context: context,
          examples: param.examples,
          content: param.content,
          defaultValue: param.defaultValue,
        );
      case final PathParameterAlias alias:
        return alias.parameter.resolve(
          name: name ?? alias.name,
          nameOverride: nameOverride,
          description: description ?? alias.description,
        );
    }
  }
}

@immutable
class const PathParameterAlias({
  required final String name,
  required final PathParameter parameter,
  required super.context,
  @override required final String? description,
}) extends PathParameter {
  @override
  String toString() =>
      'PathParameterAlias{name: $name, parameter: $parameter, '
      'description: $description}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PathParameterAlias &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          parameter == other.parameter &&
          description == other.description &&
          context == other.context;

  @override
  int get hashCode => Object.hash(name, parameter, description, context);
}

class PathParameterObject({
  required final String? name,
  required final String rawName,
  @override required var String? description,
  required var bool isRequired,
  required var bool isDeprecated,
  required var bool allowEmptyValue,
  required var bool explode,
  required var Model model,
  required var PathParameterEncoding encoding,
  required super.context,
  required var List<Example> examples,
  required var Object? defaultValue,
  required var String? nameOverride,

  /// When non-null, [encoding] and [explode] are placeholders and must not
  /// be used.
  required var ContentSerialization? content,
}) extends PathParameter {
  Object? get effectiveDefaultValue => effectiveDefault(defaultValue, model);

  @override
  String toString() =>
      'PathParameterObject{name: $name, nameOverride: $nameOverride, '
      'description: $description, isRequired: $isRequired, '
      'isDeprecated: $isDeprecated, allowEmptyValue: $allowEmptyValue, '
      'explode: $explode, model: $model, encoding: $encoding, '
      'defaultValue: $defaultValue, examples: $examples, content: $content}';
}
