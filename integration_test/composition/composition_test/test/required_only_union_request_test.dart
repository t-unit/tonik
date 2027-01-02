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

  CompositionApi buildApi(String responseBody) => CompositionApi(
    CustomServer(
      baseUrl: baseUrl,
      serverConfig: testServerConfig(
        headers: {'X-Response-Body': responseBody},
      ),
    ),
  );

  test('sends one anyOf branch and reads it back', () async {
    const contact = Contact(
      contactModel: ContactModel(name: 'Ann'),
      contactAnyOfModel: ContactAnyOfModel(
        contactAnyOfEmailModel: ContactAnyOfEmailModel(
          email: 'ann@example.com',
        ),
      ),
    );

    final api = buildApi('{"name":"Ann","email":"ann@example.com"}');
    final result = await api.echoContact(body: contact);

    final received = requireSuccess(result).value;
    expect(
      received.contactModel,
      const ContactModel(name: 'Ann', email: 'ann@example.com'),
    );
    expect(received.contactAnyOfModel, contact.contactAnyOfModel);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'name': 'Ann',
      'email': 'ann@example.com',
    });
  });

  test('sends both anyOf branches and reads them back', () async {
    const contact = Contact(
      contactModel: ContactModel(name: 'Ann', note: 'VIP'),
      contactAnyOfModel: ContactAnyOfModel(
        contactAnyOfEmailModel: ContactAnyOfEmailModel(
          email: 'ann@example.com',
        ),
        contactAnyOfPhoneModel: ContactAnyOfPhoneModel(phone: '123'),
      ),
    );

    final api = buildApi(
      '{"name":"Ann","note":"VIP","email":"ann@example.com","phone":"123"}',
    );
    final result = await api.echoContact(body: contact);

    final received = requireSuccess(result).value;
    expect(
      received.contactModel,
      const ContactModel(
        name: 'Ann',
        note: 'VIP',
        email: 'ann@example.com',
        phone: '123',
      ),
    );
    expect(received.contactAnyOfModel, contact.contactAnyOfModel);
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {
      'name': 'Ann',
      'note': 'VIP',
      'email': 'ann@example.com',
      'phone': '123',
    });
  });

  test('sends the selected oneOf branch and reads it back', () async {
    const contact = ExclusiveContact(
      exclusiveContactPropertiesModel: ExclusiveContactPropertiesModel(
        name: 'Ann',
      ),
      exclusiveContactOneOfModel: ExclusiveContactOneOfModelPhone(
        ExclusiveContactOneOfPhoneModel(phone: '123'),
      ),
    );

    final api = buildApi('{"name":"Ann","phone":"123"}');
    final result = await api.echoExclusiveContact(body: contact);

    final received = requireSuccess(result).value;
    expect(
      received.exclusiveContactPropertiesModel,
      const ExclusiveContactPropertiesModel(name: 'Ann', phone: '123'),
    );
    expect(
      received.exclusiveContactOneOfModel,
      contact.exclusiveContactOneOfModel,
    );
    final request = await imposterServer.takeRequest();
    expect(jsonDecode(request.body!), {'name': 'Ann', 'phone': '123'});
  });

  test('additional properties do not hold the property of a branch', () {
    final contact = ScoredContact.fromJson(const {
      'name': 'Ann',
      'email': 'ann@example.com',
      'score': 5,
    });

    expect(contact.scoredContactModel.additionalProperties, {'score': 5});
  });

  test('pattern properties do not hold the property of a branch', () {
    final contact = HeaderContact.fromJson(const {
      'name': 'Ann',
      'x-phone': '123',
      'x-score': 5,
    });

    expect(contact.headerContactPropertiesModel.xProperties, {'x-score': 5});
  });

  test('anyOf rejects an object that matches no branch', () {
    expect(
      () => Contact.fromJson(const {'name': 'Ann'}),
      throwsA(isA<DecodingException>()),
    );
  });

  test('oneOf rejects an object that matches no branch', () {
    expect(
      () => ExclusiveContact.fromJson(const {'name': 'Ann'}),
      throwsA(isA<DecodingException>()),
    );
  });
}
