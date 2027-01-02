import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_multipart_generator.dart';
import 'package:tonik_generate/src/transport/http/http_multipart_generator.dart';
import 'package:tonik_generate/src/transport/multipart_body_planner.dart';
import 'package:tonik_generate/src/transport/multipart_header_plan.dart';
import 'package:tonik_generate/src/transport/operation_request_plan.dart';

import 'multipart_test_support.dart';

void main() {
  final context = Context.initial();
  final emitter = DartEmitter(useNullSafetySyntax: true);
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  String emit(
    MultipartRequestContent content, {
    TransportBackend backend = TransportBackend.http,
    bool useImmutableCollections = false,
  }) {
    final plan = MultipartBodyPlanner(
      backend: backend,
      useImmutableCollections: useImmutableCollections,
      nameManager: _nameManager(),
      package: 'api',
    ).plan(content, bodyAccessor: 'body', isRequired: true);
    final method = Method(
      (builder) => builder
        ..name = 'test'
        ..returns = refer('Object?', 'dart:core')
        ..body = Block.of(
          backend == TransportBackend.http
              ? buildHttpMultipartBodyStatements(plan)
              : buildMultipartBodyStatements(plan).statements,
        ),
    );
    return format('${method.accept(emitter)}');
  }

  void expectRuntimeEncodingError(
    MultipartRequestContent content,
    String message,
  ) {
    final expected =
        '''
Object? test() {
  throw EncodingException(r'$message');
}
''';
    expect(
      collapseWhitespace(emit(content)),
      collapseWhitespace(format(expected)),
    );
  }

  void expectPropertyCode(
    Model model,
    String expectedPartCode, {
    PartEncoding? encoding,
  }) {
    final content = multipartContentFixture(context, [
      multipartPartFixture(name: 'value', model: model, encoding: encoding),
    ]);
    final expected = [
      'Object? test() {',
      r'  final _$multipartFiles = <MultipartFile>[];',
      expectedPartCode,
      r'  if (_$multipartFiles.isEmpty) {',
      '''    throw EncodingException(r'Multipart request body must contain at least one part.');''',
      '  }',
      r'  return _$multipartFiles;',
      '}',
    ].join('\n');

    expect(
      collapseWhitespace(emit(content)),
      collapseWhitespace(format(expected)),
    );
  }

  test('rejects multipart bodies when there are no parts', () {
    const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
    expect(
      collapseWhitespace(emit(multipartContentFixture(context, const []))),
      collapseWhitespace(format(expected)),
    );
  });

  group('single-value parts', () {
    test(
      'binary arrays keep their content-type override in a shared file part',
      () {
        final content = multipartContentFixture(context, [
          multipartPartFixture(
            name: 'files',
            model: ListModel(
              content: BinaryModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'image/png',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final plan = MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        final parts = plan.emissions.whereType<MultipartAppend>().toList();

        expect(parts, hasLength(1));
        expect(parts.single.source, MultipartValueSource.file);
        expect(parts.single.contentType, 'image/png');
      },
    );

    test('retains file bytes and the existing filename fallback', () {
      expectPropertyCode(BinaryModel(context: context), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      body.value.toBytes(),
      filename: (body.value.fileName ?? r'value').replaceAll(r'\', r'\\'),
      contentType: MediaType.parse(r'application/octet-stream'),
    ),
  );''');
    });

    test('encodes base64 file content using custom HTTP parts', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: Base64Model(context: context),
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{
    r'Content-Transfer-Encoding': r'base64',
  };
  _$multipartParts.add(TonikMultipartPart(
    name: r'value',
    bytes: ascii.encode(body.value.toBase64String()),
    contentType: r'application/octet-stream',
    filename: body.value.fileName ?? r'value',
    headers: _$valueHeaders,
  ));
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('encodes aliased base64 array items with their media override', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _list(
            context,
            AliasModel(
              name: 'EncodedBytes',
              model: Base64Model(context: context),
              context: context,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
          encoding: _encoding(
            contentType: ContentType.bytes,
            rawContentType: 'image/png',
          ),
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{
    r'Content-Transfer-Encoding': r'base64',
  };
  for (final item in body.value) {
    _$multipartParts.add(TonikMultipartPart(
      name: r'value',
      bytes: ascii.encode(item.toBase64String()),
      contentType: r'image/png',
      filename: item.fileName ?? r'value',
      headers: _$valueHeaders,
    ));
  }
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('converts date URI and boolean scalar values once', () {
      for (final model in [
        DateModel(context: context),
        UriModel(context: context),
        BooleanModel(context: context),
      ]) {
        expectPropertyCode(model, r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toString()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
      }
    });

    test('converts decimal scalar values to plain strings', () {
      expectPropertyCode(DecimalModel(context: context), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toPlainString()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
    });

    test('omits read-only parts and guards optional normalized access', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'serverId',
          model: StringModel(context: context),
          isReadOnly: true,
        ),
        multipartPartFixture(
          name: 'display-name',
          model: StringModel(context: context),
          isRequired: false,
          isNullable: true,
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body.displayName != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'display-name').replaceAll(r'\', r'\\'),
        utf8.encode(body.displayName!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('encodes optional part headers and their scalar values', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: StringModel(context: context),
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: null,
            explode: null,
            allowReserved: null,
            headers: {
              'X-Label': ResponseHeaderObject(
                name: 'X-Label',
                context: context,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: IntegerModel(context: context),
                isRequired: false,
                isDeprecated: false,
                examples: const [],
              ),
            },
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{};
  if (valueLabel != null) {
    _$valueHeaders[r'X-Label'] = valueLabel.toSimple(explode: false, allowEmpty: true, literal: true);
  }
  for (final headerValue in _$valueHeaders.values) {
    if (headerValue.contains('\r') || headerValue.contains('\n')) {
      throw EncodingException('Multipart header values must not contain line breaks.');
    }
  }
  _$multipartParts.add(
    TonikMultipartPart(
      name: r'value',
      bytes: utf8.encode(body.value),
      contentType: r'text/plain',
      headers: _$valueHeaders,
    ),
  );
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    group('content part headers', () {
      const jsonContent = ContentSerialization(
        contentType: ContentType.json,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );

      ResponseHeaderObject contentHeader(
        String name,
        Model model,
        ContentSerialization content, {
        bool isRequired = true,
      }) => ResponseHeaderObject(
        name: name,
        context: context,
        description: null,
        serialization: content,
        model: model,
        isRequired: isRequired,
        isDeprecated: false,
        examples: const [],
      );

      MultipartRequestContent contentWithHeaders(
        Map<String, ResponseHeader> headers, {
        bool isPartRequired = true,
      }) => multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: StringModel(context: context),
          isRequired: isPartRequired,
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: null,
            explode: null,
            allowReserved: null,
            headers: headers,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      String emitInClass(
        MultipartRequestContent content, {
        TransportBackend backend = TransportBackend.http,
      }) {
        final plan = MultipartBodyPlanner(
          backend: backend,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        final method = Method(
          (builder) => builder
            ..name = 'test'
            ..returns = refer('Object?', 'dart:core')
            ..body = Block.of(
              backend == TransportBackend.http
                  ? buildHttpMultipartBodyStatements(plan)
                  : buildMultipartBodyStatements(plan).statements,
            ),
        );
        final clazz = Class(
          (b) => b
            ..name = 'Temp'
            ..methods.add(method),
        );
        final library = Library((b) => b..body.add(clazz));
        return format(library.accept(emitter).toString());
      }

      ClassModel filterModel() => ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: 'Filter',
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      AliasModel nullable(String name, Model model) => AliasModel(
        name: name,
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: true,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('guards a required text content header with a nullable string '
          'model against null', () {
        final content = contentWithHeaders({
          'X-Note': contentHeader(
            'X-Note',
            nullable('NullableNote', StringModel(context: context)),
            const ContentSerialization(
              contentType: ContentType.text,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              if (valueNote != null) {
                _$valueHeaders[r'X-Note'] = valueNote;
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('null-checks a required json content header of an optional '
          'part', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader('X-Filter', filterModel(), jsonContent),
        }, isPartRequired: false);

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              if (body.value != null) {
                final _$valueHeaders = <String, String>{};
                _$valueHeaders[r'X-Filter'] = encodeJsonHeaderValue(
                  valueFilter!.toJson(),
                );
                for (final headerValue in _$valueHeaders.values) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException(
                      'Multipart header values must not contain line breaks.',
                    );
                  }
                }
                _$multipartParts.add(
                  TonikMultipartPart(
                    name: r'value',
                    bytes: utf8.encode(body.value!),
                    contentType: r'text/plain',
                    headers: _$valueHeaders,
                  ),
                );
              }
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('null-checks a required form content header of an optional '
          'part', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader(
            'X-Filter',
            filterModel(),
            const ContentSerialization(
              contentType: ContentType.form,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          ),
        }, isPartRequired: false);

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              if (body.value != null) {
                final _$valueHeaders = <String, String>{};
                _$valueHeaders[r'X-Filter'] = valueFilter!
                    .toForm(
                      '',
                      explode: true,
                      allowEmpty: true,
                      useQueryComponent: true,
                      textEncoding: utf8,
                    )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&');
                for (final headerValue in _$valueHeaders.values) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException(
                      'Multipart header values must not contain line breaks.',
                    );
                  }
                }
                _$multipartParts.add(
                  TonikMultipartPart(
                    name: r'value',
                    bytes: utf8.encode(body.value!),
                    contentType: r'text/plain',
                    headers: _$valueHeaders,
                  ),
                );
              }
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('sends json null for a required json content header with a '
          'nullable model', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader(
            'X-Filter',
            nullable('NullableFilter', filterModel()),
            jsonContent,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              _$valueHeaders[r'X-Filter'] = encodeJsonHeaderValue(
                valueFilter?.toJson(),
              );
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('sends json null for a required json content header with a '
          'nullable model on an optional part', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader(
            'X-Filter',
            nullable('NullableFilter', filterModel()),
            jsonContent,
          ),
        }, isPartRequired: false);

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              if (body.value != null) {
                final _$valueHeaders = <String, String>{};
                _$valueHeaders[r'X-Filter'] = encodeJsonHeaderValue(
                  valueFilter?.toJson(),
                );
                for (final headerValue in _$valueHeaders.values) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException(
                      'Multipart header values must not contain line breaks.',
                    );
                  }
                }
                _$multipartParts.add(
                  TonikMultipartPart(
                    name: r'value',
                    bytes: utf8.encode(body.value!),
                    contentType: r'text/plain',
                    headers: _$valueHeaders,
                  ),
                );
              }
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('guards a required schema header with a nullable model against '
          'null', () {
        final content = contentWithHeaders({
          'X-Count': ResponseHeaderObject(
            name: 'X-Count',
            context: context,
            description: null,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            model: nullable('NullableCount', IntegerModel(context: context)),
            isRequired: true,
            isDeprecated: false,
            examples: const [],
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              if (valueCount != null) {
                _$valueHeaders[r'X-Count'] = valueCount.toSimple(
                  explode: false,
                  allowEmpty: true,
                  literal: true,
                );
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('HTTP sends json content as ASCII-safe JSON and text raw', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader('X-Filter', filterModel(), jsonContent),
          'X-Note': contentHeader(
            'X-Note',
            StringModel(context: context),
            const ContentSerialization(
              contentType: ContentType.text,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            isRequired: false,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              _$valueHeaders[r'X-Filter'] = encodeJsonHeaderValue(
                valueFilter.toJson(),
              );
              if (valueNote != null) {
                _$valueHeaders[r'X-Note'] = valueNote;
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('omits an optional json content header when null', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader(
            'X-Filter',
            filterModel(),
            jsonContent,
            isRequired: false,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              if (valueFilter != null) {
                _$valueHeaders[r'X-Filter'] = encodeJsonHeaderValue(
                  valueFilter.toJson(),
                );
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('Dio sends json content as ASCII-safe JSON', () {
        final content = contentWithHeaders({
          'X-Filter': contentHeader('X-Filter', filterModel(), jsonContent),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$formData = FormData();
              final _$valueHeaders = <String, List<String>>{};
              _$valueHeaders[r'X-Filter'] = [
                encodeJsonHeaderValue(valueFilter.toJson()),
              ];
              for (final headerValue in _$valueHeaders.values.expand(
                (values) => values,
              )) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$formData.files.add(
                MapEntry(
                  (r'value').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    body.value,
                    contentType: DioMediaType.parse(r'text/plain'),
                    headers: _$valueHeaders,
                  ),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return _$formData;
            }
          }
        ''';
        expect(
          collapseWhitespace(
            emitInClass(content, backend: TransportBackend.dio),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('declares a recursive encode helper beside the json content '
          'header', () {
        final tree = MapModel(
          name: 'Tree',
          valueModel: AnyModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        tree.valueModel = tree;
        final content = contentWithHeaders({
          'X-Tree': contentHeader('X-Tree', tree, jsonContent),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              {
                late final Object? Function(Object?) _$encodeTree;
                _$encodeTree = (Object? raw) {
                  if (raw is! Tree) {
                    throw EncodingException(
                      r"Cannot encode value as Tree (at 'X-Tree'); got: "
                      '${raw.runtimeType}',
                    );
                  }
                  final v = raw;
                  return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
                };
                _$valueHeaders[r'X-Tree'] = encodeJsonHeaderValue(
                  _$encodeTree(valueTree),
                );
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      ResponseHeaderObject labelsHeader(
        Model model, {
        required bool isRequired,
      }) => ResponseHeaderObject(
        name: 'X-Labels',
        context: context,
        description: null,
        serialization: const ResponseHeaderStyle(
          encoding: ResponseHeaderEncoding.simple,
          explode: false,
        ),
        model: model,
        isRequired: isRequired,
        isDeprecated: false,
        examples: const [],
      );

      test('HTTP rejects an optional untyped array header only when it is '
          'given', () {
        final content = contentWithHeaders({
          'X-Labels': labelsHeader(
            _list(context, AnyModel(context: context)),
            isRequired: false,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              if (valueLabels != null) {
                throw EncodingException(
                  r'Simple encoding does not support lists with unsupported element types for header X-Labels',
                );
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('Dio rejects an optional untyped array header only when it is '
          'given', () {
        final content = contentWithHeaders({
          'X-Labels': labelsHeader(
            _list(context, AnyModel(context: context)),
            isRequired: false,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$formData = FormData();
              final _$valueHeaders = <String, List<String>>{};
              if (valueLabels != null) {
                throw EncodingException(
                  r'Simple encoding does not support lists with unsupported element types for header X-Labels',
                );
              }
              for (final headerValue in _$valueHeaders.values.expand(
                (values) => values,
              )) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$formData.files.add(
                MapEntry(
                  (r'value').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    body.value,
                    contentType: DioMediaType.parse(r'text/plain'),
                    headers: _$valueHeaders,
                  ),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return _$formData;
            }
          }
        ''';
        expect(
          collapseWhitespace(
            emitInClass(content, backend: TransportBackend.dio),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('always rejects a required header with an aliased untyped '
          'array', () {
        final content = contentWithHeaders({
          'X-Labels': labelsHeader(
            AliasModel(
              name: 'LabelsAlias',
              model: _list(context, AnyModel(context: context)),
              context: context,
              examples: const [],
              defaultValue: null,
              nameOverride: null,
              description: null,
              isDeprecated: false,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            isRequired: true,
          ),
        });

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{};
              throw EncodingException(
                r'Simple encoding does not support lists with unsupported element types for header X-Labels',
              );
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: utf8.encode(body.value),
                  contentType: r'text/plain',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('checks that the Content-Transfer-Encoding header of a base64 part '
          'is base64', () {
        final content = multipartContentFixture(context, [
          multipartPartFixture(
            name: 'value',
            model: Base64Model(context: context),
            encoding: PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              style: null,
              explode: null,
              allowReserved: null,
              headers: {
                'Content-Transfer-Encoding': ResponseHeaderObject(
                  name: 'Content-Transfer-Encoding',
                  context: context,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: context),
                  isRequired: false,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        const expected = r'''
          class Temp {
            Object? test() {
              final _$multipartParts = <TonikMultipartPart>[];
              final _$valueHeaders = <String, String>{
                r'Content-Transfer-Encoding': r'base64',
              };
              if (valueContentTransferEncoding != null) {
                if ((valueContentTransferEncoding.toSimple(
                      explode: false,
                      allowEmpty: true,
                      literal: true,
                    )).toLowerCase() !=
                    'base64') {
                  throw EncodingException(
                    r'Multipart property "value" requires Content-Transfer-Encoding: base64.',
                  );
                }
              }
              for (final headerValue in _$valueHeaders.values) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException(
                    'Multipart header values must not contain line breaks.',
                  );
                }
              }
              _$multipartParts.add(
                TonikMultipartPart(
                  name: r'value',
                  bytes: ascii.encode(body.value.toBase64String()),
                  contentType: r'application/octet-stream',
                  filename: body.value.fileName ?? r'value',
                  headers: _$valueHeaders,
                ),
              );
              if (_$multipartParts.isEmpty) {
                throw EncodingException(
                  r'Multipart request body must contain at least one part.',
                );
              }
              return TonikMultipartBody(_$multipartParts);
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(content)),
          collapseWhitespace(format(expected)),
        );
      });
    });

    test('rejects a cyclic alias', () {
      final model = AliasModel(
        name: 'CyclicValue',
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      model.model = model;

      expectPropertyCode(
        model,
        '  throw EncodingException(r"Cannot encode cyclic AliasModel '
        'property \'value\'.");',
      );
    });

    test('emits an encoding failure for Never', () {
      expectPropertyCode(
        NeverModel(context: context, isNullable: false),
        '  throw EncodingException(r"Cannot encode NeverModel property '
        '\'value\' - this type does not permit any value.");',
      );
    });

    test('JSON encodes unconstrained values', () {
      expectPropertyCode(AnyModel(context: context), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(encodeAnyToJson(body.value))),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''');
    });

    test('JSON encodes maps', () {
      expectPropertyCode(
        MapModel(
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value)),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
      );
    });

    test('form-encodes a map in content-based mode on HTTP', () {
      expectPropertyCode(
        MapModel(
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  final _$valuePairs = <String>[];
  for (final entry in ((body.value as Map)).entries) {
    final value = entry.value;
    if (value == null) continue;
    if (value is Map || value is List) {
      throw EncodingException(
        'Standard URL encoding does not support nested values (property: '
        r'value'
        ', key: ${entry.key}). Only flat key=value pairs are allowed.',
      );
    }
    _$valuePairs.add([
      entry.key.toString().uriEncode(
        allowEmpty: true,
        useQueryComponent: true,
        textEncoding: utf8,
      ),
      encodeAnyToForm(
        value,
        explode: true,
        allowEmpty: true,
        useQueryComponent: true,
        textEncoding: utf8,
      ),
    ].join('='));
  }
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(_$valuePairs.join('&')),
      contentType: MediaType.parse(r'application/x-www-form-urlencoded'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    for (final entry in <({String name, Model model})>[
      (name: 'class', model: _classModel(context, 'Nested')),
      (
        name: 'allOf',
        model: AllOfModel(
          name: 'Combined',
          models: [_classModel(context, 'AllOfMember')],
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
      ),
      (
        name: 'oneOf',
        model: OneOfModel(
          name: 'Either',
          models: [
            (
              discriminatorValue: null,
              model: _classModel(context, 'OneOfMember'),
            ),
          ],
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
      ),
      (
        name: 'anyOf',
        model: AnyOfModel(
          name: 'Any',
          models: [
            (
              discriminatorValue: null,
              model: _classModel(context, 'AnyOfMember'),
            ),
          ],
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
      ),
    ]) {
      test('JSON encodes ${entry.name} objects', () {
        expectPropertyCode(entry.model, r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value.toJson())),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''');
      });
    }

    test('emits deepObject entries as bracket-named parts', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
  for (final entry in encodeAnyToDeepObjectParts(body.value.toJson(), r'value')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.deepObject,
          explode: true,
          allowReserved: false,
        ),
      );
    });

    test('emits one part per item of a deepObject list of dates', () {
      expectPropertyCode(_list(context, DateModel(context: context)), r'''
  for (final entry in encodeAnyToDeepObjectParts(
    body.value.map((e) => e.toJson()).toList(),
    r'value',
  )) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.deepObject, explode: true));
    });

    test('emits the nested parts of a deepObject list of objects', () {
      expectPropertyCode(_list(context, _classModel(context, 'Nested')), r'''
  for (final entry in encodeAnyToDeepObjectParts(
    body.value.map((e) => e.toJson()).toList(),
    r'value',
  )) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.deepObject, explode: true));
    });

    test('emits the nested parts of a deepObject map of objects', () {
      expectPropertyCode(
        MapModel(
          valueModel: _classModel(context, 'Nested'),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  for (final entry in encodeAnyToDeepObjectParts(
    body.value.map((k, v) => MapEntry(k, v.toJson())),
    r'value',
  )) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('emits one part per position of a deepObject tuple', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          DateModel(context: context),
        ]),
        r'''
  for (final entry in encodeAnyToDeepObjectParts(
    switch (body.value) {
      (final e0, final e1) => [e0, e1.toJson()],
    },
    r'value',
  )) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('unlocks an immutable deepObject list', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _list(context, StringModel(context: context)),
          encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
        ),
      ]);
      final plan = MultipartBodyPlanner(
        backend: TransportBackend.http,
        useImmutableCollections: true,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(content, bodyAccessor: 'body', isRequired: true);
      final method = Method(
        (builder) => builder
          ..name = 'test'
          ..returns = refer('Object?', 'dart:core')
          ..body = Block.of(buildHttpMultipartBodyStatements(plan)),
      );

      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  for (final entry in encodeAnyToDeepObjectParts(body.value.unlock, r'value')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('form-encodes an object in content-based mode', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(
        body.value
            .toForm(
              r'value',
              explode: true,
              allowEmpty: true,
              useQueryComponent: true,
              textEncoding: utf8,
            )
            .map((entry) => '${entry.name}=${entry.value}')
            .join('&'),
      ),
      contentType: MediaType.parse(
        r'application/x-www-form-urlencoded',
      ),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    test('sends an application/json string with quotes', () {
      expectPropertyCode(
        StringModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value)),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends an application/json URI as a JSON string', () {
      expectPropertyCode(
        UriModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value.toString())),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends a text/plain untyped value as text', () {
      expectPropertyCode(
        AnyModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(encodeAnyToText(body.value)),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('uses plain and JSON encodings for string enums', () {
      final model = _stringEnum(context);
      expectPropertyCode(model, r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toJson()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
      expectPropertyCode(
        model,
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value.toJson())),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('uses a plain string for integer enums', () {
      expectPropertyCode(_integerEnum(context), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toJson().toString()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
    });

    test('uses plain and JSON encodings for DateTime', () {
      final model = DateTimeModel(context: context);
      expectPropertyCode(model, r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toTimeZonedIso8601String()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
      expectPropertyCode(
        model,
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value.toTimeZonedIso8601String())),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('uses plain and JSON encodings for numeric primitives', () {
      final model = IntegerModel(context: context);
      expectPropertyCode(model, r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.toString()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''');
      expectPropertyCode(
        model,
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(body.value)),
      contentType: MediaType.parse(r'application/json'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('semantic encoding selects HTTP multipart text bytes', () {
      expectPropertyCode(
        StringModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      ascii.encode(body.value),
      contentType: MediaType.parse(r'text/plain; charset=iso-8859-1'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=iso-8859-1',
          textEncoding: TextEncoding.ascii,
        ),
      );
    });

    test('semantic encoding reaches every HTTP multipart text path', () {
      expectPropertyCode(
        StringModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      latin1.encode(body.value),
      contentType: MediaType.parse(
        r'application/vnd.example.text; charset=iso-8859-1',
      ),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/vnd.example.text; charset=iso-8859-1',
          textEncoding: TextEncoding.latin1,
        ),
      );
      expectPropertyCode(
        IntegerModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      latin1.encode(body.value.toString()),
      contentType: MediaType.parse(r'text/plain; charset=us-ascii'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
        ),
      );
      expectPropertyCode(
        _stringEnum(context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      latin1.encode(body.value.toJson()),
      contentType: MediaType.parse(r'text/plain; charset=us-ascii'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
        ),
      );
      expectPropertyCode(
        AnyModel(context: context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      latin1.encode(jsonEncode(encodeAnyToJson(body.value))),
      contentType: MediaType.parse(r'application/json; charset=us-ascii'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
        ),
      );
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      latin1.encode(jsonEncode(body.value.toJson())),
      contentType: MediaType.parse(r'application/json; charset=us-ascii'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
        ),
      );
      expectPropertyCode(
        _classModel(context, 'Styled'),
        r'''
  for (final entry in body.value
      .parameterProperties(allowEmpty: true)
      .toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        latin1.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
        ),
      );
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        latin1.encode(item),
        contentType: MediaType.parse(r'text/plain; charset=us-ascii'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
        ),
      );
    });
  });

  group('content-based arrays', () {
    test('emits a separate JSON part for each object by default', () {
      expectPropertyCode(_list(context, _classModel(context, 'ListItem')), r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toJson())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''');
    });

    test('emits a separate JSON part for each map', () {
      expectPropertyCode(
        _list(
          context,
          MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item)),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
      );
    });

    test('keeps explicit content-type parameters on each allOf object', () {
      expectPropertyCode(
        _list(
          context,
          _allOf(context, 'Combined', [_classModel(context, 'Member')]),
        ),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toJson())),
        contentType: MediaType.parse(r'application/vnd.items+json; profile=v2'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/vnd.items+json; profile=v2',
        ),
      );
    });

    test('rejects arrays of arrays', () {
      expectPropertyCode(
        ListModel(
          content: ListModel(
            content: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        "  throw EncodingException(r'Arrays of arrays are not supported for "
        "multipart encoding (property: value).');",
      );
    });

    test('sends nothing for a JSON array that must stay empty', () {
      expectPropertyCode(
        _list(context, NeverModel(context: context, isNullable: false)),
        '''
  if (body.value.isNotEmpty) {
    throw EncodingException(
      r'Multipart property "value" must be an empty array.',
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('rejects unsupported content types', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        '''  throw EncodingException(r'Unsupported contentType '''
        '''"application/x-www-form-urlencoded" for array multipart property '''
        '''"value". Only application/json is supported for content-based array '''
        '''serialization.');''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    test('accepts application/octet-stream content encoding', () {
      expectPropertyCode(
        _list(context, IntegerModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item)),
        contentType: MediaType.parse(r'application/octet-stream'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('JSON encodes each item of enums separately', () {
      expectPropertyCode(
        _list(context, _stringEnum(context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toJson())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('JSON encodes each item of dates separately', () {
      expectPropertyCode(
        _list(context, DateTimeModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toTimeZonedIso8601String())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('JSON encodes each item of unconstrained values separately', () {
      expectPropertyCode(
        _list(context, AnyModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(encodeAnyToJson(item))),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('JSON encodes each item of integers separately', () {
      expectPropertyCode(
        _list(context, IntegerModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item)),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });
  });

  group('repeated and style-based arrays', () {
    test('Dio emits a runtime error for style-based nested arrays', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _list(context, _list(context, StringModel(context: context))),
          encoding: _encoding(style: EncodingStyle.form, explode: true),
        ),
      ]);
      final plan = MultipartBodyPlanner(
        backend: TransportBackend.dio,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(content, bodyAccessor: 'body', isRequired: true);
      final method = Method(
        (builder) => builder
          ..name = 'test'
          ..returns = refer('Object?', 'dart:core')
          ..body = Block.of(buildMultipartBodyStatements(plan).statements),
      );

      const expected = r'''
Object? test() {
  final _$formData = FormData();
  throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: value).');
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$formData;
}
''';
      expect(plan.runtimeEncodingError, isNull);
      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('rejects a cyclic item alias', () {
      final item = AliasModel(
        name: 'CyclicItem',
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      item.model = item;

      expectPropertyCode(
        _list(context, item),
        '  throw EncodingException(r"Cannot encode cyclic AliasModel list '
        'items for multipart property \'value\'.");',
      );
    });

    for (final entry in <({String name, Model model, String encodedItem})>[
      (
        name: 'objects',
        model: _classModel(context, 'RepeatedItem'),
        encodedItem: 'jsonEncode(item.toJson())',
      ),
      (
        name: 'maps',
        model: MapModel(
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        encodedItem: 'jsonEncode(item)',
      ),
    ]) {
      test('emits one JSON part for each ${entry.name} item', () {
        expectPropertyCode(_list(context, entry.model), '''
  for (final item in body.value) {
    _\$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\\', r'\\\\'),
        utf8.encode(${entry.encodedItem}),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
      });
    }

    test('sends each item of a text/plain untyped array as text', () {
      expectPropertyCode(
        _list(context, AnyModel(context: context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeAnyToText(item)),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each item of an exploded form untyped array as text', () {
      expectPropertyCode(_list(context, AnyModel(context: context)), r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeAnyToText(item)),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('joins a non-exploded form untyped array with commas', () {
      expectPropertyCode(_list(context, AnyModel(context: context)), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeAnyToText(item)).toList().join(',')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('sends nothing for an array that must stay empty', () {
      expectPropertyCode(
        _list(context, NeverModel(context: context, isNullable: false)),
        '''
  if (body.value.isNotEmpty) {
    throw EncodingException(
      r'Multipart property "value" must be an empty array.',
    );
  }''',
      );
    });

    test('skips the items of an array that allows only null', () {
      expectPropertyCode(
        _list(context, NeverModel(context: context, isNullable: true)),
        '''
  if (body.value.nonNulls.isNotEmpty) {
    throw EncodingException(
      r'Multipart property "value" must be an empty array.',
    );
  }''',
      );
    });

    test('joins a non-exploded string array into one part', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.join(',')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          style: EncodingStyle.form,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('joins a pipe-delimited string array without escaping', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.join('|')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    test('joins a space-delimited string array without escaping', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.join(' ')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
      );
    });

    for (final entry in <({String name, Model model, String encodedItem})>[
      (
        name: 'string enums',
        model: _stringEnum(context),
        encodedItem: 'item.toJson()',
      ),
      (
        name: 'integer enums',
        model: _integerEnum(context),
        encodedItem: 'item.toJson().toString()',
      ),
      (
        name: 'dates',
        model: DateTimeModel(context: context),
        encodedItem: 'item.toTimeZonedIso8601String()',
      ),
      (
        name: 'integers',
        model: IntegerModel(context: context),
        encodedItem: 'item.toString()',
      ),
    ]) {
      test('emits one text part for each ${entry.name} item', () {
        expectPropertyCode(_list(context, entry.model), '''
  for (final item in body.value) {
    _\$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\\', r'\\\\'),
        utf8.encode(${entry.encodedItem}),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''');
      });
    }
  });

  group('style-based maps and objects', () {
    test('sends an exploded form map as one part per entry', () {
      expectPropertyCode(_map(context, StringModel(context: context)), r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('joins a non-exploded form map with commas', () {
      expectPropertyCode(_map(context, StringModel(context: context)), r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('joins a non-exploded pipeDelimited map with pipes', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited map with spaces', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false, delimiter: ' ')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('rejects an exploded pipeDelimited map', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        '''
  throw EncodingException(r'pipeDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('rejects an exploded spaceDelimited map', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        '''
  throw EncodingException(r'spaceDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: _encoding(style: EncodingStyle.spaceDelimited, explode: true),
      );
    });

    test('sends an exploded form object as one part per entry', () {
      expectPropertyCode(_classModel(context, 'Nested'), r'''
  for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('joins a non-exploded form object with commas', () {
      expectPropertyCode(_classModel(context, 'Nested'), r'''
  for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('joins a non-exploded pipeDelimited object with pipes', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
  for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited object with spaces', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
  for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false, delimiter: ' ')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited oneOf object with pipes', () {
      expectPropertyCode(
        _objectOrStrings(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited oneOf object with spaces', () {
      expectPropertyCode(
        _objectOrStrings(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('rejects an exploded pipeDelimited object', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        '''
  throw EncodingException(r'pipeDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('rejects an exploded spaceDelimited object', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        '''
  throw EncodingException(r'spaceDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: _encoding(style: EncodingStyle.spaceDelimited, explode: true),
      );
    });

    test(
      'sends the entries of a deepObject map of strings as bracket-named parts',
      () {
        expectPropertyCode(_map(context, StringModel(context: context)), r'''
  for (final entry in encodeAnyToDeepObjectParts(body.value, r'value')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.deepObject, explode: true));
      },
    );

    test('converts integer map values to text', () {
      expectPropertyCode(_map(context, IntegerModel(context: context)), r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString()))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('converts date-time map values to text', () {
      expectPropertyCode(_map(context, DateTimeModel(context: context)), r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v.toTimeZonedIso8601String()))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('converts enum map values to text', () {
      expectPropertyCode(_map(context, _stringEnum(context)), r'''
  for (final entry in body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v.toJson()))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('omits null map values', () {
      expectPropertyCode(
        _map(context, StringModel(context: context), isValueNullable: true),
        r'''
  for (final entry in Map.fromEntries(body.value.entries.where((e) => e.value != null).map((e) => MapEntry(e.key, PropertyValue.scalar(e.value!)))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('checks untyped map values at runtime', () {
      expectPropertyCode(_map(context, AnyModel(context: context)), r'''
  for (final entry in Map.fromEntries(body.value.entries.where((e) => e.value != null).map((e) => MapEntry(e.key, PropertyValue.scalar(encodeUnknownFlatScalar(e.value!, context: r'value'))))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('rejects an exploded form map of objects', () {
      expectPropertyCode(
        _map(context, _classModel(context, 'Nested')),
        '''
  throw EncodingException(r'ClassModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('rejects a non-exploded form map of objects', () {
      expectPropertyCode(
        _map(context, _classModel(context, 'Nested')),
        '''
  throw EncodingException(r'ClassModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('rejects a non-exploded pipeDelimited map of objects', () {
      expectPropertyCode(
        _map(context, _classModel(context, 'Nested')),
        '''
  throw EncodingException(r'ClassModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('rejects an exploded form map of maps', () {
      expectPropertyCode(
        _map(context, _map(context, StringModel(context: context))),
        '''
  throw EncodingException(r'MapModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('rejects a non-exploded form map of maps', () {
      expectPropertyCode(
        _map(context, _map(context, StringModel(context: context))),
        '''
  throw EncodingException(r'MapModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('rejects a non-exploded pipeDelimited map of maps', () {
      expectPropertyCode(
        _map(context, _map(context, StringModel(context: context))),
        '''
  throw EncodingException(r'MapModel values have no flat representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('rejects an exploded form map of arrays', () {
      expectPropertyCode(
        _map(context, _list(context, StringModel(context: context))),
        '''
  throw EncodingException(r'ListModel values have no flat map representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('rejects a non-exploded form map of arrays', () {
      expectPropertyCode(
        _map(context, _list(context, StringModel(context: context))),
        '''
  throw EncodingException(r'ListModel values have no flat map representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('rejects a non-exploded pipeDelimited map of arrays', () {
      expectPropertyCode(
        _map(context, _list(context, StringModel(context: context))),
        '''
  throw EncodingException(r'ListModel values have no flat map representation for multipart property "value"');''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('sends an optional styled map only when it is set', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _map(context, StringModel(context: context)),
          isRequired: false,
          encoding: _encoding(style: EncodingStyle.form, explode: true),
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body.value != null) {
  for (final entry in body.value!.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('unlocks an immutable styled map', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _map(context, StringModel(context: context)),
          encoding: _encoding(style: EncodingStyle.form, explode: true),
        ),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  for (final entry in body.value.unlock.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content, useImmutableCollections: true)),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends a merged map without a style as JSON', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context)),
        ),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value, body.shared2.value],
    propertyName: r'value',
    mergeObjects: true,
  );
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(encodeAnyToJson(_$valueMultipartValue))),
      contentType: MediaType.parse(r'application/json'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends a merged exploded form map as one part per entry', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context)),
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value, body.shared2.value],
    propertyName: r'value',
    mergeObjects: true,
  );
  for (final entry in (_$valueMultipartValue as Map).cast<String, String>().map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('joins a merged non-exploded pipeDelimited map with pipes', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context)),
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(
            style: EncodingStyle.pipeDelimited,
            explode: false,
          ),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value, body.shared2.value],
    propertyName: r'value',
    mergeObjects: true,
  );
  for (final entry in (_$valueMultipartValue as Map).cast<String, String>().map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits the null values of a merged styled map', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context), isValueNullable: true),
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value, body.shared2.value],
    propertyName: r'value',
    mergeObjects: true,
  );
  for (final entry in Map.fromEntries((_$valueMultipartValue as Map).cast<String, String?>().entries.where((e) => e.value != null).map((e) => MapEntry(e.key, PropertyValue.scalar(e.value!)))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends an optional merged styled map only when it is set', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context)),
          isRequired: false,
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value, body.shared2.value],
    propertyName: r'value',
    mergeObjects: true,
  );
  if (_$valueMultipartValue != null) {
  for (final entry in (_$valueMultipartValue as Map).cast<String, String>().map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('unlocks the immutable members of a merged styled map only once', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, StringModel(context: context)),
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues(
    [body.shared.value.unlock, body.shared2.value.unlock],
    propertyName: r'value',
    mergeObjects: true,
  );
  for (final entry in (_$valueMultipartValue as Map).cast<String, String>().map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content, useImmutableCollections: true)),
        collapseWhitespace(format(expected)),
      );
    });

    test('rejects a merged styled map of objects without merging it', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'value',
          _map(context, _classModel(context, 'Nested')),
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'ClassModel values have no flat representation for multipart property "value"');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends a merged exploded form object as one part per property', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(context, 'value', _classModel(context, 'Nested')),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartPropertyValues([
    body.shared.value.parameterProperties(allowEmpty: true),
    body.shared2.value.parameterProperties(allowEmpty: true),
  ], propertyName: r'value')!;
  for (final entry in _$valueMultipartValue.toRawStyleParts(r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('joins a merged non-exploded pipeDelimited object with pipes', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(context, 'value', _classModel(context, 'Nested')),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'value': _encoding(
            style: EncodingStyle.pipeDelimited,
            explode: false,
          ),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartPropertyValues([
    body.shared.value.parameterProperties(allowEmpty: true),
    body.shared2.value.parameterProperties(allowEmpty: true),
  ], propertyName: r'value')!;
  for (final entry in _$valueMultipartValue.toRawStyleParts(r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });
  });

  group('unions', () {
    test('sends a text/plain oneOf as plain text', () {
      expectPropertyCode(
        _oneOfText(context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(encodeParameterValueToText(body.value.toParameterValue(), context: r'value')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a text/plain anyOf as plain text', () {
      expectPropertyCode(
        _anyOfText(context),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(encodeParameterValueToText(body.value.toParameterValue(), context: r'value')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each item of a text/plain oneOf array as plain text', () {
      expectPropertyCode(
        _list(context, _oneOfText(context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeParameterValueToText(item.toParameterValue(), context: r'value')),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each item of a text/plain anyOf array as plain text', () {
      expectPropertyCode(
        _list(context, _anyOfText(context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeParameterValueToText(item.toParameterValue(), context: r'value')),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each item of an application/json oneOf array as JSON', () {
      expectPropertyCode(
        _list(context, _oneOfText(context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toJson())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends each item of an application/json anyOf array as JSON', () {
      expectPropertyCode(
        _list(context, _anyOfText(context)),
        r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(item.toJson())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends the value of an exploded form oneOf as text', () {
      expectPropertyCode(_oneOfText(context), r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('sends the value of a non-exploded form oneOf as text', () {
      expectPropertyCode(_oneOfText(context), r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('sends the value of a non-exploded pipeDelimited oneOf as text', () {
      expectPropertyCode(
        _oneOfText(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('sends the value of a non-exploded spaceDelimited oneOf as text', () {
      expectPropertyCode(
        _oneOfText(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('sends the value of an exploded form anyOf as text', () {
      expectPropertyCode(_anyOfText(context), r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('sends the value of a non-exploded form anyOf as text', () {
      expectPropertyCode(_anyOfText(context), r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false)) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('sends the value of a non-exploded pipeDelimited anyOf as text', () {
      expectPropertyCode(
        _anyOfText(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('sends the value of a non-exploded spaceDelimited anyOf as text', () {
      expectPropertyCode(
        _anyOfText(context),
        r'''
  for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ')) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('sends each item of an exploded form oneOf array as text', () {
      expectPropertyCode(_list(context, _oneOfText(context)), r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeParameterValueToText(item.toParameterValue(), context: r'value')),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('joins a non-exploded form oneOf array with commas', () {
      expectPropertyCode(_list(context, _oneOfText(context)), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(',')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('joins a non-exploded pipeDelimited oneOf array with pipes', () {
      expectPropertyCode(
        _list(context, _oneOfText(context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join('|')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited oneOf array with spaces', () {
      expectPropertyCode(
        _list(context, _oneOfText(context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(' ')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('sends each item of an exploded form anyOf array as text', () {
      expectPropertyCode(_list(context, _anyOfText(context)), r'''
  for (final item in body.value) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(encodeParameterValueToText(item.toParameterValue(), context: r'value')),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('joins a non-exploded form anyOf array with commas', () {
      expectPropertyCode(_list(context, _anyOfText(context)), r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(',')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('joins a non-exploded pipeDelimited anyOf array with pipes', () {
      expectPropertyCode(
        _list(context, _anyOfText(context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join('|')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited anyOf array with spaces', () {
      expectPropertyCode(
        _list(context, _anyOfText(context)),
        r'''
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(' ')),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('sends a text/plain allOf string as plain text', () {
      expectPropertyCode(
        _allOfText(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(body.value.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),);''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test(
      'sends each item of a text/plain allOf string array as plain text',
      () {
        expectPropertyCode(
          _list(context, _allOfText(context)),
          r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(item.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),); }''',
          encoding: _encoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
          ),
        );
      },
    );

    test('sends an exploded form allOf string as text', () {
      expectPropertyCode(
        _allOfText(context),
        r'''
for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true)) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'),),); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('joins a non-exploded form allOf string array with commas', () {
      expectPropertyCode(
        _list(context, _allOfText(context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(',')), contentType: MediaType.parse(r'text/plain'),),);''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends a text/plain allOf object as JSON', () {
      expectPropertyCode(
        _allOf(context, 'Owner', [_classModel(context, 'Member')]),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toJson())), contentType: MediaType.parse(r'text/plain'),),);''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a union in a text/plain tuple as plain text', () {
      expectPropertyCode(
        _tuple(context, [_oneOfText(context), StringModel(context: context)]),
        r'''
{ final (e0, e1) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(e0.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),); _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(e1), contentType: MediaType.parse(r'text/plain'),),); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a union in an exploded form tuple as text', () {
      expectPropertyCode(
        _tuple(context, [_oneOfText(context), StringModel(context: context)]),
        r'''
{ final (e0, e1) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(e0.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),); _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(e1), contentType: MediaType.parse(r'text/plain'),),); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends a null union in a text/plain tuple as empty text', () {
      expectPropertyCode(
        _nullableUnionTuple(context),
        r'''
{ final (e0,) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(e0 == null ? '' : encodeParameterValueToText(e0.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a union that two allOf members share as plain text', () {
      final reference = _oneOfText(context);
      final content = _content(
        _allOf(context, 'Upload', [
          _classWithProperties(context, 'Left', [
            _property(context, 'value', reference),
          ]),
          _classWithProperties(context, 'Right', [
            _property(context, 'value', reference),
          ]),
        ]),
        encoding: {
          'value': _encoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
          ),
        },
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value');
  _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(_$valueMultipartValue.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),);
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test(
      'sends an allOf string that two allOf members share as plain text',
      () {
        final code = _allOfText(context);
        final content = _content(
          _allOf(context, 'Upload', [
            _classWithProperties(context, 'Left', [
              _property(context, 'value', code),
            ]),
            _classWithProperties(context, 'Right', [
              _property(context, 'value', code),
            ]),
          ]),
          encoding: {
            'value': _encoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
            ),
          },
        );

        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(
            format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value');
  _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeParameterValueToText(_$valueMultipartValue.toParameterValue(), context: r'value')), contentType: MediaType.parse(r'text/plain'),),);
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
          ),
        );
      },
    );

    test('sends an allOf string that two allOf members share as JSON', () {
      final code = _allOfText(context);
      final content = _content(
        _allOf(context, 'Upload', [
          _classWithProperties(context, 'Left', [
            _property(context, 'value', code),
          ]),
          _classWithProperties(context, 'Right', [
            _property(context, 'value', code),
          ]),
        ]),
        encoding: {
          'value': _encoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
          ),
        },
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value');
  _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(_$valueMultipartValue.toJson())), contentType: MediaType.parse(r'application/json'),),);
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test(
      'sends a styled allOf string that two allOf members share as text',
      () {
        final code = _allOfText(context);
        final content = _content(
          _allOf(context, 'Upload', [
            _classWithProperties(context, 'Left', [
              _property(context, 'value', code),
            ]),
            _classWithProperties(context, 'Right', [
              _property(context, 'value', code),
            ]),
          ]),
          encoding: {
            'value': _encoding(style: EncodingStyle.form, explode: true),
          },
        );

        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(
            format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value');
  for (final entry in encodeParameterValueToParts(_$valueMultipartValue.toParameterValue(), r'value', explode: true)) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'),),); }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
          ),
        );
      },
    );

    test('sends an untyped position of a text/plain tuple as text', () {
      expectPropertyCode(
        _tuple(context, [AnyModel(context: context)]),
        r'''
{ final (e0,) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(encodeAnyToText(e0)), contentType: MediaType.parse(r'text/plain'),),); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test(
      'sends an untyped position of a tuple without an encoding as JSON',
      () {
        expectPropertyCode(
          _tuple(context, [AnyModel(context: context)]),
          r'''
{ final (e0,) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(encodeAnyToJson(e0))), contentType: MediaType.parse(r'application/json'),),); }''',
        );
      },
    );
  });

  group('scalars and files with a style', () {
    test('sends a non-exploded form integer as one text part', () {
      expectPropertyCode(
        IntegerModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toString()), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends an exploded pipeDelimited integer as one text part', () {
      expectPropertyCode(
        IntegerModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toString()), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('sends a deepObject string as one text part under its own name', () {
      expectPropertyCode(
        StringModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends a non-exploded form string enum as one text part', () {
      expectPropertyCode(
        _stringEnum(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toJson()), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends a deepObject integer enum as one text part', () {
      expectPropertyCode(
        _integerEnum(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toJson().toString()), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends a non-exploded form untyped value as JSON', () {
      expectPropertyCode(
        AnyModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(encodeAnyToJson(body.value))), contentType: MediaType.parse(r'application/json')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends a deepObject untyped value as JSON', () {
      expectPropertyCode(
        AnyModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(encodeAnyToJson(body.value))), contentType: MediaType.parse(r'application/json')));''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends an exploded form file as one file part', () {
      expectPropertyCode(
        BinaryModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), body.value.toBytes(), filename: (body.value.fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends a deepObject file as one file part', () {
      expectPropertyCode(
        BinaryModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), body.value.toBytes(), filename: (body.value.fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends a deepObject base64 file as one base64 part', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: Base64Model(context: context),
          encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
        ),
      ]);

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{r'Content-Transfer-Encoding': r'base64'};
  _$multipartParts.add(
    TonikMultipartPart(
      name: r'value',
      bytes: ascii.encode(body.value.toBase64String()),
      contentType: r'application/octet-stream',
      filename: body.value.fileName ?? r'value',
      headers: _$valueHeaders,
    ),
  );
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
'''),
        ),
      );
    });
  });

  group('scalars with a content type', () {
    test('sends an integer enum with a JSON content type as JSON', () {
      expectPropertyCode(
        _integerEnum(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toJson())), contentType: MediaType.parse(r'application/json')));''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends a decimal with a JSON content type as a JSON string', () {
      expectPropertyCode(
        DecimalModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toPlainString())), contentType: MediaType.parse(r'application/json')));''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends an integer with a binary content type as plain text', () {
      expectPropertyCode(
        IntegerModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toString()), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('sends an integer with a form content type as plain text', () {
      expectPropertyCode(
        IntegerModel(context: context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toString()), contentType: MediaType.parse(r'application/x-www-form-urlencoded')));''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });
  });

  group('objects and maps with a content type', () {
    test('sends a text/plain object as JSON', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toJson())), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends an object with a binary content type as JSON', () {
      expectPropertyCode(
        _classModel(context, 'Nested'),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toJson())), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('sends a text/plain map as JSON', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value)), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a map with a binary content type as JSON', () {
      expectPropertyCode(
        _map(context, StringModel(context: context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value)), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('form-encodes an allOf object', () {
      expectPropertyCode(
        _allOfObject(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toForm(r'value', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8).map((entry) => '${entry.name}=${entry.value}').join('&')), contentType: MediaType.parse(r'application/x-www-form-urlencoded')));''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    test('form-encodes a oneOf object', () {
      expectPropertyCode(
        _oneOfObjects(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.toForm(r'value', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8).map((entry) => '${entry.name}=${entry.value}').join('&')), contentType: MediaType.parse(r'application/x-www-form-urlencoded')));''',
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    test('sends a oneOf with a binary content type as JSON', () {
      expectPropertyCode(
        _oneOfObjects(context),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(body.value.toJson())), contentType: MediaType.parse(r'application/octet-stream')));''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });
  });

  group('allOf objects and unions with a style', () {
    test('sends an exploded form allOf object as one part per property', () {
      expectPropertyCode(
        _allOfObject(context),
        r'''
for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: true)) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('joins a non-exploded form allOf object with commas', () {
      expectPropertyCode(
        _allOfObject(context),
        r'''
for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false)) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('joins a non-exploded pipeDelimited allOf object with pipes', () {
      expectPropertyCode(
        _allOfObject(context),
        r'''
for (final entry in body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false, delimiter: '|')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('rejects an exploded spaceDelimited allOf object', () {
      expectPropertyCode(
        _allOfObject(context),
        "  throw EncodingException(r'spaceDelimited encoding of objects with "
        'explode: true is not defined by the specification '
        "(property: value).');",
        encoding: _encoding(style: EncodingStyle.spaceDelimited, explode: true),
      );
    });

    test('sends a deepObject allOf object as bracket-named parts', () {
      expectPropertyCode(
        _allOfObject(context),
        r'''
for (final entry in encodeAnyToDeepObjectParts(body.value.toJson(), r'value')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends a deepObject oneOf object as bracket-named parts', () {
      expectPropertyCode(
        _oneOfObjects(context),
        r'''
for (final entry in encodeAnyToDeepObjectParts(body.value.toJson(), r'value')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('checks at runtime whether an exploded pipeDelimited oneOf is an '
        'object', () {
      expectPropertyCode(
        _objectOrStrings(context),
        r'''
for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true, delimiter: '|')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('checks at runtime whether an exploded spaceDelimited anyOf is an '
        'object', () {
      expectPropertyCode(
        _anyOfText(context),
        r'''
for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true, delimiter: ' ')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.spaceDelimited, explode: true),
      );
    });

    test('sends a non-exploded form allOf string as text', () {
      expectPropertyCode(
        _allOfText(context),
        r'''
for (final entry in encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false)) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });
  });

  group('arrays with every style', () {
    test('sends one part per item of an exploded pipeDelimited array', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('sends one part per item of an exploded spaceDelimited array', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.spaceDelimited, explode: true),
      );
    });

    test('joins a non-exploded form integer array with commas', () {
      expectPropertyCode(
        _list(context, IntegerModel(context: context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => item.toString()).toList().join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('joins a non-exploded pipeDelimited decimal array with pipes', () {
      expectPropertyCode(
        _list(context, DecimalModel(context: context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => item.toPlainString()).toList().join('|')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited enum array with spaces', () {
      expectPropertyCode(
        _list(context, _stringEnum(context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => item.toJson()).toList().join(' ')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('joins the null items of a string array as empty text', () {
      expectPropertyCode(
        _list(context, StringModel(context: context), isContentNullable: true),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => item ?? '').toList().join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('joins the null items of an integer array as empty text', () {
      expectPropertyCode(
        _list(context, IntegerModel(context: context), isContentNullable: true),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(body.value.map((item) => item == null ? '' : item.toString()).toList().join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('skips the null items of an exploded form array', () {
      expectPropertyCode(
        _list(context, IntegerModel(context: context), isContentNullable: true),
        r'''
for (final item in body.value) { if (item == null) continue; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item.toString()), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends one file part per item of a non-exploded form array', () {
      expectPropertyCode(
        _list(context, BinaryModel(context: context)),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), item.toBytes(), filename: (item.fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: MediaType.parse(r'application/octet-stream'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends one JSON part per object of a non-exploded form array', () {
      expectPropertyCode(
        _list(context, _classModel(context, 'ListItem')),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item.toJson())), contentType: MediaType.parse(r'application/json'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends one JSON part per object of a pipeDelimited array', () {
      expectPropertyCode(
        _list(context, _classModel(context, 'ListItem')),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item.toJson())), contentType: MediaType.parse(r'application/json'))); }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: false),
      );
    });

    test('sends one JSON part per allOf object of an exploded form array', () {
      expectPropertyCode(
        _list(context, _allOfObject(context)),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item.toJson())), contentType: MediaType.parse(r'application/json'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends the nested parts of a deepObject oneOf array', () {
      expectPropertyCode(
        _list(context, _oneOfText(context)),
        r'''
for (final entry in encodeAnyToDeepObjectParts(body.value.map((e) => e.toJson()).toList(), r'value')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends the nested parts of a deepObject array of arrays', () {
      expectPropertyCode(
        _list(context, _list(context, StringModel(context: context))),
        r'''
for (final entry in encodeAnyToDeepObjectParts(body.value, r'value')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends the nested parts of a deepObject array of tuples', () {
      expectPropertyCode(
        _list(context, _tuple(context, [IntegerModel(context: context)])),
        r'''
for (final entry in encodeAnyToDeepObjectParts(body.value.map((e) => switch (e) { (final e0,) => [e0] }).toList(), r'value')) { _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends one base64 part per item of a non-exploded form array', () {
      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'value',
          model: _list(context, Base64Model(context: context)),
          encoding: _encoding(style: EncodingStyle.form, explode: false),
        ),
      ]);

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{r'Content-Transfer-Encoding': r'base64'};
  for (final item in body.value) {
    _$multipartParts.add(
      TonikMultipartPart(
        name: r'value',
        bytes: ascii.encode(item.toBase64String()),
        contentType: r'application/octet-stream',
        filename: item.fileName ?? r'value',
        headers: _$valueHeaders,
      ),
    );
  }
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
'''),
        ),
      );
    });
  });

  group('arrays with a content type', () {
    test('sends each object of a text/plain array as JSON', () {
      expectPropertyCode(
        _list(context, _classModel(context, 'ListItem')),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item.toJson())), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each map of a text/plain array as JSON', () {
      expectPropertyCode(
        _list(context, _map(context, StringModel(context: context))),
        r'''
for (final item in body.value) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item)), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('rejects a form content type for an array of objects', () {
      expectPropertyCode(
        _list(context, _classModel(context, 'ListItem')),
        "  throw EncodingException(r'Unsupported contentType "
        '"application/x-www-form-urlencoded" for array multipart property '
        '"value". Only application/json is supported for content-based array '
        "serialization.');",
        encoding: _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
    });

    test('rejects a multipart content type for an array', () {
      expectPropertyCode(
        _list(context, StringModel(context: context)),
        "  throw EncodingException(r'Unsupported contentType "
        '"multipart/mixed" for array multipart property "value". Only '
        'application/json is supported for content-based array '
        "serialization.');",
        encoding: _encoding(
          contentType: ContentType.multipart,
          rawContentType: 'multipart/mixed',
        ),
      );
    });
  });

  group('tuples with every encoding', () {
    test('joins a non-exploded form tuple with commas', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ]),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(switch (body.value) { (final e0, final e1) => [e0.toString(), e1] }.join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('joins a non-exploded spaceDelimited tuple with spaces', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ]),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(switch (body.value) { (final e0, final e1) => [e0.toString(), e1] }.join(' ')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(
          style: EncodingStyle.spaceDelimited,
          explode: false,
        ),
      );
    });

    test('joins only the positions of a tuple that are set', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ], requiredCount: 1),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(switch (body.value) { (final e0, final e1) => [e0.toString(), ?e1] }.join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('joins the rest items of a tuple after its positions', () {
      expectPropertyCode(
        _tuple(context, [
          StringModel(context: context),
        ], rest: IntegerModel(context: context)),
        r'''
_$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(switch (body.value) { (final e0, rest: final rest) => [e0, for (final e in rest) e.toString()] }.join(',')), contentType: MediaType.parse(r'text/plain')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends every position of an exploded pipeDelimited tuple', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ]),
        r'''
for (final item in switch (body.value) { (final e0, final e1) => [e0.toString(), e1] }) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('checks an untyped position of an exploded form tuple at runtime', () {
      expectPropertyCode(
        _tuple(context, [AnyModel(context: context)]),
        r'''
for (final item in switch (body.value) { (final e0,) => [e0 == null ? '' : encodeUnknownFlatScalar(e0, context: r'value')] }) { _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends a file position of an exploded form tuple as a file', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          BinaryModel(context: context),
        ]),
        r'''
{ final (e0, e1) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(e0.toString()), contentType: MediaType.parse(r'text/plain'))); _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), e1.toBytes(), filename: (e1.fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: MediaType.parse(r'application/octet-stream'))); }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends the object of a text/plain tuple as JSON', () {
      expectPropertyCode(
        _tuple(context, [_stringEnum(context), _classModel(context, 'Pet')]),
        r'''
{ final (e0, e1) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(e0.toJson()), contentType: MediaType.parse(r'text/plain'))); _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(e1.toJson())), contentType: MediaType.parse(r'text/plain'))); }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends every position of a tuple with a binary content type as '
        'JSON', () {
      expectPropertyCode(
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ]),
        r'''
{ final (e0, e1) = body.value; _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(e0)), contentType: MediaType.parse(r'application/octet-stream'))); _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(e1)), contentType: MediaType.parse(r'application/octet-stream'))); }''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('rejects a multipart content type for a tuple', () {
      expectPropertyCode(
        _tuple(context, [IntegerModel(context: context)]),
        "  throw EncodingException(r'Unsupported contentType "
        '"multipart/mixed" for tuple multipart property '
        '''"value".');''',
        encoding: _encoding(
          contentType: ContentType.multipart,
          rawContentType: 'multipart/mixed',
        ),
      );
    });
  });

  group('properties that two allOf members share', () {
    test('sends each item of a merged exploded form list', () {
      final content = _sharedContent(
        context,
        _list(context, StringModel(context: context)),
        _encoding(style: EncodingStyle.form, explode: true),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartLists([body.left.value, body.right.value], propertyName: r'value')!;
  for (final item in _$valueMultipartValue) {
    _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(item), contentType: MediaType.parse(r'text/plain')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends the nested parts of a merged deepObject list', () {
      final content = _sharedContent(
        context,
        _list(context, IntegerModel(context: context)),
        _encoding(style: EncodingStyle.deepObject, explode: true),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartLists([body.left.value, body.right.value], propertyName: r'value')!;
  for (final entry in encodeAnyToDeepObjectParts(_$valueMultipartValue, r'value')) {
    _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends the nested parts of a merged deepObject map', () {
      final content = _sharedContent(
        context,
        _map(context, StringModel(context: context)),
        _encoding(style: EncodingStyle.deepObject, explode: true),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value', mergeObjects: true);
  for (final entry in encodeAnyToDeepObjectParts(_$valueMultipartValue, r'value')) {
    _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('form-encodes a merged map', () {
      final content = _sharedContent(
        context,
        _map(context, StringModel(context: context)),
        _encoding(
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value', mergeObjects: true);
  final _$valuePairs = <String>[];
  for (final entry in ((_$valueMultipartValue as Map)).entries) {
    final value = entry.value;
    if (value == null) continue;
    if (value is Map || value is List) {
      throw EncodingException('Standard URL encoding does not support nested values (property: ' r'value' ', key: ${entry.key}). Only flat key=value pairs are allowed.');
    }
    _$valuePairs.add([
      entry.key.toString().uriEncode(allowEmpty: true, useQueryComponent: true, textEncoding: utf8),
      encodeAnyToForm(value, explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8),
    ].join('='));
  }
  _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(_$valuePairs.join('&')), contentType: MediaType.parse(r'application/x-www-form-urlencoded')));
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends a merged text/plain object as JSON', () {
      final content = _sharedContent(
        context,
        _classModel(context, 'Nested'),
        _encoding(contentType: ContentType.text, rawContentType: 'text/plain'),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value.toJson(), body.right.value.toJson()], propertyName: r'value', mergeObjects: true);
  _$multipartFiles.add(MultipartFile.fromBytes((r'value').replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(encodeAnyToJson(_$valueMultipartValue))), contentType: MediaType.parse(r'text/plain')));
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends a shared exploded form oneOf as text', () {
      final content = _sharedContent(
        context,
        _oneOfText(context),
        _encoding(style: EncodingStyle.form, explode: true),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartValues([body.left.value, body.right.value], propertyName: r'value');
  for (final entry in encodeParameterValueToParts(_$valueMultipartValue.toParameterValue(), r'value', explode: true)) {
    _$multipartFiles.add(MultipartFile.fromBytes((entry.name).replaceAll(r'\', r'\\'), utf8.encode(entry.value), contentType: MediaType.parse(r'text/plain')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });
  });

  group('map entries as parts', () {
    test('sends each enum value as text', () {
      expect(
        collapseWhitespace(emit(_content(_map(context, _stringEnum(context))))),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartMap = body;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), utf8.encode(_$multipartValue.toJson()), contentType: MediaType.parse(r'text/plain')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends each file value as a file', () {
      expect(
        collapseWhitespace(
          emit(_content(_map(context, BinaryModel(context: context)))),
        ),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartMap = body;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), _$multipartValue.toBytes(), filename: (_$multipartValue.fileName ?? _$multipartEntry.key).replaceAll(r'\', r'\\'), contentType: MediaType.parse(r'application/octet-stream')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends each map value as JSON', () {
      expect(
        collapseWhitespace(
          emit(
            _content(
              _map(context, _map(context, DateTimeModel(context: context))),
            ),
          ),
        ),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartMap = body;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(_$multipartValue.map((k, v) => MapEntry(k, v.toTimeZonedIso8601String())))), contentType: MediaType.parse(r'application/json')));
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('sends each position of a tuple value with its own content type', () {
      final model = _map(
        context,
        _tuple(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ], rest: _classModel(context, 'Pet')),
      );

      expect(
        collapseWhitespace(emit(_content(model))),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartMap = body;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    {
      final (e0, e1, rest: rest) = _$multipartValue;
      _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), utf8.encode(e0.toString()), contentType: MediaType.parse(r'text/plain')));
      _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), utf8.encode(e1), contentType: MediaType.parse(r'text/plain')));
      for (final item in rest) {
        _$multipartFiles.add(MultipartFile.fromBytes((_$multipartEntry.key).replaceAll(r'\', r'\\'), utf8.encode(jsonEncode(item.toJson())), contentType: MediaType.parse(r'application/json')));
      }
    }
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });
  });

  group('regular multipart root models', () {
    test('discovers class, alias, and nested allOf member access in order', () {
      final files = _classWithProperties(context, 'UploadFiles', [
        _property(
          context,
          'files',
          _list(context, BinaryModel(context: context)),
        ),
      ]);
      final metadataBase = _classWithProperties(context, 'MetadataBase', [
        _property(context, 'metadata', _classModel(context, 'Base')),
      ]);
      final annotations = _classWithProperties(context, 'Annotations', [
        _property(context, 'metadata', _classModel(context, 'Details')),
      ]);
      final nested = _allOf(context, 'Nested', [metadataBase, annotations]);
      final root = AliasModel(
        name: 'UploadAlias',
        context: context,
        model: _allOf(context, 'Upload', [files, nested]),
        defaultValue: null,
        examples: const [],
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final properties = normalizeMultipartProperties(
        _content(root),
        nameManager: _nameManager(),
        package: 'api',
      ).properties;
      expect(properties.map((property) => property.part.wireName), [
        'files',
        'metadata',
      ]);
      expect(
        properties.first.accessPaths.single.map((segment) => segment.name),
        ['uploadFiles', 'files'],
      );
      expect(
        properties.last.accessPaths.map(
          (path) => path.map((segment) => segment.name).toList(),
        ),
        [
          ['nested', 'metadataBase', 'metadata'],
          ['nested', 'annotations', 'metadata'],
        ],
      );
    });

    test('normalizes binary map roots without a body wrapper', () {
      final model = MapModel(
        valueModel: BinaryModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final result = normalizeMultipartProperties(
        _content(model),
        nameManager: _nameManager(),
        package: 'api',
      );
      expect(result.runtimeEncodingError, isNull);
      expect(result.properties, isEmpty);
      expect(result.dynamicSources.single.accessPath, isEmpty);
      expect(
        result.dynamicSources.single.fields.valueModel,
        same(model.valueModel),
      );
      expect(result.dynamicSources.single.fields.isValueNullable, isFalse);
      expect(result.dynamicSources.single.fields.receiverNullable, isFalse);
    });

    test('normalizes typed additional properties beside named metadata', () {
      final model = _classWithProperties(
        context,
        'Snippet',
        [_property(context, 'metadata', _classModel(context, 'Metadata'))],
        additionalProperties: AllowedAdditionalProperties(
          valueModel: BinaryModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );
      final result = normalizeMultipartProperties(
        _content(model),
        nameManager: _nameManager(),
        package: 'api',
      );
      expect(result.runtimeEncodingError, isNull);
      expect(result.properties.single.part.wireName, 'metadata');
      expect(
        result.dynamicSources.single.accessPath.single.name,
        'additionalProperties',
      );
      expect(result.dynamicSources.single.fields.declaredWireNames, {
        'metadata',
      });
    });

    test('allows the implicit object additional-properties default', () {
      final model = _classWithProperties(context, 'Upload', [
        _property(context, 'label', StringModel(context: context)),
      ]);
      expect(emit(_content(model)), contains('body.label'));
    });

    test('defers cycles and unmatched raw encoding keys to runtime', () {
      final alias = AliasModel(
        name: 'Cycle',
        context: context,
        model: StringModel(context: context),
        defaultValue: null,
        examples: const [],
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      alias.model = alias;
      expectRuntimeEncodingError(
        _content(alias),
        'Multipart body model contains a cycle while resolving '
        '${alias.context}.',
      );

      final model = _classWithProperties(context, 'Upload', [
        _property(context, 'raw-name', StringModel(context: context)),
      ]);
      expectRuntimeEncodingError(
        _content(model, encoding: {'normalizedName': _encoding()}),
        'Multipart encoding references properties that are not writable or do '
        'not exist in the body model: normalizedName.',
      );
    });

    test('null-checks the complete access through a nullable root', () {
      final nullableClass = _classWithProperties(context, 'Upload', [
        _property(context, 'value', StringModel(context: context)),
      ], isNullable: true);
      final property = normalizeMultipartProperties(
        _content(nullableClass),
        nameManager: _nameManager(),
        package: 'api',
      ).properties.single;
      expect(property.part.isNullable, isTrue);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body?.value == null) {
    throw EncodingException(r'Required multipart property "value" is null.');
  }
  if (body?.value != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode((body?.value)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(nullableClass))),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-checks the complete access through a nullable allOf member', () {
      final nullableMember = _classWithProperties(context, 'Member', [
        _property(context, 'value', StringModel(context: context)),
      ], isNullable: true);
      final allOf = _allOf(context, 'Combined', [nullableMember]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body.member?.value == null) {
    throw EncodingException(r'Required multipart property "value" is null.');
  }
  if (body.member?.value != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode((body.member?.value)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(allOf))),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'reads through a nullable nested allOf member with one null check',
      () {
        final inner = _classWithProperties(context, 'Inner', [
          _property(context, 'value', StringModel(context: context)),
        ]);
        final outer = _allOf(context, 'Outer', [inner], isNullable: true);
        final root = _allOf(context, 'Upload', [outer]);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body.outer?.inner.value == null) {
    throw EncodingException(r'Required multipart property "value" is null.');
  }
  if (body.outer?.inner.value != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode((body.outer?.inner.value)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
        expect(
          collapseWhitespace(emit(_content(root))),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('reads through a nullable allOf root with one null check', () {
      final inner = _classWithProperties(context, 'Inner', [
        _property(context, 'value', StringModel(context: context)),
      ]);
      final outer = _allOf(context, 'Outer', [inner]);
      final root = _allOf(context, 'Upload', [outer], isNullable: true);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body?.outer.inner.value == null) {
    throw EncodingException(r'Required multipart property "value" is null.');
  }
  if (body?.outer.inner.value != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode((body?.outer.inner.value)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(root))),
        collapseWhitespace(format(expected)),
      );
    });

    test('null-checks each nullable step on the way to a nested property', () {
      final inner = _classWithProperties(context, 'Inner', [
        _property(context, 'value', StringModel(context: context)),
      ], isNullable: true);
      final outer = _allOf(context, 'Outer', [inner]);
      final root = _allOf(context, 'Upload', [outer], isNullable: true);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  if (body?.outer.inner?.value == null) {
    throw EncodingException(r'Required multipart property "value" is null.');
  }
  if (body?.outer.inner?.value != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode((body?.outer.inner?.value)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(root))),
        collapseWhitespace(format(expected)),
      );
    });

    test('merges a required object of a nullable allOf member', () {
      final root = _allOf(context, 'Upload', [
        _classWithProperties(context, 'First', [
          _property(context, 'info', _classModel(context, 'FirstInfo')),
        ], isNullable: true),
        _classWithProperties(context, 'Second', [
          _property(context, 'info', _classModel(context, 'SecondInfo')),
        ]),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$infoMultipartValue = _mergeMultipartValues(
    [body.first?.info.toJson(), body.second.info.toJson()],
    propertyName: r'info',
    mergeObjects: true,
  );
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'info').replaceAll(r'\', r'\\'),
      utf8.encode(jsonEncode(encodeAnyToJson(_$infoMultipartValue))),
      contentType: MediaType.parse(r'application/json'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(root))),
        collapseWhitespace(format(expected)),
      );
    });

    test('merges a required immutable list of a nullable allOf member', () {
      final list = _list(context, StringModel(context: context));
      final root = _allOf(context, 'Upload', [
        _classWithProperties(context, 'First', [
          _property(context, 'items', list),
        ], isNullable: true),
        _classWithProperties(context, 'Second', [
          _property(context, 'items', list),
        ]),
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$itemsMultipartValue = _mergeMultipartLists([
    body.first?.items.unlock,
    body.second.items.unlock,
  ], propertyName: r'items')!;
  for (final item in _$itemsMultipartValue) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'items').replaceAll(r'\', r'\\'),
        utf8.encode(item),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(_content(root), useImmutableCollections: true)),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'keeps required write-only parts required but guards their access',
      () {
        final model = _classWithProperties(context, 'Credentials', [
          _property(
            context,
            'secret',
            StringModel(context: context),
            isWriteOnly: true,
          ),
        ]);

        final property = normalizeMultipartProperties(
          _content(model),
          nameManager: _nameManager(),
          package: 'api',
        ).properties.single;
        expect(property.part.isRequired, isTrue);
        expect(property.part.isNullable, isTrue);
        final code = emit(_content(model));
        expect(code, contains('if (body.secret == null)'));
        expect(code, contains('Required multipart property "secret" is null.'));
        expect(code, contains('utf8.encode(body.secret!)'));
      },
    );

    test('defers read-only roots and excludes read-only members', () {
      final readOnly = _classWithProperties(context, 'ReadOnly', [
        _property(context, 'server', StringModel(context: context)),
      ], isReadOnly: true);
      expectRuntimeEncodingError(
        _content(readOnly),
        'Multipart body root ClassModel at ${readOnly.context} is read-only '
        'and cannot be used as a request body.',
      );

      final writable = _classWithProperties(context, 'Writable', [
        _property(context, 'client', StringModel(context: context)),
      ]);
      final properties = normalizeMultipartProperties(
        _content(_allOf(context, 'Combined', [readOnly, writable])),
        nameManager: _nameManager(),
        package: 'api',
      ).properties;
      expect(properties.map((property) => property.part.wireName), ['client']);
    });

    test('uses each generated member for repeated identical allOf sources', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(context, 'tag', StringModel(context: context)),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));

      final part = normalizeMultipartProperties(
        content,
        nameManager: _nameManager(),
        package: 'api',
      ).properties.single;

      expect(part.accessPaths, hasLength(2));
      expect(part.accessPaths.first.map((segment) => segment.name), [
        'shared',
        'tag',
      ]);
      expect(part.accessPaths.last.map((segment) => segment.name), [
        'shared2',
        'tag',
      ]);
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final String _$tagMultipartValue = _mergeMultipartValues([
    body.shared.tag,
    body.shared2.tag,
  ], propertyName: r'tag');
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'tag').replaceAll(r'\', r'\\'),
      utf8.encode(_$tagMultipartValue),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('HTTP keeps merged date-time values statically typed', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(context, 'when', DateTimeModel(context: context)),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final DateTime _$$whenMultipartValue = _mergeMultipartValues([
    body.shared.$when,
    body.shared2.$when,
  ], propertyName: r'when');
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'when').replaceAll(r'\', r'\\'),
      utf8.encode(_$$whenMultipartValue.toTimeZonedIso8601String()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('Dio keeps optional merged date-time values statically typed', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'when',
          DateTimeModel(context: context),
          isRequired: false,
        ),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));
      const expected = r'''
Object? test() {
  final _$formData = FormData();
  final DateTime? _$$whenMultipartValue = _mergeMultipartValues([
    body.shared.$when,
    body.shared2.$when,
  ], propertyName: r'when');
  if (_$$whenMultipartValue != null) {
    _$formData.files.add(MapEntry(
      (r'when').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        _$$whenMultipartValue.toTimeZonedIso8601String(),
        contentType: DioMediaType.parse(r'text/plain'),
      ),
    ));
  }
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$formData;
}
''';
      expect(
        collapseWhitespace(emit(content, backend: TransportBackend.dio)),
        collapseWhitespace(format(expected)),
      );
    });

    test('checks a required nullable merged date-time before encoding', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'when',
          DateTimeModel(context: context),
          isNullable: true,
        ),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final DateTime? _$$whenMultipartValue = _mergeMultipartValues([
    body.shared.$when,
    body.shared2.$when,
  ], propertyName: r'when');
  if (_$$whenMultipartValue == null) {
    throw EncodingException(r'Required multipart property "when" is null.');
  }
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'when').replaceAll(r'\', r'\\'),
      utf8.encode(_$$whenMultipartValue.toTimeZonedIso8601String()),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('uses the promoted optional merged list inside its guard', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'tags',
          _list(context, StringModel(context: context)),
          isRequired: false,
        ),
      ]);
      final code = emit(_content(_allOf(context, 'Upload', [member, member])));

      expect(code, contains(r'if (_$tagsMultipartValue != null)'));
      expect(code, contains(r'for (final item in _$tagsMultipartValue)'));
    });

    test('checks a required nullable merged list before iterating', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'tags',
          _list(context, StringModel(context: context)),
          isNullable: true,
        ),
      ]);
      final content = _content(_allOf(context, 'Upload', [member, member]));
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$tagsMultipartValue = _mergeMultipartLists([
    body.shared.tags,
    body.shared2.tags,
  ], propertyName: r'tags');
  if (_$tagsMultipartValue == null) {
    throw EncodingException(r'Required multipart property "tags" is null.');
  }
  for (final item in _$tagsMultipartValue) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'tags').replaceAll(r'\', r'\\'),
        utf8.encode(item),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('checks a required nullable merged form object once', () {
      final member = _classWithProperties(context, 'Shared', [
        _property(
          context,
          'metadata',
          _classWithProperties(context, 'Metadata', [
            _property(context, 'id', StringModel(context: context)),
          ]),
          isNullable: true,
        ),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [member, member]),
        encoding: {
          'metadata': _encoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
          ),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$metadataMultipartValue = _mergeMultipartPropertyValues([
    body.shared.metadata?.parameterProperties(allowEmpty: true),
    body.shared2.metadata?.parameterProperties(allowEmpty: true),
  ], propertyName: r'metadata');
  if (_$metadataMultipartValue == null) {
    throw EncodingException(
      r'Required multipart property "metadata" is null.',
    );
  }
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'metadata').replaceAll(r'\', r'\\'),
      utf8.encode(
        _$metadataMultipartValue
            .toForm(
              r'metadata',
              explode: true,
              allowEmpty: true,
              useQueryComponent: true,
              textEncoding: utf8,
            )
            .map((entry) => '${entry.name}=${entry.value}')
            .join('&'),
      ),
      contentType: MediaType.parse(r'application/x-www-form-urlencoded'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    group('merged properties that cannot be encoded', () {
      test('HTTP throws for arrays of arrays without merging them', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _list(context, _list(context, IntegerModel(context: context))),
          ),
        ]);
        final content = _content(_allOf(context, 'Upload', [member, member]));
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: value).');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, isEmpty);
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('Dio throws for arrays of arrays without merging them', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _list(context, _list(context, IntegerModel(context: context))),
          ),
        ]);
        final content = _content(_allOf(context, 'Upload', [member, member]));
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$formData = FormData();
  throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: value).');
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$formData;
}
''';

        expect(plan.mergeHelpers, isEmpty);
        expect(
          collapseWhitespace(emit(content, backend: TransportBackend.dio)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for arrays of tuples without merging them', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _list(context, _tuple(context, [IntegerModel(context: context)])),
          ),
        ]);
        final content = _content(_allOf(context, 'Upload', [member, member]));
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'Arrays of tuples are not supported for multipart encoding (property: value).');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, isEmpty);
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for array content types it does not support', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _list(context, IntegerModel(context: context)),
          ),
        ]);
        final content = _content(
          _allOf(context, 'Upload', [member, member]),
          encoding: {
            'value': _encoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
            ),
          },
        );
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'Unsupported contentType "application/x-www-form-urlencoded" for array multipart property "value". Only application/json is supported for content-based array serialization.');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, isEmpty);
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for tuple content types it does not support', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _tuple(context, [IntegerModel(context: context)]),
          ),
        ]);
        final content = _content(
          _allOf(context, 'Upload', [member, member]),
          encoding: {
            'value': _encoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
            ),
          },
        );
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'Unsupported contentType "application/x-www-form-urlencoded" for tuple multipart property "value".');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, isEmpty);
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test(
        'throws for objects with an unsupported style without merging them',
        () {
          final member = _classWithProperties(context, 'Shared', [
            _property(context, 'value', _classModel(context, 'Details')),
          ]);
          final content = _content(
            _allOf(context, 'Upload', [member, member]),
            encoding: {
              'value': _encoding(
                style: EncodingStyle.spaceDelimited,
                explode: true,
              ),
            },
          );
          final plan = MultipartBodyPlanner(
            backend: TransportBackend.http,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true);
          const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  throw EncodingException(r'spaceDelimited encoding of objects with explode: true is not defined by the specification (property: value).');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

          expect(plan.mergeHelpers, isEmpty);
          expect(
            collapseWhitespace(emit(content)),
            collapseWhitespace(format(expected)),
          );
        },
      );

      test('still merges a sibling list', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'tags',
            _list(context, StringModel(context: context)),
          ),
          _property(
            context,
            'value',
            _list(context, _list(context, IntegerModel(context: context))),
          ),
        ]);
        final content = _content(_allOf(context, 'Upload', [member, member]));
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$tagsMultipartValue = _mergeMultipartLists([
    body.shared.tags,
    body.shared2.tags,
  ], propertyName: r'tags')!;
  for (final item in _$tagsMultipartValue) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'tags').replaceAll(r'\', r'\\'),
        utf8.encode(item),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: value).');
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, {MultipartMergeHelper.lists});
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for optional arrays of arrays only when a value is set', () {
        final member = _classWithProperties(context, 'Shared', [
          _property(
            context,
            'value',
            _list(context, _list(context, IntegerModel(context: context))),
            isRequired: false,
          ),
        ]);
        final content = _content(_allOf(context, 'Upload', [member, member]));
        final plan = MultipartBodyPlanner(
          backend: TransportBackend.http,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true);
        const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$valueMultipartValue = _mergeMultipartLists([
    body.shared.value,
    body.shared2.value,
  ], propertyName: r'value');
  if (_$valueMultipartValue != null) {
    throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: value).');
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';

        expect(plan.mergeHelpers, {MultipartMergeHelper.lists});
        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(format(expected)),
        );
      });
    });

    group('tuples', () {
      final integer = IntegerModel(context: context);
      final string = StringModel(context: context);
      final binary = BinaryModel(context: context);
      final pet = _classModel(context, 'Pet');

      TupleModel nullableTuple(List<Model> models) {
        final tuple = _tuple(context, models);
        for (final element in tuple.elements) {
          element.isNullable = true;
        }
        return tuple;
      }

      test('send one part per position with a content type that fits it', () {
        expectPropertyCode(_tuple(context, [integer, pet, binary]), r'''
  {
    final (e0, e1, e2) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e0.toString()),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e1.toJson())),
        
        contentType: MediaType.parse(r'application/json'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        e2.toBytes(),
        filename: (e2.fileName ?? r'value').replaceAll(r'\', r'\\'),
        contentType: MediaType.parse(r'application/octet-stream'),
      ),
    );
  }''');
      });

      test('send the same parts through FormData', () {
        final content = multipartContentFixture(context, [
          multipartPartFixture(
            name: 'value',
            model: _tuple(context, [integer, pet]),
          ),
        ]);

        expect(
          collapseWhitespace(emit(content, backend: TransportBackend.dio)),
          collapseWhitespace(
            format(r'''
Object? test() {
  final _$formData = FormData();
  {
    final (e0, e1) = body.value;
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), e0.toString()),
    );
    _$formData.files.add(
      MapEntry(
        (r'value').replaceAll(r'\', r'\\'),
        MultipartFile.fromString(
          jsonEncode(e1.toJson()),
          contentType: DioMediaType.parse(r'application/json'),
        ),
      ),
    );
  }
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$formData;
}
'''),
          ),
        );
      });

      test('leave off missing positions unless rest items follow', () {
        expectPropertyCode(
          _tuple(
            context,
            [integer, string, pet],
            requiredCount: 1,
            rest: integer,
          ),
          r'''
  {
    final (e0, e1, e2, rest: rest) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e0.toString()),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    if (e1 != null || e2 != null || rest.isNotEmpty) {
      _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e1 ?? ''),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    }
    if (e2 != null || rest.isNotEmpty) {
      _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e2?.toJson())),
        
        contentType: MediaType.parse(r'application/json'),
      ),
    );
    }
    for (final item in rest) {
      _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(item.toString()),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    }
  }''',
        );
      });

      test('send null as empty text or JSON null and reject a null file', () {
        expectPropertyCode(nullableTuple([integer, pet, binary]), r'''
  {
    final (e0, e1, e2) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e0 == null ? '' : e0.toString()),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e1?.toJson())),
        
        contentType: MediaType.parse(r'application/json'),
      ),
    );
    if (e2 == null) {
      throw EncodingException(r'Position 2 of multipart property "value" is null, but a file cannot be left out.');
    }
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        e2.toBytes(),
        filename: (e2.fileName ?? r'value').replaceAll(r'\', r'\\'),
        contentType: MediaType.parse(r'application/octet-stream'),
      ),
    );
  }''');
      });

      test('encode every position as JSON for a JSON content type', () {
        expectPropertyCode(
          _tuple(context, [integer, string]),
          r'''
  {
    final (e0, e1) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e0)),
        
        contentType: MediaType.parse(r'application/vnd.items+json'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e1)),
        
        contentType: MediaType.parse(r'application/vnd.items+json'),
      ),
    );
  }''',
          encoding: _encoding(
            contentType: ContentType.json,
            rawContentType: 'application/vnd.items+json',
          ),
        );
      });

      test('send one joined part when explode is false', () {
        expectPropertyCode(
          _tuple(context, [integer, string]),
          r'''
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(
          switch (body.value) {
            (final e0, final e1) => [e0.toString(), e1],
          }.join('|'),
        ),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );''',
          encoding: _encoding(
            style: EncodingStyle.pipeDelimited,
            explode: false,
          ),
        );
      });

      test('send every position as text when explode is true', () {
        expectPropertyCode(_tuple(context, [integer, string]), r'''
    for (final item in switch (body.value) {
      (final e0, final e1) => [e0.toString(), e1],
    }) {
      _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(item),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
      });

      test('send an object as JSON when explode is true', () {
        expectPropertyCode(_tuple(context, [integer, pet]), r'''
  {
    final (e0, e1) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e0.toString()),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e1.toJson())),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
      });

      test('send a nested array as one JSON part', () {
        expectPropertyCode(
          _tuple(context, [
            _list(context, integer),
            _tuple(context, [string]),
          ]),
          r'''
  {
    final (e0, e1) = body.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(e0)),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(jsonEncode(switch (e1) { (final e0,) => [e0] })),
        contentType: MediaType.parse(r'application/json'),
      ),
    );
  }''',
        );
      });

      test('mark only the base64 positions as base64', () {
        final content = multipartContentFixture(context, [
          multipartPartFixture(
            name: 'value',
            model: _tuple(context, [integer, Base64Model(context: context)]),
          ),
        ]);

        expect(
          collapseWhitespace(emit(content)),
          collapseWhitespace(
            format(r'''
Object? test() {
  final _$multipartParts = <TonikMultipartPart>[];
  {
    final (e0, e1) = body.value;
    _$multipartParts.add(
      TonikMultipartPart(
        name: r'value',
        bytes: utf8.encode(e0.toString()),
        contentType: r'text/plain',
      ),
    );
    _$multipartParts.add(
      TonikMultipartPart(
        name: r'value',
        bytes: ascii.encode(e1.toBase64String()),
        contentType: r'application/octet-stream',
        filename: e1.fileName ?? r'value',
        headers: <String, String>{r'Content-Transfer-Encoding': r'base64'},
      ),
    );
  }
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
'''),
          ),
        );
      });

      test('mark only the base64 positions as base64 in FormData', () {
        final content = multipartContentFixture(context, [
          multipartPartFixture(
            name: 'value',
            model: _tuple(context, [integer, Base64Model(context: context)]),
          ),
        ]);

        expect(
          collapseWhitespace(emit(content, backend: TransportBackend.dio)),
          collapseWhitespace(
            format(r'''
Object? test() {
  final _$formData = FormData();
  {
    final (e0, e1) = body.value;
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), e0.toString()),
    );
    _$formData.files.add(
      MapEntry(
        (r'value').replaceAll(r'\', r'\\'),
        MultipartFile.fromBytes(
          ascii.encode(e1.toBase64String()),
          filename: (e1.fileName ?? r'value').replaceAll(r'\', r'\\'),
          contentType: DioMediaType.parse(r'application/octet-stream'),
          headers: <String, List<String>>{
            r'Content-Transfer-Encoding': [r'base64'],
          },
        ),
      ),
    );
  }
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$formData;
}
'''),
          ),
        );
      });

      test('reject a position that permits no value', () {
        expectPropertyCode(
          _tuple(context, [
            integer,
            NeverModel(context: context, isNullable: false),
          ]),
          '''  throw EncodingException(r"Cannot encode NeverModel property 'value' - this type does not permit any value.");''',
        );
      });

      test('reject encodings that do not fit', () {
        final form = _encoding(style: EncodingStyle.form, explode: false);

        expectPropertyCode(
          _tuple(context, [integer, pet]),
          "  throw EncodingException(r'Tuples with complex positions cannot be "
          "encoded as text in multipart property \"value\".');",
          encoding: form,
        );
        expectPropertyCode(
          _tuple(context, [integer]),
          "  throw EncodingException(r'Unsupported contentType "
          '"application/x-www-form-urlencoded" for tuple multipart property '
          "\"value\".');",
          encoding: _encoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
          ),
        );
        expectPropertyCode(
          _list(context, _tuple(context, [integer])),
          "  throw EncodingException(r'Arrays of tuples are not supported for "
          "multipart encoding (property: value).');",
        );
      });
    });

    test('sends a tuple that two allOf members share once', () {
      final pair = _tuple(context, [
        IntegerModel(context: context),
        StringModel(context: context),
      ]);
      final content = _content(
        _allOf(context, 'Upload', [
          _classWithProperties(context, 'Left', [
            _property(context, 'value', pair),
          ]),
          _classWithProperties(context, 'Right', [
            _property(context, 'value', pair),
          ]),
        ]),
      );

      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(
          format(r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final AnonymousModel _$valueMultipartValue = _mergeMultipartValues([
    body.left.value,
    body.right.value,
  ], propertyName: r'value');
  {
    final (e0, e1) = _$valueMultipartValue;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e0.toString()),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'value').replaceAll(r'\', r'\\'),
        utf8.encode(e1),
        
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
'''),
        ),
      );
    });

    test('defers duplicate tuples that differ in one position or in the rest '
        'model to runtime', () {
      AllOfModel root(Model left, Model right) => _allOf(context, 'Upload', [
        _classWithProperties(context, 'Left', [
          _property(context, 'pair', left),
        ]),
        _classWithProperties(context, 'Right', [
          _property(context, 'pair', right),
        ]),
      ]);
      final integer = IntegerModel(context: context);
      final string = StringModel(context: context);
      final pair = _tuple(context, [integer, string]);

      for (final other in [
        _tuple(context, [string, integer]),
        _tuple(context, [integer]),
        _tuple(context, [integer, string], requiredCount: 1),
        _tuple(context, [integer, string], rest: string),
      ]) {
        expectRuntimeEncodingError(
          _content(root(pair, other)),
          'Multipart property "pair" has incompatible definitions '
          '(TupleModel and TupleModel).',
        );
      }
    });

    test('defers incompatible nested duplicate definitions to runtime', () {
      final leftMetadata = _classWithProperties(context, 'LeftMetadata', [
        _property(context, 'id', StringModel(context: context)),
      ]);
      final rightMetadata = _classWithProperties(context, 'RightMetadata', [
        _property(context, 'id', IntegerModel(context: context)),
      ]);
      final root = _allOf(context, 'Upload', [
        _classWithProperties(context, 'Left', [
          _property(context, 'metadata', leftMetadata, isRequired: false),
        ]),
        _classWithProperties(context, 'Right', [
          _property(context, 'metadata', rightMetadata, isRequired: false),
        ]),
      ]);
      expectRuntimeEncodingError(
        _content(root),
        'Multipart property "metadata" has incompatible definitions '
        '(ClassModel and ClassModel).',
      );
    });

    test('compares nested explicit additional-properties policies', () {
      ClassModel metadata(AdditionalPropertiesPolicy policy) =>
          _classWithProperties(context, 'Metadata', [
            _property(context, 'id', StringModel(context: context)),
          ], additionalProperties: policy);

      AllOfModel root(Model left, Model right) => _allOf(context, 'Upload', [
        _classWithProperties(context, 'Left', [
          _property(context, 'metadata', left),
        ]),
        _classWithProperties(context, 'Right', [
          _property(context, 'metadata', right),
        ]),
      ]);

      final allowedString = AllowedAdditionalProperties(
        valueModel: StringModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      );
      final anotherAllowedString = AllowedAdditionalProperties(
        valueModel: StringModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      );
      final allowedInteger = AllowedAdditionalProperties(
        valueModel: IntegerModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      );

      expect(
        emit(
          _content(
            root(metadata(allowedString), metadata(anotherAllowedString)),
          ),
        ),
        contains('mergeMultipartValues'),
      );
      for (final incompatible in [
        root(metadata(allowedString), metadata(allowedInteger)),
        root(
          metadata(allowedString),
          metadata(const ForbiddenAdditionalProperties()),
        ),
      ]) {
        expectRuntimeEncodingError(
          _content(incompatible),
          'Multipart property "metadata" has incompatible definitions '
          '(ClassModel and ClassModel).',
        );
      }

      expect(
        emit(
          _content(
            root(
              _classWithProperties(context, 'ImplicitMetadata', [
                _property(context, 'id', StringModel(context: context)),
              ]),
              metadata(const ForbiddenAdditionalProperties()),
            ),
          ),
        ),
        contains('mergeMultipartValues'),
      );
    });

    test('only merges duplicate enum values from the same generated type', () {
      final shared = _stringEnum(context);
      AllOfModel root(Model left, Model right) => _allOf(context, 'Upload', [
        _classWithProperties(context, 'Left', [
          _property(context, 'status', left),
        ]),
        _classWithProperties(context, 'Right', [
          _property(context, 'status', right),
        ]),
      ]);

      expect(
        emit(_content(root(shared, shared))),
        contains('body.left.status'),
      );
      expectRuntimeEncodingError(
        _content(root(_stringEnum(context), _stringEnum(context))),
        'Multipart property "status" has incompatible definitions '
        '(EnumModel<String> and EnumModel<String>).',
      );
    });

    test('merges compatible duplicate objects without losing object style', () {
      final root = _duplicateMetadataRoot(context);
      final jsonCode = emit(_content(root));
      expect(jsonCode, contains('body.left.metadata.toJson()'));
      expect(jsonCode, contains('body.right.metadata.toJson()'));
      expect(jsonCode, contains('mergeObjects: true'));
      expect(
        jsonCode,
        contains(r'jsonEncode(encodeAnyToJson(_$metadataMultipartValue))'),
      );

      final styleContent = _content(
        root,
        encoding: {
          'metadata': _encoding(style: EncodingStyle.form, explode: true),
        },
      );
      final stylePlan = MultipartBodyPlanner(
        backend: TransportBackend.http,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(styleContent, bodyAccessor: 'body', isRequired: true);
      expect(stylePlan.mergeHelpers, {MultipartMergeHelper.propertyValues});
      final styleCode = emit(styleContent);
      expect(styleCode, contains('body.left.metadata.parameterProperties'));
      expect(styleCode, contains('body.right.metadata.parameterProperties'));
      expect(styleCode, contains('mergeMultipartPropertyValues'));
      expect(styleCode, contains('toRawStyleParts'));
      expect(styleCode, isNot(contains('jsonEncode')));

      final formCode = emit(
        _content(
          root,
          encoding: {
            'metadata': _encoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
            ),
          },
        ),
      );
      expect(formCode, contains('mergeMultipartPropertyValues'));
      expect(formCode, contains('toForm'));
    });

    test('merges the JSON of duplicate deepObject properties', () {
      final content = _content(
        _duplicateMetadataRoot(context),
        encoding: {
          'metadata': _encoding(style: EncodingStyle.deepObject, explode: true),
        },
      );
      const expected = r'''
Object? test() {
  final _$multipartFiles = <MultipartFile>[];
  final _$metadataMultipartValue = _mergeMultipartValues(
    [body.left.metadata.toJson(), body.right.metadata.toJson()],
    propertyName: r'metadata',
    mergeObjects: true,
  );
  for (final entry in encodeAnyToDeepObjectParts(
    _$metadataMultipartValue,
    r'metadata',
  )) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (entry.name).replaceAll(r'\', r'\\'),
        utf8.encode(entry.value),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''';
      expect(
        collapseWhitespace(emit(content)),
        collapseWhitespace(format(expected)),
      );
    });

    test('merges repeated mutable and immutable lists and maps in order', () {
      final list = _list(context, StringModel(context: context));
      final map = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final root = _allOf(context, 'Collections', [
        _classWithProperties(context, 'First', [
          _property(context, 'items', list),
          _property(context, 'metadata', map),
        ]),
        _classWithProperties(context, 'Second', [
          _property(context, 'items', list),
          _property(context, 'metadata', map),
        ]),
      ]);
      final mutableContent = _content(root);
      final mutablePlan = MultipartBodyPlanner(
        backend: TransportBackend.http,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(mutableContent, bodyAccessor: 'body', isRequired: true);
      expect(mutablePlan.mergeHelpers, {
        MultipartMergeHelper.lists,
        MultipartMergeHelper.dynamicValues,
      });
      final mutable = emit(mutableContent);
      expect(mutable, contains('body.first.items'));
      expect(mutable, contains('body.second.items'));
      expect(mutable, contains("propertyName: r'items'"));
      expect(mutable, contains("propertyName: r'metadata'"));
      expect(mutable, contains('mergeObjects: true'));
      expect(
        mutable,
        contains(r'jsonEncode(encodeAnyToJson(_$metadataMultipartValue))'),
      );

      final nonExploded = emit(
        _content(
          root,
          encoding: {
            'items': _encoding(style: EncodingStyle.form, explode: false),
          },
        ),
      );
      expect(nonExploded, contains('mergeMultipartLists'));
      expect(nonExploded, contains("propertyName: r'items')!"));
      expect(nonExploded, contains(r"_$itemsMultipartValue.join(',')"));

      final immutablePlanner = MultipartBodyPlanner(
        backend: TransportBackend.http,
        useImmutableCollections: true,
        nameManager: _nameManager(),
        package: 'api',
      );
      final immutablePlan = immutablePlanner.plan(
        _content(root),
        bodyAccessor: 'body',
        isRequired: true,
      );
      final method = Method(
        (builder) => builder
          ..name = 'test'
          ..body = Block.of(buildHttpMultipartBodyStatements(immutablePlan)),
      );
      final immutableCode = format('${method.accept(emitter)}');
      expect(immutableCode, contains('body.first.items.unlock'));
      expect(immutableCode, contains('body.second.metadata.unlock'));
    });
  });
}

ClassModel _classModel(Context context, String name) => ClassModel(
  name: name,
  properties: const [],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  patternProperties: const [],
  additionalPropertiesPolicy: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

ClassModel _classWithProperties(
  Context context,
  String name,
  List<Property> properties, {
  AdditionalPropertiesPolicy? additionalProperties,
  bool isNullable = false,
  bool isReadOnly = false,
}) => ClassModel(
  name: name,
  properties: properties,
  context: context,
  patternProperties: const [],
  additionalPropertiesPolicy: additionalProperties,
  isNullable: isNullable,
  isReadOnly: isReadOnly,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  isWriteOnly: false,
);

Property _property(
  Context context,
  String name,
  Model model, {
  bool isRequired = true,
  bool isNullable = false,
  bool isWriteOnly = false,
}) => Property(
  name: name,
  model: model,
  isRequired: isRequired,
  isNullable: isNullable,
  isWriteOnly: isWriteOnly,
  isDeprecated: false,
  examples: const [],
  defaultValue: null,
  isReadOnly: false,
  nameOverride: null,
  description: null,
);

AllOfModel _allOf(
  Context context,
  String name,
  List<Model> models, {
  bool isNullable = false,
}) => AllOfModel(
  name: name,
  models: models,
  context: context,
  isNullable: isNullable,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  additionalPropertiesPolicy: null,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

MultipartRequestContent _content(
  Model model, {
  Map<String, PartEncoding> encoding = const {},
}) => multipartRequestContentFixture(
  model: model,
  encoding: encoding,
  rawContentType: 'multipart/form-data',
  examples: const [],
  wireContentType: null,
  textEncoding: TextEncoding.utf8,
);

AllOfModel _duplicateMetadataRoot(Context context) =>
    _allOf(context, 'Upload', [
      _classWithProperties(context, 'Left', [
        _property(
          context,
          'metadata',
          _classWithProperties(context, 'MetadataBase', [
            _property(context, 'id', StringModel(context: context)),
          ]),
        ),
      ]),
      _classWithProperties(context, 'Right', [
        _property(
          context,
          'metadata',
          _classWithProperties(context, 'MetadataDetails', [
            _property(context, 'label', StringModel(context: context)),
          ]),
        ),
      ]),
    ]);

TupleModel _tuple(
  Context context,
  List<Model> positions, {
  int? requiredCount,
  Model? rest,
}) => TupleModel(
  name: null,
  elements: [
    for (final (index, model) in positions.indexed)
      TupleElement(
        model: model,
        isNullable: false,
        isRequired: index < (requiredCount ?? positions.length),
      ),
  ],
  rest: rest,
  isRestNullable: false,
  rejectsExtraItems: false,
  context: context,
  examples: const [],
  nameOverride: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

OneOfModel _oneOfText(Context context) => OneOfModel(
  name: 'Reference',
  models: [
    (discriminatorValue: null, model: StringModel(context: context)),
    (discriminatorValue: null, model: IntegerModel(context: context)),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

AnyOfModel _anyOfText(Context context) => AnyOfModel(
  name: 'Label',
  models: [
    (discriminatorValue: null, model: StringModel(context: context)),
    (discriminatorValue: null, model: IntegerModel(context: context)),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

AllOfModel _allOfText(Context context) => _allOf(context, 'Code', [
  StringModel(context: context),
  StringModel(context: context),
]);

TupleModel _nullableUnionTuple(Context context) {
  final tuple = _tuple(context, [_oneOfText(context)]);
  tuple.elements.single.isNullable = true;
  return tuple;
}

OneOfModel _objectOrStrings(Context context) => OneOfModel(
  name: 'OwnerOrNames',
  models: [
    (discriminatorValue: null, model: _classModel(context, 'Owner')),
    (
      discriminatorValue: null,
      model: ListModel(
        content: StringModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
    ),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

MapModel _map(
  Context context,
  Model valueModel, {
  bool isValueNullable = false,
}) => MapModel(
  valueModel: valueModel,
  context: context,
  examples: const [],
  name: null,
  nameOverride: null,
  isNullable: false,
  isValueNullable: isValueNullable,
  isReadOnly: false,
  isWriteOnly: false,
);

AllOfModel _allOfObject(Context context) => _allOf(context, 'Owner', [
  _classWithProperties(context, 'Person', [
    _property(context, 'name', StringModel(context: context)),
  ]),
  _classWithProperties(context, 'Team', [
    _property(context, 'team', StringModel(context: context)),
  ]),
]);

OneOfModel _oneOfObjects(Context context) => OneOfModel(
  name: 'Contact',
  models: [
    (discriminatorValue: null, model: _classModel(context, 'Person')),
    (discriminatorValue: null, model: _classModel(context, 'Team')),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

MultipartRequestContent _sharedContent(
  Context context,
  Model model,
  PartEncoding encoding,
) => _content(
  _allOf(context, 'Upload', [
    _classWithProperties(context, 'Left', [_property(context, 'value', model)]),
    _classWithProperties(context, 'Right', [
      _property(context, 'value', model),
    ]),
  ]),
  encoding: {'value': encoding},
);

ListModel _list(
  Context context,
  Model content, {
  bool isContentNullable = false,
}) => ListModel(
  content: content,
  context: context,
  examples: const [],
  name: null,
  nameOverride: null,
  isNullable: false,
  isContentNullable: isContentNullable,
  isReadOnly: false,
  isWriteOnly: false,
);

EnumModel<String> _stringEnum(Context context) => EnumModel(
  name: 'StringValue',
  values: {const EnumEntry(value: 'value', nameOverride: null)},
  isNullable: false,
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  defaultValue: null,
  fallbackValue: null,
  isReadOnly: false,
  isWriteOnly: false,
);

EnumModel<int> _integerEnum(Context context) => EnumModel(
  name: 'IntegerValue',
  values: {const EnumEntry(value: 1, nameOverride: null)},
  isNullable: false,
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  defaultValue: null,
  fallbackValue: null,
  isReadOnly: false,
  isWriteOnly: false,
);

PartEncoding _encoding({
  ContentType? contentType,
  String? rawContentType,
  String? wireContentType,
  TextEncoding textEncoding = TextEncoding.utf8,
  EncodingStyle? style,
  bool? explode,
  bool? allowReserved,
}) => PartEncoding(
  contentType: contentType,
  rawContentType: rawContentType,
  wireContentType: wireContentType ?? rawContentType,
  textEncoding: textEncoding,
  headers: null,
  style: style,
  explode: explode,
  allowReserved: allowReserved,
);

NameManager _nameManager() => NameManager(
  generator: NameGenerator(),
  stableModelSorter: StableModelSorter(),
);
