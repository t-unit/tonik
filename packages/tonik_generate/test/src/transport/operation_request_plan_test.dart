import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/parameter_name_normalizer.dart';
import 'package:tonik_generate/src/transport/operation_request_plan.dart';
import 'package:tonik_generate/src/transport/operation_request_planner.dart';

import 'multipart_test_support.dart';

void main() {
  group('OperationRequestPlan', () {
    test('retains every HTTP method without backend-specific values', () {
      for (final method in _methodNames.keys) {
        final plan = OperationRequestPlan(
          method: method,
          uri: refer(r'_$uri'),
          pathParameters: const [],
          queryParameters: const [],
          headers: const [],
          cookies: const [],
          contentType: null,
          cancellation: refer('cancelToken'),
          response: ResponseRequirements(
            expectsBytes: true,
            statuses: const [],
            contentTypes: const [],
          ),
          body: const AbsentBodyPlan(),
        );

        expect(plan.method.name, _methodNames[method]);
        expect(plan.body, isA<AbsentBodyPlan>());
      }
    });

    test('retains ordered query, header, and cookie semantics', () {
      final query = RequestValuePlan(
        rawName: 'tag',
        normalizedName: 'tag',
        value: refer('tag'),
        isRequired: false,
        allowEmpty: true,
        allowsMultiple: true,
      );
      final header = RequestValuePlan(
        rawName: 'X-Trace',
        normalizedName: 'xTrace',
        value: refer('xTrace'),
        isRequired: true,
        allowEmpty: false,
        allowsMultiple: false,
      );
      final cookie = RequestValuePlan(
        rawName: 'session',
        normalizedName: 'session',
        value: refer('session'),
        isRequired: true,
        allowEmpty: false,
        allowsMultiple: false,
      );

      final plan = OperationRequestPlan(
        method: HttpMethod.get,
        uri: refer(r'_$uri'),
        pathParameters: const [],
        queryParameters: [query, query],
        headers: [header],
        cookies: [cookie],
        contentType: literalString('application/json'),
        cancellation: refer('cancelToken'),
        response: ResponseRequirements(
          expectsBytes: true,
          statuses: const [ExplicitResponseStatus(statusCode: 200)],
          contentTypes: const ['application/json'],
        ),
        body: JsonBodyPlan(
          value: refer('body'),
          rawContentType: 'application/json',
          isRequired: false,
        ),
      );

      expect(plan.queryParameters, [same(query), same(query)]);
      expect(plan.headers.single, same(header));
      expect(plan.cookies.single, same(cookie));
      expect(plan.body, isA<JsonBodyPlan>());
    });

    test('freezes request and response collections at construction', () {
      final queryParameters = <RequestValuePlan>[];
      final statuses = <ResponseStatus>[
        const ExplicitResponseStatus(statusCode: 200),
      ];
      final contentTypes = <String>['application/json'];
      final response = ResponseRequirements(
        expectsBytes: true,
        statuses: statuses,
        contentTypes: contentTypes,
      );
      final plan = OperationRequestPlan(
        method: HttpMethod.get,
        uri: refer(r'_$uri'),
        pathParameters: const [],
        queryParameters: queryParameters,
        headers: const [],
        cookies: const [],
        contentType: null,
        cancellation: refer('cancelToken'),
        response: response,
        body: const AbsentBodyPlan(),
      );

      queryParameters.add(
        RequestValuePlan(
          rawName: 'late',
          normalizedName: 'late',
          value: refer('late'),
          isRequired: false,
          allowEmpty: false,
          allowsMultiple: false,
        ),
      );
      statuses.add(const ExplicitResponseStatus(statusCode: 201));
      contentTypes.add('text/plain');

      expect(plan.queryParameters, isEmpty);
      expect(response.statuses, [
        const ExplicitResponseStatus(statusCode: 200),
      ]);
      expect(response.contentTypes, ['application/json']);
      expect(
        () => response.contentTypes.add('image/png'),
        throwsUnsupportedError,
      );
    });

    test('retains every body meaning as a distinct plan', () {
      final value = refer('body');
      final partName = literalString('item');
      final filename = literalString('item.bin');
      final plans = <RequestBodyPlan>[
        const AbsentBodyPlan(),
        JsonBodyPlan(
          value: value,
          rawContentType: 'application/json',
          isRequired: true,
        ),
        TextBodyPlan(
          value: value,
          rawContentType: 'text/plain; charset=utf-8',
          encoding: TextEncoding.utf8,
          isRequired: true,
        ),
        BytesBodyPlan(
          value: value,
          rawContentType: 'application/octet-stream',
          isRequired: true,
        ),
        FormBodyPlan(
          value: value,
          rawContentType: 'application/x-www-form-urlencoded',
          entries: const [],
          isRequired: true,
        ),
        MultipartBodyPlan(
          value: value,
          rawContentType: 'multipart/form-data',
          emissions: [
            MultipartAppend(
              name: partName,
              value: refer('first'),
              source: MultipartValueSource.text,
              contentType: 'text/plain',
            ),
            MultipartAppend(
              name: partName,
              value: refer('second'),
              source: MultipartValueSource.bytes,
              filename: filename,
              contentType: 'application/octet-stream',
            ),
          ],
          isRequired: true,
        ),
      ];

      expect(plans.map((plan) => plan.runtimeType).toList(), [
        AbsentBodyPlan,
        JsonBodyPlan,
        TextBodyPlan,
        BytesBodyPlan,
        FormBodyPlan,
        MultipartBodyPlan,
      ]);

      final multipart = plans.last as MultipartBodyPlan;
      final parts = multipart.emissions.whereType<MultipartAppend>().toList();
      expect(parts.map((part) => part.name).toList(), [
        same(partName),
        same(partName),
      ]);
      expect(parts.last.source, MultipartValueSource.bytes);
      expect(parts.last.filename, same(filename));
      expect(parts.last.contentType, 'application/octet-stream');
      expect(multipart.runtimeEncodingError, isNull);
    });
  });

  group('OperationRequestPlanner', () {
    final planner = OperationRequestPlanner(
      backend: TransportBackend.dio,
      nameManager: _nameManager(),
      package: 'api',
    );
    const parameters = NormalizedRequestParameters(
      pathParameters: [],
      queryParameters: [],
      headers: [],
      cookieParameters: [],
    );

    test('produces a complete plan for every HTTP method', () {
      final context = Context.initial();

      for (final method in _methodNames.keys) {
        final plan = planner.plan(
          _operation(context, method: method),
          parameters,
        );

        expect(plan.method, method);
        expect(plan.method.name, _methodNames[method]);
        expect(plan.body, isA<AbsentBodyPlan>());
        expect(plan.response.expectsBytes, isTrue);
        expect(
          plan.cancellation.accept(DartEmitter()).toString(),
          'cancellation',
        );
      }
    });

    test('creates one concrete plan for every request content kind', () {
      final context = Context.initial();
      final cases = <(ContentType, Type)>[
        (ContentType.json, JsonBodyPlan),
        (ContentType.text, TextBodyPlan),
        (ContentType.bytes, BytesBodyPlan),
        (ContentType.form, FormBodyPlan),
        (ContentType.multipart, MultipartBodyPlan),
      ];

      for (final (contentType, expectedType) in cases) {
        final operation = _operation(
          context,
          requestBody: RequestBodyObject(
            name: 'body',
            context: context,
            description: null,
            isRequired: true,
            content: {
              if (contentType == ContentType.multipart)
                multipartRequestContentFixture(
                  model: ClassModel(
                    context: context,
                    properties: const [],
                    isDeprecated: false,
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
                  encoding: const {},
                  rawContentType: _rawContentTypes[contentType]!,
                  examples: const [],
                  wireContentType: null,
                  textEncoding: TextEncoding.utf8,
                )
              else
                ModelRequestContent(
                  model: StringModel(context: context),
                  contentType: contentType,
                  rawContentType: _rawContentTypes[contentType]!,
                  examples: const [],
                  wireContentType: null,
                  textEncoding: TextEncoding.utf8,
                  formEncoding: null,
                ),
            },
          ),
        );

        expect(
          planner.plan(operation, parameters).body.runtimeType,
          expectedType,
        );
      }
    });

    test('form entries read the field of the writable property when an '
        'earlier readOnly property shares its Dart name', () {
      final context = Context.initial();
      Property stringProperty(String name, {required bool isReadOnly}) =>
          Property(
            name: name,
            model: StringModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isReadOnly: isReadOnly,
            isWriteOnly: false,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
          );
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'body',
          context: context,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: ClassModel(
                context: context,
                properties: [
                  stringProperty('user_id', isReadOnly: true),
                  stringProperty('userId', isReadOnly: false),
                ],
                isDeprecated: false,
                examples: const [],
                name: 'User',
                nameOverride: null,
                description: null,
                unionKeys: const {},
                patternProperties: const [],
                additionalPropertiesPolicy: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        ),
      );

      final body = planner.plan(operation, parameters).body as FormBodyPlan;

      expect(
        body.entries.map(
          (entry) => (entry.name, entry.value.accept(DartEmitter()).toString()),
        ),
        [('userId', 'body.userId2')],
      );
    });

    test('plans incompatible duplicate definitions as a runtime error', () {
      final context = Context.initial();

      final content = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'item',
          model: StringModel(context: context),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
        multipartPartFixture(
          name: 'item',
          model: BinaryModel(context: context),
          isRequired: false,
          isNullable: true,
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'X-Trace': ResponseHeaderObject(
                name: 'X-Trace',
                context: context,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ], name: 'Upload');
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'upload',
          context: context,
          description: null,
          isRequired: true,
          content: {content},
        ),
      );

      final plan = OperationRequestPlanner(
        backend: TransportBackend.http,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(operation, parameters);
      final body = plan.body as MultipartBodyPlan;

      expect(body.emissions, isEmpty);
      expect(plan.multipartHeaderParameters, hasLength(1));
      expect(plan.multipartHeaderParameters.single.rawHeaderName, 'X-Trace');
      expect(plan.multipartHeaderParameters.single.name, 'itemTrace');
      expect(plan.multipartHeaderParameters.single.isRequired, isTrue);
      expect(
        body.runtimeEncodingError,
        'Multipart property "item" has incompatible definitions '
        '(StringModel and BinaryModel).',
      );
    });

    test('plans current multipart properties after deprecated exclusion', () {
      final context = Context.initial();
      final legacy = multipartPartFixture(
        name: 'legacy',
        model: StringModel(context: context),
      );
      legacy.property.isDeprecated = true;
      final active = multipartPartFixture(
        name: 'active',
        model: StringModel(context: context),
      );
      final content = multipartContentFixture(context, [legacy, active]);
      final requestBody = RequestBodyObject(
        name: 'upload',
        context: context,
        description: null,
        isRequired: true,
        content: {content},
      );
      final operation = _operation(context, requestBody: requestBody);
      final document = ApiDocument(
        title: 'Test',
        version: '1',
        summary: null,
        description: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
        models: {content.model},
        responseHeaders: const {},
        requestHeaders: const {},
        servers: const {},
        operations: {operation},
        responses: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: {requestBody},
      );
      const defaults = TonikConfig.defaults;
      final config = TonikConfig(
        nameOverrides: defaults.nameOverrides,
        contentTypes: defaults.contentTypes,
        contentMediaTypes: defaults.contentMediaTypes,
        filter: defaults.filter,
        deprecated: const DeprecatedConfig(
          operations: DeprecatedHandling.annotate,
          schemas: DeprecatedHandling.annotate,
          parameters: DeprecatedHandling.annotate,
          properties: DeprecatedHandling.exclude,
        ),
        enums: defaults.enums,
        transport: defaults.transport,
        useImmutableCollections: defaults.useImmutableCollections,
        workerCount: defaults.workerCount,
      );

      const ConfigTransformer().apply(document, config);
      final plan = planner.plan(operation, parameters);
      final body = plan.body as MultipartBodyPlan;

      expect(content.layout.fields.map((part) => part.wireName), ['active']);
      expect(
        content.layout.fields.single.sources.single.property,
        same(active.property),
      );
      expect(body.runtimeEncodingError, isNull);
      expect(body.emissions.whereType<MultipartAppend>(), hasLength(1));
    });

    test('shares allOf named fields with inline header parameters', () {
      final context = Context.initial();
      final left = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'document',
          model: StringModel(context: context),
        ),
      ]).model;
      final right = multipartContentFixture(context, [
        multipartPartFixture(
          name: 'label',
          model: StringModel(context: context),
          isRequired: false,
        ),
      ]).model;
      final content = multipartRequestContentFixture(
        model: AllOfModel(
          name: 'Upload',
          models: [left, right],
          context: context,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        encoding: {
          'document': PartEncoding(
            contentType: null,
            rawContentType: null,
            headers: {
              'X-Document-Id': ResponseHeaderObject(
                name: 'X-Document-Id',
                context: context,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        },
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      );
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'upload',
          context: context,
          description: null,
          isRequired: true,
          content: {content},
        ),
      );

      final plan = planner.plan(operation, parameters);
      final body = plan.body as MultipartBodyPlan;

      expect(plan.multipartHeaderParameters.single.name, 'documentDocumentId');
      expect(plan.multipartHeaderParameters.single.isRequired, isTrue);
      expect(body.runtimeEncodingError, isNull);
      expect(body.emissions.whereType<MultipartAppend>(), hasLength(2));
      expect(body.mergeHelpers, isEmpty);
    });

    test('shares named fields and a dynamic source for HTTP', () {
      final context = Context.initial();
      final property = multipartPartFixture(
        name: 'label',
        model: StringModel(context: context),
      ).property;
      final content = multipartRequestContentFixture(
        model: ClassModel(
          name: 'Upload',
          context: context,
          isDeprecated: false,
          examples: const [],
          properties: [property],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: StringModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        encoding: {
          'label': PartEncoding(
            contentType: null,
            rawContentType: null,
            headers: {
              'X-Label-Id': ResponseHeaderObject(
                name: 'X-Label-Id',
                context: context,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        },
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      );
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'upload',
          context: context,
          description: null,
          isRequired: true,
          content: {content},
        ),
      );

      final plan = OperationRequestPlanner(
        backend: TransportBackend.http,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(operation, parameters);
      final body = plan.body as MultipartBodyPlan;

      expect(plan.multipartHeaderParameters.single.name, 'labelLabelId');
      expect(body.runtimeEncodingError, isNull);
      expect(body.emissions.whereType<MultipartAppend>(), hasLength(2));
      expect(body.usesCustomParts, isTrue);
    });

    test('retains response selectors and creates a variant body plan', () {
      final context = Context.initial();
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'body',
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
            ModelRequestContent(
              model: StringModel(context: context),
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        ),
        responses: {
          const ExplicitResponseStatus(statusCode: 200): ResponseObject(
            name: null,
            context: context,
            description: '',
            headers: const {},
            bodies: {
              ResponseBody(
                model: StringModel(context: context),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
          const DefaultResponseStatus(): ResponseObject(
            name: null,
            context: context,
            description: '',
            headers: const {},
            bodies: const {},
          ),
        },
      );

      final plan = planner.plan(operation, parameters);

      expect(plan.body, isA<BodySelectionPlan>());
      expect(
        (plan.body as BodySelectionPlan).variants.map(
          (body) => body.runtimeType,
        ),
        [JsonBodyPlan, TextBodyPlan],
      );
      expect(plan.response.statuses, [
        const ExplicitResponseStatus(statusCode: 200),
        const DefaultResponseStatus(),
      ]);
      expect(plan.response.contentTypes, ['application/json']);
    });
  });
}

final Map<HttpMethod, String> _methodNames = {
  HttpMethod.get: 'GET',
  HttpMethod.post: 'POST',
  HttpMethod.put: 'PUT',
  HttpMethod.delete: 'DELETE',
  HttpMethod.patch: 'PATCH',
  HttpMethod.head: 'HEAD',
  HttpMethod.options: 'OPTIONS',
  HttpMethod.trace: 'TRACE',
  HttpMethod.query: 'QUERY',
};

const Map<ContentType, String> _rawContentTypes = {
  ContentType.json: 'application/json',
  ContentType.text: 'text/plain; charset=utf-8',
  ContentType.bytes: 'application/octet-stream',
  ContentType.form: 'application/x-www-form-urlencoded',
  ContentType.multipart: 'multipart/form-data',
};

Operation _operation(
  Context context, {
  HttpMethod method = HttpMethod.post,
  RequestBody? requestBody,
  Map<ResponseStatus, Response> responses = const {},
}) => Operation(
  operationId: 'operation',
  context: context,
  path: '/resource',
  method: method,
  tags: const {},
  isDeprecated: false,
  headers: const {},
  queryParameters: const {},
  pathParameters: const {},
  cookieParameters: const {},
  requestBody: requestBody,
  responses: responses,
  securitySchemes: const {},
  servers: const [],
  nameOverride: null,
  summary: null,
  description: null,
);

NameManager _nameManager() => NameManager(
  generator: NameGenerator(),
  stableModelSorter: StableModelSorter(),
);
