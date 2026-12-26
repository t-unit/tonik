import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_options_generator.dart';
import 'package:tonik_generate/src/transport/http_backend_generator.dart';
import 'package:tonik_generate/src/transport/operation_request_plan.dart';

void main() {
  final emitter = DartEmitter(useNullSafetySyntax: true);
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  String dioOptions(HttpMethod method) {
    final generator = DioOptionsGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'api',
    );
    final operation = Operation(
      operationId: 'copyFile',
      context: Context.initial(),
      summary: null,
      description: null,
      tags: const {},
      isDeprecated: false,
      path: '/files',
      method: method,
      headers: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );
    return format(
      generator
          .generateOptionsMethod(operation, [], [])
          .accept(emitter)
          .toString(),
    );
  }

  String httpCall(HttpMethod method) {
    final operationBase = const HttpBackendGenerator().operationBaseGenerator;
    final invocation = operationBase.executionInvocation(
      package: 'api',
      filename: operationBase.filename,
      plan: OperationRequestPlan(
        method: method,
        uri: refer('uri'),
        pathParameters: const [],
        queryParameters: const [],
        headers: const [],
        cookies: const [],
        contentType: null,
        cancellation: refer('cancellation'),
        response: ResponseRequirements(
          expectsBytes: true,
          statuses: const [],
          contentTypes: const [],
        ),
        body: const AbsentBodyPlan(),
      ),
      path: refer('path'),
      queryParameters: refer('query'),
      data: refer('data'),
      options: refer('options'),
      decode: refer('decode'),
      isVoid: false,
      isDataAsync: false,
    );
    final call = Method(
      (b) => b
        ..name = 'call'
        ..body = invocation.returned.statement,
    );
    return format(call.accept(emitter).toString());
  }

  test('Dio options use an additional HTTP method', () {
    const expected = r'''
      Options _options() {
        final _$headers = <String, dynamic>{};
        _$headers['Accept'] = r'*/*';
        return Options(
          method: 'COPY',
          headers: _$headers,
          responseType: ResponseType.bytes,
          validateStatus: (_) => true,
        );
      }
    ''';

    expect(
      collapseWhitespace(dioOptions(const HttpMethod('COPY'))),
      collapseWhitespace(expected),
    );
  });

  test('Dio options keep a dollar sign in the method literal', () {
    const expected = r'''
      Options _options() {
        final _$headers = <String, dynamic>{};
        _$headers['Accept'] = r'*/*';
        return Options(
          method: r'$COPY',
          headers: _$headers,
          responseType: ResponseType.bytes,
          validateStatus: (_) => true,
        );
      }
    ''';

    expect(
      collapseWhitespace(dioOptions(const HttpMethod(r'$COPY'))),
      collapseWhitespace(expected),
    );
  });

  test('http requests use an additional HTTP method', () {
    const expected = '''
      call() {
        return this.execute(
          cancellation: cancellation,
          prepare: () => HttpOperationRequest(
            method: 'COPY',
            path: path,
            query: query,
            data: data,
            options: options,
          ),
          decode: decode,
        );
      }
    ''';

    expect(
      collapseWhitespace(httpCall(const HttpMethod('COPY'))),
      collapseWhitespace(expected),
    );
  });

  test('http requests keep a dollar sign in the method literal', () {
    const expected = r'''
      call() {
        return this.execute(
          cancellation: cancellation,
          prepare: () => HttpOperationRequest(
            method: r'$COPY',
            path: path,
            query: query,
            data: data,
            options: options,
          ),
          decode: decode,
        );
      }
    ''';

    expect(
      collapseWhitespace(httpCall(const HttpMethod(r'$COPY'))),
      collapseWhitespace(expected),
    );
  });
}
