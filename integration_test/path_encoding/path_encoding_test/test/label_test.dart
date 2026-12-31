import 'package:big_decimal/big_decimal.dart';
import 'package:path_encoding_api/path_encoding_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  LabelApi buildLabelApi() {
    return LabelApi(
      CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
    );
  }

  group('Label style - Primitives', () {
    test('string value encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelPrimitiveString(value: 'blue');

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/string/.blue');
    });

    test('integer value encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelPrimitiveInteger(value: 42);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/integer/.42');
    });

    test('number value encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelPrimitiveNumber(value: 3.14);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/number/.3.14');
    });

    test('boolean value encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelPrimitiveBoolean(value: true);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/boolean/.true');
    });

    test('enum value encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelPrimitiveEnum(
        value: StatusEnum.active,
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/enum/.active');
    });
  });

  group('Label style - Arrays', () {
    test(
      'nullable-string array percent-encodes elements and empties null',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelArrayNullableString(
          values: ['a b', null, 'c'],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/label/array/nullable-string/.a%20b,,c',
        );
      },
    );

    test('base64 array percent-encodes reserved characters', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableBase64(
        values: const [
          TonikFileBytes([255, 239, 255]),
          TonikFileBytes([1]),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-base64/.%2F%2B%2F%2F,AQ%3D%3D',
      );
    });

    test(
      'nullable-base64 array base64-encodes elements and empties null',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelArrayNullableBase64(
          values: const [
            TonikFileBytes([1, 2, 3]),
            null,
            TonikFileBytes([4, 5, 6]),
          ],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/label/array/nullable-base64/.AQID,,BAUG',
        );
      },
    );

    test('string array (explode=false) encodes as .val1,val2,val3', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayString(
        values: ['blue', 'black', 'brown'],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/string/.blue,black,brown',
      );
    });

    test('string array (explode=true) encodes as .val1.val2.val3', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayStringExplode(
        values: ['blue', 'black', 'brown'],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/string/explode/.blue.black.brown',
      );
    });

    test('nullable-integer array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableInteger(
        values: [1, null, 3],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-integer/.1,,3',
      );
    });

    test('exploded nullable-integer array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableIntegerExplode(
        values: [1, null, 3],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-integer/explode/.1..3',
      );
    });

    test('nullable-double array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableDouble(
        values: [1.5, null, 2.5],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-double/.1.5,,2.5',
      );
    });

    test('nullable-number array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableNumber(
        values: [1, null, 2.5],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-number/.1,,2.5',
      );
    });

    test('nullable-boolean array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableBoolean(
        values: [true, null, false],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-boolean/.true,,false',
      );
    });

    test('nullable-date array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableDate(
        values: [Date(2024, 1, 15), null, Date(2024, 2, 20)],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-date/.2024-01-15,,2024-02-20',
      );
    });

    test('nullable-datetime array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableDateTime(
        values: [
          DateTime.utc(2024, 1, 15, 10, 30),
          null,
          DateTime.utc(2024, 2, 20),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-datetime/.2024-01-15T10%3A30%3A00.000Z,,2024-02-20T00%3A00%3A00.000Z',
      );
    });

    test('nullable-decimal array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableDecimal(
        values: [BigDecimal.parse('1.25'), null, BigDecimal.parse('3.5')],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-decimal/.1.25,,3.5',
      );
    });

    test('nullable-uri array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableUri(
        values: [Uri.parse('https://example.com/a'), null, Uri.parse('urn:b')],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-uri/.https%3A%2F%2Fexample.com%2Fa,,urn%3Ab',
      );
    });

    test('nullable-enum array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableEnum(
        values: [NullableStatusEnum.active, null, NullableStatusEnum.inactive],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-enum/.active,,inactive',
      );
    });

    test('nullable-map array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableMap(
        values: [
          {'a': 1},
          null,
          {'b': 2},
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-map/..a,1,,.b,2',
      );
    });

    test('nullable-one-of array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableOneOf(
        values: const [
          $RawNullableOneOfPrimitiveString('a b'),
          null,
          $RawNullableOneOfPrimitiveInt(3),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-one-of/.a%20b,,3',
      );
    });

    test('nullable-any-of array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableAnyOf(
        values: const [
          $RawNullableAnyOfPrimitive(string: 'a b'),
          null,
          $RawNullableAnyOfPrimitive(int: 3),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-any-of/.a%20b,,3',
      );
    });

    test('nullable-all-of array empties null', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNullableAllOf(
        values: const [
          $RawNullableAllOfPrimitive(string: 'a b', string2: 'a b'),
          null,
          $RawNullableAllOfPrimitive(string: 'c', string2: 'c'),
        ],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/array/nullable-all-of/.a%20b,,c',
      );
    });

    test('integer array (explode=false) encodes as .val1,val2,val3', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayInteger(values: [1, 2, 3]);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/array/integer/.1,2,3');
    });
  });

  group('Label style - Objects', () {
    test('object (explode=false) encodes as .k1,v1,k2,v2', () async {
      final api = buildLabelApi();
      final response = await api.testLabelObject(
        value: const SimpleObject(name: 'test', count: 5),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/object/.name,test,count,5');
    });

    test('object (explode=true) encodes as .k1=v1.k2=v2', () async {
      final api = buildLabelApi();
      final response = await api.testLabelObjectExplode(
        value: const SimpleObject(name: 'test', count: 5),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/object/explode/.name=test.count=5',
      );
    });

    test(
      'object with empty property (explode=false) keeps an empty slot',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelObject(
          value: const SimpleObject(name: '', count: 5),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(recordedRequest.uri.path, '/v1/label/object/.name,,count,5');
      },
    );

    test(
      'object with empty property (explode=true) drops the trailing equals',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelObjectExplode(
          value: const SimpleObject(name: '', count: 5),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/label/object/explode/.name.count=5',
        );
      },
    );

    test('composite-list property comma-joins elements and escapes reserved '
        'characters once', () async {
      final api = buildLabelApi();
      final response = await api.testLabelObjectCompositeList(
        value: const CompositeListObject(
          tags: [OneOfPrimitiveString('a,b'), OneOfPrimitiveInt(7)],
        ),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/object/composite-list/.tags,a%2Cb,7',
      );
    });
  });

  group('Label style - Combined', () {
    test('multiple label params encode correctly', () async {
      final api = buildLabelApi();
      final response = await api.testLabelCombined(
        stringValue: 'hello',
        intValue: 42,
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/combined/.hello/.42');
    });
  });

  group('Label style - Composite Types', () {
    test('oneOfPrimitive (string) encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelOneOfPrimitive(
        value: const OneOfPrimitiveString('test'),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/oneOfPrimitive/.test',
      );
    });

    test('oneOfPrimitive (integer) encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelOneOfPrimitive(
        value: const OneOfPrimitiveInt(42),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/oneOfPrimitive/.42',
      );
    });

    test('anyOfPrimitive (string) encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAnyOfPrimitive(
        value: const AnyOfPrimitive(string: 'test'),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/anyOfPrimitive/.test',
      );
    });

    test('anyOfPrimitive (integer) encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAnyOfPrimitive(
        value: const AnyOfPrimitive(int: 123),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/anyOfPrimitive/.123',
      );
    });

    test('oneOfComplex encodes object members', () async {
      final api = buildLabelApi();
      final response = await api.testLabelOneOfComplex(
        value: const OneOfComplexSimpleObject(
          SimpleObject(name: 'foo', count: 10),
        ),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/oneOfComplex/.name,foo,count,10',
      );
    });

    test('allOfSimple encodes merged object', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAllOfSimple(
        value: const AllOfSimple(
          simpleObject: SimpleObject(name: 'bar', count: 20),
          allOfSimpleModel: AllOfSimpleModel(extra: 'bonus'),
        ),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/composite/allOfSimple/.name,bar,count,20,extra,bonus',
      );
    });

    test('integerEnum encodes as .value', () async {
      final api = buildLabelApi();
      final response = await api.testLabelIntegerEnum(value: PriorityEnum.two);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/primitive/integerEnum/.2');
    });
  });

  group('Label style - Deeply Nested', () {
    test('deeply nested object fails with encoding error', () async {
      final api = buildLabelApi();
      final response = await api.testLabelDeeplyNested(
        value: const DeeplyNestedObject(
          name: 'outer',
          child: DeeplyNestedObjectChildModel(
            value: 1,
            nested: SimpleObject(name: 'inner', count: 5),
          ),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'deeply nested objects cannot be encoded in label style',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('Label style - Special character property names', () {
    test(
      'special keys (explode=false) encodes keys with URI encoding',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelSpecialKeys(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);

        // my.field is unreserved so not encoded; a=b becomes a%3Db
        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.uri.path,
          '/v1/label/special-keys/.my.field,hello,a%3Db,42',
        );
      },
    );

    test(
      'special keys (explode=true) encodes keys with URI encoding',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelSpecialKeysExplode(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        // With explode=true, each key=value is dot-prefixed
        // a=b key must be encoded as a%3Db to avoid ambiguity
        expect(
          recordedRequest.uri.path,
          '/v1/label/special-keys/explode/.my.field=hello.a%3Db=42',
        );
      },
    );
  });

  group('Label style - Nested arrays', () {
    test('array of number arrays returns an encoding error', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNestedNumber(
        values: const [
          [1.5, 2],
          [3, 4.5],
        ],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'Label encoding does not support nested arrays of non-string items '
              'for path parameter values',
        ),
      );
    });

    test('array of integer arrays returns an encoding error', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNestedInteger(
        values: const [
          [72, 105],
          [1, 2],
        ],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'Label encoding does not support nested arrays of non-string items '
              'for path parameter values',
        ),
      );
    });
  });

  group('Label style - Arrays whose items allow no value', () {
    test('empty array returns an encoding error', () async {
      final api = buildLabelApi();
      final response = await api.testLabelArrayNeverBeforeLiteral(
        filters: const [],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(
        error.error,
        isA<EncodingException>().having(
          (e) => e.message,
          'message',
          'Cannot encode List<NeverModel> - '
              'this type does not permit any value.',
        ),
      );
    });
  });

  group('Label style - Aliased schemas', () {
    test('aliased integer array encodes as .val1,val2,val3', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAliasIntegerArray(
        values: const [1, 2, 65],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/alias/array/integer/.1,2,65');
    });

    test('aliased enum array encodes as .val1,val2', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAliasEnumArray(
        values: const [StatusEnum.active, StatusEnum.pending],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/label/alias/array/enum/.active,pending',
      );
    });

    test('aliased integer map encodes as .k1,v1,k2,v2', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAliasIntegerMap(
        values: const {'a': 1, 'b': 2},
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(recordedRequest.uri.path, '/v1/label/alias/map/integer/.a,1,b,2');
    });

    test(
      'aliased base64 string encodes as percent-encoded base64 text',
      () async {
        final api = buildLabelApi();
        final response = await api.testLabelAliasBase64(
          fileData: const TonikFileBytes([255, 239, 255]),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/label/alias/base64/.%2F%2B%2F%2F',
        );
      },
    );

    test('aliased binary string returns an encoding error', () async {
      final api = buildLabelApi();
      final response = await api.testLabelAliasBinary(
        fileData: const TonikFileBytes([1, 2, 3]),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EncodingException>());
    });
  });
}
