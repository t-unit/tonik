import 'package:form_urlencoded_api/form_urlencoded_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;
  late FormApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}';

    api = FormApi(CustomServer(baseUrl: baseUrl));
  });

  group('Multiple content types - request', () {
    test('sends request as form-urlencoded', () async {
      const form = SimpleForm(name: 'Form User', age: 25);

      final response = await api.postMultiContentRequest(
        body:
            const FormMultiContentRequestPostBodyRequestBodyXWwwFormUrlencoded(
              form,
            ),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();

      final contentType = recordedRequest.headers['content-type'];
      expect(contentType, 'application/x-www-form-urlencoded');

      final requestData = recordedRequest.body;
      expect(requestData, 'name=Form+User&age=25');

      final data = requireSuccess(response).value;
      expect(
        data,
        isA<FormMultiContentRequestPost200ResponseXWwwFormUrlencoded>(),
      );
      final formData =
          (data as FormMultiContentRequestPost200ResponseXWwwFormUrlencoded)
              .body;
      expect(formData.name, 'John Doe');
      expect(formData.age, 30);
    });

    test('sends the JSON variant next to an unsupported form schema', () async {
      final response = await api.postUnsupportedVariantForm(
        body: const FormUnsupportedVariantPostBodyRequestBodyJson(
          SimpleForm(name: 'Form User', age: 25),
        ),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.body, '{"name":"Form User","age":25}');
    });

    test('a list of objects as a form body is an encoding error', () async {
      final response = await api.postUnsupportedVariantForm(
        body: const FormUnsupportedVariantPostBodyRequestBodyXWwwFormUrlencoded(
          [SimpleForm(name: 'Form User', age: 25)],
        ),
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Unsupported model type for form encoding.',
        ),
      );
    });

    test('sends the JSON variant of an aliased body', () async {
      final response = await api.postAliasedBody(
        body: const ReusableBodyJson(SimpleForm(name: 'Form User', age: 25)),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['content-type'], 'application/json');
      expect(recordedRequest.body, '{"name":"Form User","age":25}');
    });

    test('sends the JSON variant of a body named Function', () async {
      final response = await api.postFunctionBody(
        body: const $FunctionJson(SimpleForm(name: 'Form User', age: 25)),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['content-type'], 'application/json');
      expect(recordedRequest.body, '{"name":"Form User","age":25}');
    });

    test('sends the text variant of a body named Function', () async {
      final response = await api.postFunctionBody(
        body: const $FunctionPlain('plain text'),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['content-type'], 'text/plain');
      expect(recordedRequest.body, 'plain text');
    });
  });

  group('Multiple content types - response', () {
    test('receives response as form-urlencoded', () async {
      final response = await api.getMultiContentResponse();

      expect(response, isTonikSuccess);
      final data = requireSuccess(response).value;
      expect(
        data,
        isA<FormMultiContentResponseGet200ResponseXWwwFormUrlencoded>(),
      );
      final formData =
          (data as FormMultiContentResponseGet200ResponseXWwwFormUrlencoded)
              .body;

      expect(formData.name, 'John Doe');
      expect(formData.age, 30);
    });
  });

  group('Multiple content types - both request and response', () {
    test('sends form with proper RFC 1866 encoding', () async {
      final dateTime = DateTime.utc(2024, 6, 15, 14, 30);
      final form = TypesForm(
        stringValue: 'form to form',
        intValue: 100,
        boolValue: false,
        doubleValue: 2.71,
        dateValue: dateTime,
      );

      final response = await api.postMultiContentBoth(
        body: FormMultiContentBothPostBodyRequestBodyXWwwFormUrlencoded(form),
      );

      expect(response, isTonikSuccess);
      final recordedRequest = await imposterServer.takeRequest();

      final contentType = recordedRequest.headers['content-type'];
      expect(contentType, 'application/x-www-form-urlencoded');

      final requestData = recordedRequest.body;
      expect(
        requestData,
        '''stringValue=form+to+form&intValue=100&doubleValue=2.71&boolValue=false&dateValue=2024-06-15T14%3A30%3A00.000Z''',
      );

      final data = requireSuccess(response).value;
      expect(
        data,
        isA<FormMultiContentBothPost200ResponseXWwwFormUrlencoded>(),
      );
      final formData =
          (data as FormMultiContentBothPost200ResponseXWwwFormUrlencoded).body;
      expect(formData.stringValue, 'hello');
      expect(formData.intValue, 42);
      expect(formData.boolValue, true);
      expect(formData.doubleValue, 3.14);
      expect(formData.dateValue, DateTime.parse('2023-12-25T10:30:00Z'));
    });
  });
}
