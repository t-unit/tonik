import 'dart:convert';

import 'package:recursive_map_api/recursive_map_api.dart';
import 'package:test/test.dart';
import 'package:test_helpers/test_helpers.dart';

void main() {
  late ImposterServer imposterServer;
  late String baseUrl;

  setUpAll(() async {
    imposterServer = await setupImposterServer();
    baseUrl = 'http://localhost:${imposterServer.port}/v1';
  });

  RecursiveApi buildApi() => RecursiveApi(CustomServer(baseUrl: baseUrl));

  Object? decodeEchoBody(Object? echoHeader) {
    if (echoHeader is List) {
      final value = echoHeader.first;
      if (value is String) {
        return jsonDecode(utf8.decode(base64Decode(value)));
      }
    }
    if (echoHeader is String) {
      return jsonDecode(utf8.decode(base64Decode(echoHeader)));
    }
    throw StateError('Missing X-Echo-Body header in response');
  }

  group('Tree (direct self-referential map)', () {
    test('getTree decodes nested JSON via the recursion helper', () async {
      final api = buildApi();
      final result = await api.getTree();
      expect(result, isTonikSuccess);
      final tree = requireSuccess(result).value;

      final a = tree['a']! as Tree;
      final b = a['b']! as Tree;
      final c = b['c']! as Tree;
      expect(c, isEmpty);
      final d = tree['d']! as Tree;
      expect(d, isEmpty);
    });

    test(
      'postTree round-trips via the recursion helper and matches the source',
      () async {
        final original = <String, Object?>{
          'a': <String, Object?>{
            'b': <String, Object?>{'c': <String, Object?>{}},
          },
          'd': <String, Object?>{},
        };

        final api = buildApi();
        final result = await api.postTree(body: original);
        expect(result, isTonikSuccess);

        final response = requireSuccess(result).response;
        final echoed = decodeEchoBody(response.headers.map['x-echo-body']);
        expect(echoed, equals(original));
      },
    );

    test(
      'postTree handles deeply nested input without runtime stack overflow',
      () async {
        var deep = <String, Object?>{};
        for (var i = 0; i < 1000; i++) {
          deep = <String, Object?>{'n': deep};
        }

        final api = buildApi();
        final result = await api.postTree(body: deep);
        // The point of this test is the encode helper not blowing the stack
        // at 1000 levels — a successful response confirms that. The deep
        // structural compare is covered by the shallower round-trip tests
        // above; matcher.equals tops out around 100 levels of recursion.
        expect(result, isTonikSuccess);
      },
    );
  });

  group('Forest (direct self-referential list)', () {
    test(
      'getForest decodes nested JSON arrays via the recursion helper',
      () async {
        final api = buildApi();
        final result = await api.getForest();
        expect(result, isTonikSuccess);
        final forest = requireSuccess(result).value;

        expect(forest, hasLength(2));
        final outer0 = forest[0]! as Forest;
        expect(outer0, hasLength(1));
        final inner = outer0[0]! as Forest;
        expect(inner, isEmpty);
        final outer1 = forest[1]! as Forest;
        expect(outer1, isEmpty);
      },
    );

    test(
      'postForest round-trips via the recursion helper and matches the source',
      () async {
        final original = <Object?>[
          <Object?>[<Object?>[]],
          <Object?>[],
        ];

        final api = buildApi();
        final result = await api.postForest(body: original);
        expect(result, isTonikSuccess);

        final response = requireSuccess(result).response;
        final echoed = decodeEchoBody(response.headers.map['x-echo-body']);
        expect(echoed, equals(original));
      },
    );
  });

  group('Node (class wrapping a recursive Tree property)', () {
    test('getNode decodes a Node containing a nested Tree subtree', () async {
      final api = buildApi();
      final result = await api.getNode();
      expect(result, isTonikSuccess);
      final node = requireSuccess(result).value;

      expect(node.id, 'root');
      final left = node.subtree['left']! as Tree;
      expect(left, isA<Tree>());
      final leaf = left['leaf']! as Tree;
      expect(leaf, isEmpty);
      final right = node.subtree['right']! as Tree;
      expect(right, isEmpty);
    });

    test(
      'Node round-trips through the generated toJson/fromJson and POST helper',
      () async {
        const original = Node(
          id: 'root',
          subtree: <String, Object?>{
            'a': <String, Object?>{
              'aa': <String, Object?>{},
              'ab': <String, Object?>{},
            },
            'b': <String, Object?>{},
          },
        );

        final encodedJson = original.toJson()! as Map<String, Object?>;
        final decoded = Node.fromJson(encodedJson);
        expect(decoded.id, original.id);
        expect(decoded.subtree, equals(original.subtree));

        final api = buildApi();
        final result = await api.postNode(body: original);
        expect(result, isTonikSuccess);

        final response = requireSuccess(result).response;
        final echoed = decodeEchoBody(response.headers.map['x-echo-body']);
        expect(echoed, equals(encodedJson));
      },
    );
  });

  group('AMap / BMap (indirect cycle)', () {
    test('getAMap decodes an AMap containing a BMap leaf', () async {
      final api = buildApi();
      final result = await api.getAMap();
      expect(result, isTonikSuccess);
      final root = requireSuccess(result).value;

      final b = root['b']! as BMap;
      final a = b['a']! as AMap;
      expect(a, isEmpty);
    });

    test('AMap round-trips through the POST helper', () async {
      final original = <String, Object?>{
        'b': <String, Object?>{
          'a': <String, Object?>{'b': <String, Object?>{}},
        },
      };

      final api = buildApi();
      final result = await api.postAMap(body: original);
      expect(result, isTonikSuccess);

      final response = requireSuccess(result).response;
      final echoed = decodeEchoBody(response.headers.map['x-echo-body']);
      expect(echoed, equals(original));
    });

    test(
      'getBMap decodes a BMap rooted at the symmetric end of the cycle',
      () async {
        final api = buildApi();
        final result = await api.getBMap();
        expect(result, isTonikSuccess);
        final root = requireSuccess(result).value;

        final a = root['a']! as AMap;
        final b = a['b']! as BMap;
        expect(b, isEmpty);
      },
    );

    test('BMap round-trips through the POST helper', () async {
      final original = <String, Object?>{
        'a': <String, Object?>{
          'b': <String, Object?>{'a': <String, Object?>{}},
        },
      };

      final api = buildApi();
      final result = await api.postBMap(body: original);
      expect(result, isTonikSuccess);

      final response = requireSuccess(result).response;
      final echoed = decodeEchoBody(response.headers.map['x-echo-body']);
      expect(echoed, equals(original));
    });
  });

  group('Branches (recursive map with inline list values)', () {
    test('getBranches decodes every level', () async {
      final result = await buildApi().getBranches();

      final branches = requireSuccess(result).value;
      expect(branches, {
        'a': [
          {'b': <Object?>[]},
          <String, Object?>{},
        ],
      });
      expect(branches['a']!.first, isA<Branches>());
    });

    test('postBranches sends every level', () async {
      final result = await buildApi().postBranches(
        body: {
          'a': [
            <String, List<Object?>>{'b': []},
            <String, List<Object?>>{},
          ],
        },
      );

      final response = requireSuccess(result).response;
      expect(decodeEchoBody(response.headers.map['x-echo-body']), {
        'a': [
          {'b': <Object?>[]},
          <String, Object?>{},
        ],
      });
    });
  });
}
