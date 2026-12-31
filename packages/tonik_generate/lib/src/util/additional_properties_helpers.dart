import 'package:tonik_core/tonik_core.dart';

/// Whether values of [model] are arrays on the wire.
bool isArrayModel(Model model) {
  final resolved = model.resolved;
  return resolved is ListModel || resolved is TupleModel;
}

bool isCollectionModel(Model model) {
  final resolved = model.resolved;
  return resolved is ListModel || resolved is MapModel;
}

/// Whether list items of type [content] are decoded one by one via `map`.
///
/// For a nullable list, `?.map(...)` already skips the calls that follow it.
bool isListDecodedPerItem(Model content) => switch (content.resolved) {
  StringModel() || AnyModel() => false,
  _ => true,
};
