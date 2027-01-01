import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/operation/query_generator.dart';

void main() {
  group('QueryGenerator.generateQueryParametersMethod', () {
    late QueryGenerator generator;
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
      generator = QueryGenerator(nameManager: nameManager, package: 'api');
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    test('returns null for operation without query parameters', () {
      final operation = Operation(
        operationId: 'getUsers',
        context: context,
        summary: 'Get users',
        description: 'Gets a list of users',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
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

      const expectedMethod = r'''
        String? _queryParameters() {
          final _$entries = <ParameterEntry>[];
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(operation, []);

      expect(method, isA<Method>());
      expect(method.returns?.accept(emitter).toString(), 'String?');
      expect(method.requiredParameters, isEmpty);
      expect(method.optionalParameters, isEmpty);

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('adds parameters when query parameters exist', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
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

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters, hasLength(1));
      expect(method.optionalParameters.first.name, 'filter');
      expect(method.optionalParameters.first.type?.symbol, 'String');
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isFalse);
    });

    test('guards a required nullable form parameter', () {
      final queryParam = QueryParameterObject(
        name: 'q',
        rawName: 'q',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: AliasModel(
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
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final operation = Operation(
        operationId: 'getItem',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: '/item',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
String? _queryParameters({required String? q}) {
  final _$entries = <ParameterEntry>[];
  if (q != null) {
    _$entries.addAll(
      q.toForm(
        r'q',
        explode: false,
        allowEmpty: true,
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

      final method = generator.generateQueryParametersMethod(operation, [
        (normalizedName: 'q', parameter: queryParam),
      ]);

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes query parameters with form style (default)', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toForm(
                r'filter',
                explode: false,
                allowEmpty: true,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes pipeDelimited object query parameter via '
        'parameterProperties', () {
      final queryParam = QueryParameterObject(
        name: 'color',
        rawName: 'color',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listColors',
        context: context,
        summary: 'List colors',
        description: 'Lists colors',
        tags: const {},
        isDeprecated: false,
        path: '/colors',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required AnonymousModel color}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            color.parameterProperties(allowEmpty: true).toPipeDelimited(r'color', allowEmpty: true),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'color', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes spaceDelimited object query parameter via '
        'parameterProperties', () {
      final queryParam = QueryParameterObject(
        name: 'coord',
        rawName: 'coord',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listCoords',
        context: context,
        summary: 'List coords',
        description: 'Lists coords',
        tags: const {},
        isDeprecated: false,
        path: '/coords',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required AnonymousModel coord}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            coord.parameterProperties(allowEmpty: true).toSpaceDelimited(r'coord', allowEmpty: true),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'coord', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes query parameters with deepObject style', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.deepObject,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toDeepObject(r'filter', explode: false, allowEmpty: true),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes query parameters with delimited style', () {
      final queryParam = QueryParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Filter by tags',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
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
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (tags != null) {
            for (final value in tags.toSpaceDelimited(
              explode: false,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'tags', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes complex query parameters with deepObject style', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Complex filter',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.deepObject,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toDeepObject(r'filter', explode: false, allowEmpty: true),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes multiple parameters with different encoders', () {
      final filterParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.deepObject,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final tagsParam = QueryParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Filter by tags',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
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
      );

      final sortParam = QueryParameterObject(
        name: 'sort',
        rawName: 'sort',
        description: 'Sort order',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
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
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {filterParam, tagsParam, sortParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({
          AnonymousModel? filter,
          List<String>? tags,
          List<String>? sort,
        }) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toDeepObject(r'filter', explode: false, allowEmpty: true),
            );
          }
          if (tags != null) {
            for (final value in tags.toSpaceDelimited(
              explode: false,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (sort != null) {
            for (final value in sort.toPipeDelimited(
              explode: false,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'sort', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: filterParam),
            (normalizedName: 'tags', parameter: tagsParam),
            (normalizedName: 'sort', parameter: sortParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes parameters with explode=true', () {
      final filterParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final tagsParam = QueryParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Filter by tags',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
          allowReserved: false,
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
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {filterParam, tagsParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter, List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toForm(
                r'filter',
                explode: true,
                allowEmpty: true,
                textEncoding: utf8,
              ),
            );
          }
          if (tags != null) {
            for (final value in tags.toSpaceDelimited(
              explode: true,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: filterParam),
            (normalizedName: 'tags', parameter: tagsParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes required parameters with allowEmptyValue=false', () {
      final filterParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {filterParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required AnonymousModel filter}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            filter.toForm(
              r'filter',
              explode: false,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: filterParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes optional parameters with allowEmptyValue=false', () {
      final filterParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {filterParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toForm(
                r'filter',
                explode: false,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: filterParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles empty value validation for different types', () {
      final stringParam = QueryParameterObject(
        name: 'name',
        rawName: 'name',
        description: 'User name',
        isRequired: false,
        isDeprecated: false,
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

      final listParam = QueryParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'User tags',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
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
      );

      final numberParam = QueryParameterObject(
        name: 'age',
        rawName: 'age',
        description: 'User age',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: IntegerModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final boolParam = QueryParameterObject(
        name: 'active',
        rawName: 'active',
        description: 'User active status',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: BooleanModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {stringParam, listParam, numberParam, boolParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({
          String? name,
          List<String>? tags,
          int? age,
          bool? active,
        }) {
          final _$entries = <ParameterEntry>[];
          if (name != null) {
            _$entries.addAll(
              name.toForm(
                r'name',
                explode: false,
                allowEmpty: false,
                textEncoding: utf8,
              ),
            );
          }
          if (tags != null) {
            _$entries.addAll(
              tags.toForm(
                r'tags',
                explode: false,
                allowEmpty: false,
                textEncoding: utf8,
              ),
            );
          }
          if (age != null) {
            _$entries.addAll(
              age.toForm(r'age', explode: false, allowEmpty: false, textEncoding: utf8),
            );
          }
          if (active != null) {
            _$entries.addAll(
              active.toForm(
                r'active',
                explode: false,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'name', parameter: stringParam),
            (normalizedName: 'tags', parameter: listParam),
            (normalizedName: 'age', parameter: numberParam),
            (normalizedName: 'active', parameter: boolParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles empty value validation for class models', () {
      final classWithStringParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter results',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final classWithNumberParam = QueryParameterObject(
        name: 'range',
        rawName: 'range',
        description: 'Range filter',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listUsers',
        context: context,
        summary: 'List users',
        description: 'Lists all users with filters',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {classWithStringParam, classWithNumberParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({AnonymousModel? filter, AnonymousModel2? range}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              filter.toForm(
                r'filter',
                explode: false,
                allowEmpty: false,
                textEncoding: utf8,
              ),
            );
          }
          if (range != null) {
            _$entries.addAll(
              range.toForm(
                r'range',
                explode: false,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filter', parameter: classWithStringParam),
            (normalizedName: 'range', parameter: classWithNumberParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes different model types with different encoders', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        context: context,
        values: {
          const EnumEntry(value: 'red', nameOverride: null),
          const EnumEntry(value: 'green', nameOverride: null),
          const EnumEntry(value: 'blue', nameOverride: null),
        },
        isNullable: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final stringModel = StringModel(context: context);
      final integerModel = IntegerModel(context: context);

      final oneOfModel = OneOfModel(
        isDeprecated: false,
        context: context,
        models: [
          (discriminatorValue: 'string', model: stringModel),
          (discriminatorValue: 'integer', model: integerModel),
        ],
        name: 'OneOfValue',
        discriminator: 'type',
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final intListModel = ListModel(
        context: context,
        content: IntegerModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final enumListModel = ListModel(
        context: context,
        content: EnumModel(
          isDeprecated: false,
          context: context,
          values: {
            const EnumEntry(value: 'A', nameOverride: null),
            const EnumEntry(value: 'B', nameOverride: null),
            const EnumEntry(value: 'C', nameOverride: null),
          },
          isNullable: false,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final enumParam = QueryParameterObject(
        name: 'color',
        rawName: 'color',
        description: 'Color filter',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: enumModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final oneOfParam = QueryParameterObject(
        name: 'value',
        rawName: 'value',
        description: 'Value filter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.deepObject,
          explode: false,
          allowReserved: false,
        ),
        model: oneOfModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final intListParam = QueryParameterObject(
        name: 'ids',
        rawName: 'ids',
        description: 'ID list',
        isRequired: false,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: intListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final enumListParam = QueryParameterObject(
        name: 'categories',
        rawName: 'categories',
        description: 'Category list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: true,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: enumListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'complexFilter',
        context: context,
        summary: 'Complex filter operation',
        description: 'Operation with various model types as parameters',
        tags: const {},
        isDeprecated: false,
        path: '/filter',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {enumParam, oneOfParam, intListParam, enumListParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({
          AnonymousModel? color,
          required OneOfValue value,
          List<int>? ids,
          required List<AnonymousModel2> categories,
        }) {
          final _$entries = <ParameterEntry>[];
          if (color != null) {
            _$entries.addAll(
              color.toForm(
                r'color',
                explode: false,
                allowEmpty: true,
                textEncoding: utf8,
              ),
            );
          }
          _$entries.addAll(
            value.toDeepObject(r'value', explode: false, allowEmpty: true),
          );
          if (ids != null) {
            for (final value
                in ids
                    .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                    .toList()
                    .toSpaceDelimited(
                      explode: false,
                      allowEmpty: true,
                      alreadyEncoded: true,
                    )) {
              _$entries.add((name: r'ids', value: value));
            }
          }
          for (final value
              in categories
                  .map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8))
                  .toList()
                  .toPipeDelimited(
                    explode: false,
                    allowEmpty: true,
                    alreadyEncoded: true,
                  )) {
            _$entries.add((name: r'categories', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries
              .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
              .join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'color', parameter: enumParam),
            (normalizedName: 'value', parameter: oneOfParam),
            (normalizedName: 'ids', parameter: intListParam),
            (normalizedName: 'categories', parameter: enumListParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles simple list of enums', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        context: context,
        values: {
          const EnumEntry(value: 'RED', nameOverride: null),
          const EnumEntry(value: 'GREEN', nameOverride: null),
          const EnumEntry(value: 'BLUE', nameOverride: null),
        },
        isNullable: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final listModel = ListModel(
        context: context,
        content: enumModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final queryParam = QueryParameterObject(
        name: 'colors',
        rawName: 'colors',
        description: 'List of colors',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
        model: listModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'listColors',
        context: context,
        summary: 'List colors',
        description: 'Lists all colors',
        tags: const {},
        isDeprecated: false,
        path: '/colors',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<AnonymousModel> colors}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            colors
                .map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
                .toList()
                .toForm(
                  r'colors',
                  explode: true,
                  allowEmpty: false,
                  textEncoding: utf8,
                  alreadyEncoded: true,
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

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'colors', parameter: queryParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates code that throws for nested list of class models', () {
      final innerModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final innerListModel = ListModel(
        context: context,
        content: innerModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final outerListModel = ListModel(
        context: context,
        content: innerListModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final queryParam = QueryParameterObject(
        name: 'matrix',
        rawName: 'matrix',
        description: 'Matrix of items',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: false,
        ),
        model: outerListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getMatrix',
        context: context,
        summary: 'Get matrix',
        description: 'Gets matrix data',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {queryParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'matrix', parameter: queryParam),
          ];

      const expectedMethod = r'''
          String? _queryParameters({required List<List<AnonymousModel>> matrix}) {
            final _$entries = <ParameterEntry>[];
            throw EncodingException(
              'Unsupported model type for form query encoding.',
            );
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
          }
        ''';

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    group('tuple form query parameter', () {
      Method generate(Model second) {
        final pairModel = TupleModel(
          name: null,
          elements: [
            TupleElement(
              model: IntegerModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
            TupleElement(model: second, isNullable: false, isRequired: true),
          ],
          rest: null,
          isRestNullable: false,
          rejectsExtraItems: false,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final queryParam = QueryParameterObject(
          name: 'pair',
          rawName: 'pair',
          description: null,
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: true,
            allowReserved: false,
          ),
          model: pairModel,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );
        final operation = Operation(
          operationId: 'getPair',
          context: context,
          summary: null,
          description: null,
          tags: const {},
          isDeprecated: false,
          path: '/pairs',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: {queryParam},
          pathParameters: const {},
          cookieParameters: const {},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        return generator.generateQueryParametersMethod(operation, [
          (normalizedName: 'pair', parameter: queryParam),
        ]);
      }

      test('encodes its positions as a list of strings', () {
        const expectedMethod = r'''
          String? _queryParameters({required AnonymousModel pair}) {
            final _$entries = <ParameterEntry>[];
            _$entries.addAll(
              switch (pair) {
                (final e0, final e1) => [e0.toString(), e1],
              }.toForm(
                r'pair',
                explode: true,
                allowEmpty: false,
                textEncoding: utf8,
              ),
            );
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
          }
        ''';

        expect(
          collapseWhitespace(
            format(
              generate(StringModel(context: context))
                  .accept(emitter)
                  .toString(),
            ),
          ),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('throws for a position that has no text form', () {
        const expectedMethod = r'''
          String? _queryParameters({required AnonymousModel pair}) {
            final _$entries = <ParameterEntry>[];
            throw EncodingException('Unsupported model type for form query encoding.');
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
          }
        ''';

        expect(
          collapseWhitespace(
            format(
              generate(BinaryModel(context: context))
                  .accept(emitter)
                  .toString(),
            ),
          ),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    test('generates code that throws when non-list type used with '
        'delimited encoding', () {
      final stringModel = StringModel(context: context);

      final stringParam = QueryParameterObject(
        name: 'name',
        rawName: 'name',
        description: 'Name parameter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: stringModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {stringParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
          String? _queryParameters({required String name}) {
            final _$entries = <ParameterEntry>[];
            throw EncodingException(
              r'Parameter name: spaceDelimited encoding supports only array and object types',
            );
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
          }
        ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'name', parameter: stringParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates code for list of oneOf with mixed types requiring '
        'runtime check', () {
      final stringModel = StringModel(context: context);
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final oneOfModel = OneOfModel(
        isDeprecated: false,
        context: context,
        models: [
          (discriminatorValue: 'string', model: stringModel),
          (discriminatorValue: 'object', model: classModel),
        ],
        name: 'MixedOneOf',
        discriminator: 'type',
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final oneOfListModel = ListModel(
        context: context,
        content: oneOfModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final oneOfListParam = QueryParameterObject(
        name: 'values',
        rawName: 'values',
        description: 'Value list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: oneOfListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getValues',
        context: context,
        summary: 'Get values',
        description: 'Gets values',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {oneOfListParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
          String? _queryParameters({required List<MixedOneOf> values}) {
            final _$entries = <ParameterEntry>[];
            for (final item in values) {
              if (item.currentEncodingShape != EncodingShape.simple) {
                throw EncodingException(
                  r'Parameter values: pipeDelimited encoding requires simple encoding shape',
                );
              }
            }
            for (final value
                in values
                    .map((item) => item.uriEncode(allowEmpty: false, textEncoding: utf8))
                    .toList()
                    .toPipeDelimited(
                      explode: false,
                      allowEmpty: false,
                      alreadyEncoded: true,
                    )) {
              _$entries.add((name: r'values', value: value));
            }
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&');
          }
        ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'values', parameter: oneOfListParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates code for list of oneOf with explode=true', () {
      final stringModel = StringModel(context: context);
      final intModel = IntegerModel(context: context);

      final oneOfModel = OneOfModel(
        isDeprecated: false,
        context: context,
        models: [
          (discriminatorValue: 'string', model: stringModel),
          (discriminatorValue: 'int', model: intModel),
        ],
        name: 'SimpleOneOf',
        discriminator: 'type',
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final oneOfListModel = ListModel(
        context: context,
        content: oneOfModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final oneOfListParam = QueryParameterObject(
        name: 'items',
        rawName: 'items',
        description: 'Item list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: true,
          allowReserved: false,
        ),
        model: oneOfListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getItems',
        context: context,
        summary: 'Get items',
        description: 'Gets items',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {oneOfListParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
          String? _queryParameters({required List<SimpleOneOf> items}) {
            final _$entries = <ParameterEntry>[];
            for (final item in items) {
              if (item.currentEncodingShape != EncodingShape.simple) {
                throw EncodingException(
                  r'Parameter items: spaceDelimited encoding requires simple encoding shape',
                );
              }
              _$entries.add((
                name: r'items',
                value: item.uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
            }
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&');
          }
        ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'items', parameter: oneOfListParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates code that throws when list of class models used with '
        'delimited encoding', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final classListModel = ListModel(
        context: context,
        content: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final classListParam = QueryParameterObject(
        name: 'filters',
        rawName: 'filters',
        description: 'Filter list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        model: classListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getFiltered',
        context: context,
        summary: 'Get filtered',
        description: 'Gets filtered data',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {classListParam},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
          String? _queryParameters({required List<AnonymousModel> filters}) {
            final _$entries = <ParameterEntry>[];
            throw EncodingException(
              r'Parameter filters: spaceDelimited encoding does not support list content type',
            );
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
          }
        ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: 'filters', parameter: classListParam),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles parameter names that are Dart keywords', () {
      final parameter = QueryParameterObject(
        name: r'$class',
        rawName: 'class',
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
        isRequired: true,
        isDeprecated: false,
        description: null,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data by class',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {parameter},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<String> $class}) {
          final _$entries = <ParameterEntry>[];
          for (final value in $class.toSpaceDelimited(
            explode: false,
            allowEmpty: false,
          )) {
            _$entries.add((name: r'class', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: r'$class', parameter: parameter),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.name, r'$class');
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles enum parameter names that are Dart keywords', () {
      final parameter = QueryParameterObject(
        name: r'$enum',
        rawName: 'enum',
        model: ListModel(
          content: EnumModel(
            isDeprecated: false,
            values: {
              const EnumEntry(value: 'a', nameOverride: null),
              const EnumEntry(value: 'b', nameOverride: null),
            },
            isNullable: false,
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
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
        isRequired: true,
        isDeprecated: false,
        description: null,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data by enum',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {parameter},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<AnonymousModel> $enum}) {
          final _$entries = <ParameterEntry>[];
          for (final value in $enum
              .map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
              .toList()
              .toPipeDelimited(
                explode: false,
                allowEmpty: false,
                alreadyEncoded: true,
              )) {
            _$entries.add((name: r'enum', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: r'$enum', parameter: parameter),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.name, r'$enum');
      expect(method.optionalParameters.first.named, isTrue);
      expect(method.optionalParameters.first.required, isTrue);
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('uses raw name in error messages for keyword parameters', () {
      final parameter = QueryParameterObject(
        name: r'$class',
        rawName: 'class',
        model: StringModel(context: context),
        isRequired: true,
        isDeprecated: false,
        description: null,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {parameter},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required String $class}) {
          final _$entries = <ParameterEntry>[];
          throw EncodingException(
            r'Parameter $class: spaceDelimited encoding supports only array and object types',
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: r'$class', parameter: parameter),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.name, r'$class');
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('uses raw name in error messages for unsupported list content', () {
      final parameter = QueryParameterObject(
        name: r'$void',
        rawName: 'void',
        model: ListModel(
          content: ClassModel(
            isDeprecated: false,
            name: 'SomeClass',
            properties: const [],
            context: context,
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
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isRequired: true,
        isDeprecated: false,
        description: null,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.pipeDelimited,
          explode: false,
          allowReserved: false,
        ),
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {parameter},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<SomeClass> $void}) {
          final _$entries = <ParameterEntry>[];
          throw EncodingException(
            r'Parameter $void: pipeDelimited encoding does not support list content type',
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: r'$void', parameter: parameter),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.name, r'$void');
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('handles raw names with special characters like dollar signs', () {
      final parameter = QueryParameterObject(
        name: r'$price',
        rawName: r'$price',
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
        isRequired: true,
        isDeprecated: false,
        description: null,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.spaceDelimited,
          explode: false,
          allowReserved: false,
        ),
        allowEmptyValue: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getData',
        context: context,
        summary: 'Get data',
        description: 'Gets data with price',
        tags: const {},
        isDeprecated: false,
        path: '/data',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: {parameter},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<String> $price}) {
          final _$entries = <ParameterEntry>[];
          for (final value in $price.toSpaceDelimited(
            explode: false,
            allowEmpty: false,
          )) {
            _$entries.add((name: r'%24price', value: value));
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final queryParameters =
          <({String normalizedName, QueryParameterObject parameter})>[
            (normalizedName: r'$price', parameter: parameter),
          ];

      final method = generator.generateQueryParametersMethod(
        operation,
        queryParameters,
      );

      expect(method, isA<Method>());
      expect(method.optionalParameters.first.name, r'$price');
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    Operation buildOperation(QueryParameterObject queryParam) => Operation(
      operationId: 'op',
      context: context,
      summary: 'op',
      description: 'op',
      tags: const {},
      isDeprecated: false,
      path: '/items',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: {queryParam},
      pathParameters: const {},
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    test('emits allowReserved: true for form string parameter when set', () {
      final queryParam = QueryParameterObject(
        name: 'path',
        rawName: 'path',
        description: 'A path filter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required String path}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            path.toForm(
              r'path',
              explode: false,
              allowEmpty: false,
              textEncoding: utf8,allowReserved: true,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'path', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for form string parameter when not set', () {
      final queryParam = QueryParameterObject(
        name: 'path',
        rawName: 'path',
        description: 'A path filter',
        isRequired: true,
        isDeprecated: false,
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

      const expectedMethod = r'''
        String? _queryParameters({required String path}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            path.toForm(r'path', explode: false, allowEmpty: false, textEncoding: utf8),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'path', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('threads allowReserved into list-element uriEncode when set', () {
      final queryParam = QueryParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Tag filters',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: true,
          allowReserved: true,
        ),
        model: ListModel(
          context: context,
          content: StringModel(context: context),
          isContentNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required List<String?> tags}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            tags
                .map(
                  (e) => e == null
                      ? ''
                      : e.uriEncode(allowEmpty: false, textEncoding: utf8, allowReserved: true,),
                )
                .toList()
                .toForm(
                  r'tags',
                  explode: true,
                  allowEmpty: false,
                  textEncoding: utf8,alreadyEncoded: true,
                ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('threads allowReserved into encodeAnyToForm for AnyModel', () {
      final queryParam = QueryParameterObject(
        name: 'meta',
        rawName: 'meta',
        description: 'Arbitrary metadata',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        model: AnyModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required Object? meta}) {
          final _$entries = <ParameterEntry>[];
          if (meta != null) {
            _$entries.addAll(
              encodeAnyToFormEntries(
                meta,
                name: r'meta',
                explode: false,
                allowEmpty: false,
                textEncoding: utf8,allowReserved: true,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'meta', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test(
      'emits allowReserved: true on the non-nullable list fast path when set',
      () {
        final queryParam = QueryParameterObject(
          name: 'tags',
          rawName: 'tags',
          description: 'Tag filters',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: true,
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
        );

        const expectedMethod = r'''
          String? _queryParameters({required List<String> tags}) {
            final _$entries = <ParameterEntry>[];
            _$entries.addAll(
              tags.toForm(
                r'tags',
                explode: false,
                allowEmpty: false,
                textEncoding: utf8,
                allowReserved: true,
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

        final method = generator.generateQueryParametersMethod(
          buildOperation(queryParam),
          [(normalizedName: 'tags', parameter: queryParam)],
        );

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    test(
      'omits allowReserved on the non-nullable list fast path when not set',
      () {
        final queryParam = QueryParameterObject(
          name: 'tags',
          rawName: 'tags',
          description: 'Tag filters',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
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
        );

        const expectedMethod = r'''
        String? _queryParameters({required List<String> tags}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            tags.toForm(r'tags', explode: false, allowEmpty: false, textEncoding: utf8),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

        final method = generator.generateQueryParametersMethod(
          buildOperation(queryParam),
          [(normalizedName: 'tags', parameter: queryParam)],
        );

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    test('emits allowReserved: true for free-form map parameter when set', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'A free-form filter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: true,
        ),
        model: MapModel(
          context: context,
          valueModel: StringModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required Map<String, String> filter}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            filter
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toForm(
              r'filter',
              explode: false,
              allowEmpty: false,
              textEncoding: utf8,allowReserved: true,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'filter', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for free-form map parameter when not set', () {
      final queryParam = QueryParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'A free-form filter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: MapModel(
          context: context,
          valueModel: StringModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = r'''
        String? _queryParameters({required Map<String, String> filter}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            filter
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toForm(r'filter', explode: false, allowEmpty: false, textEncoding: utf8,),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'filter', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    QueryParameterObject stringListParam({
      required QueryParameterEncoding encoding,
      required bool allowReserved,
    }) => QueryParameterObject(
      name: 'tags',
      rawName: 'tags',
      description: null,
      isRequired: false,
      isDeprecated: false,
      allowEmptyValue: true,
      serialization: QueryParameterStyle(
        encoding: encoding,
        explode: false,
        allowReserved: allowReserved,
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
    );

    test('emits allowReserved for spaceDelimited string list when set', () {
      final queryParam = stringListParam(
        encoding: QueryParameterEncoding.spaceDelimited,
        allowReserved: true,
      );

      const expectedMethod = r'''
        String? _queryParameters({List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (tags != null) {
            for (final value in tags.toSpaceDelimited(
              explode: false,
              allowEmpty: true,
              allowReserved: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for spaceDelimited string list by default', () {
      final queryParam = stringListParam(
        encoding: QueryParameterEncoding.spaceDelimited,
        allowReserved: false,
      );

      const expectedMethod = r'''
        String? _queryParameters({List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (tags != null) {
            for (final value in tags.toSpaceDelimited(
              explode: false,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('emits allowReserved for pipeDelimited string list when set', () {
      final queryParam = stringListParam(
        encoding: QueryParameterEncoding.pipeDelimited,
        allowReserved: true,
      );

      const expectedMethod = r'''
        String? _queryParameters({List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (tags != null) {
            for (final value in tags.toPipeDelimited(
              explode: false,
              allowEmpty: true,
              allowReserved: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for pipeDelimited string list by default', () {
      final queryParam = stringListParam(
        encoding: QueryParameterEncoding.pipeDelimited,
        allowReserved: false,
      );

      const expectedMethod = r'''
        String? _queryParameters({List<String>? tags}) {
          final _$entries = <ParameterEntry>[];
          if (tags != null) {
            for (final value in tags.toPipeDelimited(
              explode: false,
              allowEmpty: true,
            )) {
              _$entries.add((name: r'tags', value: value));
            }
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    QueryParameterObject stringMapDeepObjectParam({
      required bool allowReserved,
    }) => QueryParameterObject(
      name: 'filter',
      rawName: 'filter',
      description: null,
      isRequired: false,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: QueryParameterStyle(
        encoding: QueryParameterEncoding.deepObject,
        explode: true,
        allowReserved: allowReserved,
      ),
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
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('emits allowReserved for deepObject Map when set', () {
      final queryParam = stringMapDeepObjectParam(allowReserved: true);

      const expectedMethod = r'''
        String? _queryParameters({Map<String, String>? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: false,
                allowReserved: true,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'filter', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for deepObject Map by default', () {
      final queryParam = stringMapDeepObjectParam(allowReserved: false);

      const expectedMethod = r'''
        String? _queryParameters({Map<String, String>? filter}) {
          final _$entries = <ParameterEntry>[];
          if (filter != null) {
            _$entries.addAll(
              encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: false,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'filter', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    QueryParameterObject deepObjectParam({
      required String name,
      required Model model,
      bool isRequired = true,
    }) => QueryParameterObject(
      name: name,
      rawName: name,
      description: null,
      isRequired: isRequired,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const QueryParameterStyle(
        encoding: QueryParameterEncoding.deepObject,
        explode: true,
        allowReserved: false,
      ),
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('encodes an optional deepObject list of dates', () {
      final queryParam = deepObjectParam(
        name: 'days',
        isRequired: false,
        model: ListModel(
          content: DateModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({List<Date>? days}) {
          final _$entries = <ParameterEntry>[];
          if (days != null) {
            _$entries.addAll(
              encodeAnyToDeepObject(
                days.map((e) => e.toJson()).toList(),
                r'days',
                explode: true,
                allowEmpty: false,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'days', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes a deepObject tuple', () {
      final queryParam = deepObjectParam(
        name: 'pair',
        model: TupleModel(
          name: 'Pair',
          elements: [
            TupleElement(
              model: IntegerModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
            TupleElement(
              model: DateModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
          ],
          rest: null,
          isRestNullable: false,
          rejectsExtraItems: false,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      );

      const expectedMethod = r'''
        String? _queryParameters({required Pair pair}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            encodeAnyToDeepObject(
              switch (pair) {
                (final e0, final e1) => [e0, e1.toJson()],
              },
              r'pair',
              explode: true,
              allowEmpty: false,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'pair', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('unlocks an immutable deepObject list', () {
      final immutableGenerator = QueryGenerator(
        nameManager: nameManager,
        package: 'api',
        useImmutableCollections: true,
      );
      final queryParam = deepObjectParam(
        name: 'tags',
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
      );

      const expectedMethod = r'''
        String? _queryParameters({required IList<String> tags}) {
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            encodeAnyToDeepObject(
              tags.unlock,
              r'tags',
              explode: true,
              allowEmpty: false,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = immutableGenerator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tags', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('declares the encode helper of a recursive deepObject map', () {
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
      final queryParam = deepObjectParam(name: 'tree', model: tree);

      const expectedMethod = r'''
        String? _queryParameters({required Tree tree}) {
          late final Object? Function(Object?) _$encodeTree;
          _$encodeTree = (Object? raw) {
            if (raw is! Tree) {
              throw EncodingException(
                r"Cannot encode value as Tree (at 'tree'); got: "
                '${raw.runtimeType}',
              );
            }
            final v = raw;
            return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
          };
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            encodeAnyToDeepObject(
              _$encodeTree(tree),
              r'tree',
              explode: true,
              allowEmpty: false,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tree', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('does not interpolate a dollar sign in the name of a recursive '
        'deepObject map', () {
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
      final queryParam = deepObjectParam(name: r'$tree', model: tree);

      const expectedMethod = r'''
        String? _queryParameters({required Tree tree}) {
          late final Object? Function(Object?) _$encodeTree;
          _$encodeTree = (Object? raw) {
            if (raw is! Tree) {
              throw EncodingException(
                r"Cannot encode value as Tree (at '$tree'); got: "
                '${raw.runtimeType}',
              );
            }
            final v = raw;
            return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
          };
          final _$entries = <ParameterEntry>[];
          _$entries.addAll(
            encodeAnyToDeepObject(
              _$encodeTree(tree),
              r'$tree',
              explode: true,
              allowEmpty: false,
            ),
          );
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'tree', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    QueryParameterObject anyDeepObjectParam({required bool allowReserved}) =>
        QueryParameterObject(
          name: 'data',
          rawName: 'data',
          description: null,
          isRequired: false,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: QueryParameterStyle(
            encoding: QueryParameterEncoding.deepObject,
            explode: true,
            allowReserved: allowReserved,
          ),
          model: AnyModel(context: context),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

    test('emits allowReserved for deepObject AnyModel when set', () {
      final queryParam = anyDeepObjectParam(allowReserved: true);

      const expectedMethod = r'''
        String? _queryParameters({Object? data}) {
          final _$entries = <ParameterEntry>[];
          if (data != null) {
            _$entries.addAll(
              encodeAnyToDeepObject(
                data,
                r'data',
                explode: true,
                allowEmpty: false,
                allowReserved: true,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'data', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('omits allowReserved for deepObject AnyModel by default', () {
      final queryParam = anyDeepObjectParam(allowReserved: false);

      const expectedMethod = r'''
        String? _queryParameters({Object? data}) {
          final _$entries = <ParameterEntry>[];
          if (data != null) {
            _$entries.addAll(
              encodeAnyToDeepObject(
                data,
                r'data',
                explode: true,
                allowEmpty: false,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'data', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    QueryParameterObject anyDelimitedParam({
      required QueryParameterEncoding encoding,
    }) => QueryParameterObject(
      name: 'data',
      rawName: 'data',
      description: null,
      isRequired: false,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: QueryParameterStyle(
        encoding: encoding,
        explode: false,
        allowReserved: false,
      ),
      model: AnyModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('encodes pipeDelimited AnyModel via encodeAnyToPipeDelimited', () {
      final queryParam = anyDelimitedParam(
        encoding: QueryParameterEncoding.pipeDelimited,
      );

      const expectedMethod = r'''
        String? _queryParameters({Object? data}) {
          final _$entries = <ParameterEntry>[];
          if (data != null) {
            _$entries.addAll(
              encodeAnyToPipeDelimited(
                data,
                r'data',
                allowEmpty: false,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'data', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('encodes spaceDelimited AnyModel via encodeAnyToSpaceDelimited', () {
      final queryParam = anyDelimitedParam(
        encoding: QueryParameterEncoding.spaceDelimited,
      );

      const expectedMethod = r'''
        String? _queryParameters({Object? data}) {
          final _$entries = <ParameterEntry>[];
          if (data != null) {
            _$entries.addAll(
              encodeAnyToSpaceDelimited(
                data,
                r'data',
                allowEmpty: false,
              ),
            );
          }
          if (_$entries.isEmpty) {
            return null;
          }
          return _$entries.map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}').join('&');
        }
      ''';

      final method = generator.generateQueryParametersMethod(
        buildOperation(queryParam),
        [(normalizedName: 'data', parameter: queryParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    group('content parameters', () {
      const jsonContent = ContentSerialization(
        contentType: ContentType.json,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );

      ClassModel filterModel() => ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
        examples: const [],
        name: 'Filter',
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

      QueryParameterObject contentParam({
        required String rawName,
        required Model model,
        required QueryParameterSerialization content,
        bool isRequired = true,
        bool allowEmptyValue = false,
      }) => QueryParameterObject(
        name: rawName,
        rawName: rawName,
        description: null,
        isRequired: isRequired,
        isDeprecated: false,
        allowEmptyValue: allowEmptyValue,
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

      const requiredJsonFilterMethod = r'''
        class Temp {
          String? _queryParameters({required Filter filter}) {
            final _$entries = <ParameterEntry>[];
            _$entries.add((
              name: r'filter',
              value: jsonEncode(filter.toJson()).uriEncode(
                allowEmpty: false,
                textEncoding: utf8,
              ),
            ));
            if (_$entries.isEmpty) {
              return null;
            }
            return _$entries
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&');
          }
        }
      ''';

      test('encodes json content as one percent-encoded JSON value', () {
        final param = contentParam(
          rawName: 'filter',
          model: filterModel(),
          content: jsonContent,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'filter', parameter: param)],
        );

        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(requiredJsonFilterMethod)),
        );
      });

      test('encodes text content with its declared charset', () {
        final param = contentParam(
          rawName: 'term',
          model: StringModel(context: context),
          content: const ContentSerialization(
            contentType: ContentType.text,
            textEncoding: TextEncoding.latin1,
            formEncoding: null,
          ),
          allowEmptyValue: true,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'term', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({required String term}) {
              final _$entries = <ParameterEntry>[];
              _$entries.add((
                name: r'term',
                value: term.uriEncode(allowEmpty: true, textEncoding: latin1),
              ));
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      const formQuerystring = QuerystringContent(
        content: ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      );

      test('encodes form querystring once and without its name', () {
        final param = contentParam(
          rawName: 'filter',
          model: filterModel(),
          content: formQuerystring,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({required Filter filter}) {
              final _$entries = <ParameterEntry>[];
              final _$querystring = filter
                  .toForm(
                    '',
                    explode: true,
                    allowEmpty: true,
                    useQueryComponent: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
              if (_$querystring.isNotEmpty) {
                _$entries.add((name: '', value: _$querystring));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('omits an optional json querystring passed null', () {
        final param = contentParam(
          rawName: 'filter',
          model: filterModel(),
          content: const QuerystringContent(content: jsonContent),
          isRequired: false,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({Filter? filter}) {
              final _$entries = <ParameterEntry>[];
              if (filter != null) {
                final _$querystring = jsonEncode(
                  filter.toJson(),
                ).uriEncode(allowEmpty: false, textEncoding: utf8);
                if (_$querystring.isNotEmpty) {
                  _$entries.add((name: '', value: _$querystring));
                }
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('encodes text querystring with its declared charset', () {
        final param = contentParam(
          rawName: 'selector',
          model: StringModel(context: context),
          content: const QuerystringContent(
            content: ContentSerialization(
              contentType: ContentType.text,
              textEncoding: TextEncoding.latin1,
              formEncoding: null,
            ),
          ),
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'selector', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({required String selector}) {
              final _$entries = <ParameterEntry>[];
              final _$querystring = selector.uriEncode(
                allowEmpty: false,
                textEncoding: latin1,
              );
              if (_$querystring.isNotEmpty) {
                _$entries.add((name: '', value: _$querystring));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('joins a query parameter and a querystring', () {
        final term = contentParam(
          rawName: 'term',
          model: StringModel(context: context),
          content: const ContentSerialization(
            contentType: ContentType.text,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        );
        final filter = contentParam(
          rawName: 'filter',
          model: filterModel(),
          content: formQuerystring,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(term),
          [
            (normalizedName: 'term', parameter: term),
            (normalizedName: 'filter', parameter: filter),
          ],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({
              required String term,
              required Filter filter,
            }) {
              final _$entries = <ParameterEntry>[];
              _$entries.add((
                name: r'term',
                value: term.uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
              final _$querystring = filter
                  .toForm(
                    '',
                    explode: true,
                    allowEmpty: true,
                    useQueryComponent: true,
                    textEncoding: utf8,
                  )
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
              if (_$querystring.isNotEmpty) {
                _$entries.add((name: '', value: _$querystring));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('omits an optional json content parameter passed null', () {
        final param = contentParam(
          rawName: 'filter',
          model: filterModel(),
          content: jsonContent,
          isRequired: false,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({Filter? filter}) {
              final _$entries = <ParameterEntry>[];
              if (filter != null) {
                _$entries.add((
                  name: r'filter',
                  value: jsonEncode(filter.toJson()).uriEncode(
                    allowEmpty: false,
                    textEncoding: utf8,
                  ),
                ));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test(
        'sends JSON null for a required nullable json content parameter',
        () {
          final param = contentParam(
            rawName: 'filter',
            model: nullable(filterModel()),
            content: jsonContent,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
          class Temp {
            String? _queryParameters({required Filter? filter}) {
              final _$entries = <ParameterEntry>[];
              _$entries.add((
                name: r'filter',
                value: jsonEncode(filter?.toJson()).uriEncode(
                  allowEmpty: false,
                  textEncoding: utf8,
                ),
              ));
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        },
      );

      test('omits a required nullable text content parameter passed null', () {
        final param = contentParam(
          rawName: 'term',
          model: nullable(StringModel(context: context)),
          content: const ContentSerialization(
            contentType: ContentType.text,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(param),
          [(normalizedName: 'term', parameter: param)],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({required String? term}) {
              final _$entries = <ParameterEntry>[];
              if (term != null) {
                _$entries.add((
                  name: r'term',
                  value: term.uriEncode(allowEmpty: false, textEncoding: utf8),
                ));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('encodes json content of models the style path rejects', () {
        final pet = ClassModel(
          isDeprecated: false,
          context: context,
          properties: const [],
          examples: const [],
          name: 'Pet',
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final choice = contentParam(
          rawName: 'choice',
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
        final pets = contentParam(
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
        final petsByName = contentParam(
          rawName: 'pets[byName]',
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
        final extra = contentParam(
          rawName: 'extra',
          model: AnyModel(context: context),
          content: jsonContent,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(choice),
          [
            (normalizedName: 'choice', parameter: choice),
            (normalizedName: 'pets', parameter: pets),
            (normalizedName: 'petsByName', parameter: petsByName),
            (normalizedName: 'extra', parameter: extra),
          ],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({
              required Choice choice,
              required List<Pet> pets,
              required Map<String, Pet> petsByName,
              required Object? extra,
            }) {
              final _$entries = <ParameterEntry>[];
              _$entries.add((
                name: r'choice',
                value: jsonEncode(choice.toJson()).uriEncode(
                  allowEmpty: false,
                  textEncoding: utf8,
                ),
              ));
              _$entries.add((
                name: r'pets',
                value: jsonEncode(
                  pets.map((e) => e.toJson()).toList(),
                ).uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
              _$entries.add((
                name: r'pets%5BbyName%5D',
                value: jsonEncode(
                  petsByName.map((k, v) => MapEntry(k, v.toJson())),
                ).uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
              _$entries.add((
                name: r'extra',
                value: jsonEncode(
                  encodeUnknownJson(extra, context: r'op.extra'),
                ).uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('declares a recursive encode helper once for all json content '
          'parameters', () {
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
        final left = contentParam(
          rawName: 'left',
          model: tree,
          content: jsonContent,
        );
        final right = contentParam(
          rawName: 'right',
          model: tree,
          content: jsonContent,
          isRequired: false,
        );

        final method = generator.generateQueryParametersMethod(
          buildOperation(left),
          [
            (normalizedName: 'left', parameter: left),
            (normalizedName: 'right', parameter: right),
          ],
        );

        const expected = r'''
          class Temp {
            String? _queryParameters({required Tree left, Tree? right}) {
              late final Object? Function(Object?) _$encodeTree;
              _$encodeTree = (Object? raw) {
                if (raw is! Tree) {
                  throw EncodingException(
                    r"Cannot encode value as Tree (at 'op.left'); got: "
                    '${raw.runtimeType}',
                  );
                }
                final v = raw;
                return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
              };
              final _$entries = <ParameterEntry>[];
              _$entries.add((
                name: r'left',
                value: jsonEncode(
                  _$encodeTree(left),
                ).uriEncode(allowEmpty: false, textEncoding: utf8),
              ));
              if (right != null) {
                _$entries.add((
                  name: r'right',
                  value: jsonEncode(
                    _$encodeTree(right),
                  ).uriEncode(allowEmpty: false, textEncoding: utf8),
                ));
              }
              if (_$entries.isEmpty) {
                return null;
              }
              return _$entries
                  .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                  .join('&');
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      group('form content', () {
        const formContent = ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        );

        test('percent-encodes the form string as one query value', () {
          final param = contentParam(
            rawName: 'filter',
            model: filterModel(),
            content: formContent,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
            class Temp {
              String? _queryParameters({required Filter filter}) {
                final _$entries = <ParameterEntry>[];
                _$entries.add((
                  name: r'filter',
                  value: filter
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
            }
          ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        });

        test('omits an optional form content parameter passed null', () {
          final param = contentParam(
            rawName: 'filter',
            model: filterModel(),
            content: formContent,
            isRequired: false,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
            class Temp {
              String? _queryParameters({Filter? filter}) {
                final _$entries = <ParameterEntry>[];
                if (filter != null) {
                  _$entries.add((
                    name: r'filter',
                    value: filter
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
                }
                if (_$entries.isEmpty) {
                  return null;
                }
                return _$entries
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&');
              }
            }
          ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        });

        test(
          'omits a required nullable form content parameter passed null',
          () {
            final param = contentParam(
              rawName: 'filter',
              model: nullable(filterModel()),
              content: formContent,
            );

            final method = generator.generateQueryParametersMethod(
              buildOperation(param),
              [(normalizedName: 'filter', parameter: param)],
            );

            const expected = r'''
              class Temp {
                String? _queryParameters({required Filter? filter}) {
                  final _$entries = <ParameterEntry>[];
                  if (filter != null) {
                    _$entries.add((
                      name: r'filter',
                      value: filter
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
                  }
                  if (_$entries.isEmpty) {
                    return null;
                  }
                  return _$entries
                      .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                      .join('&');
                }
              }
            ''';
            expect(
              collapseWhitespace(emitInClass(method)),
              collapseWhitespace(format(expected)),
            );
          },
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

        test('throws for a required map of lists', () {
          final param = contentParam(
            rawName: 'filter',
            model: mapOfLists(),
            content: formContent,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
            class Temp {
              String? _queryParameters({required Map<String, List<String>> filter}) {
                final _$entries = <ParameterEntry>[];
                _$entries.add((name: r'filter', value: (throw EncodingException('Unsupported model type for form encoding.'))));
                if (_$entries.isEmpty) {
                  return null;
                }
                return _$entries
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&');
              }
            }
          ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        });

        test('throws for an optional map of lists only when it is set', () {
          final param = contentParam(
            rawName: 'filter',
            model: mapOfLists(),
            content: formContent,
            isRequired: false,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
            class Temp {
              String? _queryParameters({Map<String, List<String>>? filter}) {
                final _$entries = <ParameterEntry>[];
                if (filter != null) { _$entries.add((name: r'filter', value: (throw EncodingException('Unsupported model type for form encoding.')))); }
                if (_$entries.isEmpty) {
                  return null;
                }
                return _$entries
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&');
              }
            }
          ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        });

        test('throws for a required nullable map of lists only when it is '
            'set', () {
          final param = contentParam(
            rawName: 'filter',
            model: nullable(mapOfLists()),
            content: formContent,
          );

          final method = generator.generateQueryParametersMethod(
            buildOperation(param),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = r'''
            class Temp {
              String? _queryParameters({required Map<String, List<String>>? filter}) {
                final _$entries = <ParameterEntry>[];
                if (filter != null) { _$entries.add((name: r'filter', value: (throw EncodingException('Unsupported model type for form encoding.')))); }
                if (_$entries.isEmpty) {
                  return null;
                }
                return _$entries
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&');
              }
            }
          ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        });
      });
    });
  });
}
