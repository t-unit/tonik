import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';

void main() {
  test('lists of named primitives decode from form into immutable lists', () {
    final value = AliasItemLists.fromForm(
      'labels=first&labels=second&aliasedLabels=third&aliasedLabels=fourth'
      '&quantities=1&quantities=2&optionalLabels=fifth&optionalLabels=sixth',
      explode: true,
    );

    expect(value.labels, isA<IList<String>>());
    expect(value.labels.unlock, ['first', 'second']);
    expect(value.aliasedLabels, isA<IList<String>>());
    expect(value.aliasedLabels.unlock, ['third', 'fourth']);
    expect(value.quantities, isA<IList<int>>());
    expect(value.quantities.unlock, [1, 2]);
    expect(value.optionalLabels, isA<IList<String>>());
    expect(value.optionalLabels?.unlock, ['fifth', 'sixth']);
  });

  test('a missing optional list of named primitives decodes to null', () {
    final value = AliasItemLists.fromForm(
      'labels=first&aliasedLabels=second&quantities=1',
      explode: true,
    );

    expect(value.optionalLabels, isNull);
  });
}
