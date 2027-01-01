import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_multipart_generator.dart';
import 'package:tonik_generate/src/transport/http/http_multipart_generator.dart';
import 'package:tonik_generate/src/transport/multipart_body_planner.dart';

import 'multipart_test_support.dart';

void main() {
  final context = Context.initial().pushAll(['schemas', 'Upload']);

  PatternProperty pattern(
    String pattern,
    Model model, {
    bool isUnicode = true,
    bool isValueNullable = false,
    bool isReadOnly = false,
  }) => PatternProperty(
    pattern: pattern,
    isUnicode: isUnicode,
    model: model,
    isValueNullable: isValueNullable,
    isReadOnly: isReadOnly,
    isWriteOnly: false,
    nameOverride: null,
  );

  ClassModel upload({
    required List<PatternProperty> patternProperties,
    required AdditionalPropertiesPolicy additionalPropertiesPolicy,
    List<Property> properties = const [],
  }) => ClassModel(
    name: 'Upload',
    context: context,
    properties: properties,
    unionKeys: const {},
    patternProperties: patternProperties,
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AllowedAdditionalProperties additional(Model valueModel) =>
      AllowedAdditionalProperties(
        valueModel: valueModel,
        origin: AdditionalPropertiesOrigin.explicit,
      );

  group('sends every entry in the map of its key', () {
    late MultipartRequestContent content;

    setUp(() {
      content = _content(
        upload(
          properties: [
            multipartPartFixture(
              name: 'id',
              model: StringModel(context: context),
            ).property,
          ],
          patternProperties: [
            pattern(
              '^x-',
              StringModel(context: context),
              isValueNullable: true,
            ),
            pattern(
              r'^count\_',
              ListModel(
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
              isUnicode: false,
            ),
          ],
          additionalPropertiesPolicy: additional(
            BooleanModel(context: context),
          ),
        ),
      );
    });

    test('with dio', () {
      _expectMethod(content, TransportBackend.dio, r'''
Object? encode() {
  final _$formData = FormData();
  final _$multipartReservedNames = <String>{r'id'};
  _$multipartReservedNames.add(r'id');
  _$formData.files.add(
    MapEntry(
      (r'id').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        body.id,
        contentType: DioMediaType.parse(r'text/plain'),
      ),
    ),
  );
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$countPropertiesPattern = RegExp(r'^count\_');
  {
    final _$multipartMap = body.xProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          !_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
        );
      }
      if (_$countPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.countProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties that match ^count\_ must also be in Upload.countProperties',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      if (_$multipartValue == null) continue;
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
  }
  {
    final _$multipartMap = body.countProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          !_$countPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.countProperties must match ^count\_ and must not belong to another field',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.xProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.countProperties that match ^x- must also be in Upload.xProperties',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        continue;
      }
      final _$multipartValue = _$multipartEntry.value;
      for (final item in _$multipartValue) {
        _$formData.files.add(
          MapEntry(
            (_$multipartEntry.key).replaceAll(r'\', r'\\'),
            MultipartFile.fromString(
              item.toString(),
              contentType: DioMediaType.parse(r'text/plain'),
            ),
          ),
        );
      }
    }
  }
  {
    final _$multipartMap = body.additionalProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          _$xPropertiesPattern.hasMatch(_$multipartEntry.key) ||
          _$countPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.additionalProperties must not belong to another field',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      _$formData.files.add(
        MapEntry(
          (_$multipartEntry.key).replaceAll(r'\', r'\\'),
          MultipartFile.fromString(
            _$multipartValue.toString(),
            contentType: DioMediaType.parse(r'text/plain'),
          ),
        ),
      );
    }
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

    test('with http', () {
      _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$multipartReservedNames = <String>{r'id'};
  _$multipartReservedNames.add(r'id');
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'id').replaceAll(r'\', r'\\'),
      utf8.encode(body.id),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$countPropertiesPattern = RegExp(r'^count\_');
  {
    final _$multipartMap = body.xProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          !_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
        );
      }
      if (_$countPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.countProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties that match ^count\_ must also be in Upload.countProperties',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      if (_$multipartValue == null) continue;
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
    final _$multipartMap = body.countProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          !_$countPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.countProperties must match ^count\_ and must not belong to another field',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.xProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.countProperties that match ^x- must also be in Upload.xProperties',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        continue;
      }
      final _$multipartValue = _$multipartEntry.value;
      for (final item in _$multipartValue) {
        _$multipartFiles.add(
          MultipartFile.fromBytes(
            (_$multipartEntry.key).replaceAll(r'\', r'\\'),
            utf8.encode(item.toString()),
            contentType: MediaType.parse(r'text/plain'),
          ),
        );
      }
    }
  }
  {
    final _$multipartMap = body.additionalProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (_$multipartReservedNames.contains(_$multipartEntry.key) ||
          _$xPropertiesPattern.hasMatch(_$multipartEntry.key) ||
          _$countPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.additionalProperties must not belong to another field',
        );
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
  });

  test('checks only the regex when a body has a single pattern', () {
    final content = _content(
      upload(
        patternProperties: [pattern('^x-', StringModel(context: context))],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$multipartMap = body.xProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });

  test('leaves out keys of a read-only pattern', () {
    final content = _content(
      upload(
        patternProperties: [
          pattern('^x-', StringModel(context: context)),
          pattern(r'created$', StringModel(context: context), isReadOnly: true),
        ],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$createdPropertiesPattern = RegExp(r'created$', unicode: true);
  final _$multipartMap = body.xProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
      );
    }
    if (_$createdPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      continue;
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });

  test('does not track sent names when every pattern is read-only', () {
    final content = _content(
      upload(
        properties: [
          multipartPartFixture(
            name: 'id',
            model: StringModel(context: context),
          ).property,
        ],
        patternProperties: [
          pattern('^x-', StringModel(context: context), isReadOnly: true),
        ],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'id').replaceAll(r'\', r'\\'),
      utf8.encode(body.id),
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

  test('rejects a key that has objects from two patterns', () {
    final content = _content(
      upload(
        patternProperties: [
          pattern('^x-', _part('PartA', context)),
          pattern(r'end$', _part('PartB', context)),
        ],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$endPropertiesPattern = RegExp(r'end$', unicode: true);
  {
    final _$multipartMap = body.xProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
        );
      }
      if (_$endPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.endProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.xProperties that match end$ must also be in Upload.endProperties',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      _$multipartFiles.add(
        MultipartFile.fromBytes(
          (_$multipartEntry.key).replaceAll(r'\', r'\\'),
          utf8.encode(jsonEncode(_$multipartValue.toJson())),
          contentType: MediaType.parse(r'application/json'),
        ),
      );
    }
  }
  {
    final _$multipartMap = body.endProperties;
    for (final _$multipartEntry in _$multipartMap.entries) {
      if (!_$endPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.endProperties must match end$ and must not belong to another field',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key) &&
          !body.xProperties.containsKey(_$multipartEntry.key)) {
        throw EncodingException(
          r'Keys of Upload.endProperties that match ^x- must also be in Upload.xProperties',
        );
      }
      if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
        throw EncodingException(
          r'Objects with the same key in Upload.xProperties and Upload.endProperties cannot be sent as multipart',
        );
      }
      final _$multipartValue = _$multipartEntry.value;
      _$multipartFiles.add(
        MultipartFile.fromBytes(
          (_$multipartEntry.key).replaceAll(r'\', r'\\'),
          utf8.encode(jsonEncode(_$multipartValue.toJson())),
          contentType: MediaType.parse(r'application/json'),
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

  test('rejects untyped additional properties only when they have entries', () {
    final content = _content(
      upload(
        patternProperties: [pattern('^x-', StringModel(context: context))],
        additionalPropertiesPolicy: additional(AnyModel(context: context)),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  if (body.additionalProperties.isNotEmpty) {
    throw EncodingException(
      r'Untyped dynamic multipart values are not supported (schemas/Upload).',
    );
  }
  final _$multipartMap = body.xProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });

  test('rejects untyped pattern values only when they have entries', () {
    final content = _content(
      upload(
        patternProperties: [
          pattern('^y-', AnyModel(context: context)),
          pattern('^x-', StringModel(context: context)),
        ],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
    );

    _expectMethod(content, TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$yPropertiesPattern = RegExp(r'^y-', unicode: true);
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  if (body.yProperties.isNotEmpty) {
    throw EncodingException(
      r'Untyped dynamic multipart values are not supported (schemas/Upload).',
    );
  }
  final _$multipartMap = body.xProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
      );
    }
    if (_$yPropertiesPattern.hasMatch(_$multipartEntry.key) &&
        !body.yProperties.containsKey(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties that match ^y- must also be in Upload.yProperties',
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });

  test('a null body has no untyped entries to reject', () {
    final body = AliasModel(
      name: 'NullableUpload',
      model: upload(
        patternProperties: [
          pattern('^y-', AnyModel(context: context)),
          pattern('^x-', StringModel(context: context)),
        ],
        additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
      ),
      context: context,
      description: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      isNullable: true,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    _expectMethod(_content(body), TransportBackend.http, r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$yPropertiesPattern = RegExp(r'^y-', unicode: true);
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  if (body?.yProperties.isNotEmpty ?? false) {
    throw EncodingException(
      r'Untyped dynamic multipart values are not supported (schemas/Upload).',
    );
  }
  final _$multipartMap = body?.xProperties;
  if (_$multipartMap == null) {
    throw EncodingException(r'Required multipart body is null.');
  }
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (!_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
      throw EncodingException(
        r'Keys of Upload.xProperties must match ^x- and must not belong to another field',
      );
    }
    if (_$yPropertiesPattern.hasMatch(_$multipartEntry.key) &&
        !(body?.yProperties.containsKey(_$multipartEntry.key) ?? false)) {
      throw EncodingException(
        r'Keys of Upload.xProperties that match ^y- must also be in Upload.yProperties',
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
''');
  });
}

ClassModel _part(String name, Context context) => ClassModel(
  name: name,
  context: context,
  properties: const [],
  unionKeys: const {},
  patternProperties: const [],
  additionalPropertiesPolicy: null,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

MultipartRequestContent _content(Model model) => multipartRequestContentFixture(
  model: model,
  encoding: const {},
  rawContentType: 'multipart/form-data',
  examples: const [],
  wireContentType: null,
  textEncoding: TextEncoding.utf8,
);

void _expectMethod(
  MultipartRequestContent content,
  TransportBackend backend,
  String expected,
) {
  final plan = MultipartBodyPlanner(
    backend: backend,
    nameManager: _nameManager(),
    package: 'api',
  ).plan(content, bodyAccessor: 'body', isRequired: true);
  final method = Method(
    (b) => b
      ..name = 'encode'
      ..returns = refer('Object?', 'dart:core')
      ..body = Block.of(
        backend == TransportBackend.dio
            ? buildMultipartBodyStatements(plan).statements
            : buildHttpMultipartBodyStatements(plan),
      ),
  );
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;
  final actual = '${method.accept(DartEmitter(useNullSafetySyntax: true))}';
  expect(
    collapseWhitespace(format(actual)),
    collapseWhitespace(format(expected)),
  );
}

NameManager _nameManager() => NameManager(
  generator: NameGenerator(),
  stableModelSorter: StableModelSorter(),
);
