import 'package:tonik_core/tonik_core.dart';

/// Why Tonik cannot send a body with this [layout] as multipart, or null if it
/// can.
///
/// Only covers the shape of the body. For the values of its maps, see
/// [multipartDynamicValueLimit].
String? multipartBodyLimit(NamedMultipartLayout layout) {
  if (layout.nonObjectModels.firstOrNull case final model?) {
    return 'Unsupported multipart body root/member ${model.runtimeType} at '
        '${model.context}. Multipart bodies require a class, an alias to '
        'a supported model, or an allOf containing supported members.';
  }
  for (final MultipartDynamicFields(:members, :source, :pattern)
      in layout.dynamicFields) {
    final isInsideAllOf = members.isNotEmpty || source is AllOfModel;
    if (isInsideAllOf && !(pattern?.isReadOnly ?? false)) {
      return 'Dynamic multipart sources inside allOf are not supported '
          '(${source.runtimeType} at ${source.context}).';
    }
  }
  return null;
}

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
