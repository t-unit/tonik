import 'package:form_urlencoded_api/form_urlencoded_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late FormApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = FormApi(
      CustomServer(baseUrl: 'http://localhost:${imposterServer.port}'),
    );
  });

  test('form body leaves out unset nested properties', () async {
    final response = await api.postOptionalNestedForm(
      body: const OptionalNestedForm(status: 'open'),
    );

    expect(response, isTonikSuccess);
    final request = await imposterServer.takeRequest();
    expect(request.body, 'status=open');
  });

  test('form body rejects a set nested property', () async {
    final response = await api.postOptionalNestedForm(
      body: const OptionalNestedForm(
        status: 'open',
        range: NestedRange(from: 1),
      ),
    );

    final error = requireError(response);
    expect(error.type, TonikErrorType.encoding);
    expect(
      error.error,
      isA<EncodingException>().having(
        (e) => e.message,
        'message',
        'Cannot encode OptionalNestedForm.range: '
            'nested values are not supported in this format.',
      ),
    );
  });
}
