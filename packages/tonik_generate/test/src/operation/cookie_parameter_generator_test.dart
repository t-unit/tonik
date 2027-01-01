import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/parameter_name_normalizer.dart';
import 'package:tonik_generate/src/transport/dio/dio_options_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_generator.dart';

void main() {
  late DioOptionsGenerator optionsGenerator;
  late Context context;
  late DartEmitter emitter;
  late NameManager nameManager;
  late NameGenerator nameGenerator;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    optionsGenerator = DioOptionsGenerator(
      nameManager: nameManager,
      package: 'api',
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  String generate(
    List<({String normalizedName, CookieParameterObject parameter})> cookies, {
    List<({String normalizedName, RequestHeaderObject parameter})> headers =
        const [],
  }) {
    final method = optionsGenerator.generateOptionsMethod(
      Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: {for (final h in headers) h.parameter},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {for (final c in cookies) c.parameter},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      ),
      headers,
      cookies,
    );
    final clazz = Class(
      (b) => b
        ..name = 'Temp'
        ..methods.add(method),
    );
    final library = Library((b) => b..body.add(clazz));
    return format(library.accept(emitter).toString());
  }

  group('Cookie parameter normalization', () {
    test('normalizes cookie parameter names', () {
      final result = normalizeRequestParameters(
        pathParameters: {},
        queryParameters: {},
        headers: {},
        cookieParameters: {
          createCookieParameter('session_id'),
          createCookieParameter('user-token'),
        },
      );

      expect(result.cookieParameters.map((r) => r.normalizedName).toList(), [
        'sessionId',
        'userToken',
      ]);
    });

    test(
      'makes duplicates unique across parameter types including cookies',
      () {
        final result = normalizeRequestParameters(
          pathParameters: {createPathParameter('id')},
          queryParameters: {createQueryParameter('id')},
          headers: {createHeader('id')},
          cookieParameters: {createCookieParameter('id')},
        );

        expect(result.pathParameters.map((r) => r.normalizedName).toList(), [
          'idPath',
        ]);
        expect(result.queryParameters.map((r) => r.normalizedName).toList(), [
          'idQuery',
        ]);
        expect(result.headers.map((r) => r.normalizedName).toList(), [
          'idHeader',
        ]);
        expect(result.cookieParameters.map((r) => r.normalizedName).toList(), [
          'idCookie',
        ]);
      },
    );

    test('uses nameOverride for cookie parameters', () {
      final param = createCookieParameter('session_id')
        ..nameOverride = 'mySession';

      final result = normalizeRequestParameters(
        pathParameters: {},
        queryParameters: {},
        headers: {},
        cookieParameters: {param},
      );

      expect(result.cookieParameters.first.normalizedName, 'mySession');
      expect(
        result.cookieParameters.first.parameter.rawName,
        'session_id',
        reason: 'Original raw name should be preserved for Cookie header',
      );
    });

    test('handles Dart keywords in cookie names', () {
      final result = normalizeRequestParameters(
        pathParameters: {},
        queryParameters: {},
        headers: {},
        cookieParameters: {createCookieParameter('class')},
      );

      expect(result.cookieParameters.map((r) => r.normalizedName).toList(), [
        r'$class',
      ]);
    });

    test('preserves cookie parameter metadata', () {
      final result = normalizeRequestParameters(
        pathParameters: {},
        queryParameters: {},
        headers: {},
        cookieParameters: {
          createCookieParameter(
            'session',
            isRequired: true,
            isDeprecated: true,
          ),
        },
      );

      expect(result.cookieParameters.first.parameter.isRequired, isTrue);
      expect(result.cookieParameters.first.parameter.isDeprecated, isTrue);
    });
  });

  group('Cookie parameter operation generation', () {
    test('generates method parameters for cookie parameters', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'sessionId',
            rawName: 'session_id',
            description: 'Session identifier',
            isRequired: true,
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
          ),
          CookieParameterObject(
            name: 'optionalCookie',
            rawName: 'optional_cookie',
            description: 'Optional cookie',
            isRequired: false,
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
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 2);

      final requiredParam = parameters.firstWhere((p) => p.name == 'sessionId');
      expect(requiredParam.required, isTrue);
      expect(requiredParam.named, isTrue);

      final optionalParam = parameters.firstWhere(
        (p) => p.name == 'optionalCookie',
      );
      expect(optionalParam.required, isFalse);
      expect(optionalParam.named, isTrue);
    });

    test('generates deprecated annotation for deprecated cookie parameter', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'deprecatedCookie',
            rawName: 'deprecated_cookie',
            description: 'A deprecated cookie',
            isRequired: false,
            isDeprecated: true,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: StringModel(context: context),
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final parameters = generateParameters(
        operation: operation,
        nameManager: nameManager,
        package: 'api',
      );

      expect(parameters.length, 1);
      expect(parameters.first.annotations.length, 1);

      // Use object introspection for annotation.
      final annotation = parameters.first.annotations.first;
      expect(annotation, isA<InvokeExpression>());
      final invoke = annotation as InvokeExpression;
      expect(invoke.target, isA<Reference>());
      final ref = invoke.target as Reference;
      expect(ref.symbol, 'Deprecated');
      expect(ref.url, 'dart:core');
    });
  });

  group('Cookie header generation in options', () {
    test('generates Cookie header for single required cookie', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'sessionId',
            rawName: 'session_id',
            description: 'Session identifier',
            isRequired: true,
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
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'sessionId', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'sessionId',
      );
      expect(param.required, isTrue);
      expect(param.type?.accept(emitter).toString(), 'String');
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
              final _$cookieParts = <String>[];
              _$cookieParts.addAll(
                sessionId
                    .toForm( r'session_id', explode: false, allowEmpty: true, textEncoding: utf8, )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
              );
              if (_$cookieParts.isNotEmpty) {
                _$headers[r'Cookie'] = _$cookieParts.join('; ');
              }
            '''),
        ),
      );
    });

    test('generates Cookie header for multiple cookies', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'sessionId',
            rawName: 'session_id',
            description: 'Session identifier',
            isRequired: true,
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
          ),
          CookieParameterObject(
            name: 'userId',
            rawName: 'user_id',
            description: 'User identifier',
            isRequired: true,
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
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map(
            (p) => (
              normalizedName: p.rawName == 'session_id'
                  ? 'sessionId'
                  : 'userId',
              parameter: p,
            ),
          )
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      expect(method.optionalParameters, hasLength(2));

      final sessionParam = method.optionalParameters.firstWhere(
        (p) => p.name == 'sessionId',
      );
      expect(sessionParam.required, isTrue);

      final userParam = method.optionalParameters.firstWhere(
        (p) => p.name == 'userId',
      );
      expect(userParam.required, isTrue);
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
              final _$cookieParts = <String>[];
              _$cookieParts.addAll(
                sessionId
                    .toForm( r'session_id', explode: false, allowEmpty: true, textEncoding: utf8, )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
              );
              _$cookieParts.addAll(
                userId
                    .toForm( r'user_id', explode: false, allowEmpty: true, textEncoding: utf8, )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
              );
              if (_$cookieParts.isNotEmpty) {
                _$headers[r'Cookie'] = _$cookieParts.join('; ');
              }
            '''),
        ),
      );
    });

    test('generates conditional Cookie header for optional cookies', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'optionalSession',
            rawName: 'optional_session',
            description: 'Optional session',
            isRequired: false,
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
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'optionalSession', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'optionalSession',
      );
      expect(param.required, isFalse);
      expect(param.type?.accept(emitter).toString(), 'String?');
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            final _$cookieParts = <String>[];
            if (optionalSession != null) {
              _$cookieParts.addAll(
                optionalSession
                    .toForm(
                      r'optional_session',
                      explode: false,
                      allowEmpty: true,
                      textEncoding: utf8,
                    )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
              );
            }
            if (_$cookieParts.isNotEmpty) {
              _$headers[r'Cookie'] = _$cookieParts.join('; ');
            }
          '''),
        ),
      );
    });

    test('generates integer cookie parameter correctly', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'pageNum',
            rawName: 'page',
            description: 'Page number',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: IntegerModel(context: context),
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'pageNum', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'pageNum',
      );
      expect(param.required, isTrue);
      expect(param.type?.accept(emitter).toString(), 'int');
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              pageNum
                  .toForm(r'page', explode: false, allowEmpty: true, textEncoding: utf8)
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
            if (_$cookieParts.isNotEmpty) {
              _$headers[r'Cookie'] = _$cookieParts.join('; ');
            }
          '''),
        ),
      );
    });

    test('generates Cookie header for array cookie parameter', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'tags',
            rawName: 'tags',
            description: 'Tags list',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: ListModel(
              context: context,
              content: StringModel(context: context),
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
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'tags', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'tags',
      );
      expect(param.required, isTrue);
      expect(param.type?.accept(emitter).toString(), 'List<String>');
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              tags
                  .toForm(r'tags', explode: false, allowEmpty: true, textEncoding: utf8)
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
          '''),
        ),
      );
    });

    test('generates Cookie header for object cookie parameter', () {
      final classModel = ClassModel(
        name: 'UserObject',
        context: context,
        isDeprecated: false,
        properties: [
          Property(
            name: 'id',
            model: IntegerModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
          Property(
            name: 'name',
            model: StringModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ],
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'user',
            rawName: 'user',
            description: 'User object',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: classModel,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'user', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'user',
      );
      expect(param.required, isTrue);
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(
            r"_$cookieParts.addAll( user .toForm(r'user', explode: false, "
            'allowEmpty: true, textEncoding: utf8) '
            '.map((e) => e.name.isEmpty ? e.value : '
            r"'${e.name}=${e.value}'), );",
          ),
        ),
      );
    });

    test('generates Cookie header for oneOf cookie parameter', () {
      final oneOfModel = OneOfModel(
        name: 'OneOfIdentifier',
        context: context,
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'identifier',
            rawName: 'identifier',
            description: 'OneOf identifier',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: oneOfModel,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'identifier', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            _$cookieParts.addAll(
              identifier
                  .toForm( r'identifier', explode: false, allowEmpty: true, textEncoding: utf8, )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
          '''),
        ),
      );
    });

    test('generates Cookie header for anyOf cookie parameter', () {
      final anyOfModel = AnyOfModel(
        name: 'AnyOfValue',
        context: context,
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
        ],
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'value',
            rawName: 'value',
            description: 'AnyOf value',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: anyOfModel,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'value', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            _$cookieParts.addAll(
              value
                  .toForm(r'value', explode: false, allowEmpty: true, textEncoding: utf8)
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
          '''),
        ),
      );
    });

    test('generates Cookie header for allOf cookie parameter', () {
      final allOfModel = AllOfModel(
        name: 'AllOfEntity',
        context: context,
        isDeprecated: false,
        models: [
          ClassModel(
            name: 'EntityId',
            context: context,
            isDeprecated: false,
            properties: [
              Property(
                name: 'id',
                model: IntegerModel(context: context),
                isRequired: true,
                isNullable: false,
                isDeprecated: false,
                examples: const [],
                defaultValue: null,
                isReadOnly: false,
                isWriteOnly: false,
                nameOverride: null,
                description: null,
              ),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          ClassModel(
            name: 'EntityName',
            context: context,
            isDeprecated: false,
            properties: [
              Property(
                name: 'name',
                model: StringModel(context: context),
                isRequired: true,
                isNullable: false,
                isDeprecated: false,
                examples: const [],
                defaultValue: null,
                isReadOnly: false,
                isWriteOnly: false,
                nameOverride: null,
                description: null,
              ),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'entity',
            rawName: 'entity',
            description: 'AllOf entity',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: allOfModel,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'entity', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(
            r"_$cookieParts.addAll( entity .toForm(r'entity', explode: false, "
            'allowEmpty: true, textEncoding: utf8) '
            '.map((e) => e.name.isEmpty ? e.value : '
            r"'${e.name}=${e.value}'), );",
          ),
        ),
      );
    });

    test('generates encoding exception for nested object cookie parameter', () {
      final nestedClassModel = ClassModel(
        name: 'NestedProfile',
        context: context,
        isDeprecated: false,
        properties: [
          Property(
            name: 'user',
            model: ClassModel(
              name: 'UserObject',
              context: context,
              isDeprecated: false,
              properties: [
                Property(
                  name: 'id',
                  model: IntegerModel(context: context),
                  isRequired: true,
                  isNullable: false,
                  isDeprecated: false,
                  examples: const [],
                  defaultValue: null,
                  isReadOnly: false,
                  isWriteOnly: false,
                  nameOverride: null,
                  description: null,
                ),
              ],
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ],
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'profile',
            rawName: 'profile',
            description: 'Nested profile',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: nestedClassModel,
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'profile', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );

      // Nested object cookie still generates toForm - error is thrown
      // at runtime.
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(
            ".toForm( r'profile', explode: false, allowEmpty: true, "
            'textEncoding: utf8, )',
          ),
        ),
      );
    });

    test('generates Cookie header for array of integers cookie parameter', () {
      final operation = Operation(
        operationId: 'testOp',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/test',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: {
          CookieParameterObject(
            name: 'ids',
            rawName: 'ids',
            description: 'Integer IDs list',
            isRequired: true,
            isDeprecated: false,
            serialization: const CookieParameterStyle(
              encoding: CookieParameterEncoding.form,
              explode: false,
            ),
            model: ListModel(
              context: context,
              content: IntegerModel(context: context),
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
            defaultValue: null,
            nameOverride: null,
          ),
        },
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final cookies = operation.cookieParameters
          .map((p) => p.resolve())
          .map((p) => (normalizedName: 'ids', parameter: p))
          .toList();

      final method = optionsGenerator.generateOptionsMethod(
        operation,
        [],
        cookies,
      );
      final param = method.optionalParameters.firstWhere(
        (p) => p.name == 'ids',
      );
      expect(param.required, isTrue);
      expect(param.type?.accept(emitter).toString(), 'List<int>');
      final methodString = format(method.accept(emitter).toString());
      expect(
        collapseWhitespace(methodString),
        contains(
          collapseWhitespace(r'''
            _$cookieParts.addAll(
              ids
                  .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                  .toList()
                  .toForm( r'ids', explode: false, allowEmpty: true, textEncoding: utf8, alreadyEncoded: true, )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
          '''),
        ),
      );
    });
  });

  group('Content cookie generation in options', () {
    const jsonContent = ContentSerialization(
      contentType: ContentType.json,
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
      unionKeys: const {},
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

    CookieParameterObject contentCookie({
      required String rawName,
      required Model model,
      required ContentSerialization? content,
      bool isRequired = true,
    }) => CookieParameterObject(
      name: rawName,
      rawName: rawName,
      description: null,
      isRequired: isRequired,
      isDeprecated: false,
      serialization:
          content ??
          const CookieParameterStyle(
            encoding: CookieParameterEncoding.form,
            explode: true,
          ),
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('percent-encodes json content and joins it with other cookies', () {
      final filter = contentCookie(
        rawName: 'filter',
        model: classModel('Filter'),
        content: jsonContent,
      );
      final session = contentCookie(
        rawName: 'session',
        model: StringModel(context: context),
        content: null,
      );

      const expected = r'''
        class Temp {
          Options _options({required Filter filter, required String session}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'filter=' +
                  jsonEncode(
                    filter.toJson(),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
            );
            _$cookieParts.addAll(
              session
                  .toForm(
                    r'session',
                    explode: true,
                    allowEmpty: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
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
      ''';
      expect(
        collapseWhitespace(
          generate([
            (normalizedName: 'filter', parameter: filter),
            (normalizedName: 'session', parameter: session),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('percent-encodes text content with its declared charset', () {
      final note = contentCookie(
        rawName: 'note',
        model: StringModel(context: context),
        content: const ContentSerialization(
          contentType: ContentType.text,
          textEncoding: TextEncoding.latin1,
          formEncoding: null,
        ),
      );

      const expected = r'''
        class Temp {
          Options _options({required String note}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'note=' + note.uriEncode(allowEmpty: true, textEncoding: latin1),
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'note', parameter: note)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits an optional json content cookie passed null', () {
      final filter = contentCookie(
        rawName: 'filter',
        model: classModel('Filter'),
        content: jsonContent,
        isRequired: false,
      );

      const expected = r'''
        class Temp {
          Options _options({Filter? filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (filter != null) {
              _$cookieParts.add(
                r'filter=' +
                    jsonEncode(
                      filter.toJson(),
                    ).uriEncode(allowEmpty: true, textEncoding: utf8),
              );
            }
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'filter', parameter: filter)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends JSON null for a required nullable json content cookie', () {
      final filter = contentCookie(
        rawName: 'filter',
        model: nullable(classModel('Filter')),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Options _options({required Filter? filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'filter=' +
                  jsonEncode(
                    filter?.toJson(),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'filter', parameter: filter)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits a required nullable text content cookie passed null', () {
      final note = contentCookie(
        rawName: 'note',
        model: nullable(StringModel(context: context)),
        content: const ContentSerialization(
          contentType: ContentType.text,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );

      const expected = r'''
        class Temp {
          Options _options({required String? note}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (note != null) {
              _$cookieParts.add(
                r'note=' + note.uriEncode(allowEmpty: true, textEncoding: utf8),
              );
            }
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'note', parameter: note)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('percent-encodes form content as one cookie value', () {
      final filter = contentCookie(
        rawName: 'filter',
        model: classModel('Filter'),
        content: const ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );

      const expected = r'''
        class Temp {
          Options _options({required Filter filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'filter=' +
                  filter
                      .toForm(
                        '',
                        explode: true,
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      )
                      .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                      .join('&')
                      .uriEncode(allowEmpty: true, textEncoding: utf8),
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'filter', parameter: filter)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    group('form content of a map of lists', () {
      const formContent = ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );

      MapModel mapOfLists() => MapModel(
        name: null,
        valueModel: ListModel(
          content: StringModel(context: context),
          context: context,
          name: null,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('throws for a required cookie', () {
        final filter = contentCookie(
          rawName: 'filter',
          model: mapOfLists(),
          content: formContent,
        );

        const expected = r'''
        class Temp {
          Options _options({required Map<String, List<String>> filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(r'filter=' + (throw EncodingException('Unsupported model type for form encoding.')));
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
      ''';
        expect(
          collapseWhitespace(
            generate([(normalizedName: 'filter', parameter: filter)]),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for an optional cookie only when it is set', () {
        final filter = contentCookie(
          rawName: 'filter',
          model: mapOfLists(),
          content: formContent,
          isRequired: false,
        );

        const expected = r'''
        class Temp {
          Options _options({Map<String, List<String>>? filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (filter != null) { _$cookieParts.add(r'filter=' + (throw EncodingException('Unsupported model type for form encoding.'))); }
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
      ''';
        expect(
          collapseWhitespace(
            generate([(normalizedName: 'filter', parameter: filter)]),
          ),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for a required nullable cookie only when it is set', () {
        final filter = contentCookie(
          rawName: 'filter',
          model: nullable(mapOfLists()),
          content: formContent,
        );

        const expected = r'''
        class Temp {
          Options _options({required Map<String, List<String>>? filter}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (filter != null) { _$cookieParts.add(r'filter=' + (throw EncodingException('Unsupported model type for form encoding.'))); }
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
      ''';
        expect(
          collapseWhitespace(
            generate([(normalizedName: 'filter', parameter: filter)]),
          ),
          collapseWhitespace(format(expected)),
        );
      });
    });

    test('encodes json content of models the style path rejects', () {
      final pet = classModel('Pet');
      final choice = contentCookie(
        rawName: 'choice',
        model: AnyOfModel(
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
      final pets = contentCookie(
        rawName: 'pets',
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
      final petsByName = contentCookie(
        rawName: 'petsByName',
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
      final extra = contentCookie(
        rawName: 'extra',
        model: AnyModel(context: context),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Options _options({
            required Choice choice,
            required List<Pet> pets,
            required Map<String, Pet> petsByName,
            required Object? extra,
          }) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'choice=' +
                  jsonEncode(
                    choice.toJson(),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
            );
            _$cookieParts.add(
              r'pets=' +
                  jsonEncode(
                    pets.map((e) => e.toJson()).toList(),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
            );
            _$cookieParts.add(
              r'petsByName=' +
                  jsonEncode(
                    petsByName.map((k, v) => MapEntry(k, v.toJson())),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
            );
            _$cookieParts.add(
              r'extra=' +
                  jsonEncode(
                    encodeUnknownJson(extra, context: r'testOp.extra'),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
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
      ''';
      expect(
        collapseWhitespace(
          generate([
            (normalizedName: 'choice', parameter: choice),
            (normalizedName: 'pets', parameter: pets),
            (normalizedName: 'petsByName', parameter: petsByName),
            (normalizedName: 'extra', parameter: extra),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('declares a recursive encode helper shared by a json content header '
        'and cookie once', () {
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
      final treeCookie = contentCookie(
        rawName: 'tree',
        model: tree,
        content: jsonContent,
      );
      final treeHeader = RequestHeaderObject(
        name: 'X-Tree',
        rawName: 'X-Tree',
        description: null,
        serialization: jsonContent,
        model: tree,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expected = r'''
        class Temp {
          Options _options({required Tree xTree, required Tree tree}) {
            late final Object? Function(Object?) _$encodeTree;
            _$encodeTree = (Object? raw) {
              if (raw is! Tree) {
                throw EncodingException(
                  r"Cannot encode value as Tree (at 'testOp.X-Tree'); got: "
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
            };
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            _$headers[r'X-Tree'] = encodeJsonHeaderValue(_$encodeTree(xTree));
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'tree=' +
                  jsonEncode(
                    _$encodeTree(tree),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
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
      ''';
      expect(
        collapseWhitespace(
          generate(
            [(normalizedName: 'tree', parameter: treeCookie)],
            headers: [(normalizedName: 'xTree', parameter: treeHeader)],
          ),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('uses json serialization for binary and never json content', () {
      final data = contentCookie(
        rawName: 'data',
        model: BinaryModel(context: context),
        content: jsonContent,
      );
      final impossible = contentCookie(
        rawName: 'impossible',
        model: NeverModel(context: context, isNullable: false),
        content: jsonContent,
      );

      const expected = r'''
        class Temp {
          Options _options({required TonikFile data, required Never impossible}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.add(
              r'data=' +
                  jsonEncode(
                    data.toBytes().decodeToString(),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
            );
            _$cookieParts.add(
              r'impossible=' +
                  jsonEncode(
                    throw EncodingException(
                      'Cannot encode NeverModel - this type does not permit any value.',
                    ),
                  ).uriEncode(allowEmpty: true, textEncoding: utf8),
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
      ''';
      expect(
        collapseWhitespace(
          generate([
            (normalizedName: 'data', parameter: data),
            (normalizedName: 'impossible', parameter: impossible),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });
  });

  group('Cookie style generation in options', () {
    CookieParameterObject styleCookie({
      required String rawName,
      required Model model,
      required bool explode,
      CookieParameterEncoding encoding = CookieParameterEncoding.cookie,
      bool isRequired = true,
    }) => CookieParameterObject(
      name: rawName,
      rawName: rawName,
      description: null,
      isRequired: isRequired,
      isDeprecated: false,
      serialization: CookieParameterStyle(encoding: encoding, explode: explode),
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('sends a string without percent-encoding', () {
      final greeting = styleCookie(
        rawName: 'greeting',
        model: StringModel(context: context),
        explode: true,
      );

      const expected = r'''
        class Temp {
          Options _options({required String greeting}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              greeting
                  .toForm(
                    r'greeting',
                    explode: true,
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'greeting', parameter: greeting)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends an exploded list as separate pairs', () {
      final colors = styleCookie(
        rawName: 'colors',
        model: ListModel(
          context: context,
          content: StringModel(context: context),
          isContentNullable: false,
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          examples: const [],
        ),
        explode: true,
      );

      const expected = r'''
        class Temp {
          Options _options({required List<String> colors}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              colors
                  .toForm(
                    r'colors',
                    explode: true,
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'colors', parameter: colors)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends a non-exploded list as one pair', () {
      final colors = styleCookie(
        rawName: 'colors',
        model: ListModel(
          context: context,
          content: StringModel(context: context),
          isContentNullable: false,
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          examples: const [],
        ),
        explode: false,
      );

      const expected = r'''
        class Temp {
          Options _options({required List<String> colors}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              colors
                  .toForm(
                    r'colors',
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'colors', parameter: colors)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends an exploded object as separate pairs', () {
      final session = styleCookie(
        rawName: 'session',
        model: ClassModel(
          name: 'Session',
          context: context,
          isDeprecated: false,
          properties: [
            Property(
              name: 'id',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        explode: true,
      );

      const expected = r'''
        class Temp {
          Options _options({required Session session}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              session
                  .toForm(
                    r'session',
                    explode: true,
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'session', parameter: session)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends a non-exploded object as one pair', () {
      final session = styleCookie(
        rawName: 'session',
        model: ClassModel(
          name: 'Session',
          context: context,
          isDeprecated: false,
          properties: [
            Property(
              name: 'id',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        explode: false,
      );

      const expected = r'''
        class Temp {
          Options _options({required Session session}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              session
                  .toForm(
                    r'session',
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'session', parameter: session)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends an exploded map as separate pairs', () {
      final prefs = styleCookie(
        rawName: 'prefs',
        model: MapModel(
          context: context,
          valueModel: StringModel(context: context),
          isValueNullable: false,
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          examples: const [],
        ),
        explode: true,
      );

      const expected = r'''
        class Temp {
          Options _options({required Map<String, String> prefs}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              prefs
                  .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                  .toForm(
                    r'prefs',
                    explode: true,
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'prefs', parameter: prefs)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends an exploded untyped value as separate pairs', () {
      final data = styleCookie(
        rawName: 'data',
        model: AnyModel(context: context),
        explode: true,
      );

      const expected = r'''
        class Temp {
          Options _options({required Object? data}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (data != null) {
              _$cookieParts.addAll(
                encodeAnyToFormEntries(
                  data,
                  name: r'data',
                  explode: true,
                  allowEmpty: true,
                  textEncoding: utf8,
                )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .map(Uri.decodeComponent),
              );
            }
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'data', parameter: data)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits an optional cookie passed null', () {
      final greeting = styleCookie(
        rawName: 'greeting',
        model: StringModel(context: context),
        explode: true,
        isRequired: false,
      );

      const expected = r'''
        class Temp {
          Options _options({String? greeting}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            if (greeting != null) {
            _$cookieParts.addAll(
              greeting
                  .toForm(
                    r'greeting',
                    explode: true,
                    allowEmpty: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .map(Uri.decodeComponent),
            );
            }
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
      ''';
      expect(
        collapseWhitespace(
          generate([(normalizedName: 'greeting', parameter: greeting)]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'keeps percent-encoding for a form cookie next to a cookie style one',
      () {
        final token = styleCookie(
          rawName: 'token',
          model: StringModel(context: context),
          explode: true,
          encoding: CookieParameterEncoding.form,
        );
        final greeting = styleCookie(
          rawName: 'greeting',
          model: StringModel(context: context),
          explode: true,
        );

        const expected = r'''
        class Temp {
          Options _options({required String token, required String greeting}) {
            final _$headers = <String, dynamic>{};
            _$headers['Accept'] = r'*/*';
            final _$cookieParts = <String>[];
            _$cookieParts.addAll(
              token
                  .toForm(
                    r'token',
                    explode: true,
                    allowEmpty: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}'),
            );
            _$cookieParts.addAll(
              greeting
                  .toForm(
                    r'greeting',
                    explode: true,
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
              method: 'GET',
              headers: _$headers,
              responseType: ResponseType.bytes,
              validateStatus: (_) => true,
            );
          }
        }
      ''';
        expect(
          collapseWhitespace(
            generate([
              (normalizedName: 'token', parameter: token),
              (normalizedName: 'greeting', parameter: greeting),
            ]),
          ),
          collapseWhitespace(format(expected)),
        );
      },
    );
  });
}

// Helper functions to create test parameters
CookieParameterObject createCookieParameter(
  String name, {
  bool isRequired = false,
  bool isDeprecated = false,
}) {
  final context = Context.initial();
  return CookieParameterObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: isRequired,
    isDeprecated: isDeprecated,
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
}

PathParameterObject createPathParameter(
  String name, {
  bool isRequired = false,
  bool isDeprecated = false,
}) {
  final context = Context.initial();
  return PathParameterObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: isRequired,
    isDeprecated: isDeprecated,
    allowEmptyValue: false,
    serialization: const PathParameterStyle(
      encoding: PathParameterEncoding.simple,
      explode: false,
    ),
    model: StringModel(context: context),
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
  );
}

QueryParameterObject createQueryParameter(
  String name, {
  bool isRequired = false,
  bool isDeprecated = false,
}) {
  final context = Context.initial();
  return QueryParameterObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: isRequired,
    isDeprecated: isDeprecated,
    allowEmptyValue: false,
    serialization: const QueryParameterStyle(
      encoding: QueryParameterEncoding.form,
      explode: false,
      allowReserved: false,
    ),
    model: StringModel(context: context),
    context: context,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
  );
}

RequestHeaderObject createHeader(
  String name, {
  bool isRequired = false,
  bool isDeprecated = false,
}) {
  final context = Context.initial();
  return RequestHeaderObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: isRequired,
    isDeprecated: isDeprecated,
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
}
