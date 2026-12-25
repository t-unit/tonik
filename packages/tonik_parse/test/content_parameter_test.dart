import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

const ContentSerialization _jsonContent = ContentSerialization(
  contentType: ContentType.json,
  textEncoding: TextEncoding.utf8,
  formEncoding: null,
);

const _pointContent = {
  'application/json': {
    'schema': {r'$ref': '#/components/schemas/Point'},
  },
};

ApiDocument _import({
  Map<String, Object?> parameters = const {},
  Map<String, Object?> headers = const {},
  Map<String, Object?> mediaTypes = const {},
  Map<String, Object?> requestBodies = const {},
  Map<String, ContentTypeMapping> contentTypes = const {},
  String openapi = '3.1.0',
}) => Importer(contentTypes: contentTypes).import({
  'openapi': openapi,
  'info': {'title': 'Content parameters', 'version': '1.0.0'},
  'paths': <String, dynamic>{},
  'components': {
    'schemas': {
      'Point': {
        'type': 'object',
        'properties': {
          'lat': {'type': 'integer'},
          'long': {'type': 'integer'},
        },
      },
    },
    'parameters': parameters,
    'headers': headers,
    'mediaTypes': mediaTypes,
    'requestBodies': requestBodies,
  },
});

T _single<T>(Iterable<Object> objects) => objects.whereType<T>().single;

void main() {
  late List<LogRecord> warnings;

  setUp(() {
    warnings = [];
    final subscription = Logger.root.onRecord
        .where((record) => record.level == Level.WARNING)
        .listen(warnings.add);
    addTearDown(subscription.cancel);
  });

  test('imports json content query parameter with its schema model', () {
    final api = _import(
      parameters: {
        'Coordinates': {
          'name': 'coordinates',
          'in': 'query',
          'required': true,
          'content': _pointContent,
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.rawName, 'coordinates');
    expect(parameter.isRequired, isTrue);
    expect(parameter.serialization, _jsonContent);
    expect((parameter.model as ClassModel).name, 'Point');
    expect(warnings, isEmpty);
  });

  test('imports json content path parameter ignoring its style fields', () {
    final api = _import(
      parameters: {
        'Selector': {
          'name': 'selector',
          'in': 'path',
          'required': true,
          'style': 'form',
          'explode': true,
          'content': _pointContent,
        },
      },
    );

    final parameter = _single<PathParameterObject>(api.pathParameters);
    expect(parameter.serialization, _jsonContent);
    expect((parameter.model as ClassModel).name, 'Point');
  });

  test('imports json content header parameter ignoring its style fields', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'X-Filter',
          'in': 'header',
          'style': 'matrix',
          'content': _pointContent,
        },
      },
    );

    final header = _single<RequestHeaderObject>(api.requestHeaders);
    expect(header.rawName, 'X-Filter');
    expect(header.serialization, _jsonContent);
    expect((header.model as ClassModel).name, 'Point');
  });

  test('imports json content cookie parameter ignoring its style fields', () {
    final api = _import(
      parameters: {
        'Session': {
          'name': 'session',
          'in': 'cookie',
          'style': 'simple',
          'explode': false,
          'content': _pointContent,
        },
      },
    );

    final cookie = _single<CookieParameterObject>(api.cookieParameters);
    expect(cookie.serialization, _jsonContent);
    expect((cookie.model as ClassModel).name, 'Point');
  });

  test('imports json content response header with its schema model', () {
    final api = _import(
      headers: {
        'Location': {'required': true, 'content': _pointContent},
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.isRequired, isTrue);
    expect(header.serialization, _jsonContent);
    expect((header.model as ClassModel).name, 'Point');
    expect(warnings, isEmpty);
  });

  test('imports json content response header ignoring its style', () {
    final api = _import(
      headers: {
        'Location': {'style': 'form', 'content': _pointContent},
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.serialization, _jsonContent);
    expect((header.model as ClassModel).name, 'Point');
  });

  test('imports json content multipart part header', () {
    final api = _import(
      requestBodies: {
        'Upload': {
          'content': {
            'multipart/form-data': {
              'schema': {
                'type': 'object',
                'properties': {
                  'file': {'type': 'string', 'format': 'binary'},
                },
              },
              'encoding': {
                'file': {
                  'headers': {
                    'X-Meta': {'content': _pointContent},
                  },
                },
              },
            },
          },
        },
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.context.path, [
      'components',
      'requestBodies',
      'Upload',
      'encoding',
      'file',
      'X-Meta',
    ]);
    expect(header.serialization, _jsonContent);
    expect((header.model as ClassModel).name, 'Point');
  });

  test('imports problem+json content as json', () {
    final api = _import(
      parameters: {
        'Problem': {
          'name': 'problem',
          'in': 'query',
          'content': {
            'application/problem+json': {
              'schema': {'type': 'object'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.json,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
  });

  test('imports config-mapped json media type as json', () {
    final api = _import(
      contentTypes: {'application/vnd.acme': ContentType.json},
      parameters: {
        'Acme': {
          'name': 'acme',
          'in': 'query',
          'content': {
            'application/vnd.acme': {
              'schema': {'type': 'integer'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.json,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(parameter.model, isA<IntegerModel>());
  });

  test('imports text content with latin1 charset', () {
    final api = _import(
      parameters: {
        'Note': {
          'name': 'note',
          'in': 'query',
          'content': {
            'text/plain; charset=iso-8859-1': {
              'schema': {'type': 'string'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.latin1,
        formEncoding: null,
      ),
    );
    expect(parameter.model, isA<StringModel>());
  });

  test('imports octet-stream content as text string with a warning', () {
    final api = _import(
      parameters: {
        'Blob': {
          'name': 'blob',
          'in': 'header',
          'content': {
            'application/octet-stream': {
              'schema': {'type': 'string', 'format': 'binary'},
            },
          },
        },
      },
    );

    final header = _single<RequestHeaderObject>(api.requestHeaders);
    expect(
      header.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(header.model, isA<StringModel>());
    expect(
      warnings.single.message,
      'Content media type application/octet-stream at '
      'components/parameters/Blob is not supported for parameters and '
      'headers. Treating the value as a plain string. '
      'Map it to json, text or form under contentTypes in tonik.yaml to '
      'change this.',
    );
  });

  test('imports form content query parameter with its schema model', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'query',
          'content': {
            'application/x-www-form-urlencoded': {
              'schema': {r'$ref': '#/components/schemas/Point'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect((parameter.model as ClassModel).name, 'Point');
    expect(warnings, isEmpty);
  });

  test('imports querystring parameter with its content', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'querystring',
          'required': true,
          'content': {
            'application/x-www-form-urlencoded': {
              'schema': {r'$ref': '#/components/schemas/Point'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.rawName, 'filter');
    expect(parameter.isRequired, isTrue);
    expect(
      parameter.serialization,
      const QuerystringContent(
        content: ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      ),
    );
    expect((parameter.model as ClassModel).name, 'Point');
    expect(warnings, isEmpty);
  });

  test('skips querystring parameter without content with a warning', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'querystring',
          'schema': {r'$ref': '#/components/schemas/Point'},
        },
        'Limit': {
          'name': 'limit',
          'in': 'query',
          'schema': {'type': 'integer'},
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.rawName, 'limit');
    expect(
      warnings.single.message,
      'Querystring parameter at components/parameters/Filter has no content. '
      'Ignoring the parameter.',
    );
  });

  test('prefers content over schema for querystring with a warning', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'querystring',
          'schema': {'type': 'string'},
          'content': _pointContent,
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const QuerystringContent(content: _jsonContent),
    );
    expect((parameter.model as ClassModel).name, 'Point');
    expect(
      warnings.single.message,
      'Querystring parameter at components/parameters/Filter declares both '
      'schema and content; using content and ignoring schema.',
    );
  });

  test('imports form content response header with its schema model', () {
    final api = _import(
      headers: {
        'Filter': {
          'content': {
            'application/x-www-form-urlencoded': {
              'schema': {r'$ref': '#/components/schemas/Point'},
            },
          },
        },
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(
      header.serialization,
      const ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect((header.model as ClassModel).name, 'Point');
    expect(warnings, isEmpty);
  });

  test('imports form content field encodings', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'query',
          'content': {
            'application/x-www-form-urlencoded': {
              'schema': {r'$ref': '#/components/schemas/Point'},
              'encoding': {
                'lat': {'allowReserved': true},
              },
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    final lat = (parameter.model as ClassModel).properties.singleWhere(
      (property) => property.name == 'lat',
    );
    expect(
      parameter.serialization,
      ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.utf8,
        formEncoding: {
          lat: const FieldEncoding(
            allowReserved: true,
            style: null,
            explode: null,
          ),
        },
      ),
    );
    expect(warnings, isEmpty);
  });

  test('imports form content with latin1 charset', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'header',
          'content': {
            'application/x-www-form-urlencoded; charset=iso-8859-1': {
              'schema': {r'$ref': '#/components/schemas/Point'},
            },
          },
        },
      },
    );

    final header = _single<RequestHeaderObject>(api.requestHeaders);
    expect(
      header.serialization,
      const ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.latin1,
        formEncoding: null,
      ),
    );
    expect(warnings, isEmpty);
  });

  test('imports schemaless form content as text string with a warning', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'query',
          'content': {'application/x-www-form-urlencoded': <String, Object?>{}},
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(parameter.model, isA<StringModel>());
    expect(
      warnings.single.message,
      'Content media type application/x-www-form-urlencoded at '
      'components/parameters/Filter has no schema. Treating the value as a '
      'plain string.',
    );
  });

  test('uses the first of several content entries with a warning', () {
    final api = _import(
      parameters: {
        'Value': {
          'name': 'value',
          'in': 'query',
          'content': {
            'text/plain': {
              'schema': {'type': 'string'},
            },
            'application/json': {
              'schema': {'type': 'integer'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(parameter.model, isA<StringModel>());
    expect(
      warnings.single.message,
      'Content at components/parameters/Value declares 2 media types '
      '(text/plain, application/json) but must declare exactly one. '
      'Using text/plain.',
    );
  });

  test('resolves referenced content media type', () {
    final api = _import(
      openapi: '3.2.0',
      mediaTypes: {
        'PointJson': {
          'schema': {r'$ref': '#/components/schemas/Point'},
        },
      },
      parameters: {
        'Coordinates': {
          'name': 'coordinates',
          'in': 'query',
          'content': {
            'application/json': {r'$ref': '#/components/mediaTypes/PointJson'},
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.serialization, _jsonContent);
    expect((parameter.model as ClassModel).name, 'Point');
  });

  test('imports schemaless json content as any model', () {
    final api = _import(
      parameters: {
        'Value': {
          'name': 'value',
          'in': 'query',
          'content': {'application/json': <String, Object?>{}},
        },
      },
    );

    expect(
      _single<QueryParameterObject>(api.queryParameters).model,
      isA<AnyModel>(),
    );
  });

  test('imports schemaless text content as string model', () {
    final api = _import(
      headers: {
        'Note': {
          'content': {'text/plain': <String, Object?>{}},
        },
      },
    );

    expect(
      _single<ResponseHeaderObject>(api.responseHeaders).model,
      isA<StringModel>(),
    );
  });

  test('imports content schema default as parameter default', () {
    final api = _import(
      parameters: {
        'Note': {
          'name': 'note',
          'in': 'query',
          'content': {
            'text/plain': {
              'schema': {'type': 'string', 'default': 'hello'},
            },
          },
        },
      },
    );

    expect(
      _single<QueryParameterObject>(api.queryParameters).defaultValue,
      'hello',
    );
  });

  test('prefers schema over content when both are present', () {
    final api = _import(
      parameters: {
        'Value': {
          'name': 'value',
          'in': 'query',
          'schema': {'type': 'integer'},
          'content': _pointContent,
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.form,
        explode: true,
        allowReserved: false,
      ),
    );
    expect(parameter.model, isA<IntegerModel>());
    expect(
      warnings.single.message,
      'Parameter at components/parameters/Value declares both schema and '
      'content; using schema and ignoring content.',
    );
  });

  test('prefers schema over content for response header with a warning', () {
    final api = _import(
      headers: {
        'Note': {
          'schema': {'type': 'integer'},
          'content': _pointContent,
        },
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(
      header.serialization,
      const ResponseHeaderStyle(
        encoding: ResponseHeaderEncoding.simple,
        explode: false,
      ),
    );
    expect(header.model, isA<IntegerModel>());
    expect(
      warnings.single.message,
      'Header at components/headers/Note declares both schema and content; '
      'using schema and ignoring content.',
    );
  });

  test('imports json content query parameter with invalid matrix style', () {
    final api = _import(
      parameters: {
        'Coordinates': {
          'name': 'coordinates',
          'in': 'query',
          'style': 'matrix',
          'content': _pointContent,
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.serialization, _jsonContent);
    expect((parameter.model as ClassModel).name, 'Point');
  });

  test('imports parameter with empty content as string model', () {
    final api = _import(
      parameters: {
        'Value': {
          'name': 'value',
          'in': 'query',
          'content': <String, Object?>{},
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.model, isA<StringModel>());
    expect(
      parameter.serialization,
      const QueryParameterStyle(
        encoding: QueryParameterEncoding.form,
        explode: true,
        allowReserved: false,
      ),
    );
    expect(
      warnings.single.message,
      'Parameter at components/parameters/Value has no schema and empty '
      'content, using string model.',
    );
  });

  test('rejects parameter without schema or content', () {
    expect(
      () => _import(
        parameters: {
          'Value': {'name': 'value', 'in': 'query'},
        },
      ),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          'Parameter Value must have either schema or content',
        ),
      ),
    );
  });

  test('rejects response header without schema or content', () {
    expect(
      () => _import(
        headers: {
          'Note': {'description': 'A note'},
        },
      ),
      throwsA(
        isA<ArgumentError>().having(
          (error) => error.message,
          'message',
          'Header Note must have either schema or content',
        ),
      ),
    );
  });

  test('imports response header with empty content as string model', () {
    final api = _import(
      headers: {
        'Note': {'content': <String, Object?>{}},
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.model, isA<StringModel>());
    expect(
      header.serialization,
      const ResponseHeaderStyle(
        encoding: ResponseHeaderEncoding.simple,
        explode: false,
      ),
    );
    expect(
      warnings.single.message,
      'Header at components/headers/Note has no schema and empty content, '
      'using string model.',
    );
  });

  test('imports multipart part header with empty content as string model', () {
    final api = _import(
      requestBodies: {
        'Upload': {
          'content': {
            'multipart/form-data': {
              'schema': {
                'type': 'object',
                'properties': {
                  'file': {'type': 'string', 'format': 'binary'},
                },
              },
              'encoding': {
                'file': {
                  'headers': {
                    'X-Meta': {'content': <String, Object?>{}},
                  },
                },
              },
            },
          },
        },
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.model, isA<StringModel>());
    expect(
      header.serialization,
      const ResponseHeaderStyle(
        encoding: ResponseHeaderEncoding.simple,
        explode: false,
      ),
    );
    expect(
      warnings.single.message,
      'Header at components/requestBodies/Upload/encoding/file/X-Meta has no '
      'schema and empty content, using string model.',
    );
  });

  test(
    'imports unknown content media type as text string with one warning',
    () {
      final api = _import(
        parameters: {
          'Filter': {
            'name': 'filter',
            'in': 'query',
            'content': {
              'application/xml': {
                'schema': {'type': 'object'},
              },
            },
          },
        },
      );

      final parameter = _single<QueryParameterObject>(api.queryParameters);
      expect(
        parameter.serialization,
        const ContentSerialization(
          contentType: ContentType.text,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );
      expect(parameter.model, isA<StringModel>());
      expect(
        warnings.single.message,
        'Content media type application/xml at components/parameters/Filter '
        'is not supported for parameters and headers. Treating the value as a '
        'plain string. Map it to json, text or form under contentTypes in '
        'tonik.yaml to change this.',
      );
    },
  );

  test('imports multipart content as text string with a warning', () {
    final api = _import(
      parameters: {
        'Filter': {
          'name': 'filter',
          'in': 'query',
          'content': {
            'multipart/form-data': {
              'schema': {'type': 'object'},
            },
          },
        },
      },
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(
      parameter.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(parameter.model, isA<StringModel>());
    expect(
      warnings.single.message,
      'Content media type multipart/form-data at components/parameters/Filter '
      'is not supported for parameters and headers. Treating the value as a '
      'plain string. Map it to json, text or form under contentTypes in '
      'tonik.yaml to change this.',
    );
  });

  test('imports unsupported text charset as utf-8 with a warning', () {
    final api = _import(
      headers: {
        'Note': {
          'content': {
            'text/plain; charset=utf-16': {
              'schema': {'type': 'string'},
            },
          },
        },
      },
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(
      header.serialization,
      const ContentSerialization(
        contentType: ContentType.text,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    );
    expect(
      warnings.single.message,
      'Charset of content media type text/plain; charset=utf-16 at '
      'components/headers/Note is not supported. Encoding the value as UTF-8.',
    );
  });

  test('keeps OAS 3.1 nullable text content parameter nullable', () {
    final api = const ContentTypeNormalizer().apply(
      _import(
        parameters: {
          'Note': {
            'name': 'note',
            'in': 'query',
            'required': true,
            'content': {
              'text/plain': {
                'schema': {
                  'type': ['string', 'null'],
                },
              },
            },
          },
        },
      ),
    );

    final parameter = _single<QueryParameterObject>(api.queryParameters);
    expect(parameter.model.isEffectivelyNullable, isTrue);
    expect(parameter.model.resolved, isA<StringModel>());
  });

  test('keeps OAS 3.0 nullable text content header nullable', () {
    final api = const ContentTypeNormalizer().apply(
      _import(
        openapi: '3.0.4',
        headers: {
          'Note': {
            'content': {
              'text/plain': {
                'schema': {'type': 'string', 'nullable': true},
              },
            },
          },
        },
      ),
    );

    final header = _single<ResponseHeaderObject>(api.responseHeaders);
    expect(header.model.isEffectivelyNullable, isTrue);
    expect(header.model.resolved, isA<StringModel>());
  });
}
