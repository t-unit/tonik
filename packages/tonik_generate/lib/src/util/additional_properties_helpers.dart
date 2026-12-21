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
