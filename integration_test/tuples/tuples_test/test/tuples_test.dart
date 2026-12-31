import 'dart:convert';

import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  late ImposterServer server;
  late TuplesApi api;

  setUpAll(() async {
    server = await setupImposterServer();
    api = TuplesApi(
      CustomServer(baseUrl: 'http://localhost:${server.port}/v1'),
    );
  });

  Future<Object?> sentJson() async =>
      jsonDecode((await server.takeRequest()).body!);

  group('fixed pair', () {
    test('decodes to a typed record', () async {
      final (int id, String name) = requireSuccess(await api.getPair()).value;

      expect(id, 1);
      expect(name, 'one');
    });

    test('round-trips as a JSON array', () async {
      final result = await api.echoPair(body: (2, 'two'));

      expect(requireSuccess(result).value, (2, 'two'));
      expect(await sentJson(), [2, 'two']);
    });
  });

  group('class with tuple properties', () {
    test('round-trips and compares by value', () async {
      const place = Place(
        position: (52.5, 13.4),
        label: (7, 'Berlin'),
        origin: (1, 'elsewhere'),
        chain: (1, (2, null)),
      );

      final result = await api.echoPlace(body: place);

      final echoed = requireSuccess(result).value;
      expect(echoed, place);
      expect(echoed.hashCode, place.hashCode);
      expect(await sentJson(), {
        'position': [52.5, 13.4],
        'label': [7, 'Berlin'],
        'origin': [1, 'elsewhere'],
        'chain': [
          1,
          [2],
        ],
      });
    });

    test('uses the default for a missing tuple and leaves off an optional '
        'one', () {
      final place = Place.fromJson(const {
        'position': [1, 2],
      });

      expect(place, const Place(position: (1.0, 2.0)));
      expect(place.origin, (0, 'start'));
      expect(place.toJson(), {
        'position': [1.0, 2.0],
        'origin': [0, 'start'],
      });
    });

    test('names the position that has the wrong type', () {
      expect(
        () => Place.fromJson(const {
          'position': [1, 'two'],
        }),
        throwsA(
          isA<InvalidTypeException>().having(
            (error) => error.context,
            'context',
            'Place.position[1]',
          ),
        ),
      );
    });
  });

  group('optional position', () {
    test('decodes to null when it is missing', () async {
      expect(requireSuccess(await api.getPartial()).value, (1, null));
    });

    test('is left off when it is null', () async {
      final result = await api.echoPartial(body: (3, null));

      expect(requireSuccess(result).value, (3, null));
      expect(await sentJson(), [3]);
    });

    test('is left off when it is null and its schema allows null', () async {
      requireSuccess(await api.echoLoose(body: (null, null)));
      expect(await sentJson(), isEmpty);

      requireSuccess(await api.echoLoose(body: (1, null)));
      expect(await sentJson(), [1]);

      requireSuccess(await api.echoLoose(body: (null, 'a')));
      expect(await sentJson(), [null, 'a']);
    });
  });

  group('last position with a referenced nullable schema', () {
    test('round-trips when it is present', () async {
      final stop = Stop(
        delivered: (DateTime.utc(2026, 1, 2, 3, 4, 5),),
        visit: (1, DateTime.utc(2026, 1, 2, 3, 4, 5)),
        driver: (const Driver(id: 7),),
        status: (StopStatus.done,),
      );

      final result = await api.echoStop(body: stop);

      expect(requireSuccess(result).value, stop);
      expect(await sentJson(), {
        'delivered': ['2026-01-02T03:04:05.000Z'],
        'visit': [1, '2026-01-02T03:04:05.000Z'],
        'driver': [
          {'id': 7},
        ],
        'status': ['done'],
      });
    });

    test('is left off when it is null', () async {
      const stop = Stop(
        delivered: (null,),
        visit: (1, null),
        driver: (null,),
        status: (null,),
      );

      final result = await api.echoStop(body: stop);

      expect(requireSuccess(result).value, stop);
      expect(await sentJson(), {
        'delivered': <Object?>[],
        'visit': [1],
        'driver': <Object?>[],
        'status': <Object?>[],
      });
    });
  });

  group('rest items', () {
    test('round-trip after the positions', () async {
      final result = await api.echoRow(
        body: (Date(2026, 1, 2), 'note', rest: [1, 2.5]),
      );

      final row = requireSuccess(result).value;
      expect(row.$1, Date(2026, 1, 2));
      expect(row.$2, 'note');
      expect(row.rest, [1, 2.5]);
      expect(await sentJson(), ['2026-01-02', 'note', 1, 2.5]);
    });

    test('keep a missing position before them as null', () async {
      final result = await api.echoRow(
        body: (Date(2026, 1, 2), null, rest: [3]),
      );

      expect(requireSuccess(result).value.rest, [3]);
      expect(await sentJson(), ['2026-01-02', null, 3]);
    });
  });

  test('an extra item is an error when items is false', () async {
    final error = requireError(await api.getStrict());

    expect(error.type, TonikErrorType.decoding);
    expect(error.error, isA<InvalidTypeException>());
  });

  group('tuple in a oneOf', () {
    test('round-trips next to an object', () async {
      const pair = ShapePair((4, 'four'));
      const pet = ShapePet(Pet(id: 5));

      expect(requireSuccess(await api.echoShape(body: pair)).value, pair);
      expect(await sentJson(), [4, 'four']);
      expect(requireSuccess(await api.echoShape(body: pet)).value, pet);
      expect(await sentJson(), {'id': 5});
    });
  });

  test('a recursive tuple round-trips every level', () async {
    const json = [
      'root',
      [
        [
          'branch',
          [
            ['leaf'],
          ],
        ],
        ['leaf'],
      ],
    ];
    const Tree tree = (
      'root',
      [
        ('branch', [('leaf', null)]),
        ('leaf', null),
      ],
    );

    final result = await api.echoTree(body: tree);

    final (name, children) = requireSuccess(result).value;
    expect(name, 'root');
    expect(children!.last, ('leaf', null));
    final (branch, leaves) = children.first! as Tree;
    expect(branch, 'branch');
    expect(leaves, [('leaf', null)]);
    expect(await sentJson(), json);
  });

  group('parameters', () {
    test('query styles send the positions like a list', () async {
      requireSuccess(
        await api.search(
          exploded: (1, 'a b'),
          joined: (2, 'c,d'),
          piped: (3, 'e'),
          spaced: (4, 'f'),
          row: (Date(2026, 1, 2), null, rest: [5]),
        ),
      );

      expect(
        (await server.takeRequest()).uri.query,
        'exploded=1&exploded=a%20b&joined=2,c%2Cd&piped=3%7Ce&spaced=4%20f'
        '&row=2026-01-02,,5',
      );
    });

    test('path styles send the positions like a list', () async {
      requireSuccess(
        await api.getSegment(
          simple: (1, 'a b'),
          label: (2, 'c'),
          matrix: (3, 'd'),
        ),
      );

      expect(
        (await server.takeRequest()).uri.path,
        '/v1/segments/1,a%20b/.2.c/;matrix=3,d',
      );
    });

    test('a tuple with a position that has no text form is an encoding '
        'error', () async {
      final error = requireError(
        await api.searchByNested(nested: ('root', null)),
      );

      expect(error.type, TonikErrorType.encoding);
    });
  });

  group('form body', () {
    test('sends the positions like a list and reads them back', () async {
      final result = await api.echoForm(
        body: const PairForm(exploded: (1, 'a b'), joined: (2, 'c,d')),
      );

      expect(
        (await server.takeRequest()).body,
        'exploded=1&exploded=a+b&joined=2,c%2Cd',
      );
      final form = requireSuccess(result).value;
      expect(form.exploded, (1, 'a b'));
      expect(form.joined, (2, 'c,d'));
      expect(form.partial, isNull);
      expect(form.row, isNull);
    });

    test('leaves off a missing last position and appends rest items', () async {
      final result = await api.echoForm(
        body: PairForm(
          exploded: (1, 'a'),
          joined: (2, 'b'),
          partial: (3, null),
          row: (Date(2026, 1, 2), null, rest: [4, 2.5]),
          loose: (5, null),
        ),
      );

      expect(
        (await server.takeRequest()).body,
        'exploded=1&exploded=a&joined=2,b&partial=3'
        '&row=2026-01-02&row=&row=4&row=2.5&loose=5',
      );
      final form = requireSuccess(result).value;
      expect(form.partial, (3, null));
      expect(form.row?.$1, Date(2026, 1, 2));
      expect(form.row?.$2, isNull);
      expect(form.row?.rest, [4, 2.5]);
      expect(form.loose, (5, null));
    });
  });

  test('a multipart body sends one part per position', () async {
    final rawServer = await RawRequestServer.start();
    final rawApi = TuplesApi(CustomServer(baseUrl: rawServer.baseUrl));

    requireSuccess(
      await rawApi.upload(
        body: PairUpload(
          owner: (1, const Pet(id: 2)),
          joined: (3, 'c'),
          partial: (4, null),
          row: (Date(2026, 1, 2), null, rest: [5]),
          loose: (null, null),
        ),
      ),
    );

    final wire = MultipartWire(await rawServer.takeRequest());
    List<String> bodies(String name) => [
      for (final part in wire.named(name)) utf8.decode(part.bodyBytes),
    ];
    expect(bodies('owner'), ['1', '{"id":2}']);
    expect(
      wire.named('owner').last.contentType,
      startsWith('application/json'),
    );
    expect(bodies('joined'), ['3,c']);
    expect(bodies('partial'), ['4']);
    expect(bodies('row'), ['2026-01-02', '', '5']);
    expect(bodies('loose'), isEmpty);
  });

  test('headers and cookies carry tuples in both directions', () async {
    final result = await api.getHeaders(pair: (7, 'seven'), session: (8, 'x'));

    final headers = requireSuccess(result).value;
    expect(headers.xPair, (1, 'one'));
    expect(headers.xPartial, (2, null));
    expect(headers.xRow?.$1, Date(2026, 1, 2));
    expect(headers.xRow?.$2, isNull);
    expect(headers.xRow?.rest, [1, 2.5]);
    expect(headers.xMissing, isNull);

    final request = await server.takeRequest();
    expect(request.headers['x-pair'], '7,seven');
    expect(request.headers['cookie'], 'session=8,x');
  });
}
