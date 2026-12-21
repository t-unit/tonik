import 'dart:convert';

import 'package:form_urlencoded_api/form_urlencoded_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  Future<FormApi> apiResponding(String body) async {
    final server = await RawRequestServer.start(
      responseStatusCode: 200,
      responseHeaders: {'content-type': 'application/x-www-form-urlencoded'},
      responseBody: utf8.encode(body),
    );
    return FormApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );
  }

  test('decodes a string variant declared after an object list', () async {
    final api = await apiResponding('hello+world');

    final result = await api.getEntriesOrTextResponse();

    expect(
      requireSuccess(result).value,
      const EntriesOrTextString('hello world'),
    );
  });

  test('decodes an object variant declared after a map', () async {
    final api = await apiResponding('name=Ada&age=36');

    final result = await api.getAttributesOrFormResponse();

    expect(
      requireSuccess(result).value,
      const AttributesOrFormClass(AttributesOrFormModel(name: 'Ada', age: 36)),
    );
  });

  test('reports the undecodable map when no variant matches', () async {
    final api = await apiResponding('color=red');

    final result = await api.getAttributesOrFormResponse();
    final error = requireError(result);

    expect(error.type, TonikErrorType.decoding);
    expect(
      error.error,
      isA<SimpleDecodingException>().having(
        (error) => error.message,
        'message',
        'Map types cannot be decoded from form encoding in AttributesOrForm',
      ),
    );
  });
}
