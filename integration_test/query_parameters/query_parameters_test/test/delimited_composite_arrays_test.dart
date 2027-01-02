import 'package:query_parameters_api/query_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late QueryApi api;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = QueryApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(headers: {'X-Response-Status': '204'}),
      ),
    );
  });

  group('pipeDelimited', () {
    test('oneOf array is joined with pipes', () async {
      final response = await api.testDelimitedCompositeArrays(
        pipeOneOf: const StringOrTagsList(['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeOneOf=red%7Clight%20blue');
    });

    test('anyOf array is joined with pipes', () async {
      final response = await api.testDelimitedCompositeArrays(
        pipeAnyOf: const AnyOfTags(list: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeAnyOf=red%7Clight%20blue');
    });

    test('allOf array is joined with pipes', () async {
      final response = await api.testDelimitedCompositeArrays(
        pipeAllOf: const AllOfTags(tagList: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeAllOf=red%7Clight%20blue');
    });

    test('single text value in a oneOf is rejected', () async {
      final response = await api.testDelimitedCompositeArrays(
        pipeOneOf: const StringOrTagsString('red'),
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EncodingException>());
    });
  });

  group('spaceDelimited', () {
    test('oneOf array is joined with encoded spaces', () async {
      final response = await api.testDelimitedCompositeArrays(
        spaceOneOf: const StringOrTagsList(['red', 'a|b']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceOneOf=red%20a%7Cb');
    });

    test('anyOf array is joined with encoded spaces', () async {
      final response = await api.testDelimitedCompositeArrays(
        spaceAnyOf: const AnyOfTags(list: ['red', 'a|b']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceAnyOf=red%20a%7Cb');
    });

    test('allOf array is joined with encoded spaces', () async {
      final response = await api.testDelimitedCompositeArrays(
        spaceAllOf: const AllOfTags(tagList: ['red', 'a|b']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceAllOf=red%20a%7Cb');
    });

    test('single text value in a oneOf is rejected', () async {
      final response = await api.testDelimitedCompositeArrays(
        spaceOneOf: const StringOrTagsString('red'),
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EncodingException>());
    });
  });

  group('pipeDelimited with explode', () {
    test('oneOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        pipeOneOf: const StringOrTagsList(['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeOneOf=red&pipeOneOf=light%20blue');
    });

    test('anyOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        pipeAnyOf: const AnyOfTags(list: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeAnyOf=red&pipeAnyOf=light%20blue');
    });

    test('allOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        pipeAllOf: const AllOfTags(tagList: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'pipeAllOf=red&pipeAllOf=light%20blue');
    });

    test('empty array is omitted', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        pipeOneOf: const StringOrTagsList([]),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, '');
    });
  });

  group('spaceDelimited with explode', () {
    test('oneOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        spaceOneOf: const StringOrTagsList(['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceOneOf=red&spaceOneOf=light%20blue');
    });

    test('anyOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        spaceAnyOf: const AnyOfTags(list: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceAnyOf=red&spaceAnyOf=light%20blue');
    });

    test('allOf array repeats the name for each item', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        spaceAllOf: const AllOfTags(tagList: ['red', 'light blue']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'spaceAllOf=red&spaceAllOf=light%20blue');
    });

    test('empty array is omitted', () async {
      final response = await api.testDelimitedCompositeArraysExplode(
        spaceOneOf: const StringOrTagsList([]),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, '');
    });
  });
}
