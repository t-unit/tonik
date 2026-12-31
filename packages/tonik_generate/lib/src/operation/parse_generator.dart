import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/transport_backend_generator.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/response_property_normalizer.dart';
import 'package:tonik_generate/src/util/response_type_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';
import 'package:tonik_util/tonik_util.dart' as tonik_util;

class const ParseGenerator({
  required final NameManager nameManager,
  required final String package,
  required final TransportBackendGenerator backendGenerator,
  final bool useImmutableCollections = false,
}) {
  static final log = Logger('ParseGenerator');

  /// Generates the _parseResponse method for the operation.
  Method generateParseResponseMethod(
    Operation operation, {
    bool selectionOnly = false,
  }) {
    final streaming = hasStreamingResponse(operation);
    final responses = operation.responses;
    final responseType = resultTypeForOperation(
      operation,
      nameManager,
      package,
      backendGenerator,
      useImmutableCollections: useImmutableCollections,
    ).types.first;
    final cases = <Code>[];

    var hasDefaultWithNullContentType = false;

    final entries = responses.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    for (final (index, entry) in entries.indexed) {
      final status = entry.key;
      final response = entry.value;
      final contentTypes = _getContentTypes(response);

      if (status is DefaultResponseStatus && contentTypes.contains(null)) {
        hasDefaultWithNullContentType = true;
      }

      final groups = <String?, List<String?>>{};
      for (final contentType in contentTypes) {
        groups
            .putIfAbsent(
              _contentTypeKey(contentType, includeCharset: false),
              () => [],
            )
            .add(contentType);
      }
      final alternatives = [
        for (final group in groups.values) ...[
          for (final contentType in group.skip(1))
            if (_declaredCharset(contentType) != null)
              (contentType: contentType, ignoreCharset: false),
          (contentType: group.first, ignoreCharset: true),
        ],
      ];
      for (final alternative in alternatives) {
        final contentType = alternative.contentType;
        final casePattern = _casePattern(
          status,
          contentType,
          ignoreCharset: alternative.ignoreCharset,
        );
        final selectedBody = response.resolved.bodies
            .where((body) => body.rawContentType == contentType)
            .firstOrNull;
        final caseBody = selectionOnly
            ? literal(
                selectedBody == null
                    ? null
                    : selectedBody.delivery != ResponseDelivery.complete,
              ).returned.statement
            : _caseBody(
                operation,
                status,
                response.resolved,
                contentType,
                streaming: streaming,
              );
        cases
          ..add(casePattern)
          ..add(caseBody);
      }

      // Once a status matches, a media mismatch must not fall through to a
      // broader status definition. No-body responses already match all media.
      if (index < entries.length - 1 && !contentTypes.contains(null)) {
        cases
          ..add(_casePattern(status, null, ignoreCharset: true))
          ..add(_unexpectedContentType());
      }
    }

    final responseExpression = refer('response');
    final contentTypeExpression = backendGenerator.responseContentType(
      responseExpression,
    );
    final statusCodeExpression = backendGenerator.responseStatusCode(
      responseExpression,
    );
    final switchCases = <Code>[
      Block.of([
        const Code(r'final _$mediaType = '),
        refer('extractMediaType', 'package:tonik_util/tonik_util.dart').code,
        const Code('('),
        contentTypeExpression.code,
        const Code(');'),
      ]),
      Block.of([
        const Code('switch (('),
        statusCodeExpression.code,
        const Code(r', _$mediaType)) {'),
      ]),
      ...cases,
    ];

    // A spec `default` response with no content type already matches `(_, _)`,
    // so emitting a synthetic `default:` arm would shadow it and produce dead
    // code.
    if (!hasDefaultWithNullContentType) {
      switchCases
        ..add(const Code('default:'))
        ..add(_unexpectedContentType());
    }

    switchCases.add(const Code('}'));

    final switchBody = Block.of(switchCases);

    return Method(
      (b) => b
        ..name = selectionOnly ? '_isStreamingResponse' : '_parseResponse'
        ..returns = selectionOnly ? refer('bool?', 'dart:core') : responseType
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'response'
              ..type = streaming
                  ? nativeResponseTypeForOperation(operation, backendGenerator)
                  : backendGenerator.operationResponseType,
          ),
        )
        ..requiredParameters.addAll([
          if (streaming && !selectionOnly)
            Parameter(
              (b) => b
                ..name = 'cancellation'
                ..type = refer(
                  'TonikCancellation',
                  'package:tonik_util/tonik_util.dart',
                ),
            ),
        ])
        ..lambda = false
        ..body = switchBody,
    );
  }

  Method generateResponseSelectionMethod(Operation operation) =>
      generateParseResponseMethod(operation, selectionOnly: true);

  Code _unexpectedContentType() => Block.of([
    Block.of([
      const Code(r'final _$content = '),
      backendGenerator.responseContentType(refer('response')).code,
      const Code(" ?? 'not specified';"),
    ]),
    const Code(r"final _$matched = _$mediaType ?? 'none';"),
    Block.of([
      const Code(r'final _$status = '),
      backendGenerator.responseStatusCode(refer('response')).code,
      const Code(';'),
    ]),
    generateResponseDecodingExceptionExpression(
      'Unexpected content type: '
      r'${_$content}'
      ' (matched as: '
      r'${_$matched}'
      ') for status code: '
      r'${_$status}',
    ).statement,
  ]);

  Code _casePattern(
    ResponseStatus status,
    String? contentType, {
    required bool ignoreCharset,
  }) {
    // Normalize spec keys with the same helper the generated code uses at
    // runtime so case patterns match the runtime-computed `_$mediaType`.
    final normalized = tonik_util.extractMediaType(contentType);
    final isMediaRange = normalized != null && _isMediaTypeRange(normalized);
    final contentTypePattern = normalized != null && !isMediaRange
        ? specLiteralStringCode(normalized)
        : '_';
    final mediaTypeGuard = isMediaRange
        ? _mediaTypeRangeGuard(normalized)
        : null;
    final parameters = _responseParameters(
      contentType,
      includeCharset: !ignoreCharset,
    );
    final parameterGuard = parameters != null && parameters.isNotEmpty
        ? refer(
            'matchesMediaTypeParameters',
            'package:tonik_util/tonik_util.dart',
          ).call([
            backendGenerator.responseContentType(refer('response')),
            literalMap({
              for (final entry in parameters.entries)
                specLiteralString(entry.key): specLiteralString(entry.value),
            }),
          ]).code
        : null;

    switch (status) {
      case ExplicitResponseStatus():
        return _caseWithGuards(
          'case (${status.statusCode}, $contentTypePattern)',
          [?mediaTypeGuard, ?parameterGuard],
        );
      case RangeResponseStatus():
        return _caseWithGuards('case (var status, $contentTypePattern)', [
          backendGenerator.responseStatusCodeRangeGuard(status),
          ?mediaTypeGuard,
          ?parameterGuard,
        ]);
      case DefaultResponseStatus():
        return _caseWithGuards('case (_, $contentTypePattern)', [
          ?mediaTypeGuard,
          ?parameterGuard,
        ]);
    }
  }

  Code _caseWithGuards(String pattern, List<Code> guards) {
    if (guards.isEmpty) return Code('$pattern:');

    return Block.of([
      Code('$pattern when '),
      for (final (index, guard) in guards.indexed) ...[
        if (index > 0) const Code(' && '),
        guard,
      ],
      const Code(':'),
    ]);
  }

  Code _mediaTypeRangeGuard(String mediaTypeRange) => Block.of([
    refer('matchesMediaTypeRange', 'package:tonik_util/tonik_util.dart').code,
    const Code(r'(_$mediaType, '),
    Code(specLiteralStringCode(mediaTypeRange)),
    const Code(')'),
  ]);

  Code _caseBody(
    Operation operation,
    ResponseStatus status,
    ResponseObject response,
    String? contentType, {
    required bool streaming,
  }) {
    // Multipart response decoding is not supported; generate a runtime error.
    if (_isMultipartResponseBody(response, contentType)) {
      return generateResponseDecodingExceptionExpression(
        'Multipart response body decoding is not supported.',
      ).statement;
    }

    if (operation.responses.length > 1) {
      return _generateMultiResponseCase(
        operation,
        status,
        response,
        contentType,
        streaming: streaming,
      );
    } else {
      return _generateSingleResponseCase(
        response,
        contentType,
        streaming: streaming,
      );
    }
  }

  bool _isMultipartResponseBody(ResponseObject response, String? contentType) {
    final responseBody = contentType != null
        ? response.bodies.firstWhere(
            (body) => body.rawContentType == contentType,
            orElse: () => response.bodies.first,
          )
        : response.bodies.firstOrNull;

    return responseBody != null &&
        responseBody.delivery == ResponseDelivery.complete &&
        responseBody.contentType == ContentType.multipart;
  }

  ({List<Code> statements, String? varName})? _createBodyDecode(
    ResponseObject response,
    String? contentType, {
    required bool streaming,
    required InlineHelperContext helperContext,
  }) {
    final hasBody = response.bodyCount > 0;
    if (!hasBody) return null;

    final responseBody = contentType != null
        ? response.bodies.firstWhere(
            (body) => body.rawContentType == contentType,
            orElse: () => response.bodies.first,
          )
        : response.bodies.firstOrNull;

    if (responseBody == null) return null;

    if (responseBody.delivery != ResponseDelivery.complete) {
      return _createStreamBodyDecode(responseBody);
    }

    final contentTypeEnum = responseBody.contentType;

    return switch (contentTypeEnum) {
      ContentType.json => _createJsonBodyDecode(
        responseBody,
        streaming: streaming,
        helperContext: helperContext,
      ),
      ContentType.text => _createTextBodyDecode(
        responseBody,
        streaming: streaming,
      ),
      ContentType.bytes => _createBytesBodyDecode(streaming: streaming),
      ContentType.form => _createFormBodyDecode(
        responseBody,
        streaming: streaming,
      ),
      ContentType.multipart => (
        statements: [
          generateResponseDecodingExceptionExpression(
            'Multipart response body decoding is not supported.',
          ).statement,
        ],
        varName: r'_$body',
      ),
    };
  }

  ({List<Code> statements, String varName}) _createStreamBodyDecode(
    ResponseBody body,
  ) {
    final built = buildFromJsonValueExpression(
      r'_$json',
      model: body.model,
      nameManager: nameManager,
      package: package,
      helperContext: InlineHelperContext(nameManager: nameManager),
      useImmutableCollections: useImmutableCollections,
    );
    final bytes = backendGenerator.responseBodyStream(refer('response'));
    final decoder = Method(
      (b) => b
        ..requiredParameters.add(Parameter((p) => p..name = r'_$json'))
        ..body = Block.of([
          ...spliceInlineHelpers(built.inlineFunctions),
          built.unsafeRawBody.returned.statement,
        ]),
    ).closure;
    return (
      statements: [
        declareFinal(r'_$body')
            .assign(
              refer(
                'decodeResponseStream',
                'package:tonik_util/tonik_util.dart',
              ).call(
                [
                  bytes,
                  refer(switch (body.delivery) {
                    ResponseDelivery.ndjson => 'decodeNdjson',
                    ResponseDelivery.jsonLines => 'decodeJsonLines',
                    ResponseDelivery.jsonSequence => 'decodeJsonSequence',
                    ResponseDelivery.sse => 'decodeSse',
                    ResponseDelivery.complete => throw StateError(
                      'Complete responses cannot use stream decoding.',
                    ),
                  }, 'package:tonik_util/tonik_util.dart'),
                  decoder,
                ],
                {
                  'cancellation': refer('cancellation'),
                  'response': refer('response'),
                  if (_declaredCharset(body.rawContentType) != null)
                    'contentType': specLiteralString(body.rawContentType),
                  'sourceErrorType': Method(
                    (b) => b
                      ..requiredParameters.add(
                        Parameter((p) => p..name = 'error'),
                      )
                      ..lambda = true
                      ..body = backendGenerator
                          .streamSourceErrorType(
                            refer('error'),
                            refer('cancellation'),
                          )
                          .code,
                  ).closure,
                },
                [
                  typeReference(
                    body.model,
                    nameManager,
                    package,
                    useImmutableCollections: useImmutableCollections,
                  ),
                  backendGenerator.streamingNativeResponseType,
                ],
              ),
            )
            .statement,
      ],
      varName: r'_$body',
    );
  }

  ({List<Code> statements, String? varName}) _createJsonBodyDecode(
    ResponseBody responseBody, {
    required bool streaming,
    required InlineHelperContext helperContext,
  }) {
    if (_isJsonBodyPureThrow(responseBody.model)) {
      return (
        statements: [
          generateJsonDecodingExceptionExpression(
            _neverPureThrowMessage(responseBody.model),
          ).statement,
        ],
        varName: null,
      );
    }

    final statements = <Code>[];
    const jsonVar = r'_$json';
    const bodyVar = r'_$body';

    statements.add(
      declareFinal(jsonVar)
          .assign(
            refer(
              'decodeResponseJson',
              'package:tonik_util/tonik_util.dart',
            ).call(
              [
                backendGenerator.responseBodyBytes(
                  refer('response'),
                  streaming: streaming,
                ),
              ],
              {
                if (_declaredCharset(responseBody.rawContentType) != null)
                  'contentType': specLiteralString(responseBody.rawContentType),
              },
              [refer('Object?', 'dart:core')],
            ),
          )
          .statement,
    );

    final built = buildFromJsonValueExpression(
      jsonVar,
      model: responseBody.model,
      nameManager: nameManager,
      package: package,
      helperContext: helperContext,
      useImmutableCollections: useImmutableCollections,
    );
    statements
      ..addAll(spliceInlineHelpers(built.inlineFunctions))
      ..add(declareFinal(bodyVar).assign(built.unsafeRawBody).statement);

    return (statements: statements, varName: bodyVar);
  }

  ({List<Code> statements, String varName}) _createTextBodyDecode(
    ResponseBody responseBody, {
    required bool streaming,
  }) {
    const bodyVar = r'_$body';
    return (
      statements: [
        declareFinal(bodyVar)
            .assign(
              refer(
                'decodeResponseText',
                'package:tonik_util/tonik_util.dart',
              ).call(
                [
                  backendGenerator.responseBodyBytes(
                    refer('response'),
                    streaming: streaming,
                  ),
                ],
                {
                  'contentType':
                      _declaredCharset(responseBody.rawContentType) != null
                      ? specLiteralString(responseBody.rawContentType)
                      : backendGenerator.responseContentType(refer('response')),
                },
              ),
            )
            .statement,
      ],
      varName: bodyVar,
    );
  }

  ({List<Code> statements, String varName}) _createBytesBodyDecode({
    required bool streaming,
  }) {
    const bodyVar = r'_$body';
    return (
      statements: [
        declareFinal(bodyVar)
            .assign(
              refer(
                'TonikFileBytes',
                'package:tonik_util/tonik_util.dart',
              ).call([
                refer(
                  'decodeResponseBytes',
                  'package:tonik_util/tonik_util.dart',
                ).call([
                  backendGenerator.responseBodyBytes(
                    refer('response'),
                    streaming: streaming,
                  ),
                ]),
              ]),
            )
            .statement,
      ],
      varName: bodyVar,
    );
  }

  ({List<Code> statements, String? varName}) _createFormBodyDecode(
    ResponseBody responseBody, {
    required bool streaming,
  }) {
    final pureThrowMessage = formDecodingPureThrowMessage(responseBody.model);
    if (pureThrowMessage != null) {
      return (
        statements: [
          generateFormDecodingExceptionExpression(pureThrowMessage).statement,
        ],
        varName: null,
      );
    }

    final statements = <Code>[];
    const formStringVar = r'_$formString';
    const bodyVar = r'_$body';

    statements.add(
      declareFinal(formStringVar)
          .assign(
            refer(
              _declaredCharset(responseBody.rawContentType) == null
                  ? 'decodeResponseText'
                  : 'decodeResponseForm',
              'package:tonik_util/tonik_util.dart',
            ).call(
              [
                backendGenerator.responseBodyBytes(
                  refer('response'),
                  streaming: streaming,
                ),
              ],
              {
                if (_declaredCharset(responseBody.rawContentType) != null)
                  'contentType': specLiteralString(responseBody.rawContentType),
              },
            ),
          )
          .statement,
    );

    final bodyBuilt = buildFromFormValueExpression(
      refer(formStringVar),
      model: responseBody.model,
      isRequired: true,
      nameManager: nameManager,
      package: package,
      explode: literalTrue,
      useImmutableCollections: useImmutableCollections,
    );
    statements
      ..addAll(spliceInlineHelpers(bodyBuilt.inlineFunctions))
      ..add(declareFinal(bodyVar).assign(bodyBuilt.unsafeRawBody).statement);

    return (statements: statements, varName: bodyVar);
  }

  // Mirrors the non-nullable `NeverModel` arm in
  // buildFromJsonValueExpression, which emits a bare throw. Nullable models
  // reference `_$json` in their null guard and must not short-circuit here.
  bool _isJsonBodyPureThrow(Model model, {bool isNullable = false}) {
    final nullable = isNullable || model.isEffectivelyNullable;
    switch (model) {
      case NeverModel():
        return !nullable;
      case AliasModel():
        return _isJsonBodyPureThrow(model.model, isNullable: nullable);
      default:
        return false;
    }
  }

  String _neverPureThrowMessage(Model model) {
    final resolved = model is AliasModel ? model.resolved : model;
    if (resolved is ListModel) {
      return 'Cannot decode List<NeverModel> - this type does not permit '
          'any value.';
    }
    return 'Cannot decode NeverModel - this type does not permit any value.';
  }

  Code _generateMultiResponseCase(
    Operation operation,
    ResponseStatus status,
    ResponseObject response,
    String? contentType, {
    required bool streaming,
  }) {
    final wrapperName = nameManager.responseWrapperNames(operation).$2[status]!;
    final wrapperBaseName = nameManager.responseWrapperNames(operation).$1;
    final wrapperUrl = sourceFileUrl(
      package,
      'response_wrapper',
      wrapperBaseName,
    );
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final bodyDecode = _createBodyDecode(
      response,
      contentType,
      streaming: streaming,
      helperContext: helperContext,
    );

    if (response.hasHeaders || response.bodyCount > 1) {
      return _generateMultiResponseWithHeaders(
        wrapperName,
        wrapperUrl,
        response,
        contentType,
        bodyDecode,
        helperContext,
      );
    } else if (bodyDecode != null) {
      return _generateMultiResponseWithBody(
        wrapperName,
        wrapperUrl,
        bodyDecode,
      );
    } else {
      return refer(wrapperName, wrapperUrl).call([]).returned.statement;
    }
  }

  Code _generateSingleResponseCase(
    ResponseObject response,
    String? contentType, {
    required bool streaming,
  }) {
    final helperContext = InlineHelperContext(nameManager: nameManager);
    final bodyDecode = _createBodyDecode(
      response,
      contentType,
      streaming: streaming,
      helperContext: helperContext,
    );

    if (response.hasHeaders || response.bodyCount > 1) {
      return _generateSingleResponseWithHeaders(
        response,
        contentType,
        bodyDecode,
        helperContext,
      );
    } else if (bodyDecode != null) {
      if (bodyDecode.varName == null) {
        return Block.of(bodyDecode.statements);
      }
      return Block.of([
        ...bodyDecode.statements,
        refer(bodyDecode.varName!).returned.statement,
      ]);
    } else {
      return const Code('return;');
    }
  }

  Code _generateMultiResponseWithHeaders(
    String wrapperName,
    String wrapperUrl,
    ResponseObject response,
    String? contentType,
    ({List<Code> statements, String? varName})? bodyDecode,
    InlineHelperContext helperContext,
  ) {
    final headerResult = _decodeHeaders(response, helperContext);

    if (headerResult.unsupported.isNotEmpty) {
      return headerResult.unsupported.first.statement;
    }

    if (bodyDecode != null && bodyDecode.varName == null) {
      // Pure-throw body: no wrapper or response object is constructed, so
      // typed-header decode expressions are intentionally omitted from the
      // emitted block — only never-header existence checks run before the
      // throw. Raw headers remain available to callers via
      // TonikError.response.headers.
      return Block.of([
        ..._generateNeverHeaderChecks(headerResult.neverHeaders),
        ...bodyDecode.statements,
      ]);
    }

    final responseArgs = <String, Expression>{};
    if (bodyDecode != null) {
      responseArgs[_normalizedBodyPropertyName(response, contentType)] = refer(
        bodyDecode.varName!,
      );
    }
    responseArgs.addAll(headerResult.supported);

    final responseBaseName = nameManager.responseNames(response).baseName;
    final responseUrl = sourceFileUrl(package, 'response', responseBaseName);
    final wrapperArgs = <String, Expression>{
      'body': refer(
        contentType != null && response.bodyCount > 1
            ? nameManager
                  .responseNames(response)
                  .implementationNames[contentType]!
            : responseBaseName,
        responseUrl,
      ).call([], responseArgs),
    };

    return Block.of([
      ..._generateNeverHeaderChecks(headerResult.neverHeaders),
      ...?bodyDecode?.statements,
      ...headerResult.statements,
      refer(wrapperName, wrapperUrl).call([], wrapperArgs).returned.statement,
    ]);
  }

  Code _generateMultiResponseWithBody(
    String wrapperName,
    String wrapperUrl,
    ({List<Code> statements, String? varName}) bodyDecode,
  ) {
    if (bodyDecode.varName == null) {
      return Block.of(bodyDecode.statements);
    }
    return Block.of([
      ...bodyDecode.statements,
      refer(
        wrapperName,
        wrapperUrl,
      ).call([], {'body': refer(bodyDecode.varName!)}).returned.statement,
    ]);
  }

  Code _generateSingleResponseWithHeaders(
    ResponseObject response,
    String? contentType,
    ({List<Code> statements, String? varName})? bodyDecode,
    InlineHelperContext helperContext,
  ) {
    final headerResult = _decodeHeaders(response, helperContext);

    if (headerResult.unsupported.isNotEmpty) {
      return headerResult.unsupported.first.statement;
    }

    if (bodyDecode != null && bodyDecode.varName == null) {
      // Pure-throw body: no wrapper or response object is constructed, so
      // typed-header decode expressions are intentionally omitted from the
      // emitted block — only never-header existence checks run before the
      // throw. Raw headers remain available to callers via
      // TonikError.response.headers.
      return Block.of([
        ..._generateNeverHeaderChecks(headerResult.neverHeaders),
        ...bodyDecode.statements,
      ]);
    }

    final args = <String, Expression>{};
    if (bodyDecode != null) {
      args[_normalizedBodyPropertyName(response, contentType)] = refer(
        bodyDecode.varName!,
      );
    }
    args.addAll(headerResult.supported);

    final responseBaseName = nameManager.responseNames(response).baseName;
    final responseUrl = sourceFileUrl(package, 'response', responseBaseName);
    return Block.of([
      ..._generateNeverHeaderChecks(headerResult.neverHeaders),
      ...?bodyDecode?.statements,
      ...headerResult.statements,
      refer(
        contentType != null && response.bodyCount > 1
            ? nameManager
                  .responseNames(response)
                  .implementationNames[contentType]!
            : responseBaseName,
        responseUrl,
      ).call([], args).returned.statement,
    ]);
  }

  List<Code> _generateNeverHeaderChecks(List<String> neverHeaders) =>
      neverHeaders.map((headerName) {
        final headerValue = backendGenerator.responseHeaderValue(
          refer('response'),
          headerName,
        );
        return Block.of([
          const Code('if ('),
          headerValue.code,
          const Code(' != null) {'),
          _neverHeaderException(headerName).statement,
          const Code('}'),
        ]);
      }).toList();

  Expression _neverHeaderException(String headerName) =>
      generateSimpleDecodingExceptionExpression(
        'NeverModel does not permit any value at $headerName',
        raw: true,
      );

  String _normalizedBodyPropertyName(
    ResponseObject response,
    String? contentType,
  ) {
    final body = contentType != null
        ? response.bodies.firstWhere(
            (body) => body.rawContentType == contentType,
            orElse: () => response.bodies.first,
          )
        : response.bodies.first;
    return normalizeResponseProperties(
      response,
      body: body,
    ).singleWhere((property) => property.header == null).normalizedName;
  }

  ({
    Map<String, Expression> supported,
    List<Code> statements,
    List<Expression> unsupported,
    List<String> neverHeaders,
  })
  _decodeHeaders(ResponseObject response, InlineHelperContext helperContext) {
    final supported = <String, Expression>{};
    final contentStatements = <Code>[];
    final contentHelpers = <InlineHelper>[];
    final unsupported = <Expression>[];
    final neverHeaders = <String>[];
    final normalizedProperties = normalizeResponseProperties(response);
    final normalizedHeaders = normalizedProperties.where(
      (norm) => norm.header != null,
    );

    for (final norm in normalizedHeaders) {
      final rawHeaderName = response.headers.entries
          .firstWhere((entry) => entry.value == norm.header)
          .key;

      if (norm.property.model.resolved is NeverModel) {
        if (norm.property.isRequired) {
          unsupported.add(_neverHeaderException(rawHeaderName));
        } else {
          neverHeaders.add(rawHeaderName);
        }
        continue;
      }

      final normalizedName = norm.normalizedName;
      final resolvedHeader = norm.header!.resolve();
      // Repeated field lines are comma-joined as RFC 9110 combines them;
      // that is only lossless for list-valued fields.
      final headerValue = backendGenerator.responseHeaderValue(
        refer('response'),
        rawHeaderName,
      );
      final bool explode;
      switch (resolvedHeader.serialization) {
        case ResponseHeaderStyle(explode: final styleExplode):
          explode = styleExplode;
        case ContentSerialization(
          contentType: ContentType.form,
          :final textEncoding,
        ):
          final model = norm.property.model;
          final isRequired = norm.property.isRequired;
          final pureThrowMessage = formDecodingPureThrowMessage(model);
          if (pureThrowMessage != null) {
            final exception = generateFormDecodingExceptionExpression(
              '$pureThrowMessage at $rawHeaderName',
              raw: true,
            );
            if (isRequired) {
              unsupported.add(exception);
              continue;
            }
            // An optional header the server leaves out must not fail the
            // whole response.
            contentStatements.add(
              Block.of([
                const Code('if ('),
                headerValue
                    .ifNullThen(literalString(''))
                    .parenthesized
                    .property('isNotEmpty')
                    .code,
                const Code(') {'),
                exception.statement,
                const Code('}'),
              ]),
            );
            supported[normalizedName] = literalNull;
            continue;
          }

          final transcode = _formHeaderNeedsTranscode(textEncoding);
          final Expression formValue;
          if (isRequired) {
            final value = _requiredContentHeaderValue(
              headerValue,
              rawHeaderName,
            );
            formValue = transcode ? _transcodeLatin1FormHeader(value) : value;
          } else {
            final headerVar = '_\$${normalizedName}Header';
            contentStatements.add(
              declareFinal(headerVar).assign(headerValue).statement,
            );
            if (transcode) {
              final formVar = '_\$${normalizedName}Form';
              contentStatements.add(
                declareFinal(formVar)
                    .assign(
                      refer(headerVar)
                          .equalTo(literalNull)
                          .conditional(
                            literalNull,
                            _transcodeLatin1FormHeader(refer(headerVar)),
                          ),
                    )
                    .statement,
              );
              formValue = refer(formVar);
            } else {
              formValue = refer(headerVar);
            }
          }
          supported[normalizedName] = buildFromFormValueExpression(
            formValue,
            model: model,
            isRequired: isRequired,
            nameManager: nameManager,
            package: package,
            contextProperty: rawHeaderName,
            explode: literalTrue,
            useImmutableCollections: useImmutableCollections,
          ).expression;
          continue;
        case ContentSerialization(
          contentType: ContentType.text ||
              ContentType.bytes ||
              ContentType.multipart,
        ):
          supported[normalizedName] = norm.property.isRequired
              ? _requiredContentHeaderValue(headerValue, rawHeaderName)
              : headerValue;
          continue;
        case ContentSerialization(contentType: ContentType.json):
          final isRequired = norm.property.isRequired;
          final jsonVar = '_\$${normalizedName}Json';
          Expression decodeJson(Expression value) => refer(
            'decodeJsonHeaderValue',
            'package:tonik_util/tonik_util.dart',
          ).call([value], {'context': specLiteralString(rawHeaderName)});
          final Expression json;
          if (isRequired) {
            json = decodeJson(
              _requiredContentHeaderValue(headerValue, rawHeaderName),
            );
          } else {
            final headerVar = '_\$${normalizedName}Header';
            contentStatements.add(
              declareFinal(headerVar).assign(headerValue).statement,
            );
            json = refer(headerVar)
                .equalTo(literalNull)
                .conditional(literalNull, decodeJson(refer(headerVar)));
          }
          contentStatements.add(declareFinal(jsonVar).assign(json).statement);

          final built = buildFromJsonValueExpression(
            jsonVar,
            model: norm.property.model,
            nameManager: nameManager,
            package: package,
            helperContext: helperContext,
            contextProperty: rawHeaderName,
            isNullable: !isRequired,
            useImmutableCollections: useImmutableCollections,
          );
          contentHelpers.addAll(built.inlineFunctions);
          supported[normalizedName] = built.unsafeRawBody;
          continue;
      }

      final unsupportedReason = getSimpleDecodingUnsupportedReason(
        norm.property.model,
      );

      if (unsupportedReason != null) {
        unsupported.add(
          generateSimpleDecodingExceptionExpression(
            '$unsupportedReason at $rawHeaderName',
            raw: true,
          ),
        );
        continue;
      }

      final decode = buildSimpleValueExpression(
        headerValue.parenthesized,
        model: norm.property.model,
        isRequired: norm.property.isRequired,
        nameManager: nameManager,
        package: package,
        contextProperty: rawHeaderName,
        explode: literalBool(explode),
        isHeader: literalTrue,
        useImmutableCollections: useImmutableCollections,
      );
      supported[normalizedName] = decode.expression;
    }
    return (
      supported: supported,
      statements: [
        ...spliceInlineHelpers(contentHelpers),
        ...contentStatements,
      ],
      unsupported: unsupported,
      neverHeaders: neverHeaders,
    );
  }

  // fromForm percent-decodes as UTF-8, so latin1 escapes are rewritten first.
  bool _formHeaderNeedsTranscode(TextEncoding textEncoding) =>
      switch (textEncoding) {
        TextEncoding.latin1 => true,
        TextEncoding.utf8 || TextEncoding.ascii => false,
      };

  // Clients expose header bytes as latin1 characters, so codeUnits are the
  // raw bytes.
  Expression _transcodeLatin1FormHeader(Expression value) =>
      refer('decodeResponseForm', 'package:tonik_util/tonik_util.dart').call(
        [value.property('codeUnits')],
        {
          'contentType': specLiteralString(
            'application/x-www-form-urlencoded; charset=iso-8859-1',
          ),
        },
      );

  // decodeSimpleString only null-checks; it never percent-decodes, so the
  // literal content value passes through unchanged.
  Expression _requiredContentHeaderValue(
    Expression headerValue,
    String rawHeaderName,
  ) => headerValue.parenthesized.property('decodeSimpleString').call([], {
    'context': specLiteralString(rawHeaderName),
  });

  Set<String?> _getContentTypes(Response response) {
    final contentTypes = <String?>{};
    final resolvedResponse = response.resolved;
    final keptByNormalized = <String, ResponseBody>{};
    final droppedByNormalized = <String, List<ResponseBody>>{};

    for (final body in resolvedResponse.bodies) {
      final raw = body.rawContentType;
      final normalized = _contentTypeKey(raw);
      if (normalized == null) {
        contentTypes.add(raw);
        continue;
      }
      if (!keptByNormalized.containsKey(normalized)) {
        keptByNormalized[normalized] = body;
        contentTypes.add(raw);
      } else {
        droppedByNormalized.putIfAbsent(normalized, () => []).add(body);
      }
    }

    if (contentTypes.isEmpty) {
      contentTypes.add(null);
    }

    for (final entry in droppedByNormalized.entries) {
      final kept = keptByNormalized[entry.key]!;
      final dropped = entry.value;
      final droppedRaws = dropped
          .map((b) => '"${b.rawContentType}"')
          .join(', ');

      final keptType = kept.model.runtimeType;
      final hasDistinctModels = dropped.any(
        (b) => b.model.runtimeType != keptType,
      );

      final modelInfo = hasDistinctModels
          ? ' kept model: $keptType; dropped models: '
                '${dropped.map((b) => b.model.runtimeType).join(', ')}.'
          : '';

      log.warning(
        'Multiple response content types normalize to '
        '"${entry.key}"; keeping the first raw entry and dropping '
        '$droppedRaws. '
        'The dropped entries are unreachable at runtime.$modelInfo',
      );
    }

    return _sortContentTypesBySpecificity(contentTypes);
  }

  Set<String?> _sortContentTypesBySpecificity(Set<String?> contentTypes) {
    final exact = <String?>[];
    final typeRanges = <String?>[];
    final catchAllRanges = <String?>[];
    final catchAllPatterns = <String?>[];

    final byParameterCount = contentTypes.indexed.toList()
      ..sort((a, b) {
        final aCount = _responseParameters(a.$2)?.length ?? 0;
        final bCount = _responseParameters(b.$2)?.length ?? 0;
        final countOrder = bCount.compareTo(aCount);
        return countOrder != 0 ? countOrder : a.$1.compareTo(b.$1);
      });

    for (final (_, contentType) in byParameterCount) {
      switch (_contentTypeSpecificity(contentType)) {
        case 0:
          exact.add(contentType);
        case 1:
          typeRanges.add(contentType);
        case 2:
          catchAllRanges.add(contentType);
        case 3:
          catchAllPatterns.add(contentType);
      }
    }

    return {...exact, ...typeRanges, ...catchAllRanges, ...catchAllPatterns};
  }

  String? _declaredCharset(String? contentType) =>
      tonik_util.parseMediaTypeParameters(contentType)?['charset'];

  Map<String, String>? _responseParameters(
    String? contentType, {
    bool includeCharset = false,
  }) {
    final parameters = tonik_util.parseMediaTypeParameters(contentType);
    if (!includeCharset) parameters?.remove('charset');
    return parameters;
  }

  String? _contentTypeKey(String? contentType, {bool includeCharset = true}) {
    final normalized = tonik_util.extractMediaType(contentType);
    if (normalized == null) return null;
    final parameters = _responseParameters(
      contentType,
      includeCharset: includeCharset,
    );
    if (parameters == null || parameters.isEmpty) return normalized;
    final names = parameters.keys.toList()..sort();
    final normalizedParameters = names
        .map((name) => '; $name=${jsonEncode(parameters[name])}')
        .join();
    return '$normalized$normalizedParameters';
  }

  int _contentTypeSpecificity(String? contentType) {
    final normalized = tonik_util.extractMediaType(contentType);
    if (normalized == null) return 3;
    if (normalized == '*/*') return 2;
    if (_isTypeMediaRange(normalized)) return 1;
    return 0;
  }

  bool _isMediaTypeRange(String mediaType) =>
      mediaType == '*/*' || _isTypeMediaRange(mediaType);

  bool _isTypeMediaRange(String mediaType) {
    final slashIndex = mediaType.indexOf('/');
    if (slashIndex <= 0 || slashIndex == mediaType.length - 1) return false;

    final type = mediaType.substring(0, slashIndex);
    final subtype = mediaType.substring(slashIndex + 1);
    return subtype == '*' && type != '*' && !type.contains('*');
  }
}
