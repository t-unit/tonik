import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/http/http_headers_generator.dart';

void main() {
  late Context context;
  late HttpHeadersGenerator generator;
  late DartEmitter emitter;
  late String Function(String, {Object? uri}) format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
    format = DartFormatter(languageVersion: DartFormatter.latestLanguageVersion)
        .format;
    generator = HttpHeadersGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'test_package',
    );
  });

  test('emits the default Accept header', () {
    final method = generator.generateHeadersMethod(
      _operation(context),
      const [],
      const [],
    );

    const expected = r'''
Map<String, String> _options() {
  final _$headers = <String, String>{};
  _$headers['Accept'] = r'*/*';
  return _$headers;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('sets content type only when an optional body is present', () {
    final method = generator.generateHeadersMethod(
      _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'payload',
          context: context,
          description: null,
          isRequired: false,
          content: {
            ModelRequestContent(
              model: StringModel(context: context),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        ),
      ),
      const [],
      const [],
    );

    const expected = r'''
Map<String, String> _options({String? body}) {
  final _$contentType = body == null ? null : r'application/json';
  final _$headers = <String, String>{};
  _$headers['Accept'] = r'*/*';
  if (_$contentType != null) {
    _$headers[r'Content-Type'] = _$contentType;
  }
  return _$headers;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('sets content type directly for required non-multipart variants', () {
    final method = generator.generateHeadersMethod(
      _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'payload',
          context: context,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: StringModel(context: context),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            ModelRequestContent(
              model: StringModel(context: context),
              contentType: ContentType.json,
              rawContentType: 'application/merge-patch+json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        ),
      ),
      const [],
      const [],
    );

    const expected = r'''
Map<String, String> _options({required Payload body}) {
  final _$contentType = switch (body) {
    PayloadJson _ => r'application/json',
    PayloadMergePatchJson _ => r'application/merge-patch+json',
  };
  final _$headers = <String, String>{};
  _$headers['Accept'] = r'*/*';
  _$headers[r'Content-Type'] = _$contentType;
  return _$headers;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test(
    'uses effective wire content type without changing declared identity',
    () {
      final requestBody = RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.text,
            rawContentType: 'text/plain; charset=utf-16',
            wireContentType: 'text/plain; charset=utf-8',
            examples: const [],
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );
      final method = generator.generateHeadersMethod(
        _operation(context, requestBody: requestBody),
        const [],
        const [],
      );

      const expected = r'''
Map<String, String> _options() {
  final _$headers = <String, String>{};
  _$headers['Accept'] = r'*/*';
  _$headers[r'Content-Type'] = r'text/plain; charset=utf-8';
  return _$headers;
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    },
  );

  test('preserves encoded headers and multiple cookies', () {
    final header = RequestHeaderObject(
      name: 'X-Trace',
      rawName: 'X-Trace',
      description: null,
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const RequestHeaderStyle(
        encoding: HeaderParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );
    final firstCookie = _cookie(context, 'session', isRequired: true);
    final secondCookie = _cookie(context, 'theme', isRequired: false);
    final method = generator.generateHeadersMethod(
      _operation(
        context,
        headers: {header},
        cookies: {firstCookie, secondCookie},
      ),
      [(normalizedName: 'xTrace', parameter: header)],
      [
        (normalizedName: 'session', parameter: firstCookie),
        (normalizedName: 'theme', parameter: secondCookie),
      ],
    );

    const expected = r'''
Map<String, String> _options({
  required String xTrace,
  required String session,
  String? theme,
}) {
  final _$headers = <String, String>{};
  _$headers['Accept'] = r'*/*';
  _$headers[r'X-Trace'] = xTrace.toSimple(
    explode: false,
    allowEmpty: false,
    literal: true,
  );
  final _$cookieParts = <String>[];
  _$cookieParts.addAll(
    session
        .toForm(
          r'session',
          explode: false,
          allowEmpty: true,
        textEncoding: utf8,)
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
  );
  if (theme != null) {
    _$cookieParts.addAll(
      theme
          .toForm(
            r'theme',
            explode: false,
            allowEmpty: true,
          textEncoding: utf8,)
          .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
    );
  }
  if (_$cookieParts.isNotEmpty) {
    _$headers[r'Cookie'] = _$cookieParts.join('; ');
  }
  return _$headers;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('guards required nullable headers and cookies', () {
    final nullableString = AliasModel(
      name: null,
      model: StringModel(context: context),
      context: context,
      isNullable: true,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final accept = RequestHeaderObject(
      name: 'Accept',
      rawName: 'Accept',
      description: null,
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const RequestHeaderStyle(
        encoding: HeaderParameterEncoding.simple,
        explode: false,
      ),
      model: AnyModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );
    final trace = RequestHeaderObject(
      name: 'X-Trace',
      rawName: 'X-Trace',
      description: null,
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const RequestHeaderStyle(
        encoding: HeaderParameterEncoding.simple,
        explode: false,
      ),
      model: nullableString,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );
    final cookie = CookieParameterObject(
      name: 'c',
      rawName: 'c',
      description: null,
      isRequired: true,
      isDeprecated: false,
      serialization: const CookieParameterStyle(
        encoding: CookieParameterEncoding.form,
        explode: false,
      ),
      model: nullableString,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );
    final method = generator.generateHeadersMethod(
      _operation(context, headers: {accept, trace}, cookies: {cookie}),
      [
        (normalizedName: 'accept', parameter: accept),
        (normalizedName: 'xTrace', parameter: trace),
      ],
      [(normalizedName: 'c', parameter: cookie)],
    );

    const expected = r'''
Map<String, String> _options({
  required Object? accept,
  required String? xTrace,
  required String? c,
}) {
  final _$headers = <String, String>{};
  if (accept != null) {
    _$headers[r'Accept'] = encodeAnyToSimple(
      accept,
      explode: false,
      allowEmpty: false,
      literal: true,
    );
  } else {
    _$headers['Accept'] = r'*/*';
  }
  if (xTrace != null) {
    _$headers[r'X-Trace'] = xTrace.toSimple(
      explode: false,
      allowEmpty: false,
      literal: true,
    );
  }
  final _$cookieParts = <String>[];
  if (c != null) {
    _$cookieParts.addAll(
      c.toForm(
        r'c',
        explode: false,
        allowEmpty: true,
        textEncoding: utf8,
      ).map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
    );
  }
  if (_$cookieParts.isNotEmpty) {
    _$headers[r'Cookie'] = _$cookieParts.join('; ');
  }
  return _$headers;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  group('content headers', () {
    const jsonContent = ContentSerialization(
      contentType: ContentType.json,
      textEncoding: TextEncoding.utf8,
      formEncoding: null,
    );
    const textContent = ContentSerialization(
      contentType: ContentType.text,
      textEncoding: TextEncoding.utf8,
      formEncoding: null,
    );

    ClassModel classModel(String name) => ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
      examples: const [],
      name: name,
      nameOverride: null,
      description: null,
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    AliasModel nullable(Model model) => AliasModel(
      name: null,
      model: model,
      context: context,
      isNullable: true,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    RequestHeaderObject contentHeader({
      required String rawName,
      required Model model,
      required ContentSerialization content,
      bool isRequired = true,
    }) => RequestHeaderObject(
      name: rawName,
      rawName: rawName,
      description: null,
      isRequired: isRequired,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: content,
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    String emitInClass(Method method) {
      final clazz = Class(
        (b) => b
          ..name = 'Temp'
          ..methods.add(method),
      );
      final library = Library((b) => b..body.add(clazz));
      return format(library.accept(emitter).toString());
    }

    String generate(
      List<({String normalizedName, RequestHeaderObject parameter})> headers,
    ) => emitInClass(
      generator.generateHeadersMethod(
        _operation(context, headers: {for (final h in headers) h.parameter}),
        headers,
        const [],
      ),
    );

    test('assigns json content as ASCII-safe JSON', () {
      final header = contentHeader(
        rawName: 'X-Filter',
        model: classModel('Filter'),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required Filter xFilter}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Filter'] = encodeJsonHeaderValue(xFilter.toJson());
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xFilter', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('assigns text content as the raw string', () {
      final header = contentHeader(
        rawName: 'X-Note',
        model: StringModel(context: context),
        content: textContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required String xNote}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Note'] = xNote;
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xNote', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits an optional json content header passed null', () {
      final header = contentHeader(
        rawName: 'X-Filter',
        model: classModel('Filter'),
        content: jsonContent,
        isRequired: false,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({Filter? xFilter}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            if (xFilter != null) {
              _$headers[r'X-Filter'] = encodeJsonHeaderValue(xFilter.toJson());
            }
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xFilter', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits a required nullable form content header passed null', () {
      final header = contentHeader(
        rawName: 'X-Filter',
        model: nullable(classModel('Filter')),
        content: const ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required Filter? xFilter}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            if (xFilter != null) {
              _$headers[r'X-Filter'] = xFilter
                  .toForm(
                    '',
                    explode: true,
                    allowEmpty: true,
                    useQueryComponent: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xFilter', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends JSON null for a required nullable json content header', () {
      final header = contentHeader(
        rawName: 'X-Filter',
        model: nullable(classModel('Filter')),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required Filter? xFilter}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Filter'] = encodeJsonHeaderValue(xFilter?.toJson());
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xFilter', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits a required nullable text content header passed null', () {
      final header = contentHeader(
        rawName: 'X-Note',
        model: nullable(StringModel(context: context)),
        content: textContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required String? xNote}) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            if (xNote != null) {
              _$headers[r'X-Note'] = xNote;
            }
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xNote', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('encodes json content of models the style path rejects', () {
      final pet = classModel('Pet');
      final choice = contentHeader(
        rawName: 'X-Choice',
        model: OneOfModel(
          isDeprecated: false,
          context: context,
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: pet),
          ],
          name: 'Choice',
          discriminator: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        content: jsonContent,
      );
      final either = contentHeader(
        rawName: 'X-Either',
        model: AnyOfModel(
          isDeprecated: false,
          context: context,
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: pet),
          ],
          name: 'Either',
          discriminator: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        content: jsonContent,
      );
      final combined = contentHeader(
        rawName: 'X-Combined',
        model: AllOfModel(
          isDeprecated: false,
          context: context,
          models: [pet, classModel('Owner')],
          ownMember: null,
          name: 'Combined',
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        content: jsonContent,
      );
      final pets = contentHeader(
        rawName: 'X-Pets',
        model: ListModel(
          context: context,
          content: pet,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        content: jsonContent,
      );
      final petsByName = contentHeader(
        rawName: 'X-Pets-By-Name',
        model: MapModel(
          name: null,
          valueModel: pet,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        content: jsonContent,
      );
      final extra = contentHeader(
        rawName: 'X-Extra',
        model: AnyModel(context: context),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({
            required Choice xChoice,
            required Either xEither,
            required Combined xCombined,
            required List<Pet> xPets,
            required Map<String, Pet> xPetsByName,
            required Object? xExtra,
          }) {
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Choice'] = encodeJsonHeaderValue(xChoice.toJson());
            _$headers[r'X-Either'] = encodeJsonHeaderValue(xEither.toJson());
            _$headers[r'X-Combined'] = encodeJsonHeaderValue(xCombined.toJson());
            _$headers[r'X-Pets'] = encodeJsonHeaderValue(
              xPets.map((e) => e.toJson()).toList(),
            );
            _$headers[r'X-Pets-By-Name'] = encodeJsonHeaderValue(
              xPetsByName.map((k, v) => MapEntry(k, v.toJson())),
            );
            _$headers[r'X-Extra'] = encodeJsonHeaderValue(
              encodeUnknownJson(xExtra, context: r'sendPayload.X-Extra'),
            );
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([
            (normalizedName: 'xChoice', parameter: choice),
            (normalizedName: 'xEither', parameter: either),
            (normalizedName: 'xCombined', parameter: combined),
            (normalizedName: 'xPets', parameter: pets),
            (normalizedName: 'xPetsByName', parameter: petsByName),
            (normalizedName: 'xExtra', parameter: extra),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('declares a recursive encode helper before the json content '
        'headers', () {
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
      final header = contentHeader(
        rawName: 'X-Tree',
        model: tree,
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Map<String, String> _options({required Tree xTree}) {
            late final Object? Function(Object?) _$encodeTree;
            _$encodeTree = (Object? raw) {
              if (raw is! Tree) {
                throw EncodingException(
                  'Cannot encode value as Tree (at \'sendPayload.X-Tree\'); got: '
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
            };
            final _$headers = <String, String>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Tree'] = encodeJsonHeaderValue(_$encodeTree(xTree));
            return _$headers;
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'xTree', parameter: header)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });
  });
}

Operation _operation(
  Context context, {
  RequestBody? requestBody,
  Set<RequestHeader> headers = const {},
  Set<CookieParameter> cookies = const {},
}) => Operation(
  operationId: 'sendPayload',
  path: '/payload',
  method: HttpMethod.post,
  requestBody: requestBody,
  responses: const {},
  pathParameters: const {},
  queryParameters: const {},
  headers: headers,
  cookieParameters: cookies,
  securitySchemes: const {},
  servers: const [],
  context: context,
  tags: const {},
  isDeprecated: false,
  nameOverride: null,
  summary: null,
  description: null,
);

CookieParameterObject _cookie(
  Context context,
  String name, {
  required bool isRequired,
}) => CookieParameterObject(
  name: name,
  rawName: name,
  description: null,
  isRequired: isRequired,
  isDeprecated: false,
  serialization: const CookieParameterStyle(
    encoding: CookieParameterEncoding.form,
    explode: false,
  ),
  model: StringModel(context: context),
  context: context,
  examples: const [],
  defaultValue: null,
  nameOverride: null,
);
