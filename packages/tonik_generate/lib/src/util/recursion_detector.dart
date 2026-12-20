import 'package:tonik_core/tonik_core.dart';

/// Returns `true` when [start] is a named [MapModel]/[ListModel]/[TupleModel]
/// whose
/// value/content graph reaches a typedef cycle. Detects direct cycles
/// (`Tree -> Map<String, Tree>`), nested (`Tree -> Map<String, List<Tree>>`),
/// and indirect (`A -> Map<String, B>` ↔ `B -> Map<String, A>`).
///
/// Cycles reachable from [start] do not need to pass through [start]
/// itself — the recovery (emit a local helper) is identical either way.
///
/// Returns `false` for anonymous maps/lists or non-collection models.
bool isRecursive(Model start) {
  final namedStart = _asNamedTypedef(start);
  if (namedStart == null) return false;

  final stack = <NamedModel>[namedStart];
  final visited = <Model>{start};

  return _innerOf(start).any((inner) => _reachesAny(inner, stack, visited));
}

NamedModel? _asNamedTypedef(Model model) {
  if (model is MapModel && model.name != null) return model;
  if (model is ListModel && model.name != null) return model;
  if (model is TupleModel && model.name != null) return model;
  return null;
}

bool _reachesAny(Model model, List<NamedModel> stack, Set<Model> visited) {
  final unwrapped = model.resolved;

  final named = _asNamedTypedef(unwrapped);
  if (named != null) {
    if (stack.any((entry) => identical(entry, unwrapped))) return true;
    if (!visited.add(unwrapped)) return false;
    stack.add(named);
    final found = _innerOf(unwrapped)
        .any((inner) => _reachesAny(inner, stack, visited));
    stack.removeLast();
    return found;
  }

  if (unwrapped is MapModel) {
    if (!visited.add(unwrapped)) return false;
    return _reachesAny(unwrapped.valueModel, stack, visited);
  }
  if (unwrapped is ListModel) {
    if (!visited.add(unwrapped)) return false;
    return _reachesAny(unwrapped.content, stack, visited);
  }
  if (unwrapped is TupleModel) {
    if (!visited.add(unwrapped)) return false;
    return _innerOf(unwrapped)
        .any((inner) => _reachesAny(inner, stack, visited));
  }
  return false;
}

List<Model> _innerOf(Model model) => switch (model) {
  MapModel(:final valueModel) => [valueModel],
  ListModel(:final content) => [content],
  TupleModel(:final elements, :final rest) => [
    ...elements.map((element) => element.model),
    ?rest,
  ],
  _ => [model],
};
