import 'package:adversarial_strings_api/adversarial_strings_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  test('path text with both quote kinds keeps its parameters', () async {
    final server = await RawRequestServer.start();
    final api = AdversarialApi(CustomServer(baseUrl: server.baseUrl));

    final result = await api.getInterface(name: 'eth0', $type: 'lan');

    expect(result, isTonikSuccess);
    final request = await server.takeRequest();
    expect(
      request.uri.path,
      "/interfaces%5Bname='eth0'%5D%5Btype=%22lan%22%5D",
    );
  });

  test('path text with a line break keeps its parameter', () async {
    final server = await RawRequestServer.start();
    final api = AdversarialApi(CustomServer(baseUrl: server.baseUrl));

    final result = await api.getLineBreakPath(name: 'eth0');

    expect(result, isTonikSuccess);
    final request = await server.takeRequest();
    expect(request.uri.path, "/line%0Abreak/it's%0Aeth0");
  });
}
