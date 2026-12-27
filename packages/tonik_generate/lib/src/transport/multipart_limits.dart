import 'package:tonik_core/tonik_core.dart';

/// Why Tonik cannot send [body] as multipart, or null if it can.
///
/// Only covers the shape of the body. For the values of its maps, see
/// [multipartDynamicValueLimit].
String? multipartBodyLimit(Model body) =>
    _shapeLimit(body, isMember: false, active: <Model>{});

String? _shapeLimit(
  Model model, {
  required bool isMember,
  required Set<Model> active,
}) {
  // Read-only and cyclic models are definition errors of the layout.
  if (model.isEffectivelyReadOnly || !active.add(model)) return null;
  try {
    switch (model) {
      case AliasModel(:final model):
        return _shapeLimit(model, isMember: isMember, active: active);
      case MapModel():
        return isMember ? _dynamicAllOfError(model) : null;
      case ClassModel(
        :final patternProperties,
        :final additionalPropertiesPolicy,
      ):
        final hasMaps =
            patternProperties.any((pattern) => !pattern.isReadOnly) ||
            _isExplicitlyAllowed(additionalPropertiesPolicy);
        return isMember && hasMaps ? _dynamicAllOfError(model) : null;
      case AllOfModel(:final models, :final additionalPropertiesPolicy):
        if (_isExplicitlyAllowed(additionalPropertiesPolicy)) {
          return _dynamicAllOfError(model);
        }
        for (final member in models) {
          final limit = _shapeLimit(member, isMember: true, active: active);
          if (limit != null) return limit;
        }
        return null;
      default:
        return 'Unsupported multipart body root/member ${model.runtimeType} at '
            '${model.context}. Multipart bodies require a class, an alias to '
            'a supported model, or an allOf containing supported members.';
    }
  } finally {
    active.remove(model);
  }
}

bool _isExplicitlyAllowed(AdditionalPropertiesPolicy? policy) =>
    policy is AllowedAdditionalProperties &&
    policy.origin == AdditionalPropertiesOrigin.explicit;

String _dynamicAllOfError(Model model) =>
    'Dynamic multipart sources inside allOf are not supported '
    '(${model.runtimeType} at ${model.context}).';

/// Why entries with values of [model] cannot be sent, or null if they can.
String? multipartDynamicValueLimit(Model model) {
  if (_containsRecursiveCollection(model)) {
    return 'Recursive collection types are not supported for dynamic '
        'multipart values.';
  }
  var valueModel = model;
  var resolved = model.resolved;
  if (resolved is ListModel) {
    valueModel = resolved.content;
    resolved = valueModel.resolved;
    if (resolved is ListModel) {
      return 'Arrays of arrays are not supported for dynamic multipart values '
          '(${model.context}).';
    }
    if (resolved is TupleModel) {
      return 'Arrays of tuples are not supported for dynamic multipart values '
          '(${model.context}).';
    }
  }
  if (resolved is AnyModel) {
    return 'Untyped dynamic multipart values are not supported '
        '(${valueModel.context}).';
  }
  if (resolved is AliasModel || resolved is NeverModel) {
    return 'Unsupported dynamic multipart value ${resolved.runtimeType} '
        '(${valueModel.context}).';
  }
  return null;
}

bool _containsRecursiveCollection(Model model) {
  final visited = <Model>{};
  bool walk(Model current) {
    if (!visited.add(current)) return false;
    return switch (current) {
      AliasModel(:final model) => walk(model),
      MapModel(:final valueModel) => _isRecursive(current) || walk(valueModel),
      ListModel(:final content) => _isRecursive(current) || walk(content),
      _ => false,
    };
  }

  return walk(model);
}

bool _isRecursive(Model start) {
  if (start is! MapModel && start is! ListModel) return false;
  if (start is MapModel && start.name == null ||
      start is ListModel && start.name == null) {
    return false;
  }
  final stack = <Model>{start};
  final visited = <Model>{start};
  bool reaches(Model current) {
    final resolved = current.resolved;
    if (resolved is MapModel || resolved is ListModel) {
      if (stack.contains(resolved)) return true;
      if (!visited.add(resolved)) return false;
      if (resolved is MapModel && resolved.name != null ||
          resolved is ListModel && resolved.name != null) {
        stack.add(resolved);
      }
      final found = reaches(
        resolved is MapModel
            ? resolved.valueModel
            : (resolved as ListModel).content,
      );
      stack.remove(resolved);
      return found;
    }
    return false;
  }

  return reaches(
    start is MapModel ? start.valueModel : (start as ListModel).content,
  );
}
