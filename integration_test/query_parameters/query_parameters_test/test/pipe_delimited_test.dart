import 'package:big_decimal/big_decimal.dart';
import 'package:query_parameters_api/query_parameters_api.dart';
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

  QueryApi buildQueryApi({required String responseStatus}) {
    return QueryApi(
      CustomServer(
        baseUrl: baseUrl,
        serverConfig: testServerConfig(
          headers: {'X-Response-Status': responseStatus},
        ),
      ),
    );
  }

  group('primitive', () {
    test('integer', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(integer: 1);

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('double', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(double: 1);

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('number', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(number: 1.0);

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(string: 'test');

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('boolean', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(boolean: true);

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('datetime', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        datetime: DateTime.utc(2000),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('date', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        date: Date(2000, 6, 15),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('decimal', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        decimal: BigDecimal.parse('1.000'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('complex', () {
    test('class', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        $class: const Class(name: 'test', age: 1),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'class=name%7Ctest%7Cage%7C1');
    });

    test('classNested', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        classNested: const ClassNested(
          name: 'test',
          age: 1,
          nested: Class(name: 'test', age: 1),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'nested objects have no flat parameter representation',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex($enum: Enum.value1);

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('classAlias', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        classAlias: const ClassAlias(name: 'test', age: 1),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'classAlias=name%7Ctest%7Cage%7C1');
    });

    test('anyOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        anyOfPrimitive: const AnyOfPrimitive(string: 'test'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('anyOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        anyOfComplex: const AnyOfComplex($class: Class(name: 'test', age: 1)),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'anyOfComplex=name%7Ctest%7Cage%7C1');
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        oneOfPrimitive: const OneOfPrimitiveString('test'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('oneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        oneOfComplex: const OneOfComplexClassModel(
          OneOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'oneOfComplex=value%7Ctest%7Camount%7C1',
      );
    });

    test('allOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        allOfPrimitive: const AllOfPrimitive(string: '1', int: 1),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('allOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        allOfComplex: const AllOfComplex(
          $class: Class(name: 'test', age: 1),
          allOfComplexModel: AllOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'allOfComplex=name%7Ctest%7Cage%7C1%7Cvalue%7Ctest%7Camount%7C1',
      );
    });
  });

  group('complex - explode true', () {
    test('class', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        $class: const Class(name: 'test', age: 1),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('classNested', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        classNested: const ClassNested(
          name: 'test',
          age: 1,
          nested: Class(name: 'test', age: 1),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        $enum: Enum.value1,
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('classAlias', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        classAlias: const ClassAlias(name: 'test', age: 1),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('anyOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        anyOfPrimitive: const AnyOfPrimitive(string: 'test'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('anyOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        anyOfComplex: const AnyOfComplex($class: Class(name: 'test', age: 1)),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        oneOfPrimitive: const OneOfPrimitiveString('test'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('oneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        oneOfComplex: const OneOfComplexClassModel(
          OneOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('allOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        allOfPrimitive: const AllOfPrimitive(string: '1', int: 1),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('allOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplexExplode(
        allOfComplex: const AllOfComplex(
          $class: Class(name: 'test', age: 1),
          allOfComplexModel: AllOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('list', () {
    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listString: ['test', 'test2', 'white pipe', 'special&&chars'],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listString=test%7Ctest2%7Cwhite%20pipe%7Cspecial%26%26chars',
      );
    });

    test('nullableString percent-encodes elements and empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listNullableString: ['a b/c', null, 'd'],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listNullableString=a%20b%2Fc%7C%7Cd');
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listOneOfPrimitive: [
          const OneOfPrimitiveString('white space'),
          const OneOfPrimitiveString('test2'),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listOneOfPrimitive=white%20space%7Ctest2',
      );
    });

    test('listOneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listOneOfComplex: [
          const OneOfComplexClassModel(
            OneOfComplexModel(value: 'test', amount: 1),
          ),
        ],
      );
      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('listOneOfComplexMixed - complex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listOneOfComplexMixed: [
          const PipeDelimitedListParametersArrayOneOfModelClass(
            Class(name: 'test', age: 1),
          ),
        ],
      );
      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('listOneOfComplexMixed - simple', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listOneOfComplexMixed: [
          const PipeDelimitedListParametersArrayOneOfModelInt(3),
          const PipeDelimitedListParametersArrayOneOfModelInt(4),
          const PipeDelimitedListParametersArrayOneOfModelInt(5),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listOneOfComplexMixed=3%7C4%7C5');
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listEnum: [
          PipeDelimitedListParametersArrayModel.highPriority,
          PipeDelimitedListParametersArrayModel.urgent,
          PipeDelimitedListParametersArrayModel.lowPriority,
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listEnum=high%20priority%7Curgent%7Clow%20priority',
      );
    });

    test('empty array is dropped from the query', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(listString: const []);
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('empty array is dropped while a populated param remains', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listString: const [],
        listOneOfPrimitive: [const OneOfPrimitiveString('test')],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listOneOfPrimitive=test');
    });

    test('nullable oneOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listNullableOneOf: const [
          $RawNullableOneOfPrimitiveString('a b'),
          null,
          $RawNullableOneOfPrimitiveInt(3),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listNullableOneOf=a%20b%7C%7C3');
    });

    test('nullable anyOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listNullableAnyOf: const [
          $RawNullableAnyOfPrimitive(string: 'a b'),
          null,
          $RawNullableAnyOfPrimitive(int: 3),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listNullableAnyOf=a%20b%7C%7C3');
    });

    test('nullable allOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listNullableAllOf: const [
          $RawNullableAllOfPrimitive(string: 'a b', string2: 'a b'),
          null,
          $RawNullableAllOfPrimitive(string: 'c', string2: 'c'),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listNullableAllOf=a%20b%7C%7Cc');
    });

    test('oneOf with a null member empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listOneOfOrNull: const [
          $RawOneOfPrimitiveOrNullOneOfPrimitive(OneOfPrimitiveString('a b')),
          null,
          $RawOneOfPrimitiveOrNullOneOfPrimitive(OneOfPrimitiveInt(3)),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listOneOfOrNull=a%20b%7C%7C3');
    });

    test('base64', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listByte: const [
          TonikFileBytes([1, 2, 3]),
          TonikFileBytes([4, 5, 6]),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listByte=AQID%7CBAUG');
    });

    test('base64 special characters are percent-encoded', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listByte: const [
          TonikFileBytes([251, 255, 254]),
          TonikFileBytes([255]),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listByte=%2B%2F%2F%2B%7C%2Fw%3D%3D');
    });

    test('base64 with allowReserved keeps the slash', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listReservedByte: const [
          TonikFileBytes([251, 255, 254]),
          TonikFileBytes([255]),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listReservedByte=%2B//%2B%7C/w%3D%3D');
    });

    test('nullable base64 empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedList(
        listNullableByte: const [
          TonikFileBytes([1, 2, 3]),
          null,
          TonikFileBytes([4, 5, 6]),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listNullableByte=AQID%7C%7CBAUG');
    });
  });

  group('list - explode true', () {
    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listString: ['test', 'test2'],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listString=test&listString=test2');
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listOneOfPrimitive: [const OneOfPrimitiveString('white space')],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listOneOfPrimitive=white%20space');
    });

    test('listOneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listOneOfComplex: [
          const OneOfComplexClassModel(
            OneOfComplexModel(value: 'test', amount: 1),
          ),
        ],
      );
      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listEnum: [
          PipeDelimitedListExplodeParametersArrayModel.highPriority,
          PipeDelimitedListExplodeParametersArrayModel.urgent,
          PipeDelimitedListExplodeParametersArrayModel.lowPriority,
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listEnum=high%20priority&listEnum=urgent&listEnum=low%20priority',
      );
    });

    test('empty array drops the whole query', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listString: const [],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('nullable oneOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listNullableOneOf: const [
          $RawNullableOneOfPrimitiveString('a b'),
          null,
          $RawNullableOneOfPrimitiveInt(3),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listNullableOneOf=a%20b&listNullableOneOf=&listNullableOneOf=3',
      );
    });

    test('nullable anyOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listNullableAnyOf: const [
          $RawNullableAnyOfPrimitive(string: 'a b'),
          null,
          $RawNullableAnyOfPrimitive(int: 3),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listNullableAnyOf=a%20b&listNullableAnyOf=&listNullableAnyOf=3',
      );
    });

    test('nullable allOf empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listNullableAllOf: const [
          $RawNullableAllOfPrimitive(string: 'a b', string2: 'a b'),
          null,
          $RawNullableAllOfPrimitive(string: 'c', string2: 'c'),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listNullableAllOf=a%20b&listNullableAllOf=&listNullableAllOf=c',
      );
    });

    test('oneOf with a null member empties null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listOneOfOrNull: const [
          $RawOneOfPrimitiveOrNullOneOfPrimitive(OneOfPrimitiveString('a b')),
          null,
          $RawOneOfPrimitiveOrNullOneOfPrimitive(OneOfPrimitiveInt(3)),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'listOneOfOrNull=a%20b&listOneOfOrNull=&listOneOfOrNull=3',
      );
    });

    test('base64', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedListExplode(
        listByte: const [
          TonikFileBytes([1, 2, 3]),
          TonikFileBytes([4, 5, 6]),
        ],
      );
      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'listByte=AQID&listByte=BAUG');
    });
  });

  group('primitive - new types', () {
    test('uri', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        uri: Uri.parse('https://example.com'),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('integerEnum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        integerEnum: PriorityEnum.two,
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('nullableString with value', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive(
        nullableString: 'test',
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('nullableString with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('nullableInteger with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedPrimitive();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });
  });

  group('complex - new types', () {
    test('integerEnum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        integerEnum: PriorityEnum.one,
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });

    test('nullableClass with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('deeplyNestedClass', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        deeplyNestedClass: const DeeplyNestedClass(
          name: 'outer',
          nested: ClassNested(
            name: 'middle',
            age: 1,
            nested: Class(name: 'inner', age: 2),
          ),
        ),
      );

      expect(
        response,
        isTonikError,
        reason: 'parameter cannot be pipeDelimited-encoded',
      );
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('complex - object shapes', () {
    test('free-form map flattens key/value pairs', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        freeFormMap: const {'k1': 'v1', 'k2': 'v2'},
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'freeFormMap=k1%7Cv1%7Ck2%7Cv2');
    });

    test('alias to array encodes identically to an inline array', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        aliasList: const ['a', 'b', 'c'],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'aliasList=a%7Cb%7Cc');
    });

    test('mixed composite object variant flattens', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        mixedComposite: const StringOrClassClass(Class(name: 'test', age: 1)),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'mixedComposite=name%7Ctest%7Cage%7C1');
    });

    test('mixed composite string variant has no object encoding', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testPipeDelimitedComplex(
        mixedComposite: const StringOrClassString('hello'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
    });
  });
}
