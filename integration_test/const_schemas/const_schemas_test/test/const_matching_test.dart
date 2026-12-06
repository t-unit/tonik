import 'dart:convert';

import 'package:const_schemas_api/const_schemas_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late ConstsApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = ConstsApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(),
      ),
    );
  });

  test('response holding a different value than a const property fails to '
      'decode', () async {
    final error = requireError(await api.getWidget(variant: 'mismatched'));

    expect(error.type, TonikErrorType.decoding);
    expect(error.error, isA<JsonDecodingException>());
  });

  test('oneOf without discriminator decodes the member whose const kind '
      'matches', () async {
    final shape = requireSuccess(await api.getShape(variant: 'square')).value;

    expect(shape, isA<ShapeSquare>());
    expect(shape.toJson(), {'kind': 'square', 'size': 2});
  });

  group('discriminated oneOf without mapping', () {
    test('decodes the member whose const petType matches', () async {
      final pet = requireSuccess(await api.getPet(variant: 'dog')).value;

      expect(pet, isA<PetDog>());
      expect((pet as PetDog).value.name, 'Rex');
    });

    test('encodes the member const value as the petType', () async {
      final result = await api.createPet(body: const PetCat(Cat(name: 'Tom')));

      requireSuccess(result);
      final recordedRequest = await imposterServer.takeRequest();
      expect(jsonDecode(recordedRequest.body!), {
        'name': 'Tom',
        'petType': 'cat',
      });
    });
  });

  test(
    'oneOf of a const literal and an integer rejects other strings',
    () async {
      final error = requireError(await api.getSize(variant: 'manual'));

      expect(error.type, TonikErrorType.decoding);
    },
  );
}
