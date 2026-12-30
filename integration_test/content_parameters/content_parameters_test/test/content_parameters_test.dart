import 'package:content_parameters_3_0_api/content_parameters_3_0_api.dart'
    as oas30;
import 'package:content_parameters_api/content_parameters_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

const _reservedValue = 'a&b=c+d#e/f?g h é';

const Tree _nestedTree = {
  'a': <String, Object?>{'b,c': <String, Object?>{}},
};

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  ContentApi buildApi() => ContentApi(
    CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
  );

  group('query', () {
    test('json object is percent-encoded as one value', () async {
      final response = await buildApi().jsonObjectQuery(
        coordinates: const Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'coordinates=%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });

    test('json string with reserved characters is fully encoded', () async {
      final response = await buildApi().jsonStringQuery(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'value=%22a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9%22',
      );
    });

    test('text with reserved characters is fully encoded', () async {
      final response = await buildApi().textQuery(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'value=a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9');
    });

    test('json array of objects is percent-encoded as one value', () async {
      final response = await buildApi().jsonArrayQuery(
        points: const [
          Coordinates(lat: 1, long: 2),
          Coordinates(lat: 3, long: 4),
        ],
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.query,
        'points=%5B%7B%22lat%22%3A1%2C%22long%22%3A2%7D%2C'
        '%7B%22lat%22%3A3%2C%22long%22%3A4%7D%5D',
      );
    });

    test('referenced json parameter is percent-encoded as one value', () async {
      final response = await buildApi().refJsonQuery(
        filter: const Filter(a: 'r s'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=%7B%22a%22%3A%22r%20s%22%7D');
    });

    test('OAS 3.0 json object is percent-encoded as one value', () async {
      final api = oas30.ContentApi(
        oas30.CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
      );
      final response = await api.legacyJsonObjectQuery(
        coordinates: const oas30.Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/legacy/query/json-object');
      expect(
        request.uri.query,
        'coordinates=%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });
  });

  group('querystring', () {
    test('form object is encoded once without the parameter name', () async {
      final response = await buildApi().formQuerystring(
        filter: const FormFilter(a: 'x y', b: 'p&q=é'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'a=x+y&b=p%26q%3D%C3%A9');
    });

    test('json object is the entire query string', () async {
      final response = await buildApi().jsonQuerystring(
        filter: const Filter(a: 'r s'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, '%7B%22a%22%3A%22r%20s%22%7D');
    });

    test('text is the entire query string', () async {
      final response = await buildApi().textQuerystring(
        selector: r'$.a.b[1:1]',
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, '%24.a.b%5B1%3A1%5D');
    });

    test('referenced form object repeats exploded array keys', () async {
      final response = await buildApi().optionalQuerystring(
        criteria: const SearchCriteria(term: 'a', tags: ['x', 'y']),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'term=a&tags=x&tags=y');
    });

    test('null sends no query', () async {
      final response = await buildApi().optionalQuerystring();

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.hasQuery, isFalse);
    });

    test('empty form object sends no query', () async {
      final response = await buildApi().optionalQuerystring(
        criteria: const SearchCriteria(),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.hasQuery, isFalse);
    });

    test('query parameter and querystring are joined', () async {
      final response = await buildApi().mixedQuerystring(
        page: 2,
        criteria: const SearchCriteria(term: 'x y'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'page=2&term=x+y');
    });

    test('query parameter is sent alone when querystring is empty', () async {
      final response = await buildApi().mixedQuerystring(
        page: 2,
        criteria: const SearchCriteria(),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'page=2');
    });
  });

  group('required nullable json', () {
    test('null is sent as the json literal', () async {
      final response = await buildApi().nullableJsonQuery(
        filterQuery: null,
        filterHeader: null,
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=null');
      expect(request.headers['x-filter'], 'null');
    });

    test('string is sent as a json string', () async {
      final response = await buildApi().nullableJsonQuery(
        filterQuery: 'null',
        filterHeader: 'null',
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=%22null%22');
      expect(request.headers['x-filter'], '"null"');
    });
  });

  group('required nullable text', () {
    test('null is omitted and leaves the path segment empty', () async {
      final server = await RawRequestServer.start();
      final api = ContentApi(
        CustomServer(
          baseUrl: '${server.baseUrl}/v1',
          serverConfig: testServerConfig(),
        ),
      );

      final response = await api.nullableText(
        segment: null,
        q: null,
        noteHeader: null,
        noteCookie: null,
      );

      requireSuccess(response);
      final request = await server.takeRequest();
      expect(request.uri.path, '/v1/nullable-text/');
      expect(request.uri.query, isEmpty);
      expect(request.headers.containsKey('x-note'), isFalse);
      expect(request.headers.containsKey('cookie'), isFalse);
    });
  });

  group('optional json', () {
    test('null query and header are omitted', () async {
      final response = await buildApi().optionalJson();

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, isEmpty);
      expect(request.headers.containsKey('x-filter'), isFalse);
    });

    test('present query and header are sent', () async {
      final response = await buildApi().optionalJson(
        filterQuery: const Filter(a: 'q'),
        filterHeader: const Filter(a: 'h'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.query, 'filter=%7B%22a%22%3A%22q%22%7D');
      expect(request.headers['x-filter'], '{"a":"h"}');
    });
  });

  group('multipart part header', () {
    late RawRequestServer server;

    setUp(() async {
      server = await RawRequestServer.start();
    });

    ContentApi buildRawApi() => ContentApi(
      CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
    );

    test('required json is sent literally with non-ASCII escaped', () async {
      final response = await buildRawApi().multipartPartHeaders(
        body: const MultipartPartHeadersPostBodyBodyModel(doc: 'text'),
        docMeta: const Person(name: 'Zoë'),
        docNote: 'a b,c;%41',
      );

      requireSuccess(response);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.single.name, 'doc');
      expect(wire.parts.single.header('x-meta'), r'{"name":"Zo\u00eb"}');
      expect(wire.parts.single.header('x-note'), 'a b,c;%41');
    });

    test('optional text is omitted when null', () async {
      final response = await buildRawApi().multipartPartHeaders(
        body: const MultipartPartHeadersPostBodyBodyModel(doc: 'text'),
        docMeta: const Person(name: 'Ann'),
      );

      requireSuccess(response);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.single.header('x-meta'), '{"name":"Ann"}');
      expect(wire.parts.single.header('x-note'), isNull);
    });

    test('optional recursive json is sent literally when set', () async {
      final response = await buildRawApi().multipartRecursivePartHeader(
        body: const MultipartRecursivePartHeaderPostBodyBodyModel(doc: 'text'),
        docTree: _nestedTree,
      );

      requireSuccess(response);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.single.name, 'doc');
      expect(wire.parts.single.header('x-tree'), '{"a":{"b,c":{}}}');
    });

    test('optional recursive json is omitted when null', () async {
      final response = await buildRawApi().multipartRecursivePartHeader(
        body: const MultipartRecursivePartHeaderPostBodyBodyModel(doc: 'text'),
      );

      requireSuccess(response);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.single.name, 'doc');
      expect(wire.parts.single.header('x-tree'), isNull);
    });
  });

  group('path', () {
    test('json object is percent-encoded as one segment', () async {
      final response = await buildApi().jsonObjectPath(
        coordinates: const Coordinates(lat: 10, long: 60),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/json-object/%7B%22lat%22%3A10%2C%22long%22%3A60%7D',
      );
    });

    test('json string with reserved characters is fully encoded', () async {
      final response = await buildApi().jsonStringPath(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/json-string/%22a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9%22',
      );
    });

    test('text with reserved characters is fully encoded', () async {
      final response = await buildApi().textPath(value: _reservedValue);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/path/text/a%26b%3Dc%2Bd%23e%2Ff%3Fg%20h%20%C3%A9',
      );
    });

    test('text of two dots returns an encoding error', () async {
      final response = await buildApi().textPath(value: '..');

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'The path segment ".." would send the request to a different path.',
        ),
      );
    });
  });

  group('header', () {
    test('json is sent literally with non-ASCII escaped', () async {
      final response = await buildApi().jsonHeaders(
        filter: const Filter(a: 'b,c'),
        person: const Person(name: 'Zoë'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['x-filter'], '{"a":"b,c"}');
      expect(request.headers['x-person'], r'{"name":"Zo\u00eb"}');
    });

    test('text is sent literally', () async {
      final response = await buildApi().textHeader(note: 'a b,c;%41="d"');

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['x-note'], 'a b,c;%41="d"');
    });

    test('text with an integer schema is sent as the raw string', () async {
      final response = await buildApi().textIntegerHeader(count: '0042');

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['x-count'], '0042');
    });
  });

  group('cookie', () {
    test('json is percent-encoded', () async {
      final response = await buildApi().jsonCookie(
        prefs: const Filter(a: 'b,c; d'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.headers['cookie'],
        'prefs=%7B%22a%22%3A%22b%2Cc%3B%20d%22%7D',
      );
    });

    test('text with delimiters and non-ASCII is percent-encoded', () async {
      final response = await buildApi().textCookie(note: 'a;b,c é');

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['cookie'], 'note=a%3Bb%2Cc%20%C3%A9');
    });

    test('required nullable json sends the json null literal', () async {
      final response = await buildApi().nullableJsonCookie(prefs: null);

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers['cookie'], 'prefs=null');
    });

    test('optional json is omitted when null', () async {
      final response = await buildApi().optionalJsonCookie();

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.headers.containsKey('cookie'), isFalse);
    });
  });

  group('recursive json', () {
    test('nested value is encoded for every location', () async {
      final response = await buildApi().recursiveJson(
        treePath: _nestedTree,
        treeQuery: _nestedTree,
        treeHeader: _nestedTree,
        treeCookie: _nestedTree,
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/recursive/%7B%22a%22%3A%7B%22b%2Cc%22%3A%7B%7D%7D%7D',
      );
      expect(
        request.uri.query,
        'tree=%7B%22a%22%3A%7B%22b%2Cc%22%3A%7B%7D%7D%7D',
      );
      expect(request.headers['x-tree'], '{"a":{"b,c":{}}}');
      expect(
        request.headers['cookie'],
        'tree=%7B%22a%22%3A%7B%22b%2Cc%22%3A%7B%7D%7D%7D',
      );
    });

    test('nested response header decodes', () async {
      final response = await buildApi().recursiveJson(
        treePath: _nestedTree,
        treeQuery: _nestedTree,
        treeHeader: _nestedTree,
        treeCookie: _nestedTree,
      );

      final success = requireSuccess(response);
      expect(success.value.xTree, {
        'x': {'y,z': <String, Object?>{}},
      });
    });
  });

  group('form', () {
    const filter = FormFilter(a: 'x y', b: 'p&q=é');

    test('object is form-encoded for every location', () async {
      final response = await buildApi().formObject(
        filterPath: filter,
        filterQuery: filter,
        filterHeader: filter,
        filterCookie: filter,
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(
        request.uri.path,
        '/v1/form/a%3Dx%2By%26b%3Dp%2526q%253D%25C3%25A9',
      );
      expect(
        request.uri.query,
        'filter=a%3Dx%2By%26b%3Dp%2526q%253D%25C3%25A9',
      );
      expect(request.headers['x-filter'], 'a=x+y&b=p%26q%3D%C3%A9');
      expect(
        request.headers['cookie'],
        'filter=a%3Dx%2By%26b%3Dp%2526q%253D%25C3%25A9',
      );
    });

    test('OAS 3.0 object is form-encoded as one query value', () async {
      final api = oas30.ContentApi(
        oas30.CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
      );
      final response = await api.legacyFormQuery(
        filter: const oas30.FormFilter(a: 'x y', b: 'p&q=é'),
      );

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/legacy/query/form');
      expect(
        request.uri.query,
        'filter=a%3Dx%2By%26b%3Dp%2526q%253D%25C3%25A9',
      );
    });

    test('response header decodes to the object', () async {
      final response = await buildApi().formResponseHeader();

      final success = requireSuccess(response);
      expect(success.value.xFilter, filter);
    });

    test('latin1 response header decodes percent-encoded bytes', () async {
      final response = await buildApi().latin1FormResponseHeader();

      final success = requireSuccess(response);
      expect(success.value.xFilter, const FormFilter(a: 'x y', b: 'é'));
    });

    test('absent optional free-form response header decodes to null', () async {
      final response = await buildApi().formMapResponseHeader();

      final success = requireSuccess(response);
      expect(success.value.xMeta, isNull);
    });
  });

  group('form content that cannot be encoded', () {
    test('required map in the path is an encoding error', () async {
      final response = await buildApi().formMapPath(segment: const {'a': 'b'});

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test(
      'required map between literal path text is an encoding error',
      () async {
        final response = await buildApi().formMapLiteralPath(
          segment: const {'a': 'b'},
        );

        final error = requireError(response);
        expect(error.type, TonikErrorType.encoding);
        expect(
          error.error,
          isA<EncodingException>().having(
            (exception) => exception.message,
            'message',
            'Form encoding not supported for map types.',
          ),
        );
      },
    );

    test('required map in the query is an encoding error', () async {
      final response = await buildApi().formMapQuery(labels: const {'a': 'b'});

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('required map in a header is an encoding error', () async {
      final response = await buildApi().formMapHeader(meta: const {'a': 'b'});

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('required map in a cookie is an encoding error', () async {
      final response = await buildApi().formMapCookie(prefs: const {'a': 'b'});

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('omitted optional maps are not sent', () async {
      final response = await buildApi().optionalFormMap();

      requireSuccess(response);
      final request = await imposterServer.takeRequest();
      expect(request.uri.path, '/v1/form-map/optional');
      expect(request.uri.query, isEmpty);
      expect(request.headers['x-meta'], isNull);
      expect(request.headers['cookie'], isNull);
    });

    test('optional map in the query is an encoding error', () async {
      final response = await buildApi().optionalFormMap(
        labels: const {'a': 'b'},
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('optional map in a header is an encoding error', () async {
      final response = await buildApi().optionalFormMap(meta: const {'a': 'b'});

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('optional map in a cookie is an encoding error', () async {
      final response = await buildApi().optionalFormMap(
        prefs: const {'a': 'b'},
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('null maps are left out of the request', () async {
      final server = await RawRequestServer.start();
      final api = ContentApi(
        CustomServer(
          baseUrl: '${server.baseUrl}/v1',
          serverConfig: testServerConfig(),
        ),
      );

      final response = await api.nullableFormMap(
        segment: null,
        labels: null,
        meta: null,
        prefs: null,
      );

      requireSuccess(response);
      final request = await server.takeRequest();
      expect(request.uri.path, '/v1/form-map/nullable/a.json');
      expect(request.uri.query, isEmpty);
      expect(request.headers.containsKey('x-meta'), isFalse);
      expect(request.headers.containsKey('cookie'), isFalse);
    });

    test(
      'nullable map between literal path text is an encoding error',
      () async {
        final response = await buildApi().nullableFormMap(
          segment: const {'a': 'b'},
          labels: null,
          meta: null,
          prefs: null,
        );

        final error = requireError(response);
        expect(error.type, TonikErrorType.encoding);
        expect(
          error.error,
          isA<EncodingException>().having(
            (exception) => exception.message,
            'message',
            'Form encoding not supported for map types.',
          ),
        );
      },
    );

    test('nullable map in the query is an encoding error', () async {
      final response = await buildApi().nullableFormMap(
        segment: null,
        labels: const {'a': 'b'},
        meta: null,
        prefs: null,
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('nullable map in a header is an encoding error', () async {
      final response = await buildApi().nullableFormMap(
        segment: null,
        labels: null,
        meta: const {'a': 'b'},
        prefs: null,
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('nullable map in a cookie is an encoding error', () async {
      final response = await buildApi().nullableFormMap(
        segment: null,
        labels: null,
        meta: null,
        prefs: const {'a': 'b'},
      );

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (exception) => exception.message,
          'message',
          'Form encoding not supported for map types.',
        ),
      );
    });

    test('list of objects is an encoding error', () async {
      final response = await buildApi().formLists(
        objects: const [Coordinates(lat: 1, long: 2)],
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

    test('list of maps is an encoding error', () async {
      final response = await buildApi().formLists(
        maps: const [
          {'a': 'b'},
        ],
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

    test('list of lists is an encoding error', () async {
      final response = await buildApi().formLists(
        matrix: const [
          ['a'],
        ],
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
  });

  group('response header', () {
    test('server json decodes without percent-decoding', () async {
      final response = await buildApi().responseHeaders();

      final success = requireSuccess(response);
      expect(success.value.xFilter, const Filter(a: 'x,y%41'));
    });

    test('server text decodes literally', () async {
      final response = await buildApi().responseHeaders();

      final success = requireSuccess(response);
      expect(success.value.xNote, 'plain, text;%41=b');
    });

    test('optional json decodes when present', () async {
      final response = await buildApi().optionalResponseHeaderPresent();

      final success = requireSuccess(response);
      expect(success.value.xPerson, const Person(name: 'Zoë'));
    });

    test('optional json decodes to null when absent', () async {
      final response = await buildApi().optionalResponseHeaderAbsent();

      final success = requireSuccess(response);
      expect(success.value.xPerson, isNull);
    });

    test('required nullable json decodes a json null to null', () async {
      final response = await buildApi().nullableResponseHeader();

      final success = requireSuccess(response);
      expect(success.value.xFilter, isNull);
    });

    test('malformed json is a decoding error naming the header', () async {
      final response = await buildApi().malformedResponseHeader();

      final error = requireError(response);
      expect(error.type, TonikErrorType.decoding);
      expect(
        error.error,
        isA<ResponseDecodingException>().having(
          (exception) => exception.message,
          'message',
          '''Invalid JSON in response header X-Filter: Unexpected end of input at offset 5''',
        ),
      );
    });

    test(
      'missing required json is a decoding error naming the header',
      () async {
        final response = await buildApi().missingResponseHeader();

        final error = requireError(response);
        expect(error.type, TonikErrorType.decoding);
        expect(
          error.error,
          isA<InvalidTypeException>().having(
            (exception) => exception.message,
            'message',
            'Cannot convert "null" to type String: X-Filter',
          ),
        );
      },
    );
  });
}
