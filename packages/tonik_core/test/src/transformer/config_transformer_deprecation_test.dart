import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  const transformer = ConfigTransformer();

  group('ConfigTransformer/deprecation/operations', () {
    late Context ctx;
    late Tag tag;
    late Operation deprecatedOp;
    late Operation nonDeprecatedOp;
    late ApiDocument document;

    setUp(() {
      ctx = Context.initial();
      tag = Tag(
        name: 'test',
        summary: null,
        description: 'Test tag',
        nameOverride: null,
      );

      deprecatedOp = Operation(
        operationId: 'deprecatedOp',
        context: ctx.push('paths').push('/deprecated').push('get'),
        path: '/deprecated',
        method: HttpMethod.get,
        tags: {tag},
        isDeprecated: true,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      nonDeprecatedOp = Operation(
        operationId: 'normalOp',
        context: ctx.push('paths').push('/normal').push('get'),
        path: '/normal',
        method: HttpMethod.get,
        tags: {tag},
        isDeprecated: false,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {deprecatedOp, nonDeprecatedOp},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );
    });

    test('annotate mode keeps all operations unchanged', () {
      const config = TonikConfig.defaults;
      final result = transformer.apply(document, config);

      expect(result.operations, hasLength(2));
      expect(result.operations.contains(deprecatedOp), isTrue);
      expect(result.operations.contains(nonDeprecatedOp), isTrue);

      expect(identical(result.operations, document.operations), isTrue);

      final deprecatedResult = result.operations.firstWhere(
        (op) => op.operationId == 'deprecatedOp',
      );
      expect(deprecatedResult.isDeprecated, isTrue);
      expect(identical(deprecatedResult, deprecatedOp), isTrue);

      final normalResult = result.operations.firstWhere(
        (op) => op.operationId == 'normalOp',
      );
      expect(normalResult.isDeprecated, isFalse);
      expect(identical(normalResult, nonDeprecatedOp), isTrue);
    });

    test('exclude mode removes deprecated operations', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          operations: DeprecatedHandling.exclude,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      expect(result.operations, hasLength(1));
      expect(result.operations.contains(nonDeprecatedOp), isTrue);
      expect(result.operations.contains(deprecatedOp), isFalse);
      expect(identical(result.operations.single, nonDeprecatedOp), isTrue);
    });

    test('ignore mode sets isDeprecated to false for all operations', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          operations: DeprecatedHandling.ignore,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      expect(result.operations, hasLength(2));
      expect(result.operations.contains(deprecatedOp), isTrue);
      expect(result.operations.contains(nonDeprecatedOp), isTrue);

      expect(
        identical(
          deprecatedOp,
          result.operations.firstWhere(
            (op) => op.operationId == 'deprecatedOp',
          ),
        ),
        isTrue,
      );
      expect(deprecatedOp.isDeprecated, isFalse);
      expect(nonDeprecatedOp.isDeprecated, isFalse);
    });

    test('default config (annotate) does not modify operations', () {
      const config = TonikConfig.defaults;
      final result = transformer.apply(document, config);

      expect(identical(result.operations, document.operations), isTrue);
      expect(deprecatedOp.isDeprecated, isTrue);
      expect(nonDeprecatedOp.isDeprecated, isFalse);
    });

    test('handles empty operations set', () {
      final emptyDoc = ApiDocument(
        title: 'Empty API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          operations: DeprecatedHandling.exclude,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(emptyDoc, config);

      expect(result.operations, isEmpty);
    });

    test('handles operations with no deprecated items in exclude mode', () {
      final onlyNormalDoc = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {nonDeprecatedOp},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          operations: DeprecatedHandling.exclude,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(onlyNormalDoc, config);

      expect(result.operations, hasLength(1));
      expect(result.operations.contains(nonDeprecatedOp), isTrue);
    });
  });

  group('ConfigTransformer/deprecation/schemas', () {
    late Context ctx;
    late ClassModel deprecatedClass;
    late ClassModel nonDeprecatedClass;
    late EnumModel<String> deprecatedEnum;
    late EnumModel<String> nonDeprecatedEnum;
    late AliasModel deprecatedAlias;
    late AliasModel nonDeprecatedAlias;
    late ApiDocument document;

    setUp(() {
      ctx = Context.initial();

      deprecatedClass = ClassModel(
        name: 'DeprecatedClass',
        context: ctx.push('components').push('schemas').push('DeprecatedClass'),
        description: 'A deprecated class',
        isDeprecated: true,
        properties: const [],
        examples: const [],
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      nonDeprecatedClass = ClassModel(
        name: 'NormalClass',
        context: ctx.push('components').push('schemas').push('NormalClass'),
        description: 'A normal class',
        isDeprecated: false,
        properties: const [],
        examples: const [],
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      deprecatedEnum = EnumModel<String>(
        name: 'DeprecatedEnum',
        context: ctx.push('components').push('schemas').push('DeprecatedEnum'),
        description: 'A deprecated enum',
        isDeprecated: true,
        isNullable: false,
        values: const {},
        examples: const [],
        nameOverride: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      nonDeprecatedEnum = EnumModel<String>(
        name: 'NormalEnum',
        context: ctx.push('components').push('schemas').push('NormalEnum'),
        description: 'A normal enum',
        isDeprecated: false,
        isNullable: false,
        values: const {},
        examples: const [],
        nameOverride: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      deprecatedAlias = AliasModel(
        name: 'LegacyIdentifier',
        model: StringModel(context: ctx),
        context: ctx,
        description: 'Deprecated identifier',
        isDeprecated: true,
        examples: const [],
        nameOverride: null,
        defaultValue: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      nonDeprecatedAlias = AliasModel(
        name: 'Identifier',
        model: deprecatedAlias,
        context: ctx,
        description: null,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        defaultValue: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: {
          deprecatedClass,
          nonDeprecatedClass,
          deprecatedEnum,
          nonDeprecatedEnum,
          deprecatedAlias,
          nonDeprecatedAlias,
        },
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );
    });

    test('annotate mode keeps all schemas unchanged', () {
      const config = TonikConfig.defaults;
      final result = transformer.apply(document, config);

      expect(result.models, hasLength(6));
      expect(result.models.contains(deprecatedClass), isTrue);
      expect(result.models.contains(nonDeprecatedClass), isTrue);
      expect(result.models.contains(deprecatedEnum), isTrue);
      expect(result.models.contains(deprecatedAlias), isTrue);
      expect(result.models.contains(nonDeprecatedEnum), isTrue);
      expect(result.models.contains(nonDeprecatedAlias), isTrue);

      expect(identical(result.models, document.models), isTrue);

      expect(deprecatedClass.isDeprecated, isTrue);
      expect(deprecatedEnum.isDeprecated, isTrue);
      expect(deprecatedAlias.isDeprecated, isTrue);
      expect(nonDeprecatedClass.isDeprecated, isFalse);
      expect(nonDeprecatedEnum.isDeprecated, isFalse);
      expect(nonDeprecatedAlias.isDeprecated, isFalse);
    });

    test('exclude mode removes deprecated schemas', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          schemas: DeprecatedHandling.exclude,
          operations: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      expect(result.models, hasLength(3));
      expect(result.models.contains(nonDeprecatedClass), isTrue);
      expect(result.models.contains(nonDeprecatedEnum), isTrue);
      expect(result.models.contains(nonDeprecatedAlias), isTrue);
      expect(result.models.contains(deprecatedClass), isFalse);
      expect(result.models.contains(deprecatedEnum), isFalse);
      expect(result.models.contains(deprecatedAlias), isFalse);
      expect(nonDeprecatedAlias.model, same(deprecatedAlias));
    });

    test('ignore mode sets isDeprecated to false for all schemas', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          schemas: DeprecatedHandling.ignore,
          operations: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      expect(result.models, hasLength(6));
      expect(result.models.contains(deprecatedClass), isTrue);
      expect(result.models.contains(nonDeprecatedClass), isTrue);
      expect(result.models.contains(deprecatedEnum), isTrue);
      expect(result.models.contains(deprecatedAlias), isTrue);
      expect(result.models.contains(nonDeprecatedEnum), isTrue);
      expect(result.models.contains(nonDeprecatedAlias), isTrue);

      expect(deprecatedClass.isDeprecated, isFalse);
      expect(deprecatedEnum.isDeprecated, isFalse);
      expect(deprecatedAlias.isDeprecated, isFalse);
      expect(nonDeprecatedClass.isDeprecated, isFalse);
      expect(nonDeprecatedEnum.isDeprecated, isFalse);
      expect(nonDeprecatedAlias.isDeprecated, isFalse);
    });

    test('default config (annotate) does not modify schemas', () {
      const config = TonikConfig.defaults;
      final result = transformer.apply(document, config);

      expect(identical(result.models, document.models), isTrue);
      expect(deprecatedClass.isDeprecated, isTrue);
      expect(deprecatedEnum.isDeprecated, isTrue);
      expect(deprecatedAlias.isDeprecated, isTrue);
      expect(nonDeprecatedClass.isDeprecated, isFalse);
      expect(nonDeprecatedEnum.isDeprecated, isFalse);
      expect(nonDeprecatedAlias.isDeprecated, isFalse);
    });

    test('handles composite models', () {
      final allOfModel = AllOfModel(
        context: ctx.push('components').push('schemas').push('Combined'),
        description: 'A composite model',
        isDeprecated: true,
        models: [nonDeprecatedClass],
        examples: const [],
        name: null,
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final docWithComposite = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: {allOfModel, nonDeprecatedClass},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          schemas: DeprecatedHandling.exclude,
          operations: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(docWithComposite, config);

      expect(result.models, hasLength(1));
      expect(result.models.contains(nonDeprecatedClass), isTrue);
      expect(result.models.contains(allOfModel), isFalse);
    });

    test('handles independent operation and schema deprecation modes', () {
      final tag = Tag(
        name: 'test',
        summary: null,
        description: 'Test tag',
        nameOverride: null,
      );
      final deprecatedOp = Operation(
        operationId: 'deprecatedOp',
        context: ctx.push('paths').push('/deprecated').push('get'),
        path: '/deprecated',
        method: HttpMethod.get,
        tags: {tag},
        isDeprecated: true,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final mixedDoc = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: {deprecatedClass, nonDeprecatedClass},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {deprecatedOp},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          operations: DeprecatedHandling.exclude,
          schemas: DeprecatedHandling.ignore,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(mixedDoc, config);

      expect(result.operations, isEmpty);

      expect(result.models, hasLength(2));
      expect(deprecatedClass.isDeprecated, isFalse);
      expect(nonDeprecatedClass.isDeprecated, isFalse);
    });
  });

  group('ConfigTransformer/deprecation/parameters', () {
    late Context ctx;
    late Tag tag;
    late QueryParameterObject deprecatedQuery;
    late QueryParameterObject normalQuery;
    late PathParameterObject deprecatedPath;
    late PathParameterObject normalPath;
    late RequestHeaderObject deprecatedHeader;
    late RequestHeaderObject normalHeader;
    late CookieParameterObject deprecatedCookie;
    late CookieParameterObject normalCookie;
    late CookieParameterAlias deprecatedCookieAlias;
    late CookieParameterAlias normalCookieAlias;
    late Operation operation;
    late ApiDocument document;

    setUp(() {
      ctx = Context.initial();
      tag = Tag(
        name: 'test',
        summary: null,
        description: 'Test tag',
        nameOverride: null,
      );

      final stringModel = ClassModel(
        name: 'String',
        context: ctx,
        isDeprecated: false,
        properties: const [],
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      deprecatedQuery = QueryParameterObject(
        name: 'deprecatedFilter',
        rawName: 'deprecatedFilter',
        description: 'A deprecated query param',
        isRequired: false,
        isDeprecated: true,
        allowEmptyValue: false,
        allowReserved: false,
        explode: true,
        model: stringModel,
        encoding: QueryParameterEncoding.form,
        context: ctx.push('parameters').push('deprecatedFilter'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      normalQuery = QueryParameterObject(
        name: 'normalFilter',
        rawName: 'normalFilter',
        description: 'A normal query param',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        allowReserved: false,
        explode: true,
        model: stringModel,
        encoding: QueryParameterEncoding.form,
        context: ctx.push('parameters').push('normalFilter'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      deprecatedPath = PathParameterObject(
        name: 'deprecatedId',
        rawName: 'deprecatedId',
        description: 'A deprecated path param',
        isRequired: true,
        isDeprecated: true,
        allowEmptyValue: false,
        explode: false,
        model: stringModel,
        encoding: PathParameterEncoding.simple,
        context: ctx.push('parameters').push('deprecatedId'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      normalPath = PathParameterObject(
        name: 'normalId',
        rawName: 'normalId',
        description: 'A normal path param',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: stringModel,
        encoding: PathParameterEncoding.simple,
        context: ctx.push('parameters').push('normalId'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      deprecatedHeader = RequestHeaderObject(
        name: 'X-Deprecated-Header',
        rawName: 'X-Deprecated-Header',
        description: 'A deprecated header',
        isRequired: false,
        isDeprecated: true,
        allowEmptyValue: false,
        explode: false,
        model: stringModel,
        encoding: HeaderParameterEncoding.simple,
        context: ctx.push('headers').push('X-Deprecated-Header'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      normalHeader = RequestHeaderObject(
        name: 'X-Normal-Header',
        rawName: 'X-Normal-Header',
        description: 'A normal header',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: stringModel,
        encoding: HeaderParameterEncoding.simple,
        context: ctx.push('headers').push('X-Normal-Header'),
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      deprecatedCookie = CookieParameterObject(
        name: 'legacyCookie',
        rawName: 'legacy-cookie',
        description: 'Deprecated cookie',
        isRequired: false,
        isDeprecated: true,
        explode: true,
        model: stringModel,
        encoding: CookieParameterEncoding.form,
        context: ctx,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );
      normalCookie = CookieParameterObject(
        name: 'sessionCookie',
        rawName: 'session-cookie',
        description: null,
        isRequired: false,
        isDeprecated: false,
        explode: true,
        model: stringModel,
        encoding: CookieParameterEncoding.form,
        context: ctx,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );
      deprecatedCookieAlias = CookieParameterAlias(
        name: 'legacySession',
        parameter: deprecatedCookie.resolve(),
        context: ctx,
        description: 'Alias description',
      );
      normalCookieAlias = CookieParameterAlias(
        name: 'session',
        parameter: normalCookie,
        context: ctx,
        description: null,
      );

      operation = Operation(
        operationId: 'testOp',
        context: ctx.push('paths').push('/test').push('get'),
        path: '/test/{deprecatedId}/{normalId}',
        method: HttpMethod.get,
        tags: {tag},
        isDeprecated: false,
        headers: {deprecatedHeader, normalHeader},
        queryParameters: {deprecatedQuery, normalQuery},
        pathParameters: {deprecatedPath, normalPath},
        cookieParameters: {
          deprecatedCookie,
          normalCookie,
          deprecatedCookieAlias,
          normalCookieAlias,
        },
        responses: const {},
        securitySchemes: const {},
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {operation},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );
    });

    test('annotate mode keeps all parameters unchanged', () {
      const config = TonikConfig.defaults;
      final result = transformer.apply(document, config);

      final op = result.operations.single;

      expect(op.queryParameters, hasLength(2));
      expect(deprecatedQuery.isDeprecated, isTrue);
      expect(normalQuery.isDeprecated, isFalse);

      expect(op.pathParameters, hasLength(2));
      expect(deprecatedPath.isDeprecated, isTrue);
      expect(normalPath.isDeprecated, isFalse);

      expect(op.headers, hasLength(2));
      expect(deprecatedHeader.isDeprecated, isTrue);
      expect(normalHeader.isDeprecated, isFalse);

      expect(op.cookieParameters, {
        deprecatedCookie,
        normalCookie,
        deprecatedCookieAlias,
        normalCookieAlias,
      });
      expect(deprecatedCookie.isDeprecated, isTrue);
      expect(deprecatedCookieAlias.resolve().isDeprecated, isTrue);
      expect(normalCookie.isDeprecated, isFalse);
      expect(normalCookieAlias.resolve().isDeprecated, isFalse);
    });

    test('exclude mode removes deprecated parameters', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          parameters: DeprecatedHandling.exclude,
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      final op = result.operations.single;

      expect(op.queryParameters, hasLength(1));
      expect(op.queryParameters.contains(normalQuery), isTrue);
      expect(op.queryParameters.contains(deprecatedQuery), isFalse);

      expect(op.pathParameters, hasLength(1));
      expect(op.pathParameters.contains(normalPath), isTrue);
      expect(op.pathParameters.contains(deprecatedPath), isFalse);

      expect(op.headers, hasLength(1));
      expect(op.headers.contains(normalHeader), isTrue);
      expect(op.headers.contains(deprecatedHeader), isFalse);

      expect(op.cookieParameters, {normalCookie, normalCookieAlias});
      expect(deprecatedCookieAlias.resolve().isDeprecated, isTrue);
    });

    test('ignore mode sets isDeprecated to false for all parameters', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          parameters: DeprecatedHandling.ignore,
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final result = transformer.apply(document, config);

      final op = result.operations.single;

      expect(op.queryParameters, hasLength(2));
      expect(deprecatedQuery.isDeprecated, isFalse);
      expect(normalQuery.isDeprecated, isFalse);

      expect(op.pathParameters, hasLength(2));
      expect(deprecatedPath.isDeprecated, isFalse);
      expect(normalPath.isDeprecated, isFalse);

      expect(op.headers, hasLength(2));
      expect(deprecatedHeader.isDeprecated, isFalse);
      expect(normalHeader.isDeprecated, isFalse);

      expect(op.cookieParameters, hasLength(4));
      expect(op.cookieParameters, contains(normalCookieAlias));
      expect(deprecatedCookie.isDeprecated, isFalse);
      expect(normalCookie.isDeprecated, isFalse);
      final ignoredAlias = op.cookieParameters
          .whereType<CookieParameterObject>()
          .singleWhere((cookie) => cookie.name == 'legacySession');
      expect(ignoredAlias.isDeprecated, isFalse);
      expect(ignoredAlias.rawName, 'legacy-cookie');
      expect(ignoredAlias.description, 'Alias description');
      expect(deprecatedCookieAlias.resolve().isDeprecated, isTrue);
    });

    test('ignore mode keeps content of undeprecated aliased parameters', () {
      const content = (
        contentType: ContentType.json,
        rawContentType: 'application/json',
        textEncoding: TextEncoding.utf8,
      );
      final model = AnyModel(context: ctx);
      final queryAlias = QueryParameterAlias(
        name: 'filterAlias',
        parameter: QueryParameterObject(
          name: 'filter',
          rawName: 'filter',
          description: null,
          isRequired: false,
          isDeprecated: true,
          allowEmptyValue: false,
          allowReserved: false,
          explode: true,
          model: model,
          encoding: QueryParameterEncoding.form,
          context: ctx,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: content,
        ),
        context: ctx,
        description: null,
      );
      final pathAlias = PathParameterAlias(
        name: 'selectorAlias',
        parameter: PathParameterObject(
          name: 'selector',
          rawName: 'selector',
          description: null,
          isRequired: true,
          isDeprecated: true,
          allowEmptyValue: false,
          explode: false,
          model: model,
          encoding: PathParameterEncoding.simple,
          context: ctx,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: content,
        ),
        context: ctx,
        description: null,
      );
      final headerAlias = RequestHeaderAlias(
        name: 'filterHeaderAlias',
        header: RequestHeaderObject(
          name: 'X-Filter',
          rawName: 'X-Filter',
          description: null,
          isRequired: false,
          isDeprecated: true,
          allowEmptyValue: false,
          explode: false,
          model: model,
          encoding: HeaderParameterEncoding.simple,
          context: ctx,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: content,
        ),
        context: ctx,
        description: null,
      );
      final cookieAlias = CookieParameterAlias(
        name: 'prefsAlias',
        parameter: CookieParameterObject(
          name: 'prefs',
          rawName: 'prefs',
          description: null,
          isRequired: false,
          isDeprecated: true,
          explode: true,
          model: model,
          encoding: CookieParameterEncoding.form,
          context: ctx,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: content,
        ),
        context: ctx,
        description: null,
      );
      final aliasedDocument = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: const {},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {
          Operation(
            operationId: 'search',
            context: ctx,
            path: '/search/{selector}',
            method: HttpMethod.get,
            tags: {tag},
            isDeprecated: false,
            headers: {headerAlias},
            queryParameters: {queryAlias},
            pathParameters: {pathAlias},
            cookieParameters: {cookieAlias},
            responses: const {},
            securitySchemes: const {},
            nameOverride: null,
            summary: null,
            description: null,
            requestBody: null,
          ),
        },
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          parameters: DeprecatedHandling.ignore,
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      final op = transformer.apply(aliasedDocument, config).operations.single;

      final query = op.queryParameters.single as QueryParameterObject;
      final path = op.pathParameters.single as PathParameterObject;
      final header = op.headers.single as RequestHeaderObject;
      final cookie = op.cookieParameters.single as CookieParameterObject;
      expect(query.isDeprecated, isFalse);
      expect(query.content, content);
      expect(path.isDeprecated, isFalse);
      expect(path.content, content);
      expect(header.isDeprecated, isFalse);
      expect(header.content, content);
      expect(cookie.isDeprecated, isFalse);
      expect(cookie.content, content);
    });
  });

  group('ConfigTransformer/deprecation/properties', () {
    late Context ctx;
    late ClassModel modelWithDeprecatedProps;
    late ClassModel modelWithoutDeprecatedProps;
    late ApiDocument document;

    setUp(() {
      ctx = Context.initial();

      final stringModel = ClassModel(
        name: 'String',
        context: ctx,
        isDeprecated: false,
        properties: const [],
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final deprecatedProp = Property(
        name: 'deprecatedField',
        model: stringModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: true,
        description: 'A deprecated property',
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
      );

      final normalProp = Property(
        name: 'normalField',
        model: stringModel,
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        description: 'A normal property',
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
      );

      final anotherNormalProp = Property(
        name: 'anotherField',
        model: stringModel,
        isRequired: false,
        isNullable: true,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );

      modelWithDeprecatedProps = ClassModel(
        name: 'ModelWithDeprecated',
        context: ctx
            .push('components')
            .push('schemas')
            .push('ModelWithDeprecated'),
        description: 'Has deprecated properties',
        isDeprecated: false,
        properties: [deprecatedProp, normalProp, anotherNormalProp],
        examples: const [],
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      modelWithoutDeprecatedProps = ClassModel(
        name: 'NormalModel',
        context: ctx.push('components').push('schemas').push('NormalModel'),
        description: 'Only normal properties',
        isDeprecated: false,
        properties: [normalProp],
        examples: const [],
        nameOverride: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      document = ApiDocument(
        title: 'Test API',
        version: '1.0.0',
        models: {modelWithDeprecatedProps, modelWithoutDeprecatedProps},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: const {},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );
    });

    test('annotate mode keeps all properties unchanged', () {
      const config = TonikConfig.defaults;

      transformer.apply(document, config);

      expect(modelWithDeprecatedProps.properties, hasLength(3));
      expect(modelWithDeprecatedProps.properties[0].isDeprecated, isTrue);
      expect(modelWithDeprecatedProps.properties[1].isDeprecated, isFalse);
      expect(modelWithDeprecatedProps.properties[2].isDeprecated, isFalse);

      expect(modelWithoutDeprecatedProps.properties, hasLength(1));
      expect(modelWithoutDeprecatedProps.properties[0].isDeprecated, isFalse);
    });

    test('exclude mode removes deprecated properties', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          properties: DeprecatedHandling.exclude,
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      transformer.apply(document, config);

      expect(modelWithDeprecatedProps.properties, hasLength(2));
      expect(
        modelWithDeprecatedProps.properties.any(
          (p) => p.name == 'deprecatedField',
        ),
        isFalse,
      );
      expect(
        modelWithDeprecatedProps.properties.any((p) => p.name == 'normalField'),
        isTrue,
      );
      expect(
        modelWithDeprecatedProps.properties.any(
          (p) => p.name == 'anotherField',
        ),
        isTrue,
      );

      expect(modelWithoutDeprecatedProps.properties, hasLength(1));
    });

    test('ignore mode sets isDeprecated to false for all properties', () {
      const config = TonikConfig(
        deprecated: DeprecatedConfig(
          properties: DeprecatedHandling.ignore,
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
        ),
        nameOverrides: NameOverridesConfig(
          schemas: {},
          properties: {},
          operations: {},
          parameters: {},
          enums: {},
          tags: {},
        ),
        contentTypes: {},
        contentMediaTypes: {},
        filter: FilterConfig(
          includeTags: [],
          excludeTags: [],
          excludeOperations: [],
          excludeSchemas: [],
        ),
        enums: EnumConfig(
          generateUnknownCase: false,
          unknownCaseName: 'unknown',
        ),
        transport: TransportConfig(backend: TransportBackend.dio),
        useImmutableCollections: false,
        workerCount: 0,
      );

      transformer.apply(document, config);

      expect(modelWithDeprecatedProps.properties, hasLength(3));
      for (final prop in modelWithDeprecatedProps.properties) {
        expect(prop.isDeprecated, isFalse);
      }

      expect(modelWithoutDeprecatedProps.properties, hasLength(1));
      expect(modelWithoutDeprecatedProps.properties[0].isDeprecated, isFalse);
    });
  });
}
