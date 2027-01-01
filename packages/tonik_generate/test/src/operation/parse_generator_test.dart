import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/operation/parse_generator.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/transport/http_backend_generator.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';

void main() {
  group('ParseGenerator', () {
    const package = 'package:package_name/package_name.dart';

    late ParseGenerator generator;
    late NameManager nameManager;
    late NameGenerator nameGenerator;
    late Context context;
    late DartEmitter emitter;
    late CorePrefixedAllocator scopedAllocator;
    late DartEmitter scopedEmitter;

    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;

    setUp(() {
      nameGenerator = NameGenerator();
      nameManager = NameManager(
        generator: nameGenerator,
        stableModelSorter: StableModelSorter(),
      );
      generator = ParseGenerator(
        nameManager: nameManager,
        package: package,
        backendGenerator: const DioBackendGenerator(),
      );

      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
      scopedAllocator = CorePrefixedAllocator();
      scopedEmitter = DartEmitter(
        useNullSafetySyntax: true,
        allocator: scopedAllocator,
      );
    });

    test(
      'wraps required and optional aliased map headers as immutable maps',
      () {
        final mapModel = MapModel(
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
        final operation = Operation(
          operationId: 'mapHeaders',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/maps',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          securitySchemes: const {},
          servers: const [],
          responses: {
            const ExplicitResponseStatus(statusCode: 204): ResponseObject(
              name: 'MapHeadersResponse',
              context: context,
              description: '',
              bodies: const {},
              headers: {
                'X-Meta': ResponseHeaderObject(
                  name: 'X-Meta',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: mapModel,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: true,
                  ),
                  examples: const [],
                ),
                'X-Optional': ResponseHeaderObject(
                  name: 'X-Optional',
                  context: context,
                  description: '',
                  isRequired: false,
                  isDeprecated: false,
                  model: AliasModel(
                    name: 'MetaAlias',
                    model: mapModel,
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
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
            ),
          },
          nameOverride: null,
          requestBody: null,
        );
        final immutableGenerator = ParseGenerator(
          nameManager: nameManager,
          package: package,
          backendGenerator: const DioBackendGenerator(),
          useImmutableCollections: true,
        );

        final code = collapseWhitespace(
          format(
            immutableGenerator
                .generateParseResponseMethod(operation)
                .accept(emitter)
                .toString(),
          ),
        );

        expect(
          code,
          contains(
            collapseWhitespace('''
            xMeta: IMap(
              (response.headers[r'X-Meta']?.join(',')).decodeSimpleMap(
                (v) => v.decodeSimpleString(context: r'X-Meta'),
                explode: true,
                context: r'X-Meta',
                isHeader: true,
              ),
            ),
          '''),
          ),
        );
        expect(
          code,
          contains(
            collapseWhitespace('''
            xOptional: (response.headers[r'X-Optional']?.join(',')) == null
              ? null
              : IMap(
                  (response.headers[r'X-Optional']?.join(','))
                    .decodeSimpleNullableMap(
                      (v) => v.decodeSimpleString(context: r'X-Optional'),
                      explode: false,
                      context: r'X-Optional',
                      isHeader: true,
                    ),
                ),
          '''),
          ),
        );
      },
    );

    test('generates for primitive response', () {
      final operation = Operation(
        operationId: 'primitiveOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/primitive',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: StringModel(context: context),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for enum response', () {
      final enumModel = EnumModel(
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
      );
      final operation = Operation(
        operationId: 'enumOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/enum',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: enumModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        AnonymousModel _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = AnonymousModel.fromJson(_$json);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for class response', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );
      final operation = Operation(
        operationId: 'classOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/class',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: classModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        User _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for list of primitives', () {
      final operation = Operation(
        operationId: 'listPrimitiveOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/list-primitive',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: ListModel(
                  content: IntegerModel(context: context),
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        List<int> _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonList<int>();
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for list of classes', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );
      final operation = Operation(
        operationId: 'listClassOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/list-class',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: ListModel(
                  content: classModel,
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        List<User> _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonList<Object?>()
                .map(User.fromJson)
                .toList();
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for oneOf/allOf polymorphic response', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'Pet',
        models: [
          (
            discriminatorValue: 'cat',
            model: ClassModel(
              isDeprecated: false,
              name: 'Cat',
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
          ),
          (
            discriminatorValue: 'dog',
            model: ClassModel(
              isDeprecated: false,
              name: 'Dog',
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
          ),
        ],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final operation = Operation(
        operationId: 'oneOfOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/oneof',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: oneOfModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        Pet _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = Pet.fromJson(_$json);
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for range response status', () {
      final operation = Operation(
        operationId: 'rangeStatusOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/range-status',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const RangeResponseStatus(min: 200, max: 299): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: StringModel(context: context),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        String _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (var status, r'application/json') when status != null && status >= 200 && status <= 299:
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonString();
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for default response status', () {
      final operation = Operation(
        operationId: 'defaultStatusOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/default-status',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const DefaultResponseStatus(): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: StringModel(context: context),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        String _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (_, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonString();
              return _$body;
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for multiple response status codes', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );
      final operation = Operation(
        operationId: 'multiStatusOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/multi-status',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: classModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
          const ExplicitResponseStatus(statusCode: 400): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: const {},
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        MultiStatusOpResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return MultiStatusOpResponse200(body: _$body);
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (400, _):
              return MultiStatusOpResponse400();
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('generates for response with headers', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );
      final responseHeaders = {
        'x-rate-limit': ResponseHeaderObject(
          name: 'x-rate-limit',
          context: context,
          description: '',
          isRequired: false,
          isDeprecated: false,
          model: IntegerModel(context: context),
          serialization: const ResponseHeaderStyle(
            encoding: ResponseHeaderEncoding.simple,
            explode: false,
          ),
          examples: const [],
        ),
        'x-expires-after': ResponseHeaderObject(
          name: 'x-expires-after',
          context: context,
          description: '',
          isRequired: false,
          isDeprecated: false,
          model: DateTimeModel(context: context),
          serialization: const ResponseHeaderStyle(
            encoding: ResponseHeaderEncoding.simple,
            explode: false,
          ),
          examples: const [],
        ),
      };
      final operation = Operation(
        operationId: 'headerStatusOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/header-status',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: responseHeaders,
            description: '',
            bodies: {
              ResponseBody(
                model: classModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        AnonymousResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return AnonymousResponse(
                  body: _$body,
                  xRateLimit: (response.headers[r'x-rate-limit']?.join(','))
                    .decodeSimpleNullableInt(context: r'x-rate-limit'),
                  xExpiresAfter: (response.headers[r'x-expires-after']?.join(','))
                    .decodeSimpleNullableDateTime(context: r'x-expires-after'),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test('combines headers, default, range, and explicit cases', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );
      final enumModel = EnumModel(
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
      );
      final operation = Operation(
        operationId: 'combinedOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/combined',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: {
              'x-rate-limit': ResponseHeaderObject(
                name: 'x-rate-limit',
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
            description: '',
            bodies: {
              ResponseBody(
                model: classModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
          const RangeResponseStatus(min: 400, max: 499): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: enumModel,
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
          const DefaultResponseStatus(): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: const {},
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        CombinedOpResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return CombinedOpResponse200(
                body: AnonymousResponse(
                  body: _$body,
                  xRateLimit: (response.headers[r'x-rate-limit']?.join(','))
                    .decodeSimpleNullableInt(context: r'x-rate-limit'),
                ),
              );
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (var status, r'application/json') when status != null && status >= 400 && status <= 499:
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = AnonymousModel.fromJson(_$json);
              return CombinedOpResponse4XX(body: _$body);
            case (var status, _) when status != null && status >= 400 && status <= 499:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (_, _):
              return CombinedOpResponseDefault();
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test(
      'emits explicit status arm before range arm declared earlier in spec',
      () {
        final okModel = ClassModel(
          isDeprecated: false,
          name: 'Ok',
          properties: [
            Property(
              name: 'value',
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
        );
        final genericModel = ClassModel(
          isDeprecated: false,
          name: 'Generic',
          properties: [
            Property(
              name: 'message',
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
        );
        final operation = Operation(
          operationId: 'getThing',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/thing',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const RangeResponseStatus(min: 200, max: 299): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: genericModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: okModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
          GetThingResponse _parseResponse(Response<List<int>> response) {
            final _$mediaType = extractMediaType(response.headers.value('content-type'));
            switch ((response.statusCode, _$mediaType)) {
              case (200, r'application/json'):
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Ok.fromJson(_$json);
                return GetThingResponse200(body: _$body);
              case (200, _):
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
              case (var status, r'application/json') when status != null && status >= 200 && status <= 299:
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Generic.fromJson(_$json);
                return GetThingResponse2XX(body: _$body);
              default:
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
            }
          }
        ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    test(
      'emits explicit, then range, then default arms when declared in reverse '
      'specificity order',
      () {
        final okModel = ClassModel(
          isDeprecated: false,
          name: 'Ok',
          properties: [
            Property(
              name: 'value',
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
        );
        final genericModel = ClassModel(
          isDeprecated: false,
          name: 'Generic',
          properties: [
            Property(
              name: 'message',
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
        );
        final operation = Operation(
          operationId: 'getThing',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/thing',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const DefaultResponseStatus(): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: const {},
            ),
            const RangeResponseStatus(min: 200, max: 299): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: genericModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: okModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
          GetThingResponse _parseResponse(Response<List<int>> response) {
            final _$mediaType = extractMediaType(response.headers.value('content-type'));
            switch ((response.statusCode, _$mediaType)) {
              case (200, r'application/json'):
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Ok.fromJson(_$json);
                return GetThingResponse200(body: _$body);
              case (200, _):
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
              case (var status, r'application/json') when status != null && status >= 200 && status <= 299:
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Generic.fromJson(_$json);
                return GetThingResponse2XX(body: _$body);
              case (var status, _) when status != null && status >= 200 && status <= 299:
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
              case (_, _):
                return GetThingResponseDefault();
            }
          }
        ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    test(
      'orders two same-specificity explicit arms by status code regardless of '
      'declaration order',
      () {
        final okModel = ClassModel(
          isDeprecated: false,
          name: 'Ok',
          properties: [
            Property(
              name: 'value',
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
        );
        final createdModel = ClassModel(
          isDeprecated: false,
          name: 'Created',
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
        );
        final operation = Operation(
          operationId: 'getThing',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/thing',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 201): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: createdModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: okModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
          GetThingResponse _parseResponse(Response<List<int>> response) {
            final _$mediaType = extractMediaType(response.headers.value('content-type'));
            switch ((response.statusCode, _$mediaType)) {
              case (200, r'application/json'):
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Ok.fromJson(_$json);
                return GetThingResponse200(body: _$body);
              case (200, _):
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
              case (201, r'application/json'):
                final _$json = decodeResponseJson<Object?>(response.data);
                final _$body = Created.fromJson(_$json);
                return GetThingResponse201(body: _$body);
              default:
                final _$content = response.headers.value('content-type') ?? 'not specified';
                final _$matched = _$mediaType ?? 'none';
                final _$status = response.statusCode;
                throw ResponseDecodingException(
                  'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                );
            }
          }
        ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    test('generates for response with alias', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );

      // Create the base response object
      final baseResponse = ResponseObject(
        name: 'BaseResponse',
        context: context,
        description: 'Base response with headers',
        headers: {
          'x-user-id': ResponseHeaderObject(
            name: 'x-user-id',
            context: context,
            description: 'User ID header',
            model: StringModel(context: context),
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        },
        bodies: {
          ResponseBody(
            model: classModel,
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      // Create an alias for the base response
      final aliasedResponse = ResponseAlias(
        name: 'AliasedResponse',
        context: context,
        response: baseResponse,
        description: null,
      );

      final operation = Operation(
        operationId: 'aliasOp',
        context: context,
        summary: 'Get user with alias',
        description: 'Get user by ID using aliased response',
        tags: {
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/users/{id}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        securitySchemes: const {},
        servers: const [],
        responses: {
          const ExplicitResponseStatus(statusCode: 200): aliasedResponse,
        },
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generateParseResponseMethod(operation);

      const expectedMethod = r'''
        BaseResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return BaseResponse(
                body: _$body,
                xUserId: (response.headers[r'x-user-id']?.join(','))
                    .decodeSimpleString(context: r'x-user-id'),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test('generates for response with header alias', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );

      // The actual header object
      final headerObject = ResponseHeaderObject(
        name: 'x-user-id',
        context: context,
        description: 'User ID header',
        model: StringModel(context: context),
        isRequired: true,
        isDeprecated: false,
        serialization: const ResponseHeaderStyle(
          encoding: ResponseHeaderEncoding.simple,
          explode: false,
        ),
        examples: const [],
      );

      // The alias header
      final headerAlias = ResponseHeaderAlias(
        name: 'x-user-id-alias',
        context: context,
        header: headerObject,
        description: null,
      );

      final response = ResponseObject(
        name: 'HeaderAliasResponse',
        context: context,
        description: 'Response with header alias',
        headers: {'x-user-id': headerAlias},
        bodies: {
          ResponseBody(
            model: classModel,
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final operation = Operation(
        operationId: 'headerAliasOp',
        context: context,
        summary: 'Get user with header alias',
        description: 'Get user by ID using header alias',
        tags: {
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/users/{id}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        securitySchemes: const {},
        servers: const [],
        responses: {const ExplicitResponseStatus(statusCode: 200): response},
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generateParseResponseMethod(operation);

      const expectedMethod = r'''
        HeaderAliasResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return HeaderAliasResponse(
                body: _$body,
                xUserId: (response.headers[r'x-user-id']?.join(','))
                    .decodeSimpleString(context: r'x-user-id'),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test('generates for response with header that normalizes to body', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'User',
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
      );

      final response = ResponseObject(
        name: 'BodyHeaderResponse',
        context: context,
        description: 'Response with header that normalizes to body',
        headers: {
          'body_': ResponseHeaderObject(
            name: 'body_',
            context: context,
            description: 'Body header',
            model: StringModel(context: context),
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        },
        bodies: {
          ResponseBody(
            model: classModel,
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final operation = Operation(
        operationId: 'bodyHeaderOp',
        context: context,
        summary: 'Get user with body header',
        description: 'Get user by ID with body header',
        tags: {
          Tag(
            name: 'users',
            summary: null,
            description: null,
            nameOverride: null,
          ),
        },
        isDeprecated: false,
        path: '/users/{id}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        securitySchemes: const {},
        servers: const [],
        responses: {const ExplicitResponseStatus(statusCode: 200): response},
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generateParseResponseMethod(operation);

      const expectedMethod = r'''
        BodyHeaderResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return BodyHeaderResponse(
                body2: _$body,
                body: (response.headers[r'body_']?.join(','))
                    .decodeSimpleString(context: r'body_'),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test(
      'keeps decoded body when a multi-response header normalizes to body',
      () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'User',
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
        );
        final response = ResponseObject(
          name: 'BodyHeaderResponse',
          context: context,
          description: 'Response with header that normalizes to body',
          headers: {
            'body_': ResponseHeaderObject(
              name: 'body_',
              context: context,
              description: 'Body header',
              model: StringModel(context: context),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: classModel,
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final errorResponse = ResponseObject(
          name: 'ErrorResponse',
          context: context,
          description: 'Empty error response',
          headers: const {},
          bodies: const {},
        );
        final operation = Operation(
          operationId: 'multiBodyHeaderOp',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          securitySchemes: const {},
          servers: const [],
          responses: {
            const ExplicitResponseStatus(statusCode: 200): response,
            const ExplicitResponseStatus(statusCode: 400): errorResponse,
          },
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);
        final generated = collapseWhitespace(
          format(method.accept(emitter).toString()),
        );

        expect(
          generated,
          contains(
            collapseWhitespace(r'''
              body2: _$body,
              body: (response.headers[r'body_']?.join(','))
                  .decodeSimpleString(context: r'body_'),
            '''),
          ),
        );
        expect(generated, contains('body2:'));
      },
    );

    test(
      'selects correct body model based on status code and content type',
      () {
        final response = ResponseObject(
          name: 'UserResponse',
          context: context,
          description: 'A user response',
          headers: const {},
          bodies: {
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/xml',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final operation = Operation(
          operationId: 'getUser',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/user',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {const ExplicitResponseStatus(statusCode: 200): response},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
        UserResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonString();
              return UserResponseJson(body: _$body);
            case (200, r'application/xml'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonInt();
              return UserResponseXml(body: _$body);
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(expectedMethod),
        );
      },
    );

    test(
      'uses resolved body name for multi-content response implementations',
      () {
        final response = ResponseObject(
          name: 'CollidingMultiContentResponse',
          context: context,
          description: 'A response with a colliding header',
          headers: {
            'body_': ResponseHeaderObject(
              name: 'body_',
              context: context,
              description: 'Body header',
              model: StringModel(context: context),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
            ResponseBody(
              model: IntegerModel(context: context),
              rawContentType: 'application/xml',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );
        final operation = Operation(
          operationId: 'getCollidingMultiContent',
          context: context,
          tags: const {},
          isDeprecated: false,
          path: '/multi-content',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {const ExplicitResponseStatus(statusCode: 200): response},
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          summary: null,
          description: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);
        final generated = collapseWhitespace(
          format(method.accept(emitter).toString()),
        );

        for (final implementation in [
          'CollidingMultiContentResponseJson',
          'CollidingMultiContentResponseXml',
        ]) {
          expect(
            generated,
            contains(
              collapseWhitespace('''
                return $implementation(
                  body2: _\$body,
                  body: (response.headers[r'body_']?.join(','))
                      .decodeSimpleString(context: r'body_'),
                );
              '''),
            ),
          );
        }
      },
    );

    test('handles multiple status codes with different content types', () {
      final successResponse = ResponseObject(
        name: 'SuccessResponse',
        context: context,
        description: 'Success response',
        headers: const {},
        bodies: {
          ResponseBody(
            model: StringModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final errorResponse = ResponseObject(
        name: 'ErrorResponse',
        context: context,
        description: 'Error response',
        headers: const {},
        bodies: {
          ResponseBody(
            model: IntegerModel(context: context),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final operation = Operation(
        operationId: 'getUser',
        context: context,
        tags: const {},
        isDeprecated: false,
        path: '/user',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): successResponse,
          const ExplicitResponseStatus(statusCode: 400): errorResponse,
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        summary: null,
        description: null,
        requestBody: null,
      );

      final method = generator.generateParseResponseMethod(operation);

      const expectedMethod = r'''
        GetUserResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonString();
              return GetUserResponse200(body: _$body);
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (400, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonInt();
              return GetUserResponse400(body: _$body);
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(expectedMethod),
      );
    });

    test('generates without default case when DefaultResponseStatus with null '
        'content type exists', () {
      final operation = Operation(
        operationId: 'defaultNullContentType',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/default-null-content',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const DefaultResponseStatus(): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: const {}, // Empty bodies will result in null content type
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      const expectedMethod = r'''
        void _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (_, _):
              return;
          }
        }
      ''';
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    group('Scoped Emitters', () {
      test('generates scoped response with headers', () {
        final operation = Operation(
          context: context,
          operationId: 'getUser',
          summary: 'Get user',
          description: 'Get user by ID',
          tags: {
            Tag(
              name: 'users',
              summary: null,
              description: null,
              nameOverride: null,
            ),
          },
          isDeprecated: false,
          path: '/users/{id}',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          securitySchemes: const {},
          servers: const [],
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              context: context,
              name: 'GetUserResponse',
              description: 'Response for GetUser',
              bodies: const <ResponseBody>{},
              headers: {
                'x-user-id': ResponseHeaderObject(
                  context: context,
                  name: 'x-user-id',
                  description: 'User ID header',
                  model: StringModel(context: context),
                  isRequired: true,
                  isDeprecated: false,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
            ),
          },
          nameOverride: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);

        final generated = method.accept(scopedEmitter).toString();
        expect(generated, contains('_i2.Response'));
        expect(generated, contains('_i1.GetUserResponse('));
      });
    });

    group('text/plain responses', () {
      test('generates text decoder for text/plain response', () {
        final operation = Operation(
          operationId: 'textOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/text',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'text/plain',
                  contentType: ContentType.text,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'text/plain'):
      final _$body = decodeResponseText(
        response.data,
        contentType: response.headers.value('content-type'),
      );
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('binary responses', () {
      test('generates bytes decoder for application/octet-stream response', () {
        final operation = Operation(
          operationId: 'binaryOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/binary',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: 'application/octet-stream',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
TonikFile _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/octet-stream'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates guarded case for type wildcard response media range', () {
        final operation = Operation(
          operationId: 'applicationWildcardOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/application-wildcard',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: 'application/*',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
TonikFile _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, _) when matchesMediaTypeRange(_$mediaType, r'application/*'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'generates guarded case for catch-all media range and status range',
        () {
          final operation = Operation(
            operationId: 'catchAllRangeOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/catch-all-range',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const RangeResponseStatus(min: 200, max: 299): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: BinaryModel(context: context),
                    rawContentType: '*/*',
                    contentType: ContentType.bytes,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
TonikFile _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (var status, _) when status != null && status >= 200 && status <= 299 && matchesMediaTypeRange(_$mediaType, r'*/*'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('orders exact media type before type wildcard before catch-all', () {
        final operation = Operation(
          operationId: 'wildcardPrecedenceOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/wildcard-precedence',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: '*/*',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: 'application/*',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseJson(body: _$body);
    case (200, _) when matchesMediaTypeRange(_$mediaType, r'application/*'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return AnonymousResponseModel2(body: _$body);
    case (200, _) when matchesMediaTypeRange(_$mediaType, r'*/*'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return AnonymousResponseModel(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates bytes decoder for image/png response', () {
        final operation = Operation(
          operationId: 'imageOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/image',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: 'image/png',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
TonikFile _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'image/png'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('mixed content types in one response', () {
      test('generates correct decoders for json, text, and binary', () {
        final operation = Operation(
          operationId: 'mixedOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/mixed',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'text/plain',
                  contentType: ContentType.text,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: BinaryModel(context: context),
                  rawContentType: 'application/octet-stream',
                  contentType: ContentType.bytes,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseJson(body: _$body);
    case (200, r'text/plain'):
      final _$body = decodeResponseText(
        response.data,
        contentType: response.headers.value('content-type'),
      );
      return AnonymousResponsePlain(body: _$body);
    case (200, r'application/octet-stream'):
      final _$body = TonikFileBytes(decodeResponseBytes(response.data));
      return AnonymousResponseOctetStream(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('form-urlencoded response bodies', () {
      test('generates for primitive form response', () {
        final operation = Operation(
          operationId: 'formPrimitiveOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-primitive',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = _$formString.decodeFormString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates for class model form response', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'FormData',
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
            Property(
              name: 'age',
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
        );

        final operation = Operation(
          operationId: 'formClassOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-class',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: classModel,
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
FormData _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = FormData.fromForm(_$formString, explode: true);
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates for integer form response', () {
        final operation = Operation(
          operationId: 'formIntegerOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-integer',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: IntegerModel(context: context),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
int _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = _$formString.decodeFormInt();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates for DateTime form response', () {
        final operation = Operation(
          operationId: 'formDateTimeOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-datetime',
          method: HttpMethod.post,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: DateTimeModel(context: context),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
DateTime _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = _$formString.decodeFormDateTime();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates pure throw for map form response', () {
        final operation = Operation(
          operationId: 'formMapOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-map',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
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
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
Map<String, String> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException('Map types cannot be form-decoded.');
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'generates pure throw for AliasModel resolving to map form response',
        () {
          final operation = Operation(
            operationId: 'formAliasMapOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/form-alias-map',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: AliasModel(
                      name: 'SessionMeta',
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
                      description: null,
                      isDeprecated: false,
                      isNullable: false,
                      isReadOnly: false,
                      isWriteOnly: false,
                    ),
                    rawContentType: 'application/x-www-form-urlencoded',
                    contentType: ContentType.form,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
SessionMeta _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException('Map types cannot be form-decoded.');
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('generates pure throw for list of class form response', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'FormItem',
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
        );

        final operation = Operation(
          operationId: 'formListClassOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-list-class',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: ListModel(
                    content: classModel,
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
List<FormItem> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException('ClassModel is not supported in lists for form decoding.');
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates pure throw for list of map form response', () {
        final operation = Operation(
          operationId: 'formListMapOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-list-map',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: ListModel(
                    content: MapModel(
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
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
List<Map<String, String>> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException('Unsupported model type for form decoding.');
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('NeverModel response headers', () {
      test('always throws for a required NeverModel header', () {
        final operation = Operation(
          operationId: 'requiredNeverHeaderOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/required-never-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: {
                'X-Never-Header': ResponseHeaderObject(
                  name: 'X-Never-Header',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: NeverModel(context: context, isNullable: false),
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
              description: '',
              bodies: const {},
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
        AnonymousResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, _):
              throw SimpleDecodingException(
                r'NeverModel does not permit any value at X-Never-Header',
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('always throws for a required NeverModel header next to a body, '
          'another header and another status', () {
        final operation = Operation(
          operationId: 'requiredNeverHeaderMultiStatusOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/required-never-header-multi-status',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: {
                'X-Never-Header': ResponseHeaderObject(
                  name: 'X-Never-Header',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: NeverModel(context: context, isNullable: false),
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
                'X-Trace-Id': ResponseHeaderObject(
                  name: 'X-Trace-Id',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: StringModel(context: context),
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 400): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: const {},
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
        RequiredNeverHeaderMultiStatusOpResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              throw SimpleDecodingException(
                r'NeverModel does not permit any value at X-Never-Header',
              );
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (400, _):
              return RequiredNeverHeaderMultiStatusOpResponse400();
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates runtime check for NeverModel header', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'User',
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
        );
        final responseHeaders = {
          'X-Any-Header': ResponseHeaderObject(
            name: 'X-Any-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: AnyModel(context: context),
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
          'X-Never-Header': ResponseHeaderObject(
            name: 'X-Never-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: NeverModel(context: context, isNullable: false),
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        };
        final operation = Operation(
          operationId: 'neverHeaderOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/never-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: responseHeaders,
              description: '',
              bodies: {
                ResponseBody(
                  model: classModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);

        // NeverModel headers should generate a runtime check that throws
        // only if the server sends a value.
        const expectedMethod = r'''
        AnonymousResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              if (response.headers[r'X-Never-Header']?.join(',') != null) {
                throw SimpleDecodingException(
                  r'NeverModel does not permit any value at X-Never-Header',
                );
              }
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return AnonymousResponse(
                  body: _$body,
                  xAnyHeader: (response.headers[r'X-Any-Header']?.join(',')),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(expectedMethod),
        );
      });

      test('generates runtime check for NeverModel header behind an alias', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'User',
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
        );
        final responseHeaders = {
          'X-Any-Header': ResponseHeaderObject(
            name: 'X-Any-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: AnyModel(context: context),
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
          'X-Never-Header': ResponseHeaderObject(
            name: 'X-Never-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: AliasModel(
              name: 'NullType',
              model: NeverModel(context: context, isNullable: true),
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
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        };
        final operation = Operation(
          operationId: 'neverAliasHeaderOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/never-alias-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: responseHeaders,
              description: '',
              bodies: {
                ResponseBody(
                  model: classModel,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
        AnonymousResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              if (response.headers[r'X-Never-Header']?.join(',') != null) {
                throw SimpleDecodingException(
                  r'NeverModel does not permit any value at X-Never-Header',
                );
              }
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return AnonymousResponse(
                  body: _$body,
                  xAnyHeader: (response.headers[r'X-Any-Header']?.join(',')),
              );
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(expectedMethod),
        );
      });

      test(
        'generates runtime check for NeverModel header in multi-response',
        () {
          final classModel = ClassModel(
            isDeprecated: false,
            name: 'User',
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
          );
          final responseHeaders = {
            'X-Never-Header': ResponseHeaderObject(
              name: 'X-Never-Header',
              context: context,
              description: '',
              isRequired: false,
              isDeprecated: false,
              model: NeverModel(context: context, isNullable: false),
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          };
          final operation = Operation(
            operationId: 'multiNeverOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/multi-never',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: responseHeaders,
                description: '',
                bodies: {
                  ResponseBody(
                    model: classModel,
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
              const ExplicitResponseStatus(statusCode: 404): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);

          // Multi-response should also generate runtime check for NeverModel.
          const expectedMethod = r'''
        MultiNeverOpResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              if (response.headers[r'X-Never-Header']?.join(',') != null) {
                throw SimpleDecodingException(
                  r'NeverModel does not permit any value at X-Never-Header',
                );
              }
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = User.fromJson(_$json);
              return MultiNeverOpResponse200(body: AnonymousResponse(body: _$body));
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (404, r'application/json'):
              final _$json = decodeResponseJson<Object?>(response.data);
              final _$body = _$json.decodeJsonString();
              return MultiNeverOpResponse404(body: _$body);
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(expectedMethod),
          );
        },
      );
    });

    group('simple response headers that cannot be decoded', () {
      test(
        'throw for a tuple header with a complex position in multi-response',
        () {
          final pairModel = TupleModel(
            name: null,
            elements: [
              TupleElement(
                model: IntegerModel(context: context),
                isNullable: false,
                isRequired: true,
              ),
              TupleElement(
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
          );
          final operation = Operation(
            operationId: 'getPair',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/pairs',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: {
                  'X-Pair': ResponseHeaderObject(
                    name: 'X-Pair',
                    context: context,
                    description: '',
                    isRequired: true,
                    isDeprecated: false,
                    model: pairModel,
                    serialization: const ResponseHeaderStyle(
                      encoding: ResponseHeaderEncoding.simple,
                      explode: false,
                    ),
                    examples: const [],
                  ),
                },
                description: '',
                bodies: {
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
              const ExplicitResponseStatus(statusCode: 404): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: const {},
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);

          const expectedMethod = r'''
        GetPairResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              throw SimpleDecodingException(
                r'Tuples with complex positions are not supported in simple encoding at X-Pair',
              );
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (404, _):
              return GetPairResponse404();
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(expectedMethod),
          );
        },
      );

      test('throw for their response case in multi-response', () {
        final userModel = ClassModel(
          isDeprecated: false,
          name: 'User',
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
        );
        final operation = Operation(
          operationId: 'listUsers',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/users',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: {
                'X-Users': ResponseHeaderObject(
                  name: 'X-Users',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: ListModel(
                    content: userModel,
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 404): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: const {},
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
        ListUsersResponse _parseResponse(Response<List<int>> response) {
          final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
            case (200, r'application/json'):
              throw SimpleDecodingException(
                r'Lists of objects are not supported in simple encoding at X-Users',
              );
            case (200, _):
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
            case (404, _):
              return ListUsersResponse404();
            default:
              final _$content = response.headers.value('content-type') ?? 'not specified';
              final _$matched = _$mediaType ?? 'none';
              final _$status = response.statusCode;
              throw ResponseDecodingException(
                'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
              );
          }
        }
      ''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(expectedMethod),
        );
      });
    });

    group('NeverModel response bodies', () {
      test(
        'decodes ListModel<NeverModel> JSON body before rejecting items',
        () {
          final operation = Operation(
            operationId: 'listNeverOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/list-never',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: ListModel(
                      content: NeverModel(context: context, isNullable: false),
                      context: context,
                      examples: const [],
                      name: null,
                      nameOverride: null,
                      isNullable: false,
                      isContentNullable: false,
                      isReadOnly: false,
                      isWriteOnly: false,
                    ),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
List<Never> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json
          .decodeJsonList<Object?>()
          .map(
            (e) => throw JsonDecodingException(
              'Cannot decode List<NeverModel> - this type does not permit any value.',
            ),
          )
          .toList();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('generates pure throw for non-nullable NeverModel JSON body', () {
        final operation = Operation(
          operationId: 'pureNeverOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/pure-never',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: NeverModel(context: context, isNullable: false),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
Never _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      throw JsonDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'generates pure throw for AliasModel resolving to NeverModel JSON body',
        () {
          final operation = Operation(
            operationId: 'aliasNeverOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/alias-never',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: AliasModel(
                      name: 'NeverAlias',
                      model: NeverModel(context: context, isNullable: false),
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
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
NeverAlias _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      throw JsonDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('decodes nullable NeverModel JSON body with a null guard', () {
        final operation = Operation(
          operationId: 'nullableNeverBodyOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/nullable-never-body',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: NeverModel(context: context, isNullable: true),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
Never? _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json == null
          ? null
          : throw JsonDecodingException(
              'Cannot decode NeverModel - this type does not permit any value.',
            );
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'decodes aliased nullable NeverModel JSON body with a null guard',
        () {
          final operation = Operation(
            operationId: 'aliasedNullableNeverBodyOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/aliased-nullable-never-body',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: AliasModel(
                      name: 'NullType',
                      model: NeverModel(context: context, isNullable: true),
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
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
NullType _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json == null
          ? null
          : throw JsonDecodingException(
              'Cannot decode NeverModel - this type does not permit any value.',
            );
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test(
        'multi-status response keeps non-Never case unchanged and emits pure '
        'throw for Never case',
        () {
          final operation = Operation(
            operationId: 'multiNeverBodyOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/multi-never-body',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: NeverModel(context: context, isNullable: false),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
              const ExplicitResponseStatus(statusCode: 404): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
MultiNeverBodyOpResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      throw JsonDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    case (200, _):
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
    case (404, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return MultiNeverBodyOpResponse404(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('emits never-header check before pure throw without wrapper', () {
        final responseHeaders = {
          'X-Never-Header': ResponseHeaderObject(
            name: 'X-Never-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: NeverModel(context: context, isNullable: false),
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        };
        final operation = Operation(
          operationId: 'neverBodyAndHeaderOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/never-body-and-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: responseHeaders,
              description: '',
              bodies: {
                ResponseBody(
                  model: NeverModel(context: context, isNullable: false),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      if (response.headers[r'X-Never-Header']?.join(',') != null) {
        throw SimpleDecodingException(
          r'NeverModel does not permit any value at X-Never-Header',
        );
      }
      throw JsonDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('multi-status response emits pure throw with never-header check '
          'without wrapper construction for Never body case', () {
        final responseHeaders = {
          'X-Never-Header': ResponseHeaderObject(
            name: 'X-Never-Header',
            context: context,
            description: '',
            isRequired: false,
            isDeprecated: false,
            model: NeverModel(context: context, isNullable: false),
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        };
        final operation = Operation(
          operationId: 'multiNeverBodyHeaderOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/multi-never-body-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: responseHeaders,
              description: '',
              bodies: {
                ResponseBody(
                  model: NeverModel(context: context, isNullable: false),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 404): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
MultiNeverBodyHeaderOpResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      if (response.headers[r'X-Never-Header']?.join(',') != null) {
        throw SimpleDecodingException(
          r'NeverModel does not permit any value at X-Never-Header',
        );
      }
      throw JsonDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    case (200, _):
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
    case (404, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return MultiNeverBodyHeaderOpResponse404(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates pure throw for AliasModel resolving to NeverModel '
          'form-urlencoded body', () {
        final operation = Operation(
          operationId: 'formAliasNeverOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-alias-never',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: AliasModel(
                    name: 'NeverFormAlias',
                    model: NeverModel(context: context, isNullable: false),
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
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
NeverFormAlias _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'generates pure throw for required NeverModel form-urlencoded body',
        () {
          final operation = Operation(
            operationId: 'formNeverBodyOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/form-never-body',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: NeverModel(context: context, isNullable: false),
                    rawContentType: 'application/x-www-form-urlencoded',
                    contentType: ContentType.form,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
Never _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      throw FormDecodingException(
        'Cannot decode NeverModel - this type does not permit any value.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );
        },
      );

      test('decodes required ListModel<NeverModel> '
          'form-urlencoded body', () {
        final operation = Operation(
          operationId: 'formListNeverBodyOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-list-never-body',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: ListModel(
                    content: NeverModel(context: context, isNullable: false),
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
List<Never> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = _$formString
          .decodeFormStringList()
          .map(
            (e) => throw FormDecodingException(
              'Cannot decode List<NeverModel> - this type does not permit any value.',
            ),
          )
          .toList();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('decodes nullable ListModel<NeverModel> form body before rejecting '
          'items', () {
        final operation = Operation(
          operationId: 'formNullableListNeverBodyOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/form-nullable-list-never-body',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: ListModel(
                    content: NeverModel(context: context, isNullable: false),
                    isNullable: true,
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
List<Never>? _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/x-www-form-urlencoded'):
      final _$formString = decodeResponseText(response.data);
      final _$body = _$formString
          .decodeFormStringList()
          .map(
            (e) => throw FormDecodingException(
              'Cannot decode List<NeverModel> - this type does not permit any value.',
            ),
          )
          .toList();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('multipart response', () {
      test('generates code that throws ResponseDecodingException '
          'instead of crashing the generator', () {
        final operation = Operation(
          operationId: 'multipartOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/multipart',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'multipart/form-data',
                  contentType: ContentType.multipart,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        // Should not throw at generation time.
        final method = generator.generateParseResponseMethod(operation);
        final actual = format(method.accept(emitter).toString());

        // Generated code should contain a throw of
        // ResponseDecodingException with the correct message.
        expect(
          collapseWhitespace(actual),
          contains(
            collapseWhitespace(
              'throw ResponseDecodingException(\n'
              "'Multipart response body decoding is not supported.',\n"
              ');',
            ),
          ),
        );
      });

      test('generated multipart response method is well-formed '
          'and matches expected output', () {
        final operation = Operation(
          operationId: 'multipartOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/multipart',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'multipart/form-data',
                  contentType: ContentType.multipart,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'multipart/form-data'):
      throw ResponseDecodingException(
        'Multipart response body decoding is not supported.',
      );
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('generates multipart response in multi-response operation', () {
        final operation = Operation(
          operationId: 'multipartMultiOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/multipart-multi',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'multipart/form-data',
                  contentType: ContentType.multipart,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
            const ExplicitResponseStatus(statusCode: 404): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        // Should not throw at generation time.
        final method = generator.generateParseResponseMethod(operation);
        final actual = format(method.accept(emitter).toString());

        // The multipart case should throw ResponseDecodingException.
        expect(
          collapseWhitespace(actual),
          contains(
            collapseWhitespace(
              'throw ResponseDecodingException(\n'
              "'Multipart response body decoding is not supported.',\n"
              ');',
            ),
          ),
        );
      });
    });

    group('special characters in content type', () {
      test('generates valid code when content type contains single quote', () {
        final operation = Operation(
          operationId: 'specialContentTypeOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/test',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: "application/vnd.it's+json",
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = generator.generateParseResponseMethod(operation);

        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r"application/vnd.it's+json"):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('spec content type normalization', () {
      test('lowercases mixed-case spec key in case pattern', () {
        final operation = Operation(
          operationId: 'mixedCaseContentTypeOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/mixed-case',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'Application/JSON',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test(
        'falls back to the declared charset and uses it for JSON decoding',
        () {
          final operation = Operation(
            operationId: 'paramContentTypeOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/param-content',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'Application/JSON; CHARSET=UTF-8',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data, contentType: r'Application/JSON; CHARSET=UTF-8');
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );

          final selection = generator.generateResponseSelectionMethod(
            operation,
          );
          const expectedSelection = r'''
bool? _isStreamingResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      return false;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(selection.accept(emitter).toString())),
            collapseWhitespace(format(expectedSelection)),
          );
        },
      );

      test('normalizes spec key for range response status', () {
        final operation = Operation(
          operationId: 'rangeNormalizedOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/range-normalized',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const RangeResponseStatus(min: 200, max: 299): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'Application/Problem+JSON',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (var status, r'application/problem+json') when status != null && status >= 200 && status <= 299:
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('normalizes spec key for default response status', () {
        final operation = Operation(
          operationId: 'defaultNormalizedOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/default-normalized',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const DefaultResponseStatus(): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/vnd.foo+json; version=1',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (_, r'application/vnd.foo+json') when matchesMediaTypeParameters(response.headers.value('content-type'), {r'version': r'1'}):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('emits no warnings when normalizing a non-colliding spec key', () {
        final previousRootLevel = Logger.root.level;
        Logger.root.level = Level.ALL;
        addTearDown(() => Logger.root.level = previousRootLevel);

        final logs = <LogRecord>[];
        final sub = Logger('ParseGenerator').onRecord.listen(logs.add);
        addTearDown(sub.cancel);

        final operation = Operation(
          operationId: 'silentNormalizationOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/silent-normalization',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json; charset=utf-8',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        generator.generateParseResponseMethod(operation);

        final warnings = logs
            .where((r) => r.level == Level.WARNING)
            .map((r) => r.message)
            .toList();
        expect(warnings, isEmpty);
      });

      test(
        'dedupes spec keys that normalize to the same media type, keeps first '
        'raw entry, and names distinct dropped model types in the warning',
        () {
          final previousRootLevel = Logger.root.level;
          Logger.root.level = Level.ALL;
          addTearDown(() => Logger.root.level = previousRootLevel);

          final logs = <LogRecord>[];
          final sub = Logger('ParseGenerator').onRecord.listen(logs.add);
          addTearDown(sub.cancel);

          final operation = Operation(
            operationId: 'dedupeContentTypeOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/dedupe-content',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                  ResponseBody(
                    model: IntegerModel(context: context),
                    rawContentType: 'application/JSON',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                  ResponseBody(
                    model: IntegerModel(context: context),
                    rawContentType: 'Application/JSON',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );
          final method = generator.generateParseResponseMethod(operation);
          const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseJson(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(method.accept(emitter).toString())),
            collapseWhitespace(format(expectedMethod)),
          );

          final warnings = logs
              .where((r) => r.level == Level.WARNING)
              .map((r) => r.message)
              .toList();
          expect(warnings, hasLength(1));
          expect(warnings.single, contains('application/JSON'));
          expect(warnings.single, contains('Application/JSON'));
          expect(warnings.single, contains('kept model: StringModel'));
          expect(warnings.single, contains('dropped models:'));
          expect(warnings.single, contains('IntegerModel'));
        },
      );

      test(
        'orders meaningful parameters and preserves distinct charset variants',
        () {
          final previousRootLevel = Logger.root.level;
          Logger.root.level = Level.ALL;
          addTearDown(() => Logger.root.level = previousRootLevel);
          final logs = <LogRecord>[];
          final sub = Logger('ParseGenerator').onRecord.listen(logs.add);
          addTearDown(sub.cancel);

          final operation = Operation(
            operationId: 'parameterVariants',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/parameter-variants',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: null,
                context: context,
                headers: const {},
                description: '',
                bodies: {
                  ResponseBody(
                    model: IntegerModel(context: context),
                    rawContentType: 'application/json; charset=utf-8',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                  ResponseBody(
                    model: StringModel(context: context),
                    rawContentType: 'application/json; version=2',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                  ResponseBody(
                    model: BooleanModel(context: context),
                    rawContentType:
                        'application/json; version=2; charset=UTF-8',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                  ResponseBody(
                    model: DoubleModel(context: context),
                    rawContentType:
                        'Application/JSON; CHARSET="utf-8"; VERSION="2"',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
            },
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
          );

          final generated = generator
              .generateParseResponseMethod(operation)
              .accept(emitter)
              .toString();

          const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json') when matchesMediaTypeParameters(response.headers.value('content-type'), {r'version': r'2', r'charset': r'utf-8'}):
      final _$json = decodeResponseJson<Object?>(response.data, contentType: r'application/json; version=2; charset=UTF-8');
      final _$body = _$json.decodeJsonBool();
      return AnonymousResponseJsonVersion2CharsetUtf8(body: _$body);
    case (200, r'application/json') when matchesMediaTypeParameters(response.headers.value('content-type'), {r'version': r'2'}):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseJsonVersion2(body: _$body);
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data, contentType: r'application/json; charset=utf-8');
      final _$body = _$json.decodeJsonInt();
      return AnonymousResponseJsonCharsetUtf8(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
          expect(
            collapseWhitespace(format(generated)),
            collapseWhitespace(format(expectedMethod)),
          );
          final warnings = logs.where(
            (record) => record.level == Level.WARNING,
          );
          expect(warnings, hasLength(1));
          expect(
            warnings.single.message,
            contains('dropped models: DoubleModel'),
          );
        },
      );

      test('dedupes two independent collision groups and emits one warning per '
          'group', () {
        final previousRootLevel = Logger.root.level;
        Logger.root.level = Level.ALL;
        addTearDown(() => Logger.root.level = previousRootLevel);

        final logs = <LogRecord>[];
        final sub = Logger('ParseGenerator').onRecord.listen(logs.add);
        addTearDown(sub.cancel);

        final operation = Operation(
          operationId: 'multiGroupDedupeOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/multi-group-dedupe',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'Application/JSON',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/xml',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'Application/XML',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
AnonymousResponse _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseJson(body: _$body);
    case (200, r'application/xml'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = _$json.decodeJsonString();
      return AnonymousResponseXml(body: _$body);
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );

        final warnings = logs
            .where((r) => r.level == Level.WARNING)
            .map((r) => r.message)
            .toList();
        expect(warnings, hasLength(2));
        final jsonWarning = warnings.firstWhere(
          (w) => w.contains('"application/json"'),
        );
        expect(jsonWarning, contains('Application/JSON'));
        expect(jsonWarning, isNot(contains('kept model:')));
        expect(jsonWarning, isNot(contains('dropped models:')));
        final xmlWarning = warnings.firstWhere(
          (w) => w.contains('"application/xml"'),
        );
        expect(xmlWarning, contains('Application/XML'));
        expect(xmlWarning, isNot(contains('kept model:')));
        expect(xmlWarning, isNot(contains('dropped models:')));
      });
    });

    test('generates runtime throw for multipart response body', () {
      final operation = Operation(
        operationId: 'multipartResponseOp',
        context: context,
        summary: '',
        description: '',
        tags: const {},
        isDeprecated: false,
        path: '/multipart-response',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            headers: const {},
            description: '',
            bodies: {
              ResponseBody(
                model: ClassModel(
                  name: 'TestModel',
                  properties: const [],
                  context: context,
                  isDeprecated: false,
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
                rawContentType: 'multipart/form-data',
                contentType: ContentType.multipart,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        },
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generateParseResponseMethod(operation);
      final generated = format(method.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            '''throw ResponseDecodingException( 'Multipart response body decoding is not supported.', );''',
          ),
        ),
      );
    });

    group('immutable collections', () {
      late ParseGenerator immutableGenerator;

      setUp(() {
        immutableGenerator = ParseGenerator(
          nameManager: nameManager,
          package: package,
          backendGenerator: const DioBackendGenerator(),
          useImmutableCollections: true,
        );
      });

      test('generates IList return type for direct list response body', () {
        final operation = Operation(
          operationId: 'listStringsOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/strings',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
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
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = immutableGenerator.generateParseResponseMethod(
          operation,
        );
        const expectedMethod = r'''
IList<String> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = IList(_$json.decodeJsonList<String>());
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      group('named list in form content', () {
        late ListModel scopeList;

        setUp(() {
          scopeList = ListModel(
            content: StringModel(context: context),
            context: context,
            examples: const [],
            name: 'ScopeList',
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );
        });

        String generateLibrary(ResponseStatus status, ResponseObject response) {
          final method =
              ParseGenerator(
                nameManager: nameManager,
                package: 'my_api',
                backendGenerator: const DioBackendGenerator(),
                useImmutableCollections: true,
              ).generateParseResponseMethod(
                Operation(
                  operationId: 'listScopes',
                  context: context,
                  summary: '',
                  description: '',
                  tags: const {},
                  isDeprecated: false,
                  path: '/scopes',
                  method: HttpMethod.get,
                  headers: const {},
                  queryParameters: const {},
                  pathParameters: const {},
                  cookieParameters: const {},
                  responses: {status: response},
                  securitySchemes: const {},
                  servers: const [],
                  nameOverride: null,
                  requestBody: null,
                ),
              );
          final clazz = Class(
            (b) => b
              ..name = 'Temp'
              ..methods.add(method),
          );
          return format(
            Library((b) => b..body.add(clazz)).accept(scopedEmitter).toString(),
          );
        }

        test('imports IList for a response body', () {
          final generated = generateLibrary(
            const ExplicitResponseStatus(statusCode: 200),
            ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: scopeList,
                  rawContentType: 'application/x-www-form-urlencoded',
                  contentType: ContentType.form,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          );

          const expected = r'''
// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:my_api/src/model/scope_list.dart' as _i1;
import 'package:dio/dio.dart' as _i2;
import 'dart:core' as _i3;
import 'package:tonik_util/tonik_util.dart' as _i4;
import 'package:fast_immutable_collections/fast_immutable_collections.dart' as _i5;

class Temp {
  _i1.ScopeList _parseResponse(_i2.Response<_i3.List<_i3.int>> response) {
    final _$mediaType = _i4.extractMediaType(response.headers.value('content-type'));
    switch ((response.statusCode, _$mediaType)) {
      case (200, r'application/x-www-form-urlencoded'):
        final _$formString = _i4.decodeResponseText(response.data);
        final _$body = _i5.IList(_$formString.decodeFormStringList());
        return _$body;
      default:
        final _$content = response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
    }
  }
}
''';
          expect(
            collapseWhitespace(generated),
            collapseWhitespace(format(expected)),
          );
        });

        test('imports IList for required and optional response headers', () {
          const formContent = ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          );
          final generated = generateLibrary(
            const ExplicitResponseStatus(statusCode: 204),
            ResponseObject(
              name: null,
              context: context,
              headers: {
                'X-Scopes': ResponseHeaderObject(
                  name: 'X-Scopes',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: scopeList,
                  serialization: formContent,
                  examples: const [],
                ),
                'X-Denied': ResponseHeaderObject(
                  name: 'X-Denied',
                  context: context,
                  description: '',
                  isRequired: false,
                  isDeprecated: false,
                  model: scopeList,
                  serialization: formContent,
                  examples: const [],
                ),
              },
              description: '',
              bodies: const {},
            ),
          );

          const expected = r'''
// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:my_api/src/response/anonymous_response.dart' as _i1;
import 'package:dio/dio.dart' as _i2;
import 'dart:core' as _i3;
import 'package:tonik_util/tonik_util.dart' as _i4;
import 'package:fast_immutable_collections/fast_immutable_collections.dart' as _i5;

class Temp {
  _i1.AnonymousResponse _parseResponse(_i2.Response<_i3.List<_i3.int>> response) {
    final _$mediaType = _i4.extractMediaType(response.headers.value('content-type'));
    switch ((response.statusCode, _$mediaType)) {
      case (204, _):
        final _$xDeniedHeader = response.headers[r'X-Denied']?.join(',');
        return _i1.AnonymousResponse(
          xScopes: _i5.IList(
            (response.headers[r'X-Scopes']?.join(','))
                .decodeSimpleString(context: r'X-Scopes')
                .decodeFormStringList(context: r'X-Scopes'),
          ),
          xDenied: switch (_$xDeniedHeader.decodeFormNullableStringList(
            context: r'X-Denied',
          )) {
            null => null,
            final list => _i5.IList(list),
          },
        );
      default:
        final _$content = response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
    }
  }
}
''';
          expect(
            collapseWhitespace(generated),
            collapseWhitespace(format(expected)),
          );
        });
      });

      test('generates IMap return type for direct map response body', () {
        final operation = Operation(
          operationId: 'getCountsOp',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/counts',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: MapModel(
                    valueModel: IntegerModel(context: context),
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isValueNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = immutableGenerator.generateParseResponseMethod(
          operation,
        );
        const expectedMethod = r'''
IMap<String, int> _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      final _$body = IMap(_$json.decodeJsonMap((v) => v.decodeJsonInt()));
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    test(
      r'splices _$decodeTree helper into _parseResponse for self-referential '
      'MapModel response body',
      () {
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

        final operation = Operation(
          operationId: 'getTree',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/tree',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: tree,
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );
        final method = generator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
Tree _parseResponse(Response<List<int>> response) {
  final _$mediaType = extractMediaType(response.headers.value('content-type'));
          switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.data);
      late final Tree Function(Object?) _$decodeTree;
      _$decodeTree = (Object? v) => v.decodeJsonMap((v) => _$decodeTree(v), context: r'Tree');
      final _$body = _$decodeTree(_$json);
      return _$body;
    default:
      final _$content = response.headers.value('content-type') ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException('Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}');
  }
}
''';
        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      },
    );

    group('http response normalization', () {
      late ParseGenerator httpGenerator;

      setUp(() {
        httpGenerator = ParseGenerator(
          nameManager: nameManager,
          package: package,
          backendGenerator: const HttpBackendGenerator(),
        );
      });

      test('selects status and media type and decodes native body bytes', () {
        final operation = Operation(
          operationId: 'httpJsonResponse',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/http-json',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 200): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = httpGenerator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response response) {
  final _$mediaType = extractMediaType(response.headers['content-type']);
  switch ((response.statusCode, _$mediaType)) {
    case (200, r'application/json'):
      final _$json = decodeResponseJson<Object?>(response.bodyBytes);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content =
          response.headers['content-type'] ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('omits nullable guard for range status', () {
        final operation = Operation(
          operationId: 'httpRangeResponse',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/http-range',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const RangeResponseStatus(min: 400, max: 499): ResponseObject(
              name: null,
              context: context,
              headers: const {},
              description: '',
              bodies: {
                ResponseBody(
                  model: StringModel(context: context),
                  rawContentType: 'application/json',
                  contentType: ContentType.json,
                  examples: const [],
                  delivery: ResponseDelivery.complete,
                ),
              },
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = httpGenerator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
String _parseResponse(Response response) {
  final _$mediaType = extractMediaType(response.headers['content-type']);
  switch ((response.statusCode, _$mediaType)) {
    case (var status, r'application/json')
        when status >= 400 && status <= 499:
      final _$json = decodeResponseJson<Object?>(response.bodyBytes);
      final _$body = _$json.decodeJsonString();
      return _$body;
    default:
      final _$content =
          response.headers['content-type'] ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });

      test('decodes typed headers from lower-cased split values', () {
        final operation = Operation(
          operationId: 'httpHeaderResponse',
          context: context,
          summary: '',
          description: '',
          tags: const {},
          isDeprecated: false,
          path: '/http-header',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: const {},
          cookieParameters: const {},
          responses: {
            const ExplicitResponseStatus(statusCode: 204): ResponseObject(
              name: null,
              context: context,
              headers: {
                'X-Rate-Limit': ResponseHeaderObject(
                  name: 'X-Rate-Limit',
                  context: context,
                  description: '',
                  isRequired: true,
                  isDeprecated: false,
                  model: IntegerModel(context: context),
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  examples: const [],
                ),
              },
              description: '',
              bodies: const {},
            ),
          },
          securitySchemes: const {},
          servers: const [],
          nameOverride: null,
          requestBody: null,
        );

        final method = httpGenerator.generateParseResponseMethod(operation);
        const expectedMethod = r'''
AnonymousResponse _parseResponse(Response response) {
  final _$mediaType = extractMediaType(response.headers['content-type']);
  switch ((response.statusCode, _$mediaType)) {
    case (204, _):
      return AnonymousResponse(
        xRateLimit:
            (response.headers[r'x-rate-limit'])
                .decodeSimpleInt(context: r'X-Rate-Limit'),
      );
    default:
      final _$content =
          response.headers['content-type'] ?? 'not specified';
      final _$matched = _$mediaType ?? 'none';
      final _$status = response.statusCode;
      throw ResponseDecodingException(
        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
      );
  }
}
''';

        expect(
          collapseWhitespace(format(method.accept(emitter).toString())),
          collapseWhitespace(format(expectedMethod)),
        );
      });
    });

    group('content response headers', () {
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
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      ResponseHeaderObject contentHeader(
        String name,
        Model model,
        ContentSerialization content, {
        bool isRequired = true,
      }) => ResponseHeaderObject(
        name: name,
        context: context,
        description: '',
        isRequired: isRequired,
        isDeprecated: false,
        model: model,
        serialization: content,
        examples: const [],
      );

      ResponseObject response({
        required Map<String, ResponseHeader> headers,
        Model? jsonBody,
      }) => ResponseObject(
        name: null,
        context: context,
        headers: headers,
        description: '',
        bodies: {
          if (jsonBody != null)
            ResponseBody(
              model: jsonBody,
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
        },
      );

      String generate(Map<ResponseStatus, Response> responses) {
        final method = generator.generateParseResponseMethod(
          Operation(
            operationId: 'contentHeaderOp',
            context: context,
            summary: '',
            description: '',
            tags: const {},
            isDeprecated: false,
            path: '/content-header',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            responses: responses,
            securitySchemes: const {},
            servers: const [],
            nameOverride: null,
            requestBody: null,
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

      test('decodes a required json content header with '
          'decodeJsonHeaderValue and fromJson', () {
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-Filter': contentHeader(
                'X-Filter',
                classModel('Filter'),
                jsonContent,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  final _$xFilterJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Filter']?.join(','))
                        .decodeSimpleString(context: r'X-Filter'),
                    context: r'X-Filter',
                  );
                  return AnonymousResponse(xFilter: Filter.fromJson(_$xFilterJson));
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('decodes a json null in a required nullable json content header '
          'to null', () {
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-Filter': contentHeader(
                'X-Filter',
                AliasModel(
                  name: 'NullableFilter',
                  model: classModel('Filter'),
                  context: context,
                  examples: const [],
                  defaultValue: null,
                  nameOverride: null,
                  description: null,
                  isDeprecated: false,
                  isNullable: true,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                jsonContent,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  final _$xFilterJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Filter']?.join(','))
                        .decodeSimpleString(context: r'X-Filter'),
                    context: r'X-Filter',
                  );
                  return AnonymousResponse(
                    xFilter: _$xFilterJson == null ? null : Filter.fromJson(_$xFilterJson),
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('decodes an absent optional json content header to null', () {
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-Filter': contentHeader(
                'X-Filter',
                classModel('Filter'),
                jsonContent,
                isRequired: false,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  final _$xFilterHeader = response.headers[r'X-Filter']?.join(',');
                  final _$xFilterJson = _$xFilterHeader == null
                      ? null
                      : decodeJsonHeaderValue(_$xFilterHeader, context: r'X-Filter');
                  return AnonymousResponse(
                    xFilter: _$xFilterJson == null ? null : Filter.fromJson(_$xFilterJson),
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('passes text content headers through as the raw header string', () {
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-Note': contentHeader(
                'X-Note',
                StringModel(context: context),
                textContent,
              ),
              'X-Trace': contentHeader(
                'X-Trace',
                StringModel(context: context),
                textContent,
                isRequired: false,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  return AnonymousResponse(
                    xNote: (response.headers[r'X-Note']?.join(','))
                        .decodeSimpleString(context: r'X-Note'),
                    xTrace: response.headers[r'X-Trace']?.join(','),
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      group('form content', () {
        const formContent = ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        );

        test('decodes a required form content header with fromForm', () {
          final code = generate({
            const ExplicitResponseStatus(statusCode: 204): response(
              headers: {
                'X-Filter': contentHeader(
                  'X-Filter',
                  classModel('Filter'),
                  formContent,
                ),
              },
            ),
          });

          const expected = r'''
            class Temp {
              AnonymousResponse _parseResponse(Response<List<int>> response) {
                final _$mediaType = extractMediaType(response.headers.value('content-type'));
                switch ((response.statusCode, _$mediaType)) {
                  case (204, _):
                    return AnonymousResponse(
                      xFilter: Filter.fromForm(
                        (response.headers[r'X-Filter']?.join(','))
                            .decodeSimpleString(context: r'X-Filter'),
                        explode: true,
                      ),
                    );
                  default:
                    final _$content = response.headers.value('content-type') ?? 'not specified';
                    final _$matched = _$mediaType ?? 'none';
                    final _$status = response.statusCode;
                    throw ResponseDecodingException(
                      'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                    );
                }
              }
            }
          ''';
          expect(
            collapseWhitespace(code),
            collapseWhitespace(format(expected)),
          );
        });

        test('decodes a required form content header with fromForm on the '
            'http backend', () {
          final httpGenerator = ParseGenerator(
            nameManager: nameManager,
            package: package,
            backendGenerator: const HttpBackendGenerator(),
          );
          final method = httpGenerator.generateParseResponseMethod(
            Operation(
              operationId: 'contentHeaderOp',
              context: context,
              summary: '',
              description: '',
              tags: const {},
              isDeprecated: false,
              path: '/content-header',
              method: HttpMethod.get,
              headers: const {},
              queryParameters: const {},
              pathParameters: const {},
              cookieParameters: const {},
              responses: {
                const ExplicitResponseStatus(statusCode: 204): response(
                  headers: {
                    'X-Filter': contentHeader(
                      'X-Filter',
                      classModel('Filter'),
                      formContent,
                    ),
                  },
                ),
              },
              securitySchemes: const {},
              servers: const [],
              nameOverride: null,
              requestBody: null,
            ),
          );
          final clazz = Class(
            (b) => b
              ..name = 'Temp'
              ..methods.add(method),
          );
          final library = Library((b) => b..body.add(clazz));

          const expected = r'''
            class Temp {
              AnonymousResponse _parseResponse(Response response) {
                final _$mediaType = extractMediaType(response.headers['content-type']);
                switch ((response.statusCode, _$mediaType)) {
                  case (204, _):
                    return AnonymousResponse(
                      xFilter: Filter.fromForm(
                        (response.headers[r'x-filter'])
                            .decodeSimpleString(context: r'X-Filter'),
                        explode: true,
                      ),
                    );
                  default:
                    final _$content = response.headers['content-type'] ?? 'not specified';
                    final _$matched = _$mediaType ?? 'none';
                    final _$status = response.statusCode;
                    throw ResponseDecodingException(
                      'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                    );
                }
              }
            }
          ''';
          expect(
            collapseWhitespace(format(library.accept(emitter).toString())),
            collapseWhitespace(format(expected)),
          );
        });

        test('decodes an absent optional form content header to null', () {
          final code = generate({
            const ExplicitResponseStatus(statusCode: 204): response(
              headers: {
                'X-Filter': contentHeader(
                  'X-Filter',
                  classModel('Filter'),
                  formContent,
                  isRequired: false,
                ),
              },
            ),
          });

          const expected = r'''
            class Temp {
              AnonymousResponse _parseResponse(Response<List<int>> response) {
                final _$mediaType = extractMediaType(response.headers.value('content-type'));
                switch ((response.statusCode, _$mediaType)) {
                  case (204, _):
                    final _$xFilterHeader = response.headers[r'X-Filter']?.join(',');
                    return AnonymousResponse(
                      xFilter: _$xFilterHeader == null
                          ? null
                          : Filter.fromForm(_$xFilterHeader, explode: true),
                    );
                  default:
                    final _$content = response.headers.value('content-type') ?? 'not specified';
                    final _$matched = _$mediaType ?? 'none';
                    final _$status = response.statusCode;
                    throw ResponseDecodingException(
                      'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                    );
                }
              }
            }
          ''';
          expect(
            collapseWhitespace(code),
            collapseWhitespace(format(expected)),
          );
        });

        test('throws the form decoding error for a map form content '
            'header', () {
          final code = generate({
            const ExplicitResponseStatus(statusCode: 204): response(
              headers: {
                'X-Filter': contentHeader(
                  'X-Filter',
                  MapModel(
                    name: null,
                    valueModel: StringModel(context: context),
                    context: context,
                    examples: const [],
                    nameOverride: null,
                    isNullable: false,
                    isValueNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  formContent,
                ),
              },
            ),
          });

          const expected = r'''
            class Temp {
              AnonymousResponse _parseResponse(Response<List<int>> response) {
                final _$mediaType = extractMediaType(response.headers.value('content-type'));
                switch ((response.statusCode, _$mediaType)) {
                  case (204, _):
                    throw FormDecodingException(
                      r'Map types cannot be form-decoded. at X-Filter',
                    );
                  default:
                    final _$content = response.headers.value('content-type') ?? 'not specified';
                    final _$matched = _$mediaType ?? 'none';
                    final _$status = response.statusCode;
                    throw ResponseDecodingException(
                      'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                    );
                }
              }
            }
          ''';
          expect(
            collapseWhitespace(code),
            collapseWhitespace(format(expected)),
          );
        });

        test('throws for an optional map form content header only when it '
            'has a value', () {
          final code = generate({
            const ExplicitResponseStatus(statusCode: 204): response(
              headers: {
                'X-Filter': contentHeader(
                  'X-Filter',
                  MapModel(
                    name: null,
                    valueModel: StringModel(context: context),
                    context: context,
                    examples: const [],
                    nameOverride: null,
                    isNullable: false,
                    isValueNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                  formContent,
                  isRequired: false,
                ),
              },
            ),
          });

          const expected = r'''
            class Temp {
              AnonymousResponse _parseResponse(Response<List<int>> response) {
                final _$mediaType = extractMediaType(response.headers.value('content-type'));
                switch ((response.statusCode, _$mediaType)) {
                  case (204, _):
                    if ((response.headers[r'X-Filter']?.join(',') ?? '').isNotEmpty) {
                      throw FormDecodingException(
                        r'Map types cannot be form-decoded. at X-Filter',
                      );
                    }
                    return AnonymousResponse(xFilter: null);
                  default:
                    final _$content = response.headers.value('content-type') ?? 'not specified';
                    final _$matched = _$mediaType ?? 'none';
                    final _$status = response.statusCode;
                    throw ResponseDecodingException(
                      'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                    );
                }
              }
            }
          ''';
          expect(
            collapseWhitespace(code),
            collapseWhitespace(format(expected)),
          );
        });

        group('latin1', () {
          const latin1FormContent = ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.latin1,
            formEncoding: null,
          );

          test('transcodes a required header before fromForm', () {
            final code = generate({
              const ExplicitResponseStatus(statusCode: 204): response(
                headers: {
                  'X-Filter': contentHeader(
                    'X-Filter',
                    classModel('Filter'),
                    latin1FormContent,
                  ),
                },
              ),
            });

            const expected = r'''
              class Temp {
                AnonymousResponse _parseResponse(Response<List<int>> response) {
                  final _$mediaType = extractMediaType(response.headers.value('content-type'));
                  switch ((response.statusCode, _$mediaType)) {
                    case (204, _):
                      return AnonymousResponse(
                        xFilter: Filter.fromForm(
                          decodeResponseForm(
                            (response.headers[r'X-Filter']?.join(','))
                                .decodeSimpleString(context: r'X-Filter')
                                .codeUnits,
                            contentType: r'application/x-www-form-urlencoded; charset=iso-8859-1',
                          ),
                          explode: true,
                        ),
                      );
                    default:
                      final _$content = response.headers.value('content-type') ?? 'not specified';
                      final _$matched = _$mediaType ?? 'none';
                      final _$status = response.statusCode;
                      throw ResponseDecodingException(
                        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                      );
                  }
                }
              }
            ''';
            expect(
              collapseWhitespace(code),
              collapseWhitespace(format(expected)),
            );
          });

          test('transcodes a present optional header before fromForm', () {
            final code = generate({
              const ExplicitResponseStatus(statusCode: 204): response(
                headers: {
                  'X-Filter': contentHeader(
                    'X-Filter',
                    classModel('Filter'),
                    latin1FormContent,
                    isRequired: false,
                  ),
                },
              ),
            });

            const expected = r'''
              class Temp {
                AnonymousResponse _parseResponse(Response<List<int>> response) {
                  final _$mediaType = extractMediaType(response.headers.value('content-type'));
                  switch ((response.statusCode, _$mediaType)) {
                    case (204, _):
                      final _$xFilterHeader = response.headers[r'X-Filter']?.join(',');
                      final _$xFilterForm = _$xFilterHeader == null
                          ? null
                          : decodeResponseForm(
                              _$xFilterHeader.codeUnits,
                              contentType: r'application/x-www-form-urlencoded; charset=iso-8859-1',
                            );
                      return AnonymousResponse(
                        xFilter: _$xFilterForm == null
                            ? null
                            : Filter.fromForm(_$xFilterForm, explode: true),
                      );
                    default:
                      final _$content = response.headers.value('content-type') ?? 'not specified';
                      final _$matched = _$mediaType ?? 'none';
                      final _$status = response.statusCode;
                      throw ResponseDecodingException(
                        'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                      );
                  }
                }
              }
            ''';
            expect(
              collapseWhitespace(code),
              collapseWhitespace(format(expected)),
            );
          });
        });
      });

      test('decodes list and map json content headers of classes', () {
        final filter = classModel('Filter');
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-Filters': contentHeader(
                'X-Filters',
                ListModel(
                  content: filter,
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                jsonContent,
              ),
              'X-Filter-Map': contentHeader(
                'X-Filter-Map',
                MapModel(
                  valueModel: filter,
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isValueNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                jsonContent,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  final _$xFiltersJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Filters']?.join(','))
                        .decodeSimpleString(context: r'X-Filters'),
                    context: r'X-Filters',
                  );
                  final _$xFilterMapJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Filter-Map']?.join(','))
                        .decodeSimpleString(context: r'X-Filter-Map'),
                    context: r'X-Filter-Map',
                  );
                  return AnonymousResponse(
                    xFilters: _$xFiltersJson
                        .decodeJsonList<Object?>(context: r'X-Filters')
                        .map(Filter.fromJson)
                        .toList(),
                    xFilterMap: _$xFilterMapJson.decodeJsonMap(
                      (v) => Filter.fromJson(v),
                      context: r'X-Filter-Map',
                    ),
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('decodes composite and any json content headers', () {
        final members = [
          (discriminatorValue: null, model: classModel('Cat')),
          (discriminatorValue: null, model: classModel('Dog')),
        ];
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {
              'X-One': contentHeader(
                'X-One',
                OneOfModel(
                  models: members,
                  context: context,
                  isDeprecated: false,
                  examples: const [],
                  name: 'Pet',
                  nameOverride: null,
                  description: null,
                  discriminator: null,
                  isNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                  defaultValue: null,
                ),
                jsonContent,
              ),
              'X-Any-Of': contentHeader(
                'X-Any-Of',
                AnyOfModel(
                  models: members,
                  context: context,
                  isDeprecated: false,
                  examples: const [],
                  name: 'Animal',
                  nameOverride: null,
                  description: null,
                  discriminator: null,
                  isNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                  defaultValue: null,
                ),
                jsonContent,
              ),
              'X-All': contentHeader(
                'X-All',
                AllOfModel(
                  models: [classModel('Cat'), classModel('Dog')],
                  context: context,
                  isDeprecated: false,
                  examples: const [],
                  name: 'Hybrid',
                  nameOverride: null,
                  description: null,
                  additionalPropertiesPolicy: null,
                  isNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                  defaultValue: null,
                ),
                jsonContent,
              ),
              'X-Anything': contentHeader(
                'X-Anything',
                AnyModel(context: context),
                jsonContent,
              ),
            },
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  final _$xOneJson = decodeJsonHeaderValue(
                    (response.headers[r'X-One']?.join(','))
                        .decodeSimpleString(context: r'X-One'),
                    context: r'X-One',
                  );
                  final _$xAnyOfJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Any-Of']?.join(','))
                        .decodeSimpleString(context: r'X-Any-Of'),
                    context: r'X-Any-Of',
                  );
                  final _$xAllJson = decodeJsonHeaderValue(
                    (response.headers[r'X-All']?.join(','))
                        .decodeSimpleString(context: r'X-All'),
                    context: r'X-All',
                  );
                  final _$xAnythingJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Anything']?.join(','))
                        .decodeSimpleString(context: r'X-Anything'),
                    context: r'X-Anything',
                  );
                  return AnonymousResponse(
                    xOne: Pet.fromJson(_$xOneJson),
                    xAnyOf: Animal.fromJson(_$xAnyOfJson),
                    xAll: Hybrid.fromJson(_$xAllJson),
                    xAnything: _$xAnythingJson,
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('decodes json content headers in a multi-status response', () {
        final code = generate({
          const ExplicitResponseStatus(statusCode: 200): response(
            headers: {
              'X-Filter': contentHeader(
                'X-Filter',
                classModel('Filter'),
                jsonContent,
              ),
            },
            jsonBody: classModel('User'),
          ),
          const ExplicitResponseStatus(statusCode: 404): response(
            headers: const {},
          ),
        });

        const expected = r'''
          class Temp {
            ContentHeaderOpResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (200, r'application/json'):
                  final _$json = decodeResponseJson<Object?>(response.data);
                  final _$body = User.fromJson(_$json);
                  final _$xFilterJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Filter']?.join(','))
                        .decodeSimpleString(context: r'X-Filter'),
                    context: r'X-Filter',
                  );
                  return ContentHeaderOpResponse200(
                    body: AnonymousResponse(
                      body: _$body,
                      xFilter: Filter.fromJson(_$xFilterJson),
                    ),
                  );
                case (200, _):
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
                case (404, _):
                  return ContentHeaderOpResponse404();
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('shares a recursive decode helper between the json body and a '
          'json content header', () {
        final tree = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: 'Tree',
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        tree.content = tree;
        final code = generate({
          const ExplicitResponseStatus(statusCode: 200): response(
            headers: {'X-Tree': contentHeader('X-Tree', tree, jsonContent)},
            jsonBody: tree,
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (200, r'application/json'):
                  final _$json = decodeResponseJson<Object?>(response.data);
                  late final Tree Function(Object?) _$decodeTree;
                  _$decodeTree = (Object? v) => v
                      .decodeJsonList<Object?>(context: r'Tree')
                      .map((e) => _$decodeTree(e))
                      .toList();
                  final _$body = _$decodeTree(_$json);
                  final _$xTreeJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Tree']?.join(','))
                        .decodeSimpleString(context: r'X-Tree'),
                    context: r'X-Tree',
                  );
                  return AnonymousResponse(
                    body: _$body,
                    xTree: _$decodeTree(_$xTreeJson),
                  );
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });

      test('declares the recursive decode helper of a json content header '
          'in a response without body', () {
        final tree = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: 'Tree',
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        tree.content = tree;
        final code = generate({
          const ExplicitResponseStatus(statusCode: 204): response(
            headers: {'X-Tree': contentHeader('X-Tree', tree, jsonContent)},
          ),
        });

        const expected = r'''
          class Temp {
            AnonymousResponse _parseResponse(Response<List<int>> response) {
              final _$mediaType = extractMediaType(response.headers.value('content-type'));
              switch ((response.statusCode, _$mediaType)) {
                case (204, _):
                  late final Tree Function(Object?) _$decodeTree;
                  _$decodeTree = (Object? v) => v
                      .decodeJsonList<Object?>(context: r"Tree (at 'X-Tree')")
                      .map((e) => _$decodeTree(e))
                      .toList();
                  final _$xTreeJson = decodeJsonHeaderValue(
                    (response.headers[r'X-Tree']?.join(','))
                        .decodeSimpleString(context: r'X-Tree'),
                    context: r'X-Tree',
                  );
                  return AnonymousResponse(xTree: _$decodeTree(_$xTreeJson));
                default:
                  final _$content = response.headers.value('content-type') ?? 'not specified';
                  final _$matched = _$mediaType ?? 'none';
                  final _$status = response.statusCode;
                  throw ResponseDecodingException(
                    'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
                  );
              }
            }
          }
        ''';
        expect(collapseWhitespace(code), collapseWhitespace(format(expected)));
      });
    });
  });
}
