import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/operation/path_generator.dart';
import 'package:tonik_generate/src/operation/query_generator.dart';
import 'package:tonik_generate/src/transport/dio/dio_data_generator.dart';
import 'package:tonik_generate/src/transport/dio/dio_options_generator.dart';
import 'package:tonik_generate/src/transport/http/http_body_generator.dart';

void main() {
  late Context context;
  late NameManager nameManager;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  ListModel listOf(
    Model content, {
    bool isNullable = false,
    bool isContentNullable = false,
  }) => ListModel(
    content: content,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: isNullable,
    isContentNullable: isContentNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  MapModel mapOf(Model value) => MapModel(
    valueModel: value,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  Operation buildOperation({String path = '/items', RequestBody? body}) =>
      Operation(
        operationId: 'testOp',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: path,
        method: HttpMethod.post,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: body,
      );

  String render(Method method) {
    final library = Library(
      (b) => b.body.add(
        Class(
          (b) => b
            ..name = 'Temp'
            ..methods.add(method),
        ),
      ),
    );
    return collapseWhitespace(
      format(library.accept(DartEmitter(useNullSafetySyntax: true)).toString()),
    );
  }

  String expected(String method) =>
      collapseWhitespace(format('class Temp { $method }'));

  String generatePath(
    Model model, {
    required PathParameterEncoding encoding,
    bool explode = false,
  }) => render(
    PathGenerator(
      nameManager: nameManager,
      package: 'api',
      useImmutableCollections: true,
    ).generatePathMethod(buildOperation(path: '/items/{value}'), [
      (
        normalizedName: 'value',
        parameter: PathParameterObject(
          name: null,
          rawName: 'value',
          description: null,
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          model: model,
          serialization: PathParameterStyle(
            encoding: encoding,
            explode: explode,
          ),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        ),
      ),
    ]),
  );

  String generateQuery(
    Model model, {
    required QueryParameterSerialization serialization,
    bool isRequired = true,
  }) => render(
    QueryGenerator(
      nameManager: nameManager,
      package: 'api',
      useImmutableCollections: true,
    ).generateQueryParametersMethod(buildOperation(), [
      (
        normalizedName: 'value',
        parameter: QueryParameterObject(
          name: null,
          rawName: 'value',
          description: null,
          isRequired: isRequired,
          isDeprecated: false,
          allowEmptyValue: false,
          model: model,
          serialization: serialization,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        ),
      ),
    ]),
  );

  DioOptionsGenerator optionsGenerator() => DioOptionsGenerator(
    nameManager: nameManager,
    package: 'api',
    useImmutableCollections: true,
  );

  String generateHeader(Model model, {bool isRequired = true}) => render(
    optionsGenerator().generateOptionsMethod(buildOperation(), [
      (
        normalizedName: 'value',
        parameter: RequestHeaderObject(
          name: null,
          rawName: 'X-Value',
          description: null,
          isRequired: isRequired,
          isDeprecated: false,
          allowEmptyValue: false,
          model: model,
          serialization: const RequestHeaderStyle(
            encoding: HeaderParameterEncoding.simple,
            explode: false,
          ),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        ),
      ),
    ], const []),
  );

  String generateCookie(
    Model model, {
    required CookieParameterEncoding encoding,
  }) => render(
    optionsGenerator().generateOptionsMethod(buildOperation(), const [], [
      (
        normalizedName: 'value',
        parameter: CookieParameterObject(
          name: null,
          rawName: 'value',
          description: null,
          isRequired: true,
          isDeprecated: false,
          model: model,
          serialization: CookieParameterStyle(
            encoding: encoding,
            explode: false,
          ),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        ),
      ),
    ]),
  );

  RequestBodyObject formBody(Model model) => RequestBodyObject(
    name: null,
    context: context,
    description: null,
    isRequired: true,
    content: {
      ModelRequestContent(
        model: model,
        contentType: ContentType.form,
        rawContentType: 'application/x-www-form-urlencoded',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      ),
    },
  );

  group('simple path parameter', () {
    test('keeps null items when unlocking maps in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context)), isContentNullable: true),
        encoding: PathParameterEncoding.simple,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>?> value}) {
          return [
            r'items',
            value
                .map(
                  (e) => e == null
                      ? ''
                      : e.unlock
                            .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                            .toSimple(explode: false, allowEmpty: false),
                )
                .toList()
                .toSimple(explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable list', () {
      final method = generatePath(
        listOf(StringModel(context: context)),
        encoding: PathParameterEncoding.simple,
      );

      const expectedMethod = '''
        List<String> _path({required IList<String> value}) {
          return [r'items', value.unlock.toSimple(explode: false, allowEmpty: false)];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks a nullable immutable list', () {
      final method = generatePath(
        listOf(StringModel(context: context), isNullable: true),
        encoding: PathParameterEncoding.simple,
      );

      const expectedMethod = '''
        List<String> _path({required IList<String>? value}) {
          return [
            r'items',
            (value == null
                ? r''
                : value.unlock.toSimple(explode: false, allowEmpty: false)),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable map', () {
      final method = generatePath(
        mapOf(StringModel(context: context)),
        encoding: PathParameterEncoding.simple,
        explode: true,
      );

      const expectedMethod = '''
        List<String> _path({required IMap<String, String> value}) {
          return [
            r'items',
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toSimple(explode: true, allowEmpty: false),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks each immutable map in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context))),
        encoding: PathParameterEncoding.simple,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>> value}) {
          return [
            r'items',
            value
                .map(
                  (e) => e.unlock
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                      .toSimple(explode: false, allowEmpty: false),
                )
                .toList()
                .toSimple(explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('label path parameter', () {
    test('keeps null items when unlocking maps in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context)), isContentNullable: true),
        encoding: PathParameterEncoding.label,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>?> value}) {
          return [
            r'items',
            value
                .map(
                  (e) => e == null
                      ? ''
                      : e.unlock
                            .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                            .toLabel(explode: false, allowEmpty: false),
                )
                .toList()
                .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable list', () {
      final method = generatePath(
        listOf(StringModel(context: context)),
        encoding: PathParameterEncoding.label,
      );

      const expectedMethod = '''
        List<String> _path({required IList<String> value}) {
          return [r'items', value.unlock.toLabel(explode: false, allowEmpty: false)];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable map', () {
      final method = generatePath(
        mapOf(StringModel(context: context)),
        encoding: PathParameterEncoding.label,
        explode: true,
      );

      const expectedMethod = '''
        List<String> _path({required IMap<String, String> value}) {
          return [
            r'items',
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toLabel(explode: true, allowEmpty: false),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks each immutable map in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context))),
        encoding: PathParameterEncoding.label,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>> value}) {
          return [
            r'items',
            value
                .map(
                  (e) => e.unlock
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                      .toLabel(explode: false, allowEmpty: false),
                )
                .toList()
                .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('keeps null items when unlocking lists in a list', () {
      final method = generatePath(
        listOf(listOf(StringModel(context: context)), isContentNullable: true),
        encoding: PathParameterEncoding.label,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IList<String>?> value}) {
          return [
            r'items',
            value
                .map(
                  (e) => e == null
                      ? ''
                      : e.unlock.uriEncode(
                          allowEmpty: false,
                          textEncoding: utf8,
                        ),
                )
                .toList()
                .toLabel(
                  explode: false,
                  allowEmpty: false,
                  alreadyEncoded: true,
                ),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks each immutable list in a list', () {
      final method = generatePath(
        listOf(listOf(StringModel(context: context))),
        encoding: PathParameterEncoding.label,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IList<String>> value}) {
          return [
            r'items',
            value
                .map((e) => e.unlock.uriEncode(allowEmpty: false, textEncoding: utf8))
                .toList()
                .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('matrix path parameter', () {
    test('keeps null items when unlocking maps in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context)), isContentNullable: true),
        encoding: PathParameterEncoding.matrix,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>?> value}) {
          return [
            r'items',
            value
                .map<String>(
                  (e) => e == null
                      ? ''
                      : e.unlock
                            .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                            .toMatrix(r'value', explode: false, allowEmpty: false),
                )
                .toList()
                .toMatrix(r'value', explode: false, allowEmpty: false, alreadyEncoded: true),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable list', () {
      final method = generatePath(
        listOf(StringModel(context: context)),
        encoding: PathParameterEncoding.matrix,
      );

      const expectedMethod = '''
        List<String> _path({required IList<String> value}) {
          return [
            r'items',
            value.unlock.toMatrix(r'value', explode: false, allowEmpty: false),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable map', () {
      final method = generatePath(
        mapOf(StringModel(context: context)),
        encoding: PathParameterEncoding.matrix,
        explode: true,
      );

      const expectedMethod = '''
        List<String> _path({required IMap<String, String> value}) {
          return [
            r'items',
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toMatrix(r'value', explode: true, allowEmpty: false),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks each immutable map in a list', () {
      final method = generatePath(
        listOf(mapOf(StringModel(context: context))),
        encoding: PathParameterEncoding.matrix,
      );

      const expectedMethod = '''
        List<String> _path({required IList<IMap<String, String>> value}) {
          return [
            r'items',
            value
                .map<String>(
                  (e) => e.unlock
                      .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                      .toMatrix(r'value', explode: false, allowEmpty: false),
                )
                .toList()
                .toMatrix(
                  r'value',
                  explode: false,
                  allowEmpty: false,
                  alreadyEncoded: true,
                ),
          ];
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('query parameter', () {
    test('unlocks an immutable form list', () {
      final method = generateQuery(
        listOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<String> value}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            value.unlock.toForm(
              r'value',
              explode: true,
              allowEmpty: false,
              textEncoding: utf8,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an optional immutable form list', () {
      final method = generateQuery(
        listOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
        isRequired: false,
      );

      const expectedMethod = r'''
        String? _queryParameters({IList<String>? value}) {
          final _$entries = <ParameterEntry>[];
          if (value != null) {
            _$entries.addAll(
              value.unlock.toForm(
                r'value',
                explode: true,
                allowEmpty: false,
                textEncoding: utf8,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable form map', () {
      final method = generateQuery(
        mapOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IMap<String, String> value}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toForm(
                  r'value',
                  explode: true,
                  allowEmpty: false,
                  textEncoding: utf8,
                ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable space delimited list', () {
      final method = generateQuery(
        listOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<String> value}) {
          final _$entries = <ParameterEntry>[];
          for (final value in value.unlock.toSpaceDelimited(
            explode: false,
            allowEmpty: false,
          )) {
            _$entries.add((name: r'value', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable pipe delimited list', () {
      final method = generateQuery(
        listOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<String> value}) {
          final _$entries = <ParameterEntry>[];
          for (final value in value.unlock.toPipeDelimited(
            explode: false,
            allowEmpty: false,
          )) {
            _$entries.add((name: r'value', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('encodes an immutable pipe delimited base64 list', () {
      final method = generateQuery(
        listOf(Base64Model(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<TonikFile> value}) {
          final _$entries = <ParameterEntry>[];
          for (final value in value
              .map(
                (e) => e.toBase64String().uriEncode(
                  allowEmpty: false,
                  textEncoding: utf8,
                ),
              )
              .toList()
              .toPipeDelimited(
                explode: false,
                allowEmpty: false,
                alreadyEncoded: true,
              )) {
            _$entries.add((name: r'value', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable pipe delimited map', () {
      final method = generateQuery(
        mapOf(StringModel(context: context)),
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IMap<String, String> value}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toPipeDelimited(r'value', allowEmpty: false),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable list with form content', () {
      final method = generateQuery(
        listOf(StringModel(context: context)),
        serialization: const ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<String> value}) {
          final _$entries = <ParameterEntry>[];
          _$entries.add((
            name: r'value',
            value: value.unlock
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&')
                .uriEncode(allowEmpty: false, textEncoding: utf8),
          ));
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('header parameter', () {
    test('unlocks an immutable list', () {
      final method = generateHeader(listOf(StringModel(context: context)));

      const expectedMethod = r'''
        Options _options({required IList<String> value}) {
          final _$headers = <String, dynamic>{};
          _$headers['Accept'] = r'*/*';
          _$headers[r'X-Value'] = value.unlock.toSimple(
            explode: false,
            allowEmpty: false,
            literal: true,
          );
          return Options(
            method: 'POST',
            headers: _$headers,
            responseType: ResponseType.bytes,
            validateStatus: (_) => true,
          );
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an optional immutable list', () {
      final method = generateHeader(
        listOf(StringModel(context: context)),
        isRequired: false,
      );

      const expectedMethod = r'''
        Options _options({IList<String>? value}) {
          final _$headers = <String, dynamic>{};
          _$headers['Accept'] = r'*/*';
          if (value != null) {
            _$headers[r'X-Value'] = value.unlock.toSimple(
              explode: false,
              allowEmpty: false,
              literal: true,
            );
          }
          return Options(
            method: 'POST',
            headers: _$headers,
            responseType: ResponseType.bytes,
            validateStatus: (_) => true,
          );
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable map', () {
      final method = generateHeader(mapOf(StringModel(context: context)));

      const expectedMethod = r'''
        Options _options({required IMap<String, String> value}) {
          final _$headers = <String, dynamic>{};
          _$headers['Accept'] = r'*/*';
          _$headers[r'X-Value'] = value.unlock
              .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
              .toSimple(explode: false, allowEmpty: false, literal: true);
          return Options(
            method: 'POST',
            headers: _$headers,
            responseType: ResponseType.bytes,
            validateStatus: (_) => true,
          );
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('cookie parameter', () {
    test('unlocks an immutable form list', () {
      final method = generateCookie(
        listOf(StringModel(context: context)),
        encoding: CookieParameterEncoding.form,
      );

      const expectedMethod = r'''
        Options _options({required IList<String> value}) {
          final _$headers = <String, dynamic>{};
          _$headers['Accept'] = r'*/*';
          final _$cookieParts = <String>[];
          _$cookieParts.addAll(
            value.unlock
                .toForm(
                  r'value',
                  explode: false,
                  allowEmpty: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
          );
          if (_$cookieParts.isNotEmpty) {
            _$headers[r'Cookie'] = _$cookieParts.join('; ');
          }
          return Options(
            method: 'POST',
            headers: _$headers,
            responseType: ResponseType.bytes,
            validateStatus: (_) => true,
          );
        }
      ''';

      expect(method, expected(expectedMethod));
    });

    test('unlocks an immutable cookie style map', () {
      final method = generateCookie(
        mapOf(StringModel(context: context)),
        encoding: CookieParameterEncoding.cookie,
      );

      const expectedMethod = r'''
        Options _options({required IMap<String, String> value}) {
          final _$headers = <String, dynamic>{};
          _$headers['Accept'] = r'*/*';
          final _$cookieParts = <String>[];
          _$cookieParts.addAll(
            value.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toForm(
                  r'value',
                  explode: false,
                  allowEmpty: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .map(Uri.decodeComponent),
          );
          if (_$cookieParts.isNotEmpty) {
            _$headers[r'Cookie'] = _$cookieParts.join('; ');
          }
          return Options(
            method: 'POST',
            headers: _$headers,
            responseType: ResponseType.bytes,
            validateStatus: (_) => true,
          );
        }
      ''';

      expect(method, expected(expectedMethod));
    });
  });

  group('form request body', () {
    test('unlocks an immutable list for dio', () {
      final method =
          DioDataGenerator(
            nameManager: nameManager,
            package: 'api',
            useImmutableCollections: true,
          ).generateDataMethod(
            buildOperation(
              body: formBody(listOf(StringModel(context: context))),
            ),
          );

      const expectedMethod = r'''
        Object? _data({required IList<String> body}) {
          return body.unlock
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
      ''';

      expect(render(method), expected(expectedMethod));
    });

    test('unlocks an immutable list for http', () {
      final method =
          HttpBodyGenerator(
            nameManager: nameManager,
            package: 'api',
            useImmutableCollections: true,
          ).generateBodyMethod(
            buildOperation(
              body: formBody(listOf(StringModel(context: context))),
            ),
          );

      const expectedMethod = r'''
        Object? _data({required IList<String> body}) {
          return utf8.encode(
            body.unlock
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&'),
          );
        }
      ''';

      expect(render(method), expected(expectedMethod));
    });
  });
}
