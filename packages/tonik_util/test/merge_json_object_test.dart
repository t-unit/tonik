import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('merges nested objects without changing either source map', () {
    const first = <String, Object?>{
      'details': {
        'name': {'given': 'Ada'},
      },
    };
    const second = <String, Object?>{
      'details': {
        'name': {'family': 'Lovelace'},
      },
    };
    final result = <String, Object?>{};
    mergeJsonObject(result, first);
    mergeJsonObject(result, second);

    expect(result, {
      'details': {
        'name': {'given': 'Ada', 'family': 'Lovelace'},
      },
    });
    expect(first, {
      'details': {
        'name': {'given': 'Ada'},
      },
    });
    expect(second, {
      'details': {
        'name': {'family': 'Lovelace'},
      },
    });
  });

  test('later scalar and array values replace earlier values', () {
    final result = <String, Object?>{
      'name': 'Ada',
      'age': null,
      'tags': ['first'],
    };
    mergeJsonObject(result, {
      'name': 'Grace',
      'age': 36,
      'tags': ['second'],
    });
    expect(result, {
      'name': 'Grace',
      'age': 36,
      'tags': ['second'],
    });
  });

  test('a later null does not replace an earlier value', () {
    final result = <String, Object?>{
      'name': 'Ada',
      'address': {'city': 'London'},
      'age': null,
    };
    mergeJsonObject(result, {
      'name': null,
      'address': {'city': null, 'street': null},
      'age': null,
      'email': null,
    });
    expect(result, {
      'name': 'Ada',
      'address': {'city': 'London', 'street': null},
      'age': null,
      'email': null,
    });
  });
}
