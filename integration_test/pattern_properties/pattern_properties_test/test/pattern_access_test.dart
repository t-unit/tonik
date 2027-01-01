import 'dart:convert';

import 'package:pattern_properties_api/pattern_properties_api.dart';
import 'package:test/test.dart';

void main() {
  test('allOf sends neither read-only nor cleared properties', () {
    final decoded = AccountWithLabels.fromJson(const {
      'id': '1',
      'password': 'secret',
      'name': 'Ada',
      'x-team': 'backend',
    });

    final cleared = AccountWithLabels(
      account: const Account(),
      labels: decoded.labels,
    );

    expect(cleared.toJson(), {'x-team': 'backend'});
  });

  test('entries of a read-only pattern are read but not sent', () {
    final session = Session.fromJson(const {
      'created_at': 'today',
      'other': 'value',
    });

    expect(session.createdProperties, {'created_at': 'today'});
    expect(session.toJson(), {'other': 'value'});
  });

  test('read-only patterns next to a named property are not sent', () {
    final device = Device.fromJson(const {
      'name': 'sensor',
      'stat_uptime': 5,
      'log_boot': 'ok',
    });

    expect(device.name, 'sensor');
    expect(device.statProperties, {'stat_uptime': 5});
    expect(device.logProperties, {'log_boot': 'ok'});
    expect(device.toJson(), {'name': 'sensor'});
  });

  test('a write-only object does not send a read-only pattern', () {
    const credentials = Credentials(
      clientId: 'client',
      xProperties: {'x-issued': 'today'},
    );

    expect(credentials.toJson(), {'clientId': 'client'});
  });

  test('entries of a write-only pattern are sent but not read', () {
    const session = Session(secretProperties: {'secret_token': 'abc'});

    expect(session.toJson(), {'secret_token': 'abc'});
    expect(Session.fromJson(session.toJson()), const Session());
  });

  test('query parameters leave out a read-only pattern', () {
    const session = Session(
      createdProperties: {'created_at': 'today'},
      additionalProperties: {'other': 'value'},
    );

    expect(
      session.toForm(
        'session',
        explode: true,
        allowEmpty: true,
        textEncoding: utf8,
      ),
      [(name: 'other', value: 'value')],
    );
  });
}
