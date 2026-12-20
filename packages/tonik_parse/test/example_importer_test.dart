import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/example_importer.dart';
import 'package:tonik_parse/src/model/header.dart';
import 'package:tonik_parse/src/model/media_type.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/parameter.dart';

void main() {
  group('ExampleImporter.fromSchema', () {
    test('extracts OAS 3.0 singular example as a one-element list', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.0.4',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'schemas': {
            'Item': {'type': 'string', 'example': 'hello'},
          },
        },
      });
      final importer = ExampleImporter(openApiObject: api);

      final schema = api.components!.schemas!['Item']!;
      final result = importer.fromSchema(schema);

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'hello',
        ),
      ]);
    });

    test('extracts OAS 3.1 examples array entries', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.1.0',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {
          'schemas': {
            'Item': {
              'type': 'string',
              'examples': ['a', 'b', 'c'],
            },
          },
        },
      });
      final importer = ExampleImporter(openApiObject: api);

      final schema = api.components!.schemas!['Item']!;
      final result = importer.fromSchema(schema);

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'a',
        ),
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'b',
        ),
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'c',
        ),
      ]);
    });
  });

  group('ExampleImporter.fromMediaType', () {
    OpenApiObject loadApi({Map<String, dynamic> components = const {}}) =>
        OpenApiObject.fromJson(<String, dynamic>{
          'openapi': '3.1.0',
          'info': {'title': 'T', 'version': '1.0.0'},
          'paths': <String, dynamic>{},
          'components': components,
        });

    MediaType media(Map<String, dynamic> json) => MediaType.fromJson(json);

    test('normalizes singular example', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'example': {'k': 1},
        }),
      );

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: {'k': 1},
        ),
      ]);
    });

    test('normalizes examples map populating name from keys', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'first': {
              'summary': 'First case',
              'description': 'desc',
              'value': {'k': 1},
            },
            'second': {'value': 42},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'first',
          summary: 'First case',
          description: 'desc',
          serializedValue: null,
          value: {'k': 1},
        ),
        core.DataExample(
          name: 'second',
          summary: null,
          description: null,
          serializedValue: null,
          value: 42,
        ),
      ]);
    });

    test('falls back to schema-level examples when media-level absent', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'schema': {
            'type': 'string',
            'examples': ['a', 'b'],
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'a',
        ),
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'b',
        ),
      ]);
    });

    test('media-level overrides schema-level (no merge)', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'schema': {'type': 'string', 'example': 'schema-level'},
          'example': 'media-level',
        }),
      );

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'media-level',
        ),
      ]);
    });

    test('drops examples that only carry externalValue', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'remote': {'externalValue': 'https://example.com/value.json'},
            'inline': {'value': 1},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'inline',
          summary: null,
          description: null,
          serializedValue: null,
          value: 1,
        ),
      ]);
    });

    test(
      'drops Example with neither value nor externalValue and logs warning',
      () {
        final api = loadApi();
        final importer = ExampleImporter(openApiObject: api);

        final logs = <LogRecord>[];
        final sub = Logger.root.onRecord.listen(logs.add);
        addTearDown(sub.cancel);

        final result = importer.fromMediaType(
          media({
            'examples': {
              'empty': {'summary': 'no payload'},
            },
          }),
        );

        expect(result, isEmpty);
        expect(logs.where((r) => r.level == Level.WARNING), hasLength(1));
      },
    );

    test('preserves examples whose value is explicitly null', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'nullValue': {'value': null, 'summary': 'null is valid JSON'},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'nullValue',
          summary: 'null is valid JSON',
          description: null,
          serializedValue: null,
          value: null,
        ),
      ]);
    });

    test(r'resolves $ref examples from components.examples', () {
      final api = loadApi(
        components: {
          'examples': {
            'Shared': {
              'summary': 'Shared example',
              'description': 'shared desc',
              'value': {'k': 'v'},
            },
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'shared': {r'$ref': '#/components/examples/Shared'},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'shared',
          summary: 'Shared example',
          description: 'shared desc',
          serializedValue: null,
          value: {'k': 'v'},
        ),
      ]);
    });

    test(r'omits an external example $ref', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      expect(
        importer.fromMediaType(
          media({
            'examples': {
              'remote': {r'$ref': 'https://example.com/examples.json#/x'},
            },
          }),
        ),
        isEmpty,
      );
    });

    test('throws ArgumentError on missing example target', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      expect(
        () => importer.fromMediaType(
          media({
            'examples': {
              'missing': {r'$ref': '#/components/examples/Missing'},
            },
          }),
        ),
        throwsArgumentError,
      );
    });

    test(r'throws ArgumentError on cyclic example $ref chain', () {
      final api = loadApi(
        components: {
          'examples': {
            'A': {r'$ref': '#/components/examples/B'},
            'B': {r'$ref': '#/components/examples/A'},
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      expect(
        () => importer.fromMediaType(
          media({
            'examples': {
              'start': {r'$ref': '#/components/examples/A'},
            },
          }),
        ),
        throwsA(
          isA<ArgumentError>()
              .having(
                (e) => e.message,
                'message',
                startsWith('Cyclic example reference:'),
              )
              .having(
                (e) => e.message,
                'message',
                contains('#/components/examples/A'),
              )
              .having(
                (e) => e.message,
                'message',
                contains('#/components/examples/B'),
              ),
        ),
      );
    });
  });

  group('ExampleImporter.fromParameter', () {
    Parameter buildParameter(Map<String, dynamic> extra) {
      final base = <String, dynamic>{
        'name': 'p',
        'in': 'query',
        'schema': {'type': 'string'},
      };
      return Parameter.fromJson({...base, ...extra});
    }

    test('normalizes singular parameter example', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.1.0',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
      });
      final importer = ExampleImporter(openApiObject: api);

      final parameter = buildParameter({'example': 'value'});
      final result = importer.fromParameter(parameter);

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'value',
        ),
      ]);
    });

    test('normalizes parameter examples map', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.1.0',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
      });
      final importer = ExampleImporter(openApiObject: api);

      final parameter = buildParameter({
        'examples': {
          'one': {'summary': 'first', 'value': 1},
        },
      });
      final result = importer.fromParameter(parameter);

      expect(result, const [
        core.DataExample(
          name: 'one',
          summary: 'first',
          description: null,
          serializedValue: null,
          value: 1,
        ),
      ]);
    });
  });

  group('ExampleImporter.fromHeader', () {
    Header buildHeader(Map<String, dynamic> extra) {
      final base = <String, dynamic>{
        'schema': {'type': 'string'},
      };
      return Header.fromJson({...base, ...extra});
    }

    test('normalizes singular header example', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.1.0',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
      });
      final importer = ExampleImporter(openApiObject: api);

      final header = buildHeader({'example': 'hv'});
      final result = importer.fromHeader(header);

      expect(result, const [
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          serializedValue: null,
          value: 'hv',
        ),
      ]);
    });

    test('normalizes header examples map', () {
      final api = OpenApiObject.fromJson(<String, dynamic>{
        'openapi': '3.1.0',
        'info': {'title': 'T', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
      });
      final importer = ExampleImporter(openApiObject: api);

      final header = buildHeader({
        'examples': {
          'ok': {'value': 'ok-value'},
        },
      });
      final result = importer.fromHeader(header);

      expect(result, const [
        core.DataExample(
          name: 'ok',
          summary: null,
          description: null,
          serializedValue: null,
          value: 'ok-value',
        ),
      ]);
    });
  });

  group(r'ExampleImporter - $ref Reference siblings (OAS 3.1+ §4.8.23)', () {
    OpenApiObject loadApi({Map<String, dynamic> components = const {}}) =>
        OpenApiObject.fromJson(<String, dynamic>{
          'openapi': '3.1.0',
          'info': {'title': 'T', 'version': '1.0.0'},
          'paths': <String, dynamic>{},
          'components': components,
        });

    MediaType media(Map<String, dynamic> json) => MediaType.fromJson(json);

    test(r'$ref summary and description siblings override target', () {
      final api = loadApi(
        components: {
          'examples': {
            'Shared': {
              'summary': 'target summary',
              'description': 'target desc',
              'value': {'k': 'v'},
            },
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'shared': {
              r'$ref': '#/components/examples/Shared',
              'summary': 'site summary',
              'description': 'site desc',
            },
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'shared',
          summary: 'site summary',
          description: 'site desc',
          serializedValue: null,
          value: {'k': 'v'},
        ),
      ]);
    });

    test(r'$ref summary alone overrides; description falls through', () {
      final api = loadApi(
        components: {
          'examples': {
            'Shared': {
              'summary': 'target summary',
              'description': 'target desc',
              'value': 1,
            },
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'shared': {
              r'$ref': '#/components/examples/Shared',
              'summary': 'site summary',
            },
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'shared',
          summary: 'site summary',
          description: 'target desc',
          serializedValue: null,
          value: 1,
        ),
      ]);
    });

    test(r'$ref description alone overrides; summary falls through', () {
      final api = loadApi(
        components: {
          'examples': {
            'Shared': {
              'summary': 'target summary',
              'description': 'target desc',
              'value': 1,
            },
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'shared': {
              r'$ref': '#/components/examples/Shared',
              'description': 'site desc',
            },
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'shared',
          summary: 'target summary',
          description: 'site desc',
          serializedValue: null,
          value: 1,
        ),
      ]);
    });

    test(r'$ref without siblings falls through to target', () {
      final api = loadApi(
        components: {
          'examples': {
            'Shared': {
              'summary': 'target summary',
              'description': 'target desc',
              'value': 1,
            },
          },
        },
      );
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'shared': {r'$ref': '#/components/examples/Shared'},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'shared',
          summary: 'target summary',
          description: 'target desc',
          serializedValue: null,
          value: 1,
        ),
      ]);
    });
  });

  group('ExampleImporter - OAS 3.2 dataValue and serializedValue', () {
    OpenApiObject loadApi({Map<String, dynamic> components = const {}}) =>
        OpenApiObject.fromJson(<String, dynamic>{
          'openapi': '3.2.0',
          'info': {'title': 'T', 'version': '1.0.0'},
          'paths': <String, dynamic>{},
          'components': components,
        });

    MediaType media(Map<String, dynamic> json) => MediaType.fromJson(json);

    test('dataValue becomes the core Example value', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'a': {
              'summary': 's',
              'dataValue': {'k': 1},
            },
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'a',
          summary: 's',
          description: null,
          serializedValue: null,
          value: {'k': 1},
        ),
      ]);
    });

    test('dataValue takes precedence over legacy value when both present', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'a': {'dataValue': 'data', 'value': 'legacy'},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'a',
          summary: null,
          description: null,
          serializedValue: null,
          value: 'data',
        ),
      ]);
    });

    test('explicit dataValue: null is preserved', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'nullData': {'dataValue': null, 'summary': 'explicit null'},
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'nullData',
          summary: 'explicit null',
          description: null,
          serializedValue: null,
          value: null,
        ),
      ]);
    });

    test('serializedValue alone becomes a SerializedExample', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final logs = <LogRecord>[];
      final sub = Logger.root.onRecord.listen(logs.add);
      addTearDown(sub.cancel);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'wire': {'serializedValue': '"hello"'},
          },
        }),
      );

      expect(result, const [
        core.SerializedExample(
          name: 'wire',
          summary: null,
          description: null,
          serializedValue: '"hello"',
        ),
      ]);
      expect(logs.where((r) => r.level == Level.WARNING), isEmpty);
    });

    test('serializedValue is kept alongside dataValue', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'form': {
              'dataValue': {'k': 1},
              'serializedValue': 'k=1',
            },
          },
        }),
      );

      expect(result, const [
        core.DataExample(
          name: 'form',
          summary: null,
          description: null,
          value: {'k': 1},
          serializedValue: 'k=1',
        ),
      ]);
    });

    test('serializedValue is kept alongside externalValue', () {
      final api = loadApi();
      final importer = ExampleImporter(openApiObject: api);

      final result = importer.fromMediaType(
        media({
          'examples': {
            'both': {
              'externalValue': 'https://example.com/value.json',
              'serializedValue': 'k=1',
            },
          },
        }),
      );

      expect(result, const [
        core.SerializedExample(
          name: 'both',
          summary: null,
          description: null,
          serializedValue: 'k=1',
        ),
      ]);
    });
  });
}
