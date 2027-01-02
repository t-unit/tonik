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

  test('parameterProperties sends the text of an untyped position', () {
    const form = UntypedForm(position: (1, 'a'), row: (2, rest: [true, 'b']));

    final properties = form.parameterProperties();
    expect((properties['position']! as ArrayPropertyValue).values, ['1', 'a']);
    expect((properties['row']! as ArrayPropertyValue).values, [
      '2',
      'true',
      'b',
    ]);
  });

  test('parameterProperties sends an empty value for null in an untyped '
      'position', () {
    const form = UntypedForm(position: (null, 'a'), row: (2, rest: [null, 3]));

    final properties = form.parameterProperties();
    expect((properties['position']! as ArrayPropertyValue).values, ['', 'a']);
    expect((properties['row']! as ArrayPropertyValue).values, ['2', '', '3']);
  });

  test('path, query and header parameters send untyped positions', () async {
    requireSuccess(
      await api.getUntyped(
        simple: (1, 'a b'),
        label: (true, 'c'),
        matrix: (2.5, 'd'),
        joined: (null, 'e'),
        piped: ('f', 'g'),
        row: (3, rest: [null, 'h']),
        pair: (null, 'i'),
      ),
    );

    final request = await server.takeRequest();
    expect(request.uri.path, '/v1/untyped/1,a%20b/.true.c/;matrix=2.5,d');
    expect(request.uri.query, 'joined=,e&piped=f%7Cg&row=3,,h');
    expect(request.headers['x-pair'], ',i');
  });

  test('a form body sends untyped positions and reads them back as '
      'text', () async {
    final result = await api.echoUntypedForm(
      body: const UntypedForm(position: (1, 'a b'), row: (2, rest: [null, 3])),
    );

    expect(
      (await server.takeRequest()).body,
      'position=1&position=a+b&row=2&row=&row=3',
    );
    final form = requireSuccess(result).value;
    expect(form.position, ('1', 'a b'));
    expect(form.row?.$1, 2);
    expect(form.row?.rest, ['', '3']);
  });
}
