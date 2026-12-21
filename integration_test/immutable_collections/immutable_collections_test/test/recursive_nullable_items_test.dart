import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';

void main() {
  test('decodes null items in a self-referential list', () {
    final forests = SparseForests.fromJson(const {
      'direct': [<Object?>[], null],
      'viaAlias': <Object?>[],
    });

    expect(forests.direct, const IListConst<Object?>([IListConst([]), null]));
  });

  test('decodes null items in a list that refers to itself via an alias', () {
    final forests = SparseForests.fromJson(const {
      'direct': <Object?>[],
      'viaAlias': [<Object?>[], null],
    });

    expect(forests.viaAlias, const IListConst<Object?>([IListConst([]), null]));
  });

  test('encodes null items in self-referential lists', () {
    const forests = SparseForests(
      direct: IListConst([IListConst<Object?>([]), null]),
      viaAlias: IListConst([IListConst<Object?>([]), null]),
    );

    expect(forests.toJson(), {
      'direct': [<Object?>[], null],
      'viaAlias': [<Object?>[], null],
    });
  });
}
