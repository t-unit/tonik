import 'package:pattern_properties_api/pattern_properties_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('a key that matches one pattern is only in its map', () {
    const json = {'env_name': 'prod', 'grand_total': 3};

    final value = Overlap.fromJson(json);

    expect(value.envProperties, {'env_name': 'prod'});
    expect(value.totalProperties, {'grand_total': 3});
    expect(value.toJson(), json);
  });

  test('a value must fit every pattern that its key matches', () {
    expect(
      () => Overlap.fromJson(const {'env_total': 'all'}),
      throwsA(isA<InvalidTypeException>()),
    );
  });

  test('a key that matches two patterns keeps the fields of both', () {
    const json = {
      'x-end': {'a': 'abc', 'b': 3},
    };

    final value = Layered.fromJson(json);

    expect(value.xProperties, {'x-end': const PartA(a: 'abc')});
    expect(value.endProperties, {'x-end': const PartB(b: 3)});
    expect(value.toJson(), json);
  });

  test('a key that is missing from the second map is not sent', () {
    const value = Layered(xProperties: {'x-end': PartA(a: 'abc')});

    expect(value.toJson, throwsA(isA<EncodingException>()));
  });

  test('a key that is missing from the first map is not sent', () {
    const value = Layered(endProperties: {'x-end': PartB(b: 3)});

    expect(value.toJson, throwsA(isA<EncodingException>()));
  });

  test('a read-only pattern keeps its keys in other maps from being sent', () {
    final value = Audited.fromJson(const {'x-name': 'a', 'x-created': 'b'});

    expect(value.xProperties, {'x-name': 'a', 'x-created': 'b'});
    expect(value.createdProperties, {'x-created': 'b'});
    expect(value.toJson(), {'x-name': 'a'});
  });

  test('a write-only pattern keeps its keys in other maps from being read', () {
    final value = Protected.fromJson(const {'x-name': 'a', 'x-secret': 'b'});

    expect(value.xProperties, {'x-name': 'a'});
    expect(value.secretProperties, isEmpty);
  });

  test('a multipart body sends a key of two patterns once and leaves out '
      'read-only keys', () async {
    final server = await RawRequestServer.start();
    final api = PatternsApi(CustomServer(baseUrl: server.baseUrl));

    requireSuccess(
      await api.uploadProvisioning(
        body: const Provisioning(
          provisioningCredentialsProperties: {
            'provisioning-credentials-label': 'a',
          },
          provisioningCertificatesProperties: {
            'provisioning-certificates-label': 'b',
          },
          labelProperties: {
            'label': 'c',
            'provisioning-credentials-label': 'a',
            'provisioning-certificates-label': 'b',
          },
        ),
      ),
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => (part.name, part.bodyText)), [
      ('provisioning-credentials-label', 'a'),
      ('label', 'c'),
    ]);
  });
}
