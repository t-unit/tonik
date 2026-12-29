import 'package:conditional_schemas_api/conditional_schemas_api.dart';
import 'package:test/test.dart';

void main() {
  test('conditions in allOf add their fields to the class itself', () {
    const json = {'method': 'card', 'cardNumber': '4242', 'iban': 'DE89'};

    final value = Checkout.fromJson(json);

    expect(value.method, 'card');
    expect(value.cardNumber, '4242');
    expect(value.iban, 'DE89');
    expect(value.toJson(), json);
  });

  test('a class with conditions in allOf can be created directly', () {
    const value = Checkout(method: 'bank', iban: 'DE89');

    expect(value.toJson(), {'method': 'bank', 'iban': 'DE89'});
  });
}
