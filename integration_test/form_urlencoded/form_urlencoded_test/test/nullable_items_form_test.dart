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

  test('string list roundtrips null items', () async {
    final response = await api.postEchoNullableItems(
      body: const NullableItemsForm(strings: ['a', null]),
    );

    expect(requireSuccess(response).value.strings, ['a', null]);
  });

  test('integer list roundtrips null items', () async {
    final response = await api.postEchoNullableItems(
      body: const NullableItemsForm(integers: [1, null]),
    );

    expect(requireSuccess(response).value.integers, [1, null]);
  });

  test('date list roundtrips null items', () async {
    final response = await api.postEchoNullableItems(
      body: NullableItemsForm(dates: [Date(2024, 1, 31), null]),
    );

    expect(requireSuccess(response).value.dates, [Date(2024, 1, 31), null]);
  });

  test('enum list roundtrips null items', () async {
    final response = await api.postEchoNullableItems(
      body: const NullableItemsForm(
        statuses: [$RawNullableStatus.active, null],
      ),
    );

    expect(requireSuccess(response).value.statuses, [
      $RawNullableStatus.active,
      null,
    ]);
  });

  test('oneOf list roundtrips null items', () async {
    final response = await api.postEchoNullableItems(
      body: const NullableItemsForm(unions: [$RawNullableUnionInt(1), null]),
    );

    expect(requireSuccess(response).value.unions, const [
      $RawNullableUnionInt(1),
      null,
    ]);
  });
}
