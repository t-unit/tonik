import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

const Map<String, Object?> _page = {
  'name': 'page',
  'in': 'query',
  'schema': {'type': 'integer'},
};

Map<String, Object?> _querystring(String name) => {
  'name': name,
  'in': 'querystring',
  'content': {
    'application/x-www-form-urlencoded': {
      'schema': {
        'type': 'object',
        'properties': {
          'term': {'type': 'string'},
        },
      },
    },
  },
};

Operation _import({
  List<Object?> pathParameters = const [],
  List<Object?> operationParameters = const [],
  Map<String, Object?> components = const {},
}) => Importer()
    .import({
      'openapi': '3.2.0',
      'info': {'title': 'Querystring', 'version': '1.0.0'},
      'paths': {
        '/items': {
          'parameters': pathParameters,
          'get': {
            'operationId': 'listItems',
            'parameters': operationParameters,
            'responses': {
              '204': {'description': 'No content'},
            },
          },
        },
      },
      'components': {'parameters': components},
    })
    .operations
    .single;

List<String> _rawNames(Operation operation) => [
  for (final parameter in operation.queryParameters)
    parameter.resolve().rawName,
];

void main() {
  late List<LogRecord> warnings;

  setUp(() {
    warnings = [];
    final subscription = Logger.root.onRecord
        .where((record) => record.level == Level.WARNING)
        .listen(warnings.add);
    addTearDown(subscription.cancel);
  });

  test('keeps query and querystring parameters in order with a warning', () {
    final operation = _import(
      operationParameters: [_page, _querystring('criteria')],
    );

    expect(_rawNames(operation), ['page', 'criteria']);
    expect(
      warnings.single.message,
      'GET /items declares both query and querystring parameters, which '
      'OpenAPI does not allow. Joining them with "&".',
    );
  });

  test('warns when a path-item query meets a referenced querystring', () {
    final operation = _import(
      pathParameters: [_page],
      operationParameters: [
        {r'$ref': '#/components/parameters/Criteria'},
      ],
      components: {'Criteria': _querystring('criteria')},
    );

    expect(_rawNames(operation), ['page', 'criteria']);
    expect(
      warnings.single.message,
      'GET /items declares both query and querystring parameters, which '
      'OpenAPI does not allow. Joining them with "&".',
    );
  });

  test('operation querystring overrides a path-item querystring of another '
      'name', () {
    final operation = _import(
      pathParameters: [_querystring('shared')],
      operationParameters: [_querystring('criteria')],
    );

    expect(_rawNames(operation), ['criteria']);
    expect(warnings, isEmpty);
  });
}
