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
      final response = await api.testDeepObjectPrimitive(integer: 1);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('double', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(double: 1);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('number', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(number: 1.0);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('number', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(number: 1.0);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(string: 'test');

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('boolean', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(boolean: true);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('datetime', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        datetime: DateTime.utc(2000),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('date', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        date: Date(2000, 6, 15),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('decimal', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        decimal: BigDecimal.parse('1.000'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });
  });

  group('complex', () {
    test('class', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        $class: const Class(name: 'test', age: 1),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('classNested', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        classNested: const ClassNested(
          name: 'test',
          age: 1,
          nested: Class(name: 'test', age: 1),
        ),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex($enum: Enum.value1);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('classAlias', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        classAlias: const ClassAlias(name: 'test', age: 1),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('anyOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        anyOfPrimitive: const AnyOfPrimitive(string: 'test'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('anyOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        anyOfComplex: const AnyOfComplex($class: Class(name: 'test', age: 1)),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        oneOfPrimitive: const OneOfPrimitiveString('test'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('oneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        oneOfComplex: const OneOfComplexClassModel(
          OneOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('allOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        allOfPrimitive: const AllOfPrimitive(string: '1', int: 1),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('allOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        allOfComplex: const AllOfComplex(
          $class: Class(name: 'test', age: 1),
          allOfComplexModel: AllOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });
  });

  group('complex - explode true', () {
    test('class', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        $class: const Class(name: 'test', age: 1),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'class%5Bname%5D=test&class%5Bage%5D=1',
      );
    });

    test('class with an empty scalar member', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        $class: const Class(name: '', age: 1),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'class%5Bname%5D=&class%5Bage%5D=1');
    });

    test('classNested', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        classNested: const ClassNested(
          name: 'test',
          age: 1,
          nested: Class(name: 'test', age: 1),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''classNested%5Bname%5D=test&classNested%5Bage%5D=1&classNested%5Bnested%5D%5Bname%5D=test&classNested%5Bnested%5D%5Bage%5D=1''',
      );
    });

    test('enum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        $enum: Enum.value1,
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('classAlias', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        classAlias: const ClassAlias(name: 'test', age: 1),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'classAlias%5Bname%5D=test&classAlias%5Bage%5D=1',
      );
    });

    test('anyOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        anyOfPrimitive: const AnyOfPrimitive(string: 'test'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('anyOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        anyOfComplex: const AnyOfComplex($class: Class(name: 'test', age: 1)),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'anyOfComplex%5Bname%5D=test&anyOfComplex%5Bage%5D=1',
      );
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        oneOfPrimitive: const OneOfPrimitiveString('test'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('oneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        oneOfComplex: const OneOfComplexClassModel(
          OneOfComplexModel(value: 'test', amount: 1),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'oneOfComplex%5Bvalue%5D=test&oneOfComplex%5Bamount%5D=1',
      );
    });

    test('allOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        allOfPrimitive: const AllOfPrimitive(string: '1', int: 1),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('allOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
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
        '''allOfComplex%5Bname%5D=test&allOfComplex%5Bage%5D=1&allOfComplex%5Bvalue%5D=test&allOfComplex%5Bamount%5D=1''',
      );
    });
  });

  group('nested - explode true', () {
    test('object with a nested object and an array', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        filter: const NestedFilter(
          status: 'open',
          tags: ['a', 'b'],
          owner: FilterOwner(team: 'x'),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''filter%5Bstatus%5D=open&filter%5Btags%5D%5B0%5D=a&filter%5Btags%5D%5B1%5D=b&filter%5Bowner%5D%5Bteam%5D=x''',
      );
    });

    test('array of objects', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        filter: const NestedFilter(
          lines: [
            FilterLine(sku: 'a', quantity: 1),
            FilterLine(sku: 'b', quantity: 2),
          ],
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''filter%5Blines%5D%5B0%5D%5Bsku%5D=a&filter%5Blines%5D%5B0%5D%5Bquantity%5D=1&filter%5Blines%5D%5B1%5D%5Bsku%5D=b&filter%5Blines%5D%5B1%5D%5Bquantity%5D=2''',
      );
    });

    test('empty array is rejected', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        filter: const NestedFilter(status: 'open', tags: []),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EmptyValueException>());
    });

    test('empty array is left out with allowEmptyValue', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        emptyFilter: const NestedFilter(status: 'open', tags: []),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '''emptyFilter%5Bstatus%5D=open''');
    });

    test('flat object with every scalar type', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        scalars: ScalarTypesFilter(
          state: Enum.value1,
          priority: PriorityEnum.two,
          day: Date(2026, 1, 2),
          at: DateTime.utc(2026, 1, 2, 3, 4, 5),
          price: BigDecimal.parse('1.50'),
          link: Uri.parse('https://example.com/a'),
          signature: const TonikFileBytes([0xDE, 0xAD, 0xBE, 0xEF]),
          ratio: 2,
          active: true,
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''scalars%5Bstate%5D=value1&scalars%5Bpriority%5D=2&scalars%5Bday%5D=2026-01-02&scalars%5Bat%5D=2026-01-02T03%3A04%3A05.000Z&scalars%5Bprice%5D=1.50&scalars%5Blink%5D=https%3A%2F%2Fexample.com%2Fa&scalars%5Bsignature%5D=3q2%2B7w%3D%3D&scalars%5Bratio%5D=2.0&scalars%5Bactive%5D=true''',
      );
    });

    test('flat oneOf with a discriminator', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectNestedExplode(
        animal: const AnimalFilterCatFilter(CatFilter(kind: 'cat', lives: 9)),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''animal%5Bkind%5D=cat&animal%5Blives%5D=9''',
      );
    });
  });

  group('list', () {
    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectList(
        listString: ['test', 'test2', 'white space', 'special&&chars'],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'list data not supported in deepObject encoding',
      );
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectList(
        listOneOfPrimitive: [const OneOfPrimitiveString('test')],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'list data not supported in deepObject encoding',
      );
    });

    test('listOneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectList(
        listOneOfComplex: [
          const OneOfComplexClassModel(
            OneOfComplexModel(value: 'test', amount: 1),
          ),
        ],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'list data not supported in deepObject encoding',
      );
    });

    test('listOneOfComplexMixed - complex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectList(
        listOneOfComplexMixed: [
          const DeepObjectListParametersArrayOneOfModelClass(
            Class(name: 'test', age: 1),
          ),
        ],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'list data not supported in deepObject encoding',
      );
    });

    test('listOneOfComplexMixed - simple', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectList(
        listOneOfComplexMixed: [
          const DeepObjectListParametersArrayOneOfModelInt(1),
        ],
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'list data not supported in deepObject encoding',
      );
    });
  });

  group('list - explode true', () {
    test('string', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectListExplode(
        listString: ['test', 'test2'],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''listString%5B0%5D=test&listString%5B1%5D=test2''',
      );
    });

    test('oneOfPrimitive', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectListExplode(
        listOneOfPrimitive: [const OneOfPrimitiveString('test')],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '''listOneOfPrimitive%5B0%5D=test''');
    });

    test('listOneOfComplex', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectListExplode(
        listOneOfComplex: [
          const OneOfComplexClassModel(
            OneOfComplexModel(value: 'test', amount: 1),
          ),
        ],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''listOneOfComplex%5B0%5D%5Bvalue%5D=test&listOneOfComplex%5B0%5D%5Bamount%5D=1''',
      );
    });
  });

  group('collections - explode true', () {
    test('list of dates', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        days: [Date(2026, 1, 2), Date(2026, 1, 3)],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''days%5B0%5D=2026-01-02&days%5B1%5D=2026-01-03''',
      );
    });

    test('list of enums', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        states: [Enum.value1, Enum.value2],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''states%5B0%5D=value1&states%5B1%5D=value2''',
      );
    });

    test('list of objects', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        lines: const [FilterLine(sku: 'a', quantity: 1)],
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''lines%5B0%5D%5Bsku%5D=a&lines%5B0%5D%5Bquantity%5D=1''',
      );
    });

    test('empty list is rejected', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(days: const []);

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EmptyValueException>());
    });

    test('empty list is left out with allowEmptyValue', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(emptyTags: const []);

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '''''');
    });

    test('map with list values', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        tagsByGroup: const {
          'first': ['a', 'b'],
        },
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''tagsByGroup%5Bfirst%5D%5B0%5D=a&tagsByGroup%5Bfirst%5D%5B1%5D=b''',
      );
    });

    test('map with object values', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        owners: const {'main': FilterOwner(team: 'x')},
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '''owners%5Bmain%5D%5Bteam%5D=x''');
    });

    test('tuple', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        pair: (1, Date(2026, 1, 2)),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''pair%5B0%5D=1&pair%5B1%5D=2026-01-02''',
      );
    });

    test('recursive map without values is rejected', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectCollections(
        tree: const {'child': <String, Object?>{}},
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EmptyValueException>());
    });
  });

  group('primitive - new types', () {
    test('uri', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        uri: Uri.parse('https://example.com'),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('integerEnum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        integerEnum: PriorityEnum.two,
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('nullableString with value', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive(
        nullableString: 'test',
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('nullableString with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('nullableInteger with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectPrimitive();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });
  });

  group('complex - new types', () {
    test('integerEnum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        integerEnum: PriorityEnum.one,
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });

    test('nullableClass with null (explode false)', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('deeplyNestedClass (explode false)', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplex(
        deeplyNestedClass: const DeeplyNestedClass(
          name: 'outer',
          nested: ClassNested(
            name: 'middle',
            age: 1,
            nested: Class(name: 'inner', age: 2),
          ),
        ),
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'explode is required in deepObject encoding',
      );
    });
  });

  group('complex - explode true - new types', () {
    test('integerEnum', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        integerEnum: PriorityEnum.one,
      );

      expect(response, isTonikError);
      final error = requireError(response);
      expect(
        error.type,
        TonikErrorType.encoding,
        reason: 'primitive data not supported in deepObject encoding',
      );
    });

    test('nullableClass with value', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        nullableClass: const NullableClass(name: 'test', age: 25),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        'nullableClass%5Bname%5D=test&nullableClass%5Bage%5D=25',
      );
    });

    test('nullableClass with null', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode();

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, '');
    });

    test('nullableClass with nullable age', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        nullableClass: const NullableClass(name: 'test'),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.uri.query, 'nullableClass%5Bname%5D=test');
    });

    test('deeplyNestedClass', () async {
      final api = buildQueryApi(responseStatus: '204');
      final response = await api.testDeepObjectComplexExplode(
        deeplyNestedClass: const DeeplyNestedClass(
          name: 'outer',
          nested: ClassNested(
            name: 'middle',
            age: 1,
            nested: Class(name: 'inner', age: 2),
          ),
        ),
      );

      expect(response, isTonikSuccess);
      requireSuccess(response);
      final recordedRequest = await imposterServer.takeRequest();
      expect(
        recordedRequest.uri.query,
        '''deeplyNestedClass%5Bname%5D=outer&deeplyNestedClass%5Bnested%5D%5Bname%5D=middle&deeplyNestedClass%5Bnested%5D%5Bage%5D=1&deeplyNestedClass%5Bnested%5D%5Bnested%5D%5Bname%5D=inner&deeplyNestedClass%5Bnested%5D%5Bnested%5D%5Bage%5D=2''',
      );
    });
  });
}
