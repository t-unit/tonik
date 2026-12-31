import 'package:recursive_map_api/recursive_map_api.dart';
import 'package:test/test.dart';

void main() {
  test('allOf with a self-referencing map encodes every level', () {
    const catalog = TreeCatalog(
      tree: {
        'a': <String, Object?>{'b': <String, Object?>{}},
      },
    );

    expect(catalog.toJson(), {
      'a': {'b': <String, Object?>{}},
    });
  });

  test('allOf with a self-referencing map decodes every level', () {
    final catalog = TreeCatalog.fromJson(const {
      'a': {'b': <String, Object?>{}},
    });

    expect(catalog.tree, {
      'a': {'b': <String, Object?>{}},
    });
  });

  test('allOf merges a self-referencing map with an object', () {
    const labeledTree = LabeledTree(
      tree: {'a': <String, Object?>{}},
      treeLabel: TreeLabel(label: 'Oak'),
    );

    expect(labeledTree.toJson(), {'a': <String, Object?>{}, 'label': 'Oak'});
  });

  test('allOf encodes two maps that reference each other', () {
    const catalog = IndirectCatalog(
      aMap: {
        'b': <String, Object?>{'a': <String, Object?>{}},
      },
    );

    expect(catalog.toJson(), {
      'b': {'a': <String, Object?>{}},
    });
  });
}
