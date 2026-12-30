import 'package:simple_encoding_api/simple_encoding_api.dart';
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

  SimpleEncodingApi buildApi() {
    return SimpleEncodingApi(
      CustomServer(
        baseUrl: baseUrl,
        serverConfig: testServerConfig(headers: {'X-Response-Status': '200'}),
      ),
    );
  }

  group('Header roundtrip nullable lists', () {
    test(
      'string list escapes special chars and encodes null as empty',
      () async {
        final api = buildApi();
        final response = await api.testHeaderRoundtripNullableLists(
          nullableStringList: ['hello world', 'foo/bar', null],
        );

        expect(response, isTonikSuccess);
        final success = requireSuccess(response);
        expect(success.response.statusCode, 200);
        final recordedRequest = await imposterServer.takeRequest();
        expect(
          recordedRequest.headers['x-nullable-string-list'],
          'hello world,foo/bar,',
        );
      },
    );

    test('integer list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableIntegerList: [1, null, 2],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableIntegerList, [1, null, 2]);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['x-nullable-integer-list'], '1,,2');
    });

    test('integer list roundtrips a trailing null item', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableIntegerList: [1, null],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableIntegerList, [1, null]);
    });

    test('number list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableNumberList: [1.5, null],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableNumberList, [1.5, null]);
    });

    test('boolean list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableBooleanList: [true, null, false],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableBooleanList, [true, null, false]);
    });

    test('date list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableDateList: [Date(2024, 1, 31), null],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableDateList, [Date(2024, 1, 31), null]);
    });

    test('enum list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableStatusList: [$RawNullableStatusEnum.active, null],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableStatusList, [
        $RawNullableStatusEnum.active,
        null,
      ]);
    });

    test('oneOf list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableUnionList: const [$RawNullableUnionInt(1), null],
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableUnionList, const [
        $RawNullableUnionInt(1),
        null,
      ]);
    });

    test('object with a nullable integer list roundtrips null items', () async {
      final api = buildApi();
      final response = await api.testHeaderRoundtripNullableLists(
        nullableItemsObject: const NullableItemsObject(a: [1, null]),
      );

      final success = requireSuccess(response);
      expect(success.value.xNullableItemsObject?.a, [1, null]);
      final recordedRequest = await imposterServer.takeRequest();
      expect(recordedRequest.headers['x-nullable-items-object'], 'a=1,');
    });

    test('non-nullable integer list rejects an empty item', () async {
      final injected = SimpleEncodingApi(
        CustomServer(
          baseUrl: baseUrl,
          serverConfig: testServerConfig(
            headers: {'X-Response-Status': '200', 'X-Integer-List': '1,,2'},
          ),
        ),
      );

      final response = await injected.testHeaderRoundtripSimpleLists();

      expect(response, isTonikError);
    });

    group('server-originated response', () {
      test('injected literal decodes reserved chars verbatim and empty '
          'elements as null', () async {
        // Server-originated: X-Nullable-String-List injected via Dio;
        // exercises the empty-element→null branch.
        final injected = SimpleEncodingApi(
          CustomServer(
            baseUrl: baseUrl,
            serverConfig: testServerConfig(
              headers: {
                'X-Response-Status': '200',
                'X-Nullable-String-List': 'a%2Fb,,50%',
              },
            ),
          ),
        );

        final response = await injected.testHeaderRoundtripNullableLists();

        final success = requireSuccess(response);
        expect(success.value.xNullableStringList, ['a%2Fb', null, '50%']);
      });
    });
  });
}
