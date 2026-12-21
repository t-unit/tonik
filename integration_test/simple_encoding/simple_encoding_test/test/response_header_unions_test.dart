import 'package:simple_encoding_api/simple_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  Future<SimpleEncodingApi> apiResponding(Map<String, String> headers) async {
    final server = await RawRequestServer.start(responseHeaders: headers);
    return SimpleEncodingApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );
  }

  test('decodes a string variant declared after an object list', () async {
    final api = await apiResponding({'X-Objects-Or-Text': 'hello'});

    final result = await api.testResponseHeaderUnions();

    expect(
      requireSuccess(result).value.xObjectsOrText,
      const HeaderObjectsOrTextString('hello'),
    );
  });

  test('decodes an object variant declared after a map', () async {
    final api = await apiResponding({'X-Counts-Or-Person': 'name=Ada,age=36'});

    final result = await api.testResponseHeaderUnions();

    expect(
      requireSuccess(result).value.xCountsOrPerson,
      const HeaderCountsOrPersonClass(
        HeaderCountsOrPersonModel(name: 'Ada', age: 36),
      ),
    );
  });

  test('reports the undecodable map when no variant matches', () async {
    final api = await apiResponding({'X-Counts-Or-Person': 'apples=3'});

    final result = await api.testResponseHeaderUnions();
    final error = requireError(result);

    expect(error.type, TonikErrorType.decoding);
    expect(
      error.error,
      isA<SimpleDecodingException>().having(
        (error) => error.message,
        'message',
        'Map types cannot be decoded from simple encoding '
            'in HeaderCountsOrPerson',
      ),
    );
  });
}
