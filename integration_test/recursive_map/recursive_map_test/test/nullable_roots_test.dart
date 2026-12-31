import 'package:recursive_map_api/recursive_map_api.dart';
import 'package:test/test.dart';

void main() {
  test('nullable self-referential schemas keep null at every level', () {
    const json = {
      'tree': {
        'books': {'fiction': <String, Object?>{}, 'poetry': null},
        'music': null,
      },
      'forest': [
        [<Object?>[], null],
        null,
      ],
    };

    expect(NullableRoots.fromJson(json).toJson(), json);
  });

  test('nullable self-referential schemas can be null themselves', () {
    const json = {'tree': null, 'forest': null};

    expect(NullableRoots.fromJson(json).toJson(), json);
  });
}
