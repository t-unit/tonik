import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_options_generator.dart';
import 'package:tonik_generate/src/util/parameter_value_expression_builder.dart';
import 'package:tonik_generate/src/util/to_delimited_query_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_form_query_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_label_path_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_matrix_parameter_expression_generator.dart';
import 'package:tonik_generate/src/util/to_simple_value_expression_generator.dart';

void main() {
  late Context context;
  late EncodedTextModel token;
  late ListModel tokens;
  late ListModel nullableTokens;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    token = EncodedTextModel(context: context);
    tokens = ListModel(
      content: token,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    nullableTokens = ListModel(
      content: token,
      context: context,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: true,
      isReadOnly: false,
      isWriteOnly: false,
    );
  });

  String emitClass(Method method) {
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
      format('${library.accept(DartEmitter(useNullSafetySyntax: true))}'),
    );
  }

  String emitBody(Code body) => emitClass(
    Method(
      (b) => b
        ..name = 'encode'
        ..body = body,
    ),
  );

  String emitResult(Expression expression) =>
      emitBody(declareFinal('result').assign(expression).statement);

  PathParameterObject pathParameter(
    Model model,
    PathParameterEncoding encoding,
  ) => PathParameterObject(
    name: 'token',
    rawName: 'token',
    description: null,
    model: model,
    serialization: PathParameterStyle(encoding: encoding, explode: false),
    allowEmptyValue: false,
    isRequired: true,
    isDeprecated: false,
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
  );

  QueryParameterObject queryParameter(
    Model model,
    QueryParameterEncoding encoding,
  ) => QueryParameterObject(
    name: 'token',
    rawName: 'token',
    description: null,
    model: model,
    serialization: QueryParameterStyle(
      encoding: encoding,
      explode: false,
      allowReserved: false,
    ),
    allowEmptyValue: true,
    isRequired: true,
    isDeprecated: false,
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
  );

  group('simple style', () {
    test('path parameter sends the text', () {
      final result = buildToSimplePathParameterExpression(
        'token',
        pathParameter(token, PathParameterEncoding.simple),
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = token
                    .toBytes()
                    .decodeToString()
                    .toSimple(explode: false, allowEmpty: true);
              }
            }
          '''),
        ),
      );
    });

    test('header parameter sends the text unescaped', () {
      final result = buildToSimpleHeaderParameterExpression(
        'token',
        RequestHeaderObject(
          name: 'X-Trace',
          rawName: 'X-Trace',
          description: null,
          model: token,
          serialization: const RequestHeaderStyle(
            encoding: HeaderParameterEncoding.simple,
            explode: false,
          ),
          allowEmptyValue: true,
          isRequired: true,
          isDeprecated: false,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        ),
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = token
                    .toBytes()
                    .decodeToString()
                    .toSimple(explode: false, allowEmpty: true, literal: true);
              }
            }
          '''),
        ),
      );
    });

    test('nullable value sends the text when it is set', () {
      final result = buildSimpleValueExpression(
        refer('token'),
        token,
        explode: false,
        allowEmpty: true,
        isNullable: true,
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = token
                    ?.toBytes()
                    .decodeToString()
                    .toSimple(explode: false, allowEmpty: true);
              }
            }
          '''),
        ),
      );
    });

    test('list sends the text of each item', () {
      final result = buildSimpleValueExpression(
        refer('tokens'),
        tokens,
        explode: false,
        allowEmpty: true,
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = tokens
                    .map((e) => e.toBytes().decodeToString())
                    .toList()
                    .toSimple(explode: false, allowEmpty: true);
              }
            }
          '''),
        ),
      );
    });

    test('list sends a null item as empty text', () {
      final result = buildSimpleValueExpression(
        refer('tokens'),
        nullableTokens,
        explode: false,
        allowEmpty: true,
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = tokens
                    .map((e) => e?.toBytes().decodeToString() ?? '')
                    .toList()
                    .toSimple(explode: false, allowEmpty: true);
              }
            }
          '''),
        ),
      );
    });

    test('single value has no reason to throw', () {
      expect(simpleEncodingThrowReason(token), isNull);
    });

    test('list has no reason to throw', () {
      expect(simpleEncodingThrowReason(tokens), isNull);
    });
  });

  group('label style', () {
    test('path parameter sends the text', () {
      final result = buildToLabelPathParameterExpression(
        'token',
        pathParameter(token, PathParameterEncoding.label),
        explode: false,
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = token
                    .toBytes()
                    .decodeToString()
                    .toLabel(explode: false, allowEmpty: false);
              }
            }
          '''),
        ),
      );
    });

    test('list sends the text of each item', () {
      final result = buildToLabelPathParameterExpression(
        'tokens',
        pathParameter(tokens, PathParameterEncoding.label),
        explode: false,
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = tokens
                    .map((e) => e.toBytes().decodeToString())
                    .toList()
                    .toLabel(explode: false, allowEmpty: false);
              }
            }
          '''),
        ),
      );
    });
  });

  group('matrix style', () {
    test('path parameter sends the text', () {
      final result = buildMatrixParameterExpression(
        refer('token'),
        token,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = token.toBytes().decodeToString().toMatrix(
                  paramName,
                  explode: explode,
                  allowEmpty: allowEmpty,
                );
              }
            }
          '''),
        ),
      );
    });

    test('list sends the text of each item', () {
      final result = buildMatrixParameterExpression(
        refer('tokens'),
        tokens,
        paramName: refer('paramName'),
        explode: refer('explode'),
        allowEmpty: refer('allowEmpty'),
      );

      expect(
        emitResult(result.expression),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = tokens
                    .map<String>((e) => e.toBytes().decodeToString())
                    .toList()
                    .toMatrix(
                      paramName,
                      explode: explode,
                      allowEmpty: allowEmpty,
                    );
              }
            }
          '''),
        ),
      );
    });
  });

  group('form style', () {
    test('query parameter sends the text', () {
      final result = buildToFormQueryParameterCode(
        'token',
        queryParameter(token, QueryParameterEncoding.form),
      );

      expect(
        emitBody(Block.of(result.statements)),
        collapseWhitespace(
          format(r'''
            class Temp {
              encode() {
                _$entries.addAll(
                  token.toBytes().decodeToString().toForm(
                    r'token',
                    explode: false,
                    allowEmpty: true,
                    textEncoding: utf8,
                  ),
                );
              }
            }
          '''),
        ),
      );
    });

    test('query parameter list sends the text of each item', () {
      final result = buildToFormQueryParameterCode(
        'tokens',
        queryParameter(tokens, QueryParameterEncoding.form),
      );

      expect(
        emitBody(Block.of(result.statements)),
        collapseWhitespace(
          format(r'''
            class Temp {
              encode() {
                _$entries.addAll(
                  tokens
                      .map((e) => e.toBytes().decodeToString())
                      .toList()
                      .toForm(
                        r'token',
                        explode: false,
                        allowEmpty: true,
                        textEncoding: utf8,
                      ),
                );
              }
            }
          '''),
        ),
      );
    });

    test('cookie parameter sends the text', () {
      final cookie = CookieParameterObject(
        name: null,
        rawName: 'session',
        description: null,
        isRequired: true,
        isDeprecated: false,
        serialization: const CookieParameterStyle(
          encoding: CookieParameterEncoding.form,
          explode: false,
        ),
        model: token,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final generator = DioOptionsGenerator(
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'api',
      );

      final method = generator.generateOptionsMethod(
        Operation(
          operationId: 'listItems',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/items',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: {cookie},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        ),
        const [],
        [(normalizedName: 'session', parameter: cookie)],
      );

      expect(
        emitClass(method),
        collapseWhitespace(
          format(r'''
            class Temp {
              Options _options({required TonikFile session}) {
                final _$headers = <String, dynamic>{};
                _$headers['Accept'] = r'*/*';
                final _$cookieParts = <String>[];
                _$cookieParts.addAll(
                  session
                      .toBytes()
                      .decodeToString()
                      .toForm(
                        r'session',
                        explode: false,
                        allowEmpty: true,
                        textEncoding: utf8,
                      )
                      .map(
                        (e) => e.name.isEmpty
                            ? e.value
                            : '${e.name}=${e.value}',
                      ),
                );
                if (_$cookieParts.isNotEmpty) {
                  _$headers[r'Cookie'] = _$cookieParts.join('; ');
                }
                return Options(
                  method: 'GET',
                  headers: _$headers,
                  responseType: ResponseType.bytes,
                  validateStatus: (_) => true,
                );
              }
            }
          '''),
        ),
      );
    });
  });

  test('pipeDelimited query parameter list sends the text of each item', () {
    final result = buildToDelimitedQueryParameterCode(
      'tokens',
      queryParameter(tokens, QueryParameterEncoding.pipeDelimited),
      encoding: QueryParameterEncoding.pipeDelimited,
    );

    expect(
      emitBody(Block.of(result.statements)),
      collapseWhitespace(
        format(r'''
          class Temp {
            encode() {
              for (final value in tokens
                  .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                  .toList()
                  .toPipeDelimited(
                    explode: false,
                    allowEmpty: true,
                    alreadyEncoded: true,
                  )) {
                _$entries.add((name: r'token', value: value));
              }
            }
          }
        '''),
      ),
    );
  });

  group('member of oneOf, anyOf or allOf', () {
    test('single value is sent as text', () {
      final result = buildParameterValueExpression(
        refer('token'),
        token,
        context: 'Cursor',
        useImmutableCollections: false,
      );

      expect(
        emitResult(result!),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = PropertyValue.scalar(
                  token.toBytes().decodeToString(),
                );
              }
            }
          '''),
        ),
      );
    });

    test('list is sent as the text of each item', () {
      final result = buildParameterValueExpression(
        refer('tokens'),
        tokens,
        context: 'Cursor',
        useImmutableCollections: false,
      );

      expect(
        emitResult(result!),
        collapseWhitespace(
          format('''
            class Temp {
              encode() {
                final result = PropertyValue.array(
                  tokens.map((e) => e.toBytes().decodeToString()).toList(),
                );
              }
            }
          '''),
        ),
      );
    });
  });
}
