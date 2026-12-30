import 'dart:convert';
import 'dart:typed_data';

import 'package:multipart_3_1_api/multipart_3_1_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group(
    'OAS 3.1 style-based primitive encoding (null rawContentType fallback)',
    () {
      test('serializes string, integer and boolean as text/plain when only style is set', () async {
        final server = await _jsonServer();

        final response = await _api(server).postStylePrimitives(
          body: const StylePrimitivesForm(
            name: 'hello',
            count: 42,
            active: true,
          ),
        );

        expect(response, isTonikSuccess);
        final wire = MultipartWire(await server.takeRequest());
        expect(wire.parts.map((part) => part.name), [
          'name',
          'count',
          'active',
        ]);
        expect(wire.parts.map((part) => part.bodyText), [
          'hello',
          '42',
          'true',
        ]);
        expect(
          wire.parts.map((part) => part.contentType),
          everyElement(startsWith('text/plain')),
        );
      });
    },
  );

  group('OAS 3.1 pipe-delimited encoding', () {
    test('serializes array as single pipe-delimited value', () async {
      final server = await _jsonServer();

      final response = await _api(server).postPipeDelimited(
        body: const PipeDelimitedForm(items: ['alpha', 'beta', 'gamma']),
      );

      expect(response, isTonikSuccess);
      final parts = MultipartWire(await server.takeRequest()).named('items');
      expect(parts, hasLength(1));
      expect(parts.single.bodyText, 'alpha|beta|gamma');
    });
  });

  group('OAS 3.1 form encoding with explode=false', () {
    test('serializes an array as one comma-joined multipart field', () async {
      final server = await _jsonServer();

      final response = await _api(server).postFormNonExploded(
        body: const FormNonExplodedForm(tags: ['a', 'b', 'c']),
      );

      expect(response, isTonikSuccess);
      final parts = MultipartWire(await server.takeRequest()).named('tags');
      expect(parts, hasLength(1));
      expect(parts.single.bodyText, 'a,b,c');
    });

    test('preserves spaces and reserved characters in string arrays', () async {
      final server = await _jsonServer();

      final response = await _api(server).postFormNonExploded(
        body: const FormNonExplodedForm(tags: ['a b', 'c/d,e', '100%']),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('tags').bodyText, 'a b,c/d,e,100%');
    });

    test('sends formatted and enum array values literally', () async {
      final server = await _jsonServer();
      final body = FormNonExplodedForm.fromJson(const {
        'timestamps': ['2024-01-02T03:04:05.000Z', null],
        'colors': ['light blue', 'red/green'],
        'repeatedColors': ['light blue', 'red/green'],
        'links': ['https://example.com/a%20b?q=x/y'],
      });

      final response = await _api(server).postFormNonExploded(body: body);

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('timestamps').bodyText, '2024-01-02T03:04:05.000Z,');
      expect(wire.single('colors').bodyText, 'light blue,red/green');
      expect(wire.named('repeatedColors').map((part) => part.bodyText), [
        'light blue',
        'red/green',
      ]);
      expect(wire.single('links').bodyText, 'https://example.com/a%20b?q=x/y');
    });

    test(
      'simple path arrays percent-encode formatted values only once',
      () async {
        final server = await _jsonServer();

        final response = await _api(server).getTimestampArray(
          timestamps: [DateTime.utc(2024, 1, 2, 3, 4, 5), null],
        );

        expect(response, isTonikSuccess);
        expect(
          (await server.takeRequest()).uri.path,
          '/multipart31/timestamps/2024-01-02T03%3A04%3A05.000Z,',
        );
      },
    );

    test('rejects an omitted array when no other part exists', () async {
      final server = await _jsonServer();

      final response = await _api(server)
          .postFormNonExploded(body: const FormNonExplodedForm());

      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EncodingException>());
      expect(server.requestCount, 0);
    });

    test('serializes an empty array as one empty multipart field', () async {
      final server = await _jsonServer();

      final response = await _api(server)
          .postFormNonExploded(body: const FormNonExplodedForm(tags: []));

      expect(response, isTonikSuccess);
      final parts = MultipartWire(await server.takeRequest()).named('tags');
      expect(parts, hasLength(1));
      expect(parts.single.bodyText, isEmpty);
    });
  });

  group('OAS 3.1 array with no encoding specified', () {
    test(
      'serializes array as repeated form fields when no encoding is set',
      () async {
        final server = await _jsonServer();

        final response = await _api(server).postDefaultExplode(
          body: const DefaultExplodeForm(values: ['one', 'two', 'three']),
        );

        expect(response, isTonikSuccess);
        expect(
          MultipartWire(await server.takeRequest())
              .named('values')
              .map((part) => part.bodyText),
          ['one', 'two', 'three'],
        );
      },
    );
  });

  group('OAS 3.1 deepObject style encoding', () {
    test('preserves literal parent names and literal member keys', () async {
      final server = await _jsonServer();
      final body = DeepObjectForm.fromJson(const {
        'address': {'city': 'Berlin', 'zip': '10115'},
        'a&b=c+d%20': {'k&x': 'a/b'},
      });

      final response = await _api(server).postDeepObject(body: body);

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'address[city]',
        'address[zip]',
        'a&b=c+d%20[k&x]',
      ]);
      expect(wire.single('a&b=c+d%20[k&x]').bodyText, 'a/b');
    });

    test('serializes required object as bracket-notation with '
        'text/plain content type', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObject(
        body: const DeepObjectForm(
          address: DeepObjectAddress(city: 'Berlin', zip: '10115'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'address[city]',
        'address[zip]',
      ]);
      expect(wire.single('address[city]').bodyText, 'Berlin');
      expect(wire.single('address[zip]').bodyText, '10115');
    });

    test(
      'encodes string, integer, and boolean property types correctly',
      () async {
        final server = await _jsonServer();

        final response = await _api(server).postDeepObjectTypes(
          body: const DeepObjectTypesForm(
            profile: DeepObjectProfile(name: 'Alice', age: 30, active: true),
          ),
        );

        expect(response, isTonikSuccess);
        final wire = MultipartWire(await server.takeRequest());
        expect(wire.parts.map((part) => part.name), [
          'profile[name]',
          'profile[age]',
          'profile[active]',
        ]);
        expect(wire.single('profile[name]').bodyText, 'Alice');
        expect(wire.single('profile[age]').bodyText, '30');
        expect(wire.single('profile[active]').bodyText, 'true');
      },
    );

    test('preserves special characters in property values', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectTypes(
        body: const DeepObjectTypesForm(
          profile: DeepObjectProfile(name: 'New York', age: 10, active: false),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('profile[name]').bodyText, 'New York');
      expect(wire.single('profile[active]').bodyText, 'false');
    });

    test('omits optional deepObject field when null', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectOptional(
        body: const DeepObjectOptionalForm(
          shipping: DeepObjectAddress(city: 'Berlin', zip: '10115'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('shipping[city]').bodyText, 'Berlin');
      expect(wire.single('shipping[zip]').bodyText, '10115');
      expect(wire.named('billing[city]'), isEmpty);
      expect(wire.named('billing[zip]'), isEmpty);
    });

    test('includes optional deepObject field when provided', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectOptional(
        body: const DeepObjectOptionalForm(
          shipping: DeepObjectAddress(city: 'Berlin', zip: '10115'),
          billing: DeepObjectAddress(city: 'Paris', zip: '75001'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('shipping[city]').bodyText, 'Berlin');
      expect(wire.single('shipping[zip]').bodyText, '10115');
      expect(wire.single('billing[city]').bodyText, 'Paris');
      expect(wire.single('billing[zip]').bodyText, '75001');
    });

    test('sends one part per scalar of a nested object', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectNested(
        body: const DeepObjectNestedForm(
          order: DeepObjectOrder(
            address: DeepObjectAddress(city: 'Berlin', zip: '10115'),
            notes: ['ring twice', 'a&b'],
            items: [
              DeepObjectItem(sku: 'x'),
              DeepObjectItem(sku: 'y'),
            ],
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => (part.name, part.bodyText)), [
        ('order[address][city]', 'Berlin'),
        ('order[address][zip]', '10115'),
        ('order[notes][0]', 'ring twice'),
        ('order[notes][1]', 'a&b'),
        ('order[items][0][sku]', 'x'),
        ('order[items][1][sku]', 'y'),
      ]);
    });

    test('sends one part per scalar of a list, map and tuple', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectNested(
        body: DeepObjectNestedForm(
          order: const DeepObjectOrder(
            address: DeepObjectAddress(city: 'Berlin', zip: '10115'),
            notes: ['a'],
          ),
          days: [Date(2026, 1, 2), Date(2026, 1, 3)],
          labels: const {
            'first': ['b', 'c'],
          },
          pair: (1, Date(2026, 1, 4)),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => (part.name, part.bodyText)), [
        ('order[address][city]', 'Berlin'),
        ('order[address][zip]', '10115'),
        ('order[notes][0]', 'a'),
        ('days[0]', '2026-01-02'),
        ('days[1]', '2026-01-03'),
        ('labels[first][0]', 'b'),
        ('labels[first][1]', 'c'),
        ('pair[0]', '1'),
        ('pair[1]', '2026-01-04'),
      ]);
    });

    test('sends no part for empty lists and maps', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectNested(
        body: const DeepObjectNestedForm(
          order: DeepObjectOrder(
            address: DeepObjectAddress(city: 'Berlin', zip: '10115'),
            notes: [],
          ),
          days: [],
          labels: {'first': []},
          tree: {'child': <String, Object?>{}},
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => part.name), [
        'order[address][city]',
        'order[address][zip]',
      ]);
    });

    test('merges nested objects of a property in two allOf members', () async {
      final server = await _jsonServer();

      final response = await _api(server).postDeepObjectMerged(
        body: const DeepObjectMergedForm(
          deepObjectMergedLeft: DeepObjectMergedLeft(
            metadata: DeepObjectMetadataLeft(
              address: DeepObjectAddress(city: 'Berlin', zip: '10115'),
            ),
          ),
          deepObjectMergedRight: DeepObjectMergedRight(
            metadata: DeepObjectMetadataRight(item: DeepObjectItem(sku: 'x')),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.parts.map((part) => (part.name, part.bodyText)), [
        ('metadata[address][city]', 'Berlin'),
        ('metadata[address][zip]', '10115'),
        ('metadata[item][sku]', 'x'),
      ]);
    });
  });

  group('OAS 3.1 URL-encoded object (content-based mode)', () {
    test(
      'serializes object properties as URL-encoded key-value pairs',
      () async {
        final server = await _jsonServer();

        final response = await _api(server).postUrlEncodedObject(
          body: const UrlEncodedAddressForm(
            address: Address31(firstName: 'John', lastName: 'Doe'),
          ),
        );

        expect(response, isTonikSuccess);
        final part = MultipartWire(await server.takeRequest())
            .single('address');
        expect(
          part.contentType,
          startsWith('application/x-www-form-urlencoded'),
        );
        expect(part.bodyText, 'firstName=John&lastName=Doe');
      },
    );
  });

  group('OAS 3.1 basic multipart', () {
    test('sends string and binary fields', () async {
      final server = await _jsonServer();
      final fileBytes = Uint8List.fromList([0xDE, 0xAD, 0xBE, 0xEF]);

      final response = await _api(server).postBasic31(
        body: BasicForm(
          name: 'test-31',
          file: TonikFileBytes(fileBytes, fileName: 'payload.bin'),
        ),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('name').bodyText, 'test-31');
      expect(wire.single('name').contentType, startsWith('text/plain'));
      expect(wire.single('file').filename, 'payload.bin');
      expect(wire.single('file').contentType, 'application/octet-stream');
      expect(wire.single('file').bodyBytes, fileBytes);
    });
  });

  group('Legacy Tonik format:byte compatibility in OAS 3.1', () {
    test('preserves legacy base64 encoding and its transfer header', () async {
      final server = await _jsonServer();
      final fileBytes = Uint8List.fromList([0xDE, 0xAD, 0xBE, 0xEF]);

      final response = await _api(server).postByteField31(
        body: ByteForm(label: 'test-label', data: TonikFileBytes(fileBytes)),
      );

      expect(response, isTonikSuccess);
      final wire = MultipartWire(await server.takeRequest());
      expect(wire.single('label').bodyText, 'test-label');
      expect(wire.single('label').contentType, startsWith('text/plain'));
      expect(wire.single('data').contentType, 'application/octet-stream');
      expect(wire.single('data').bodyText, '3q2+7w==');
      expect(wire.single('data').header('content-transfer-encoding'), 'base64');
    });
  });

  group('OAS 3.1 AnyModel multipart JSON encoding', () {
    test('serializes Map object as valid JSON, not Dart toString()', () async {
      final server = await _jsonServer();

      final response = await _api(server).postAnyModel(
        body: const AnyModelForm(
          data: {'firstName': 'John', 'lastName': 'Doe'},
        ),
      );

      expect(response, isTonikSuccess);
      final part = MultipartWire(await server.takeRequest()).single('data');
      expect(part.contentType, startsWith('application/json'));
      expect(jsonDecode(part.bodyText), {
        'firstName': 'John',
        'lastName': 'Doe',
      });
    });

    test('serializes primitive integer as JSON number', () async {
      final server = await _jsonServer();

      final response = await _api(server)
          .postAnyModel(body: const AnyModelForm(data: 42));

      expect(response, isTonikSuccess);
      final part = MultipartWire(await server.takeRequest()).single('data');
      expect(part.contentType, startsWith('application/json'));
      expect(part.bodyBytes, utf8.encode('42'));
    });
  });
}

Multipart31Api _api(RawRequestServer server) => Multipart31Api(
  CustomServer(baseUrl: server.baseUrl, serverConfig: testServerConfig()),
);

Future<RawRequestServer> _jsonServer() => RawRequestServer.start(
  responseStatusCode: 200,
  responseHeaders: const {'content-type': 'application/json'},
  responseBody: utf8.encode('{"success":true,"message":"ok"}'),
);
