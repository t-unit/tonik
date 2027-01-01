import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/http/http_multipart_generator.dart';
import 'package:tonik_generate/src/transport/multipart_body_planner.dart';

import 'multipart_test_support.dart';

void main() {
  test('a multipart body leaves out a read-only pattern', () {
    final context = Context.initial().pushAll(['schemas', 'Upload']);
    final content = multipartRequestContentFixture(
      model: ClassModel(
        name: 'Upload',
        context: context,
        properties: const [],
        unionKeys: const {},
        patternProperties: [
          PatternProperty(
            pattern: '^x-',
            isUnicode: true,
            model: StringModel(context: context),
            isValueNullable: false,
            isReadOnly: true,
            isWriteOnly: false,
            nameOverride: null,
          ),
        ],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: BooleanModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      encoding: const {},
      rawContentType: 'multipart/form-data',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
    );
    final plan = MultipartBodyPlanner(
      backend: TransportBackend.http,
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'api',
    ).plan(content, bodyAccessor: 'body', isRequired: true);
    final method = Method(
      (b) => b
        ..name = 'encode'
        ..returns = refer('Object?', 'dart:core')
        ..body = Block.of(buildHttpMultipartBodyStatements(plan)),
    );

    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;
    expect(
      collapseWhitespace(
        format('${method.accept(DartEmitter(useNullSafetySyntax: true))}'),
      ),
      collapseWhitespace(
        format(r'''
Object? encode() {
  final _$multipartFiles = <MultipartFile>[];
  final _$xPropertiesPattern = RegExp(r'^x-', unicode: true);
  final _$multipartMap = body.additionalProperties;
  for (final _$multipartEntry in _$multipartMap.entries) {
    if (_$xPropertiesPattern.hasMatch(_$multipartEntry.key)) {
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
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(
      r'Multipart request body must contain at least one part.',
    );
  }
  return _$multipartFiles;
}
'''),
      ),
    );
  });
}
