import 'package:test/test.dart';
import 'package:type_arrays_api/type_arrays_api.dart';

void main() {
  test('integer enum decodes values declared with a decimal point', () {
    final first = IntegerEnumValues.fromJson(const {
      'decimalSpelled': 1,
      'fractionalNamed': 2,
    });
    final second = IntegerEnumValues.fromJson(const {
      'decimalSpelled': 2,
      'fractionalNamed': 3,
    });

    expect(first.decimalSpelled.toJson(), 1);
    expect(second.decimalSpelled.toJson(), 2);
    expect(first.toJson(), {'decimalSpelled': 1, 'fractionalNamed': 2});
    expect(second.toJson(), {'decimalSpelled': 2, 'fractionalNamed': 3});
  });

  test('x-dart-enum names stay on their values when a value is ignored', () {
    expect(FractionalNamedLevel.values, [
      FractionalNamedLevel.two,
      FractionalNamedLevel.three,
    ]);
    expect(FractionalNamedLevel.two.toJson(), 2);
    expect(FractionalNamedLevel.three.toJson(), 3);
    expect(FractionalNamedLevel.fromJson(2), FractionalNamedLevel.two);
    expect(FractionalNamedLevel.fromJson(3), FractionalNamedLevel.three);
  });
}
