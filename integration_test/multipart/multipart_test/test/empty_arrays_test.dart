import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('sends the other parts next to arrays that must stay empty', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    final response = await api.postEmptyArrays(
      body: const EmptyArraysForm(
        name: 'report',
        labels: [],
        jsonLabels: [],
        nullLabels: [null],
      ),
    );

    expect(response, isTonikSuccess);
    final wire = MultipartWire(await server.takeRequest());
    expect(wire.parts.map((part) => part.name), ['name']);
    expect(wire.single('name').bodyText, 'report');
  });
}
