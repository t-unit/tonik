import 'dart:convert';

import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  late TuplesApi api;
  late ImposterServer imposterServer;

  Future<Object?> sentJson() async =>
      jsonDecode((await imposterServer.takeRequest()).body!);

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    api = TuplesApi(
      CustomServer(
        baseUrl: 'http://localhost:${imposterServer.port}/v1',
        serverConfig: testServerConfig(),
      ),
    );
  });

  test('decodes a fixed (int, String) response into a record', () async {
    final pair = requireSuccess(await api.getPair()).value;

    expect(pair, (1, 'a'));
    final (id, name) = pair;
    expect(id + 1, 2);
    expect(name, 'a');
  });

  test('round-trips a tuple request body', () async {
    final success = requireSuccess(await api.echoPair(body: (7, 'seven')));

    expect(await sentJson(), [7, 'seven']);
    expect(success.value, (7, 'seven'));
  });

  group('class with tuple properties', () {
    Holder holder({List<int>? numbers}) => Holder(
      pair: (1, 'a'),
      entry: ('ids', numbers ?? [1, 2, 3]),
      stamp: (DateTime.utc(2026, 12, 20, 14), const Tag(name: 'x')),
    );

    test('round-trips through JSON', () async {
      final success = requireSuccess(await api.echoHolder(body: holder()));

      expect(await sentJson(), {
        'pair': [1, 'a'],
        'entry': [
          'ids',
          [1, 2, 3],
        ],
        'stamp': [
          '2026-12-20T14:00:00.000Z',
          {'name': 'x'},
        ],
      });
      expect(success.value, holder());
    });

    test('compares list positions deeply', () {
      expect(holder(), holder());
      expect(holder().hashCode, holder().hashCode);
      expect(holder(), isNot(holder(numbers: [1, 2])));
    });

    test('leaves out a null optional tuple and trailing positions', () async {
      final input = Holder(
        pair: (1, 'a'),
        entry: ('ids', const <int>[]),
        stamp: (DateTime.utc(2026), null),
      );

      final success = requireSuccess(await api.echoHolder(body: input));

      expect(await sentJson(), {
        'pair': [1, 'a'],
        'entry': ['ids', <Object?>[]],
        'stamp': ['2026-01-01T00:00:00.000Z'],
      });
      expect(success.value, input);
    });
  });

  test('decodes a missing optional tail position as null', () async {
    final tail = requireSuccess(await api.getOptionalTail()).value;

    expect(tail, (1, null));
  });

  group('encoding optional positions', () {
    test('drops trailing nulls', () async {
      final success = requireSuccess(await api.echoLoose(body: (1, null)));

      expect(await sentJson(), [1]);
      expect(success.value, (1, null));
    });

    test('throws for a null followed by a value', () async {
      final error = requireError(await api.echoLoose(body: (null, 'a')));

      expect(error.type, TonikErrorType.encoding);
      expect(error.error, isA<EncodingException>());
    });
  });

  test('decodes rest items into the rest field', () async {
    final measurement = requireSuccess(await api.getMeasurement()).value;

    expect(measurement.$1, 1);
    expect(measurement.$2, 'a');
    expect(measurement.rest, [2.5, 3]);
  });

  test('rejects extra items when items is false', () async {
    final error = requireError(await api.getClosed());

    expect(error.type, TonikErrorType.decoding);
    expect(error.error, isA<InvalidTypeException>());
  });

  group('tuple member of oneOf', () {
    test('decodes an array into the tuple member', () async {
      final value = requireSuccess(await api.getValue(variant: 'tuple')).value;

      expect(value, isA<ValueTuple>());
      expect((value as ValueTuple).value, (3, 4));
      expect(value.toJson(), [3, 4]);
    });

    test('decodes a string into the string member', () async {
      final value = requireSuccess(await api.getValue(variant: 'string')).value;

      expect(value, isA<ValueString>());
      expect(value.toJson(), 'plain');
    });
  });
}
