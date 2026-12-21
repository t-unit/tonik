import 'package:tonik_core/tonik_core.dart';

/// Returns `true` when [start] is emitted as a collection typedef (a named
/// [MapModel]/[ListModel] or any [TupleModel]) whose item graph reaches a
/// typedef cycle. Detects direct cycles
/// (`Tree -> Map<String, Tree>`), nested (`Tree -> Map<String, List<Tree>>`),
/// and indirect (`A -> Map<String, B>` ↔ `B -> Map<String, A>`).
///
/// Cycles reachable from [start] do not need to pass through [start]
/// itself — the recovery (emit a local helper) is identical either way.
///
/// Returns `false` for anonymous maps/lists or non-collection models.
bool isRecursive(Model start) {
  final typedefStart = _asCollectionTypedef(start);
  if (typedefStart == null) return false;

  final stack = <NamedModel>[typedefStart];
  final visited = <Model>{start};

  return _itemModelsOf(start)
      .any((model) => _reachesAny(model, stack, visited));
}

NamedModel? _asCollectionTypedef(Model model) => switch (model) {
  MapModel(name: _?) || ListModel(name: _?) => model as NamedModel,
  TupleModel() => model,
  _ => null,
};

bool _reachesAny(Model model, List<NamedModel> stack, Set<Model> visited) {
  final unwrapped = model.resolved;

  final typedef = _asCollectionTypedef(unwrapped);
  if (typedef != null && stack.any((entry) => identical(entry, unwrapped))) {
    return true;
  }

  final itemModels = _itemModelsOf(unwrapped);
  if (itemModels.isEmpty || !visited.add(unwrapped)) return false;

  if (typedef != null) stack.add(typedef);
  final found = itemModels.any((item) => _reachesAny(item, stack, visited));
  if (typedef != null) stack.removeLast();
  return found;
}

List<Model> _itemModelsOf(Model model) => switch (model) {
  MapModel(:final valueModel) => [valueModel],
  ListModel(:final content) => [content],
  TupleModel(:final itemModels) => itemModels,
  _ => const [],
};
