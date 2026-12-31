import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:type_arrays_api/type_arrays_api.dart';

void main() {
  late TypeArraysApi api;

  setUpAll(() async {
    final server = await setupImposterServer();
    api = TypeArraysApi(
      CustomServer(baseUrl: 'http://localhost:${server.port}'),
    );
  });

  test('decodes null rows of strings', () {
    final plan = SeatingPlan.fromJson(const {
      'rows': [
        ['A1', 'A2'],
        null,
        <Object?>[],
      ],
    });

    expect(plan.rows, [
      ['A1', 'A2'],
      null,
      <String>[],
    ]);
  });

  test('decodes null rows of dates', () {
    final plan = SeatingPlan.fromJson(const {
      'datesByRow': [
        ['2026-03-01'],
        null,
      ],
    });

    expect(plan.datesByRow, [
      [Date(2026, 3, 1)],
      null,
    ]);
  });

  test('decodes null rows of objects', () {
    final plan = SeatingPlan.fromJson(const {
      'seatsByRow': [
        [
          {'label': 'A1'},
        ],
        null,
      ],
    });

    expect(plan.seatsByRow, [
      [const Seat(label: 'A1')],
      null,
    ]);
  });

  test('rejects a row that is not an array', () {
    expect(
      () => SeatingPlan.fromJson(const {
        'rows': ['A1'],
      }),
      throwsA(isA<InvalidTypeException>()),
    );
  });

  test('round-trips null rows through the API', () async {
    final input = SeatingPlan(
      rows: const [
        ['A1', 'A2'],
        null,
      ],
      datesByRow: [
        [Date(2026, 3, 1)],
        null,
      ],
      seatsByRow: const [
        [Seat(label: 'A1')],
        null,
      ],
    );

    final success = requireSuccess(await api.echoSeatingPlan(body: input));

    expect(success.value.toJson(), {
      'rows': [
        ['A1', 'A2'],
        null,
      ],
      'datesByRow': [
        ['2026-03-01'],
        null,
      ],
      'seatsByRow': [
        [
          {'label': 'A1'},
        ],
        null,
      ],
    });
  });

  test('decodes null rows in a response body', () async {
    final success = requireSuccess(await api.getSeatingRows());

    expect(success.value, [
      ['A1', 'A2'],
      null,
      <String>[],
    ]);
  });
}
