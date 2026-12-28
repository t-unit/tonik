import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:immutable_collections_api/immutable_collections_api.dart';
import 'package:test/test.dart';

void main() {
  test('pattern properties are immutable maps that compare by value', () {
    const json = {
      'id': '1',
      'x-tags': ['a', 'b'],
    };

    final item = PatternItem.fromJson(json);

    final tags = item.xProperties;
    expect(tags, isA<IMap<String, IList<String>>>());
    expect(
      tags,
      {
        'x-tags': ['a', 'b'].lock,
      }.lock,
    );
    expect(item.toJson(), json);
    expect(item, PatternItem.fromJson(json));
  });
}
