import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('allOf + oneOf encodes the alternative passed to the constructor', () {
    const payment = OrderPayment(
      paymentOrder: PaymentOrder(id: 'o1'),
      orderPaymentOneOfModel: OrderPaymentOneOfModelBankPayment(
        BankPayment(iban: 'DE89'),
      ),
    );

    expect(payment.toJson(), {'id': 'o1', 'iban': 'DE89'});
  });
}
