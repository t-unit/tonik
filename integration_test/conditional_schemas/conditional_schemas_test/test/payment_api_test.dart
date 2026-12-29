import 'dart:convert';

import 'package:conditional_schemas_api/conditional_schemas_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer server;
  late PaymentsApi api;

  setUpAll(() async {
    server = await setupImposterServer();
    api = PaymentsApi(
      CustomServer(baseUrl: 'http://localhost:${server.port}/v1'),
    );
  });

  Future<Object?> sentJson() async =>
      jsonDecode((await server.takeRequest()).body!);

  test('a then field round-trips', () async {
    const payment = Payment(method: 'card', cardNumber: '4242');

    final result = await api.echoPayment(body: payment);

    expect(await sentJson(), {'method': 'card', 'cardNumber': '4242'});
    final echoed = requireSuccess(result).value;
    expect(echoed.cardNumber, '4242');
    expect(echoed.iban, isNull);
  });

  test('an else field round-trips', () async {
    const payment = Payment(method: 'bank', iban: 'DE89');

    final result = await api.echoPayment(body: payment);

    expect(await sentJson(), {'method': 'bank', 'iban': 'DE89'});
    final echoed = requireSuccess(result).value;
    expect(echoed.cardNumber, isNull);
    expect(echoed.iban, 'DE89');
  });

  test('a field that then requires can be missing', () async {
    const payment = Payment(method: 'card');

    final result = await api.echoPayment(body: payment);

    expect(await sentJson(), {'method': 'card'});
    expect(requireSuccess(result).value, payment);
  });

  test('then and else fields can be sent together', () async {
    const payment = Payment(method: 'card', cardNumber: '4242', iban: 'DE89');

    final result = await api.echoPayment(body: payment);

    expect(await sentJson(), {
      'method': 'card',
      'cardNumber': '4242',
      'iban': 'DE89',
    });
    expect(requireSuccess(result).value, payment);
  });
}
