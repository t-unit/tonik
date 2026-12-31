import 'package:test/test.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  test('a nullable recursive tuple keeps null at the last level', () {
    const json = {
      'chain': [
        1,
        [2, null],
      ],
    };

    expect(ChainHolder.fromJson(json).toJson(), json);
  });

  test('a nullable recursive tuple can be null itself', () {
    const json = {'chain': null};

    expect(ChainHolder.fromJson(json).toJson(), json);
  });
}
