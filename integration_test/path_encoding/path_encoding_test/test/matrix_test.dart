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

  MatrixApi buildMatrixApi() {
    return MatrixApi(
      CustomServer(baseUrl: baseUrl, serverConfig: testServerConfig()),
    );
  }

  group('Matrix style - Primitives', () {
    test('string value encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixPrimitiveString(value: 'blue');

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/string/;value=blue',
      );
    });

    test('integer value encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixPrimitiveInteger(value: 42);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/integer/;value=42',
      );
    });

    test('number value encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixPrimitiveNumber(value: 3.14);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/number/;value=3.14',
      );
    });

    test('boolean value encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixPrimitiveBoolean(value: true);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/boolean/;value=true',
      );
    });

    test('enum value encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixPrimitiveEnum(
        value: StatusEnum.active,
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/enum/;value=active',
      );
    });
  });

  group('Matrix style - Arrays', () {
    test(
      'nullable-string array percent-encodes elements and empties null',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixArrayNullableString(
          values: ['a b', null, 'c'],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/matrix/array/nullable-string/;values=a%20b,,c',
        );
      },
    );

    test('base64 array percent-encodes reserved characters', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayNullableBase64(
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
        '/v1/matrix/array/nullable-base64/;values=%2F%2B%2F%2F,AQ%3D%3D',
      );
    });

    test(
      'nullable-base64 array base64-encodes elements and empties null',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixArrayNullableBase64(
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
          '/v1/matrix/array/nullable-base64/;values=AQID,,BAUG',
        );
      },
    );

    test('string array (explode=false) encodes as ;param=v1,v2,v3', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayString(
        values: ['blue', 'black', 'brown'],
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/array/string/;values=blue,black,brown',
      );
    });

    test(
      'string array (explode=true) encodes as ;param=v1;param=v2;param=v3',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixArrayStringExplode(
          values: ['blue', 'black', 'brown'],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/matrix/array/string/explode/;values=blue;values=black;values=brown',
        );
      },
    );

    test('nullable-map array empties null', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayNullableMap(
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
        '/v1/matrix/array/nullable-map/;values=;values=a,1,,;values=b,2',
      );
    });

    test('nullable-one-of array empties null', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayNullableOneOf(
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
        '/v1/matrix/array/nullable-one-of/;values=a%20b,,3',
      );
    });

    test('nullable-any-of array empties null', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayNullableAnyOf(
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
        '/v1/matrix/array/nullable-any-of/;values=a%20b,,3',
      );
    });

    test('nullable-all-of array empties null', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayNullableAllOf(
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
        '/v1/matrix/array/nullable-all-of/;values=a%20b,,c',
      );
    });

    test('integer array (explode=false) encodes as ;param=v1,v2,v3', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixArrayInteger(values: [1, 2, 3]);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/array/integer/;values=1,2,3',
      );
    });
  });

  group('Matrix style - Objects', () {
    test('object (explode=false) encodes as ;param=k1,v1,k2,v2', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixObject(
        value: const SimpleObject(name: 'test', count: 5),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/object/;value=name,test,count,5',
      );
    });

    test('object (explode=true) encodes as ;k1=v1;k2=v2', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixObjectExplode(
        value: const SimpleObject(name: 'test', count: 5),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/object/explode/;name=test;count=5',
      );
    });

    test(
      'object with empty property (explode=false) keeps an empty slot',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixObject(
          value: const SimpleObject(name: '', count: 5),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/matrix/object/;value=name,,count,5',
        );
      },
    );

    test(
      'object with empty property (explode=true) encodes name-only pair',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixObjectExplode(
          value: const SimpleObject(name: '', count: 5),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();

        expect(
          recordedRequest.uri.path,
          '/v1/matrix/object/explode/;name;count=5',
        );
      },
    );
  });

  group('Matrix style - Combined', () {
    test('multiple matrix params encode correctly', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixCombined(
        stringValue: 'hello',
        intValue: 42,
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/combined/;stringValue=hello/;intValue=42',
      );
    });
  });

  group('Matrix style - Composite Types', () {
    test('oneOfPrimitive (string) encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixOneOfPrimitive(
        value: const OneOfPrimitiveString('test'),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/composite/oneOfPrimitive/;value=test',
      );
    });

    test('oneOfPrimitive (integer) encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixOneOfPrimitive(
        value: const OneOfPrimitiveInt(42),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/composite/oneOfPrimitive/;value=42',
      );
    });

    test('anyOfPrimitive (string) encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixAnyOfPrimitive(
        value: const AnyOfPrimitive(string: 'test'),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/composite/anyOfPrimitive/;value=test',
      );
    });

    test('anyOfPrimitive (integer) encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixAnyOfPrimitive(
        value: const AnyOfPrimitive(int: 123),
      );

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/composite/anyOfPrimitive/;value=123',
      );
    });

    test('oneOfComplex encodes object members', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixOneOfComplex(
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
        '/v1/matrix/composite/oneOfComplex/;value=name,foo,count,10',
      );
    });

    test('allOfSimple encodes merged object', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixAllOfSimple(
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
        '/v1/matrix/composite/allOfSimple/;value=name,bar,count,20,extra,bonus',
      );
    });

    test('integerEnum encodes as ;param=value', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixIntegerEnum(value: PriorityEnum.two);

      expect(response, isTonikSuccess);
      final success = requireSuccess(response);
      expect(success.response.statusCode, 200);
      final recordedRequest = await imposterServer.takeRequest();

      expect(
        recordedRequest.uri.path,
        '/v1/matrix/primitive/integerEnum/;value=2',
      );
    });
  });

  group('Matrix style - Deeply Nested', () {
    test('deeply nested object fails with encoding error', () async {
      final api = buildMatrixApi();
      final response = await api.testMatrixDeeplyNested(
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
        reason: 'deeply nested objects cannot be encoded in matrix style',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('Matrix style - Special character property names', () {
    test(
      'special keys (explode=false) encodes keys with URI encoding',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixSpecialKeys(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);

        // explode=false: ;paramName=k1,v1,k2,v2
        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.uri.path,
          '/v1/matrix/special-keys/;value=my.field,hello,a%3Db,42',
        );
      },
    );

    test(
      'special keys (explode=true) encodes keys with URI encoding',
      () async {
        final api = buildMatrixApi();
        final response = await api.testMatrixSpecialKeysExplode(
          value: const SpecialKeyObject(myField: 'hello', aEqualsB: 42),
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);

        // explode=true: ;k1=v1;k2=v2 — a=b must be encoded as a%3Db
        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.uri.path,
          '/v1/matrix/special-keys/explode/;my.field=hello;a%3Db=42',
        );
      },
    );
  });
}
