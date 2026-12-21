import 'package:recursive_map_api/recursive_map_api.dart';
import 'package:test/test.dart';

void main() {
  test('decodes null items in a self-referential list', () {
    final forests = SparseForests.fromJson(const {
      'direct': [<Object?>[], null],
      'viaAlias': <Object?>[],
    });

    expect(forests.direct, [<Object?>[], null]);
  });

  test('decodes null items in a list that refers to itself via an alias', () {
    final forests = SparseForests.fromJson(const {
      'direct': <Object?>[],
      'viaAlias': [<Object?>[], null],
    });

    expect(forests.viaAlias, [<Object?>[], null]);
  });

  test('encodes null items in self-referential lists', () {
    const forests = SparseForests(
      direct: [<Object?>[], null],
      viaAlias: [<Object?>[], null],
    );

    expect(forests.toJson(), {
      'direct': [<Object?>[], null],
      'viaAlias': [<Object?>[], null],
    });
  });
}
