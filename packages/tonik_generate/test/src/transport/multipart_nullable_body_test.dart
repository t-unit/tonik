import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_data_generator.dart';
import 'package:tonik_generate/src/transport/http/http_body_generator.dart';

import 'multipart_test_support.dart';

void main() {
  late Context context;
  late DioDataGenerator dioGenerator;
  late HttpBodyGenerator httpGenerator;

  setUp(() {
    context = Context.initial();
    final nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    dioGenerator = DioDataGenerator(nameManager: nameManager, package: 'api');
    httpGenerator = HttpBodyGenerator(nameManager: nameManager, package: 'api');
  });

  group('optional body with a nullable schema', () {
    test('reads the properties directly on dio', () {
      final method = dioGenerator.generateDataMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _upload(
                context,
                properties: [
                  _property('title', StringModel(context: context)),
                  _property(
                    'caption',
                    StringModel(context: context),
                    isRequired: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body}) async {
  if (body == null) return null;
  final _$formData = FormData();
  _$formData.files.add(
    MapEntry(
      (r'title').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        body.title,
        contentType: DioMediaType.parse(r'text/plain'),
      ),
    ),
  );
  if (body.caption != null) {
    _$formData.files.add(
      MapEntry(
        (r'caption').replaceAll(r'\', r'\\'),
        MultipartFile.fromString(
          body.caption!,
          contentType: DioMediaType.parse(r'text/plain'),
        ),
      ),
    );
  }
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$formData;
}
''');
    });

    test('reads the properties directly on http', () {
      final method = httpGenerator.generateBodyMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _upload(
                context,
                properties: [
                  _property('title', StringModel(context: context)),
                  _property(
                    'caption',
                    StringModel(context: context),
                    isRequired: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'title').replaceAll(r'\', r'\\'),
      utf8.encode(body.title),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (body.caption != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'caption').replaceAll(r'\', r'\\'),
        utf8.encode(body.caption!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
    });

    test('reads the properties of a nullable alias directly', () {
      final method = httpGenerator.generateBodyMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _nullableAlias(
                context,
                _upload(
                  context,
                  isNullable: false,
                  properties: [
                    _property('title', StringModel(context: context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'title').replaceAll(r'\', r'\\'),
      utf8.encode(body.title),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
    });

    test('reads allOf members directly', () {
      final method = httpGenerator.generateBodyMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              AllOfModel(
                name: 'Combined',
                context: context,
                models: [
                  _upload(
                    context,
                    isNullable: false,
                    properties: [
                      _property('title', StringModel(context: context)),
                    ],
                  ),
                ],
                additionalPropertiesPolicy: null,
                isNullable: true,
                isDeprecated: false,
                examples: const [],
                nameOverride: null,
                description: null,
                isReadOnly: false,
                isWriteOnly: false,
                defaultValue: null,
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Combined? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'title').replaceAll(r'\', r'\\'),
      utf8.encode(body.upload.title),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
    });

    test('reads additional properties directly', () {
      final method = httpGenerator.generateBodyMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _upload(
                context,
                additionalPropertiesPolicy: AllowedAdditionalProperties(
                  valueModel: StringModel(context: context),
                  origin: AdditionalPropertiesOrigin.explicit,
                ),
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartMap = body.additionalProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (_$multipartEntry.key).replaceAll(r'\', r'\\'),
        utf8.encode(_$multipartValue),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
    });

    test('reads pattern properties and unsendable additional properties '
        'directly', () {
      final method = httpGenerator.generateBodyMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _upload(
                context,
                patternProperties: [
                  _pattern('^x-', StringModel(context: context)),
                  _pattern('-id', IntegerModel(context: context)),
                ],
                additionalPropertiesPolicy: AllowedAdditionalProperties(
                  valueModel: AnyModel(context: context),
                  origin: AdditionalPropertiesOrigin.explicit,
                ),
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$idPropertiesPattern = RegExp(r'-id', unicode: true);
  if (body.additionalProperties.isNotEmpty) {
    throw EncodingException(
      r'Untyped dynamic multipart values are not supported ().',
    );
  }
  {
    final _$multipartMap = body.xProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
        );
      }
      if (_$idPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.idProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties that match -id must also be in Upload.idProperties',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      _$multipartFiles.add(
        MultipartFile.fromBytes(
          (_$multipartEntry.key).replaceAll(r'\', r'\\'),
          utf8.encode(_$multipartValue),
          contentType: MediaType.parse(r'text/plain'),
        ),
      );
    }
  }
  {
    final _$multipartMap = body.idProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (!_$idPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.idProperties must match -id and must not belong to another field',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.xProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.idProperties that match ^x- must also be in Upload.xProperties',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        continue;
      }
      final _$multipartValue = _$multipartEntry.value;
      _$multipartFiles.add(
        MultipartFile.fromBytes(
          (_$multipartEntry.key).replaceAll(r'\', r'\\'),
          utf8.encode(_$multipartValue.toString()),
          contentType: MediaType.parse(r'text/plain'),
        ),
      );
    }
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
    });

    test('iterates a map body without a second null check', () {
      final method = dioGenerator.generateDataMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              MapModel(
                name: null,
                context: context,
                valueModel: StringModel(context: context),
                isNullable: true,
                isValueNullable: false,
                examples: const [],
                nameOverride: null,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Map<String, String>? body}) async {
  if (body == null) return null;
  final _$formData = FormData();
  final _$multipartMap = body;
  for (final _$multipartEntry in _$multipartMap.entries) {
    final _$multipartValue = _$multipartEntry.value;
    _$formData.files.add(
      MapEntry(
        (_$multipartEntry.key).replaceAll(r'\', r'\\'),
        MultipartFile.fromString(
          _$multipartValue,
          contentType: DioMediaType.parse(r'text/plain'),
        ),
      ),
    );
  }
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$formData;
}
''');
    });

    test('keeps the header parameter of a required part optional', () {
      final method = dioGenerator.generateDataMethod(
        _operation(
          context,
          isRequired: false,
          content: [
            _multipart(
              _upload(
                context,
                properties: [_property('title', StringModel(context: context))],
              ),
              encoding: {
                'title': PartEncoding(
                  contentType: null,
                  rawContentType: null,
                  wireContentType: null,
                  textEncoding: TextEncoding.utf8,
                  headers: {
                    'X-Trace': ResponseHeaderObject(
                      name: 'X-Trace',
                      context: context,
                      description: null,
                      isRequired: true,
                      isDeprecated: false,
                      model: StringModel(context: context),
                      serialization: const ResponseHeaderStyle(
                        explode: false,
                        encoding: ResponseHeaderEncoding.simple,
                      ),
                      examples: const [],
                    ),
                  },
                  style: null,
                  explode: null,
                  allowReserved: null,
                ),
              },
            ),
          ],
        ),
      );

      _expectMethod(method, r'''
Future<Object?> _data({Upload? body, String? titleTrace}) async {
  if (body == null) return null;
  final _$formData = FormData();
  final _$titleHeaders = <String, List<String>>{};
  _$titleHeaders[r'X-Trace'] = [
    titleTrace!.toSimple(explode: false, allowEmpty: true, literal: true),
  ];
  for (final headerValue in _$titleHeaders.values.expand((values) => values)) {
    if (headerValue.contains('\r') || headerValue.contains('\n')) {
      throw EncodingException(
        'Multipart header values must not contain line breaks.',
      );
    }
  }
  _$formData.files.add(
    MapEntry(
      (r'title').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        body.title,
        contentType: DioMediaType.parse(r'text/plain'),
        headers: _$titleHeaders,
      ),
    ),
  );
  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$formData;
}
''');
    });
  });

  test('a required body with a nullable schema is read null-aware', () {
    final method = httpGenerator.generateBodyMethod(
      _operation(
        context,
        isRequired: true,
        content: [
          _multipart(
            _upload(
              context,
              properties: [
                _property(
                  'caption',
                  StringModel(context: context),
                  isRequired: false,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    _expectMethod(method, r'''
Future<Object?> _data({required Upload body}) async {
  final _$multipartFiles = <MultipartFile>[];
  if (body?.caption != null) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'caption').replaceAll(r'\', r'\\'),
        utf8.encode((body?.caption)!),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });

  test('a nullable variant of an optional body is read null-aware', () {
    final upload = _upload(
      context,
      properties: [
        _property('caption', StringModel(context: context), isRequired: false),
      ],
    );
    final method = dioGenerator.generateDataMethod(
      _operation(
        context,
        isRequired: false,
        content: [
          _multipart(upload),
          ModelRequestContent(
            model: StringModel(context: context),
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            examples: const [],
            formEncoding: null,
          ),
        ],
      ),
    );

    _expectMethod(method, r'''
Future<Object?> _data({Payload? body}) async {
  if (body == null) return null;
  return switch (body) {
    final PayloadFormData value => await () async {
      final _$formData = FormData();
      if (value.value?.caption != null) {
        _$formData.files.add(
          MapEntry(
            (r'caption').replaceAll(r'\', r'\\'),
            MultipartFile.fromString(
              (value.value?.caption)!,
              contentType: DioMediaType.parse(r'text/plain'),
            ),
          ),
        );
      }
      if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
        throw EncodingException(
          r'Multipart request body must contain at least one part.',
        );
      }
      return _$formData;
    }(),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
''');
  });
}

Operation _operation(
  Context context, {
  required bool isRequired,
  required List<RequestContent> content,
}) => Operation(
  operationId: 'sendPayload',
  path: '/payload',
  method: HttpMethod.post,
  requestBody: RequestBodyObject(
    name: 'payload',
    context: context,
    description: null,
    isRequired: isRequired,
    content: content.toSet(),
  ),
  responses: const {},
  pathParameters: const {},
  queryParameters: const {},
  headers: const {},
  cookieParameters: const {},
  securitySchemes: const {},
  servers: const [],
  context: context,
  tags: const {},
  isDeprecated: false,
  nameOverride: null,
  summary: null,
  description: null,
);

MultipartRequestContent _multipart(
  Model model, {
  Map<String, PartEncoding> encoding = const {},
}) => multipartRequestContentFixture(
  model: model,
  encoding: encoding,
  rawContentType: 'multipart/form-data',
  examples: const [],
  wireContentType: null,
  textEncoding: TextEncoding.utf8,
);

ClassModel _upload(
  Context context, {
  List<Property> properties = const [],
  List<PatternProperty> patternProperties = const [],
  AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  bool isNullable = true,
}) => ClassModel(
  name: 'Upload',
  context: context,
  properties: properties,
  unionKeys: const {},
  patternProperties: patternProperties,
  additionalPropertiesPolicy: additionalPropertiesPolicy,
  isNullable: isNullable,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  isReadOnly: false,
  isWriteOnly: false,
);

AliasModel _nullableAlias(Context context, Model model) => AliasModel(
  name: null,
  model: model,
  context: context,
  isNullable: true,
  defaultValue: null,
  examples: const [],
  nameOverride: null,
  description: null,
  isDeprecated: false,
  isReadOnly: false,
  isWriteOnly: false,
);

Property _property(String name, Model model, {bool isRequired = true}) =>
    Property(
      name: name,
      model: model,
      isRequired: isRequired,
      isNullable: false,
      isDeprecated: false,
      examples: const [],
      defaultValue: null,
      isReadOnly: false,
      isWriteOnly: false,
      nameOverride: null,
      description: null,
    );

PatternProperty _pattern(String pattern, Model model) => PatternProperty(
  pattern: pattern,
  isUnicode: true,
  model: model,
  isValueNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  nameOverride: null,
);

void _expectMethod(Method method, String expected) {
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;
  expect(
    collapseWhitespace(
      format('${method.accept(DartEmitter(useNullSafetySyntax: true))}'),
    ),
    collapseWhitespace(format(expected)),
  );
}
