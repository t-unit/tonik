import 'dart:convert';

import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  test('a received allOf + oneOf payment is sent back unchanged', () async {
    final api = CompositionApi(
      CustomServer(
        baseUrl: baseUrl,
        serverConfig: testServerConfig(
          headers: {'X-Response-Body': '{"id":"o1","iban":"DE89"}'},
        ),
      ),
    );

    final received = await api.echoOrderPayment(
      body: OrderPayment.fromJson(const {'id': 'o2', 'cardNumber': '4111'}),
    );
    final payment = requireSuccess(received).value;
    requireSuccess(await api.echoOrderPayment(body: payment));

    final recordedRequest = await imposterServer.takeRequest();
    expect(jsonDecode(recordedRequest.body!), {'id': 'o1', 'iban': 'DE89'});
  });

  test('allOf + oneOf round-trips the first alternative', () {
    final payment = OrderPayment.fromJson(const {
      'id': 'o1',
      'cardNumber': '4111',
    });

    expect(payment.toJson(), {'id': 'o1', 'cardNumber': '4111'});
  });

  test('allOf + oneOf rejects JSON that matches no alternative', () {
    expect(
      () => OrderPayment.fromJson(const {'id': 'o1'}),
      throwsA(isA<DecodingException>()),
    );
  });

  test('allOf + anyOf round-trips one matching alternative', () {
    final payment = SplitOrderPayment.fromJson(const {
      'id': 'o1',
      'iban': 'DE89',
    });

    expect(payment.toJson(), {'id': 'o1', 'iban': 'DE89'});
  });

  test('allOf + anyOf round-trips two matching alternatives', () {
    final payment = SplitOrderPayment.fromJson(const {
      'id': 'o1',
      'cardNumber': '4111',
      'iban': 'DE89',
    });

    expect(payment.toJson(), {
      'id': 'o1',
      'cardNumber': '4111',
      'iban': 'DE89',
    });
  });

  test('allOf + oneOf + properties round-trips every field', () {
    final payment = NotedOrderPayment.fromJson(const {
      'id': 'o1',
      'iban': 'DE89',
      'note': 'urgent',
    });

    expect(payment.toJson(), {'id': 'o1', 'iban': 'DE89', 'note': 'urgent'});
  });

  test('allOf + oneOf + anyOf round-trips every field', () {
    final payment = DeliveredOrderPayment.fromJson(const {
      'id': 'o1',
      'iban': 'DE89',
      'store': 'Berlin',
    });

    expect(payment.toJson(), {'id': 'o1', 'iban': 'DE89', 'store': 'Berlin'});
  });

  test('array allOf + oneOf of arrays round-trips an array', () {
    final tags = OneOfTagList.fromJson(const ['x']);

    expect(tags.toJson(), ['x']);
  });

  test('array allOf + oneOf of arrays encodes a simple parameter', () {
    final tags = OneOfTagList.fromJson(const ['x', 'y']);

    expect(tags.toSimple(explode: false, allowEmpty: true), 'x,y');
  });

  test('array allOf + anyOf of arrays round-trips an array', () {
    final tags = AnyOfTagList.fromJson(const ['x']);

    expect(tags.toJson(), ['x']);
  });

  test('allOf with only a oneOf of arrays round-trips an array', () {
    final tags = NestedTagList.fromJson(const ['x']);

    expect(tags.toJson(), ['x']);
  });

  test('allOf + anyOf that only lists required names round-trips', () {
    final contact = ReachableContact.fromJson(const {'email': 'ann@b.com'});

    expect(contact.toJson(), {'email': 'ann@b.com'});
  });

  test('allOf + anyOf that only lists required names rejects JSON without '
      'them', () {
    expect(
      () => ReachableContact.fromJson(const <String, Object?>{}),
      throwsA(isA<DecodingException>()),
    );
  });
}
