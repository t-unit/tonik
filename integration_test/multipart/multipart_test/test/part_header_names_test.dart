import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('sends X-Parts, X-Entries and X-Raw-Parts with their parts', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    expect(
      await api.postPartHeaderNames(
        body: const PartHeaderNamesForm(
          metadata: {'a b': 'x y', 'c': 'd'},
          address: PartHeaderNamesAddress(city: 'New York'),
          contact: PartHeaderNamesAddress(city: 'Berlin'),
          contactRaw: {'zip': '10115'},
        ),
        metadataParts: 2,
        addressEntries: 1,
        contactRawParts: 3,
      ),
      isTonikSuccess,
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.single('metadata').header('x-parts'), '2');
    expect(wire.single('metadata').bodyText, 'a+b=x+y&c=d');
    expect(wire.single('address').header('x-entries'), '1');
    expect(wire.single('address').bodyText, 'city=New+York');
    expect(wire.single('city').header('x-raw-parts'), '3');
    expect(wire.single('city').bodyText, 'Berlin');
    expect(wire.single('contactRaw').bodyText, 'zip=10115');
  });

  test('omits the part headers when they are not set', () async {
    final server = await RawRequestServer.start();
    final api = Multipart31Api(CustomServer(baseUrl: server.baseUrl));

    expect(
      await api.postPartHeaderNames(
        body: const PartHeaderNamesForm(
          metadata: {'c': 'd'},
          address: PartHeaderNamesAddress(city: 'Paris'),
          contact: PartHeaderNamesAddress(city: 'Berlin'),
          contactRaw: {'zip': '10115'},
        ),
      ),
      isTonikSuccess,
    );

    final wire = MultipartWire(await server.takeRequest());
    expect(wire.single('metadata').header('x-parts'), isNull);
    expect(wire.single('metadata').bodyText, 'c=d');
    expect(wire.single('address').header('x-entries'), isNull);
    expect(wire.single('address').bodyText, 'city=Paris');
    expect(wire.single('city').header('x-raw-parts'), isNull);
    expect(wire.single('city').bodyText, 'Berlin');
    expect(wire.single('contactRaw').bodyText, 'zip=10115');
  });
}
