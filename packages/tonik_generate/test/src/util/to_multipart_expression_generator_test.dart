import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_multipart_generator.dart';
import 'package:tonik_generate/src/transport/multipart_body_planner.dart';
import 'package:tonik_generate/src/util/built_expression.dart';

import '../transport/multipart_test_support.dart';

void main() {
  late Context testContext;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    testContext = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  /// Wraps a [BuiltStatements] in a method body so it can be
  /// formatted and inspected as a single string.
  String emitStatements(BuiltStatements built) {
    final method = Method(
      (b) => b
        ..name = 'test'
        ..returns = refer('void')
        ..lambda = false
        ..body = Block.of(built.statements),
    );
    return format(method.accept(emitter).toString());
  }

  /// Wraps a [BuiltExpression] in a method body for full-body comparison.
  String emitExpressionAsMethod(BuiltExpression built) {
    expect(built.inlineFunctions, isEmpty);
    final method = Method(
      (b) => b
        ..name = 'test'
        ..returns = refer('void')
        ..lambda = false
        ..body = Block.of([built.unsafeRawBody.statement]),
    );
    return format(method.accept(emitter).toString());
  }

  void expectPropertyCode(
    Model propertyModel,
    String expectedPartCode, {
    PartEncoding? encoding,
    Object? defaultValue,
  }) {
    final content = multipartContentFixture(testContext, [
      multipartPartFixture(
        name: 'value',
        model: propertyModel,
        defaultValue: defaultValue,
        encoding: encoding,
      ),
    ]);
    final result = buildMultipartBodyStatements(
      MultipartBodyPlanner(
        backend: TransportBackend.dio,
        nameManager: _nameManager(),
        package: 'api',
      ).plan(content, bodyAccessor: 'body', isRequired: true),
    );
    final expected =
        '''
void test() {
  final _\$formData = FormData();
$expectedPartCode
  if (_\$formData.fields.isEmpty && _\$formData.files.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _\$formData;
}
''';

    expect(
      collapseWhitespace(emitStatements(result)),
      collapseWhitespace(format(expected)),
    );
  }

  group('buildMultipartBodyStatements', () {
    test('semantic encoding selects Dio multipart text bytes', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'name',
          model: StringModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain; charset=us-ascii',
            wireContentType: 'text/plain; charset=us-ascii',
            textEncoding: TextEncoding.latin1,
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.files.add(
                MapEntry(
                  (r'name').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(
                    latin1.encode(body.name),
                    contentType: DioMediaType.parse(r'text/plain; charset=us-ascii'),
                  ),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('semantic encoding reaches every Dio multipart text path', () {
      const latin1Text = PartEncoding(
        contentType: ContentType.text,
        rawContentType: 'text/plain; charset=us-ascii',
        wireContentType: 'text/plain; charset=us-ascii',
        textEncoding: TextEncoding.latin1,
        style: null,
        explode: null,
        allowReserved: null,
        headers: null,
      );

      expectPropertyCode(
        StringModel(context: testContext),
        r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromBytes(
        latin1.encode(body.value),
        contentType: DioMediaType.parse(
          r'application/vnd.example.text; charset=iso-8859-1',
        ),
      ),
    ),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/vnd.example.text; charset=iso-8859-1',
          wireContentType: 'application/vnd.example.text; charset=iso-8859-1',
          textEncoding: TextEncoding.latin1,
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
        ),
      );
      expectPropertyCode(IntegerModel(context: testContext), r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromBytes(
        latin1.encode(body.value.toString()),
        contentType: DioMediaType.parse(r'text/plain; charset=us-ascii'),
      ),
    ),
  );''', encoding: latin1Text);
      expectPropertyCode(_testStringEnum(testContext), r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromBytes(
        latin1.encode(body.value.toJson()),
        contentType: DioMediaType.parse(r'text/plain; charset=us-ascii'),
      ),
    ),
  );''', encoding: latin1Text);
      expectPropertyCode(AnyModel(context: testContext), r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromBytes(
        latin1.encode(encodeAnyToText(body.value)),
        contentType: DioMediaType.parse(r'text/plain; charset=us-ascii'),
      ),
    ),
  );''', encoding: latin1Text);
      expectPropertyCode(
        _testClassModel(testContext),
        r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromBytes(
        latin1.encode(jsonEncode(body.value.toJson())),
        contentType: DioMediaType.parse(r'application/json; charset=us-ascii'),
      ),
    ),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json; charset=us-ascii',
          wireContentType: 'application/json; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
        ),
      );
      expectPropertyCode(
        ListModel(
          content: StringModel(context: testContext),
          context: testContext,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  for (final item in body.value) {
    _$formData.files.add(
      MapEntry(
        (r'value').replaceAll(r'\', r'\\'),
        MultipartFile.fromBytes(
          latin1.encode(item),
          contentType: DioMediaType.parse(r'text/plain; charset=us-ascii'),
        ),
      ),
    );
  }''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          wireContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
        ),
      );
      expectPropertyCode(
        StringModel(context: testContext),
        r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        body.value,
        contentType: DioMediaType.parse(r'text/plain'),
      ),
    ),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
        defaultValue: 'fallback',
      );
    });

    test('generates null-check wrapping for required nullable string', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'name',
          model: StringModel(context: testContext),
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.name == null) {
              throw EncodingException(r'Required multipart property "name" is null.');
            }
            if (body.name != null) {
              _$formData.files.add(MapEntry((r'name').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.name!, contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('generates null-check wrapping for optional non-nullable string', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'nickname',
          model: StringModel(context: testContext),
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.nickname != null) {
              _$formData.files.add(MapEntry((r'nickname').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.nickname!, contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('generates null-check wrapping for optional nullable string', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'bio',
          model: StringModel(context: testContext),
          isRequired: false,
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.bio != null) {
              _$formData.files.add(MapEntry((r'bio').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.bio!, contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('rejects multipart bodies that contain no parts', () {
      final content = multipartContentFixture(testContext, []);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes parts from aliased multipart content', () {
      final part = multipartPartFixture(
        name: 'title',
        model: StringModel(context: testContext),
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
      final content = multipartRequestContentFixture(
        model: AliasModel(
          name: 'FormAlias',
          context: testContext,
          model: ClassModel(
            name: 'InnerForm',
            context: testContext,
            properties: [part.property],
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          defaultValue: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        encoding: {'title': part.encoding},
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      );

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'title').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.title, contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('excludes readOnly properties', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'id',
          model: StringModel(context: testContext),
          isReadOnly: true,
        ),
        multipartPartFixture(
          name: 'name',
          model: StringModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'name').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.name, contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('includes writeOnly properties', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'password',
          model: StringModel(context: testContext),
          isWriteOnly: true,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.password == null) {
              throw EncodingException(r'Required multipart property "password" is null.');
            }
            if (body.password != null) {
              _$formData.files.add(MapEntry((r'password').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.password!, contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes AnyModel property via jsonEncode()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'data',
          model: AnyModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'data').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(encodeAnyToJson(body.data)), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('generates EncodingException for NeverModel property', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'impossible',
          model: NeverModel(context: testContext, isNullable: false),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            throw EncodingException(
              r"Cannot encode NeverModel property 'impossible' - this type does not permit any value.",
            );
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('NeverModel property name with dollar sign emits raw literal', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: r'$total',
          model: NeverModel(context: testContext, isNullable: false),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              throw EncodingException(
                r"Cannot encode NeverModel property '$total' - this type does not permit any value.",
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });
  });

  group('primitive types', () {
    test('serializes IntegerModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'age',
          model: IntegerModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'age').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.age.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes DoubleModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'score',
          model: DoubleModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'score').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.score.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes NumberModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'value',
          model: NumberModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.value.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes BooleanModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'active',
          model: BooleanModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'active').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.active.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes DateModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'birth_date',
          model: DateModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'birth_date').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.birthDate.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes DecimalModel with text/plain via toPlainString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'amount',
          model: DecimalModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'amount').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.amount.toPlainString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes DecimalModel with application/json as a plain string', () {
      expectPropertyCode(
        DecimalModel(context: testContext),
        r'''
  _$formData.files.add(
    MapEntry(
      (r'value').replaceAll(r'\', r'\\'),
      MultipartFile.fromString(
        jsonEncode(body.value.toPlainString()),
        contentType: DioMediaType.parse(r'application/json'),
      ),
    ),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('serializes UriModel with text/plain via toString()', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'website',
          model: UriModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'website').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.website.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'serializes DateTimeModel with text/plain via toTimeZonedIso8601String()',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'created_at',
            model: DateTimeModel(context: testContext),
            encoding: const PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              style: EncodingStyle.form,
              explode: true,
              allowReserved: false,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'created_at').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.createdAt.toTimeZonedIso8601String(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'wraps nullable required primitive with text/plain with null-check',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'count',
            model: IntegerModel(context: testContext),
            isNullable: true,
            encoding: const PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              style: EncodingStyle.form,
              explode: true,
              allowReserved: false,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            if (body.count == null) {
              throw EncodingException(r'Required multipart property "count" is null.');
            }
            if (body.count != null) {
              _$formData.files.add(MapEntry((r'count').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.count!.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('serializes IntegerModel with application/json contentType '
        'via jsonEncode', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'age',
          model: IntegerModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'age').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.age), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes DateTimeModel with application/json contentType '
        'as a JSON string', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'createdAt',
          model: DateTimeModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'createdAt').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.createdAt.toTimeZonedIso8601String()), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes BooleanModel with application/json contentType '
        'via jsonEncode', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'active',
          model: BooleanModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'active').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.active), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps nullable primitive with null-check when using '
        'application/json contentType', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'score',
          model: IntegerModel(context: testContext),
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.score == null) {
              throw EncodingException(r'Required multipart property "score" is null.');
            }
            if (body.score != null) {
              _$formData.files.add(MapEntry((r'score').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.score!), contentType: DioMediaType.parse(r'application/json'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });
  });

  group('style-based encoding with null rawContentType', () {
    test(
      'StringModel falls back to text/plain when rawContentType is null',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'name',
            model: StringModel(context: testContext),
            encoding: const PartEncoding(
              style: EncodingStyle.form,
              explode: true,
              contentType: null,
              rawContentType: null,
              headers: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'name').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.name, contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'IntegerModel falls back to text/plain when rawContentType is null',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'count',
            model: IntegerModel(context: testContext),
            encoding: const PartEncoding(
              style: EncodingStyle.form,
              explode: true,
              contentType: null,
              rawContentType: null,
              headers: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'count').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.count.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'BooleanModel falls back to text/plain when rawContentType is null',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'active',
            model: BooleanModel(context: testContext),
            encoding: const PartEncoding(
              allowReserved: true,
              contentType: null,
              rawContentType: null,
              headers: null,
              style: null,
              explode: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'active').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.active.toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'DateTimeModel falls back to text/plain when rawContentType is null',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'createdAt',
            model: DateTimeModel(context: testContext),
            encoding: const PartEncoding(
              style: EncodingStyle.form,
              explode: false,
              contentType: null,
              rawContentType: null,
              headers: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'createdAt').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.createdAt.toTimeZonedIso8601String(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'AnyModel falls back to application/json when rawContentType is null',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'value',
            model: AnyModel(context: testContext),
            encoding: const PartEncoding(
              style: EncodingStyle.form,
              explode: true,
              contentType: null,
              rawContentType: null,
              headers: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(encodeAnyToJson(body.value)), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'EnumModel<String> falls back to text/plain when rawContentType is null',
      () {
        final enumModel = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          isDeprecated: false,
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'status',
            model: enumModel,
            encoding: const PartEncoding(
              style: EncodingStyle.form,
              explode: true,
              contentType: null,
              rawContentType: null,
              headers: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'status').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.status.toJson(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );
  });

  group('enum properties', () {
    test(
      'serializes required EnumModel<String> with text/plain via toJson()',
      () {
        final enumModel = EnumModel<String>(
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          isDeprecated: false,
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'status',
            model: enumModel,
            encoding: const PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              style: EncodingStyle.form,
              explode: true,
              allowReserved: false,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'status').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.status.toJson(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('serializes required EnumModel<int> with text/plain via toJson().toString()', () {
      final enumModel = EnumModel<int>(
        name: 'Count',
        values: {
          const EnumEntry(value: 1, nameOverride: null),
          const EnumEntry(value: 2, nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'count',
          model: enumModel,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'count').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.count.toJson().toString(), contentType: DioMediaType.parse(r'text/plain'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes required EnumModel<String> with application/json as a JSON string', () {
      final enumModel = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'status',
          model: enumModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'status').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.status.toJson()), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('serializes required EnumModel<int> with application/json as a JSON number', () {
      final enumModel = EnumModel<int>(
        name: 'Count',
        values: {
          const EnumEntry(value: 1, nameOverride: null),
          const EnumEntry(value: 2, nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'count',
          model: enumModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry((r'count').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.count.toJson()), contentType: DioMediaType.parse(r'application/json'))));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps optional enum with null-check', () {
      final enumModel = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'status',
          model: enumModel,
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.status != null) {
              _$formData.files.add(MapEntry((r'status').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.status!.toJson(), contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps required-but-nullable enum with null-check', () {
      final enumModel = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'status',
          model: enumModel,
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.status == null) {
              throw EncodingException(r'Required multipart property "status" is null.');
            }
            if (body.status != null) {
              _$formData.files.add(MapEntry((r'status').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.status!.toJson(), contentType: DioMediaType.parse(r'text/plain'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });
  });

  group('binary properties', () {
    test('generates MultipartFile.fromBytes for required binary property', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'avatar',
          model: BinaryModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            switch (body.avatar) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'avatar').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'avatar').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'avatar').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'avatar').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps optional binary property with null-check', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'document',
          model: BinaryModel(context: testContext),
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.document != null) {
              switch (body.document!) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'document').replaceAll(r'\', r'\\'),
                    MultipartFile.fromBytes(bytes, filename: (fileName ?? r'document').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'document').replaceAll(r'\', r'\\'),
                    await MultipartFile.fromFile(path, filename: (fileName ?? r'document').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps required-but-nullable binary property with null-check', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'photo',
          model: BinaryModel(context: testContext),
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.photo == null) {
              throw EncodingException(r'Required multipart property "photo" is null.');
            }
            if (body.photo != null) {
              switch (body.photo!) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'photo').replaceAll(r'\', r'\\'),
                    MultipartFile.fromBytes(bytes, filename: (fileName ?? r'photo').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'photo').replaceAll(r'\', r'\\'),
                    await MultipartFile.fromFile(path, filename: (fileName ?? r'photo').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('passes explicit contentType encoding to MultipartFile', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'image',
          model: BinaryModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'image/png',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            switch (body.image) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'image').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(
                    bytes,
                    filename: (fileName ?? r'image').replaceAll(r'\', r'\\'),
                    contentType: DioMediaType.parse(r'image/png'),
                  ),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'image').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(
                    path,
                    filename: (fileName ?? r'image').replaceAll(r'\', r'\\'),
                    contentType: DioMediaType.parse(r'image/png'),
                  ),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('uses default application/octet-stream contentType for binary', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'generates base64 bytes and transfer header for Base64Model property',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'avatar',
            model: Base64Model(context: testContext),
            encoding: const PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            final _$avatarHeaders = <String, List<String>>{
              r'Content-Transfer-Encoding': [r'base64'],
            };
            _$formData.files.add(MapEntry(
              (r'avatar').replaceAll(r'\', r'\\'),
              MultipartFile.fromBytes(
                ascii.encode(body.avatar.toBase64String()),
                filename: (body.avatar.fileName ?? r'avatar').replaceAll(r'\', r'\\'),
                contentType: DioMediaType.parse(r'application/octet-stream'),
                headers: _$avatarHeaders,
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );
  });

  group('complex object properties', () {
    test(
      'generates JSON-encoded file part for required ClassModel property',
      () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              style: null,
              explode: null,
              allowReserved: null,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('generates JSON-encoded file part for AllOfModel property', () {
      final allOfModel = AllOfModel(
        name: 'CombinedAddress',
        isDeprecated: false,
        models: [StringModel(context: testContext)],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: allOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('generates JSON-encoded file part for OneOfModel property', () {
      final oneOfModel = OneOfModel(
        name: 'AddressVariant',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: testContext)),
        ],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: oneOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('generates JSON-encoded file part for AnyOfModel property', () {
      final anyOfModel = AnyOfModel(
        name: 'AddressMixed',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: testContext)),
        ],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: anyOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps optional complex property with null-check', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: innerClass,
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.address != null) {
              _$formData.files.add(MapEntry(
                (r'address').replaceAll(r'\', r'\\'),
                MultipartFile.fromString(
                  jsonEncode(body.address!.toJson()),
                  contentType: DioMediaType.parse(r'application/json'),
                ),
              ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('wraps required-but-nullable complex property with null-check', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: innerClass,
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.address == null) {
              throw EncodingException(r'Required multipart property "address" is null.');
            }
            if (body.address != null) {
              _$formData.files.add(MapEntry(
                (r'address').replaceAll(r'\', r'\\'),
                MultipartFile.fromString(
                  jsonEncode(body.address!.toJson()),
                  contentType: DioMediaType.parse(r'application/json'),
                ),
              ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('uses custom contentType encoding on MultipartFile', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: innerClass,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/xml',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/xml'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'generates deepObject-encoded file part for required ClassModel property',
      () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              style: EncodingStyle.deepObject,
              explode: true,
              allowReserved: false,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.address.toJson(), r'address')) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      },
    );

    test(
      'generates deepObject-encoded file part for optional ClassModel property',
      () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            isRequired: false,
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              style: EncodingStyle.deepObject,
              explode: true,
              allowReserved: false,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              if (body.address != null) {
                for (final entry in encodeAnyToDeepObjectParts(body.address!.toJson(), r'address')) {
                  _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
                }
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      },
    );

    test('generates deepObject-encoded file part for AllOfModel property', () {
      final allOfModel = AllOfModel(
        name: 'CombinedAddress',
        isDeprecated: false,
        models: [StringModel(context: testContext)],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: allOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.deepObject,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.address.toJson(), r'address')) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('generates deepObject-encoded file part for OneOfModel property', () {
      final oneOfModel = OneOfModel(
        name: 'AddressVariant',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: testContext)),
        ],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: oneOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.deepObject,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.address.toJson(), r'address')) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('generates deepObject-encoded file part for AnyOfModel property', () {
      final anyOfModel = AnyOfModel(
        name: 'AddressMixed',
        isDeprecated: false,
        models: [
          (discriminatorValue: null, model: StringModel(context: testContext)),
        ],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: anyOfModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.deepObject,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.address.toJson(), r'address')) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('resolves AliasModel wrapping ClassModel for complex property', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final aliasModel = AliasModel(
        name: 'AddressAlias',
        model: innerClass,
        context: testContext,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: aliasModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    group('content-based mode (URL-encoded)', () {
      test(
        'generates URL-encoded file part for required ClassModel property',
        () {
          final innerClass = ClassModel(
            name: 'Address',
            isDeprecated: false,
            properties: [],
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'address',
              model: innerClass,
              encoding: const PartEncoding(
                contentType: ContentType.form,
                rawContentType: 'application/x-www-form-urlencoded',
                headers: null,
                style: null,
                explode: null,
                allowReserved: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressEntries = body.address.toForm(
                  r'address',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'address').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$addressEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
            ),
          );
        },
      );

      test('generates URL-encoded file part for AllOfModel property', () {
        final allOfModel = AllOfModel(
          name: 'CombinedAddress',
          isDeprecated: false,
          models: [StringModel(context: testContext)],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: allOfModel,
            encoding: const PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressEntries = body.address.toForm(
                  r'address',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'address').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$addressEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test(
        'URL-encoded ClassModel property with single quote in rawName escapes '
        'rawName in the part name literal',
        () {
          final innerClass = ClassModel(
            name: 'PersonName',
            isDeprecated: false,
            properties: [],
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: "it's-form",
              model: innerClass,
              encoding: const PartEncoding(
                contentType: ContentType.form,
                rawContentType: 'application/x-www-form-urlencoded',
                headers: null,
                style: null,
                explode: null,
                allowReserved: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                final _$formData = FormData();
                final _$itsFormEntries = body.itsForm.toForm(
                  r"it's-form",
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r"it's-form").replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$itsFormEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
            ),
          );
        },
      );

      test('URL-encoded ClassModel property with backslash in rawName escapes '
          'rawName in the part name literal', () {
        final innerClass = ClassModel(
          name: 'PathTo',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: r'path\form',
            model: innerClass,
            encoding: const PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$pathBackslashFormEntries = body.pathBackslashForm.toForm(
                  r'path\form',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'path\form').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$pathBackslashFormEntries
                        .map((e) => '${e.name}=${e.value}')
                        .join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test(
        'URL-encoded ClassModel property with dollar sign in rawName escapes '
        'rawName in the part name literal',
        () {
          final innerClass = ClassModel(
            name: 'DollarForm',
            isDeprecated: false,
            properties: [],
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: r'$total',
              model: innerClass,
              encoding: const PartEncoding(
                contentType: ContentType.form,
                rawContentType: 'application/x-www-form-urlencoded',
                headers: null,
                style: null,
                explode: null,
                allowReserved: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                final _$formData = FormData();
                final _$$totalEntries = body.$total.toForm(
                  r'$total',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'$total').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$$totalEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
            ),
          );
        },
      );

      test('wraps optional URL-encoded property with null-check', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            isRequired: false,
            encoding: const PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              if (body.address != null) {
                final _$addressEntries = body.address!.toForm(
                  r'address',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'address').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$addressEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test(
        'style-based mode ignores contentType and emits raw style parts',
        () {
          final innerClass = ClassModel(
            name: 'Address',
            isDeprecated: false,
            properties: [],
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'address',
              model: innerClass,
              encoding: const PartEncoding(
                contentType: ContentType.form,
                rawContentType: 'application/x-www-form-urlencoded',
                style: EncodingStyle.form,
                explode: true,
                allowReserved: false,
                headers: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressRawParts = body.address
                    .parameterProperties(allowEmpty: true)
                    .toRawStyleParts(r'address', explode: true);
                for (final _$part in _$addressRawParts) {
                  _$formData.files.add(
                    MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
                  );
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
            ),
          );
        },
      );

      test('style-based raw parts pass per-part headers to every part', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: PartEncoding(
              contentType: null,
              rawContentType: null,
              style: EncodingStyle.form,
              explode: true,
              allowReserved: null,
              headers: {
                'X-Custom-Header': ResponseHeaderObject(
                  name: 'X-Custom-Header',
                  description: null,
                  isRequired: true,
                  isDeprecated: false,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
                  context: testContext,
                  examples: const [],
                ),
              },
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressHeaders = <String, List<String>>{};
                _$addressHeaders[r'X-Custom-Header'] = [
                  addressCustomHeader.toSimple(explode: false, allowEmpty: true, literal: true),
                ];
                for (final headerValue in _$addressHeaders.values.expand((values) => values)) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException('Multipart header values must not contain line breaks.');
                  }
                }
                final _$addressRawParts = body.address
                    .parameterProperties(allowEmpty: true)
                    .toRawStyleParts(r'address', explode: true);
                for (final _$part in _$addressRawParts) {
                  _$formData.files.add(
                    MapEntry(
                      (_$part.name).replaceAll(r'\', r'\\'),
                      MultipartFile.fromString(
                        _$part.value,
                        headers: _$addressHeaders,
                      ),
                    ),
                  );
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('rejects an exploded pipeDelimited object', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: const PartEncoding(
              contentType: null,
              rawContentType: null,
              style: EncodingStyle.pipeDelimited,
              explode: true,
              allowReserved: null,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                throw EncodingException(
                  r'pipeDelimited encoding of objects with explode: true is not defined by the specification (property: address).',
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('non-exploded style-based mode emits one raw comma-joined part', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: const PartEncoding(
              contentType: null,
              rawContentType: null,
              style: EncodingStyle.form,
              explode: false,
              allowReserved: null,
              headers: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressRawParts = body.address
                    .parameterProperties(allowEmpty: true)
                    .toRawStyleParts(r'address', explode: false);
                for (final _$part in _$addressRawParts) {
                  _$formData.files.add(
                    MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
                  );
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('URL-encoded property with per-part headers passes headers to '
          'MultipartFile', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'address',
            model: innerClass,
            encoding: PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: {
                'X-Custom-Header': ResponseHeaderObject(
                  name: 'X-Custom-Header',
                  description: null,
                  isRequired: true,
                  isDeprecated: false,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
                  context: testContext,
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$addressHeaders = <String, List<String>>{};
                _$addressHeaders[r'X-Custom-Header'] = [
                  addressCustomHeader.toSimple(explode: false, allowEmpty: true, literal: true),
                ];
                for (final headerValue in _$addressHeaders.values.expand((values) => values)) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException('Multipart header values must not contain line breaks.');
                  }
                }
                final _$addressEntries = body.address.toForm(
                  r'address',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                textEncoding: utf8,);
                _$formData.files.add(MapEntry(
                  (r'address').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    _$addressEntries.map((e) => '${e.name}=${e.value}').join('&'),
                    contentType: DioMediaType.parse(
                      r'application/x-www-form-urlencoded'
                    ),
                    headers: _$addressHeaders,
                  ),
                ),);
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('colliding per-part header names use their distinct parameters', () {
        final headers = {
          for (final rawName in ['X-Trace-Id', 'Trace-Id'])
            rawName: ResponseHeaderObject(
              name: rawName,
              description: null,
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: testContext),
              context: testContext,
              examples: const [],
            ),
        };
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'file',
            model: BinaryModel(context: testContext),
            encoding: PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: headers,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final code = emitStatements(
          buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          ),
        );

        expect(
          collapseWhitespace(code),
          contains(
            collapseWhitespace(
              'fileTraceIdPartHeader.toSimple( '
              'explode: false, allowEmpty: true, literal: true, )',
            ),
          ),
        );
      });
    });
  });

  group('MapModel properties', () {
    test('generates JSON-encoded file part for required MapModel property', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.files.add(MapEntry(
                (r'metadata').replaceAll(r'\', r'\\'),
                MultipartFile.fromString(
                  jsonEncode(body.metadata),
                  contentType: DioMediaType.parse(r'application/json'),
                ),
              ));
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('generates JSON-encoded file part for optional MapModel property', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: mapModel,
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              if (body.metadata != null) {
                _$formData.files.add(MapEntry(
                  (r'metadata').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    jsonEncode(body.metadata!),
                    contentType: DioMediaType.parse(r'application/json'),
                  ),
                ));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test(
      'generates JSON-encoded file part for MapModel with default encoding',
      () {
        final mapModel = MapModel(
          valueModel: StringModel(context: testContext),
          context: testContext,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(name: 'metadata', model: mapModel),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.files.add(MapEntry(
                (r'metadata').replaceAll(r'\', r'\\'),
                MultipartFile.fromString(
                  jsonEncode(body.metadata),
                  contentType: DioMediaType.parse(r'application/json'),
                ),
              ));
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      },
    );

    test('sends a deepObject map as one part per entry', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.deepObject,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.metadata, r'metadata')) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('keeps a quote in the name of a deepObject map', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: "it's-meta",
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.deepObject,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                for (final entry in encodeAnyToDeepObjectParts(body.itsMeta, r"it's-meta")) {
                  _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('URL-encoded map dynamic values use typed form encoding', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                final _$metadataPairs = <String>[];
                for (final entry in ((body.metadata as Map)).entries) {
                  final value = entry.value;
                  if (value == null) continue;
                  if (value is Map || value is List) {
                    throw EncodingException(
                      'Standard URL encoding does not support nested values (property: '
                      r'metadata'
                      ', key: ${entry.key}). Only flat key=value pairs are allowed.',
                    );
                  }
                  _$metadataPairs.add(
                    [
                      entry.key.toString().uriEncode(
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                      encodeAnyToForm(
                        value,
                        explode: true,
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                    ].join('='),
                  );
                }
                _$formData.files.add(
                  MapEntry(
                    (r'metadata').replaceAll(r'\', r'\\'),
                    MultipartFile.fromString(
                      _$metadataPairs.join('&'),
                      contentType: DioMediaType.parse(r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('generates URL-encoded file part for optional MapModel property', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: mapModel,
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                if (body.metadata != null) {
                  final _$metadataPairs = <String>[];
                  for (final entry in ((body.metadata! as Map)).entries) {
                    final value = entry.value;
                    if (value == null) continue;
                    if (value is Map || value is List) {
                      throw EncodingException(
                        'Standard URL encoding does not support nested values (property: '
                        r'metadata'
                        ', key: ${entry.key}). Only flat key=value pairs are allowed.',
                      );
                    }
                    _$metadataPairs.add(
                      [
                        entry.key.toString().uriEncode(
                          allowEmpty: true,
                          useQueryComponent: true,
                          textEncoding: utf8,
                        ),
                        encodeAnyToForm(
                          value,
                          explode: true,
                          allowEmpty: true,
                          useQueryComponent: true,
                          textEncoding: utf8,
                        ),
                      ].join('='),
                    );
                  }
                  _$formData.files.add(
                    MapEntry(
                      (r'metadata').replaceAll(r'\', r'\\'),
                      MultipartFile.fromString(
                        _$metadataPairs.join('&'),
                        contentType: DioMediaType.parse(r'application/x-www-form-urlencoded'),
                      ),
                    ),
                  );
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('URL-encoded MapModel property with single quote in rawName escapes '
        'rawName in the EncodingException literal', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: "it's-meta",
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                final _$itsMetaPairs = <String>[];
                for (final entry in ((body.itsMeta as Map)).entries) {
                  final value = entry.value;
                  if (value == null) continue;
                  if (value is Map || value is List) {
                    throw EncodingException(
                      'Standard URL encoding does not support nested values (property: '
                      r"it's-meta"
                      ', key: ${entry.key}). Only flat key=value pairs are allowed.',
                    );
                  }
                  _$itsMetaPairs.add(
                    [
                      entry.key.toString().uriEncode(
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                      encodeAnyToForm(
                        value,
                        explode: true,
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                    ].join('='),
                  );
                }
                _$formData.files.add(
                  MapEntry(
                    (r"it's-meta").replaceAll(r'\', r'\\'),
                    MultipartFile.fromString(
                      _$itsMetaPairs.join('&'),
                      contentType: DioMediaType.parse(r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('URL-encoded MapModel property with backslash in rawName escapes '
        'rawName in the EncodingException literal', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: r'path\to',
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                final _$pathBackslashToPairs = <String>[];
                for (final entry in ((body.pathBackslashTo as Map)).entries) {
                  final value = entry.value;
                  if (value == null) continue;
                  if (value is Map || value is List) {
                    throw EncodingException(
                      'Standard URL encoding does not support nested values (property: '
                      r'path\to'
                      ', key: ${entry.key}). Only flat key=value pairs are allowed.',
                    );
                  }
                  _$pathBackslashToPairs.add(
                    [
                      entry.key.toString().uriEncode(
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                      encodeAnyToForm(
                        value,
                        explode: true,
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                    ].join('='),
                  );
                }
                _$formData.files.add(
                  MapEntry(
                    (r'path\to').replaceAll(r'\', r'\\'),
                    MultipartFile.fromString(
                      _$pathBackslashToPairs.join('&'),
                      contentType: DioMediaType.parse(r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('URL-encoded MapModel property with dollar sign in rawName escapes '
        'rawName in the EncodingException literal', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: r'$total',
          model: mapModel,
          encoding: const PartEncoding(
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
              void test() {
                final _$formData = FormData();
                final _$$totalPairs = <String>[];
                for (final entry in ((body.$total as Map)).entries) {
                  final value = entry.value;
                  if (value == null) continue;
                  if (value is Map || value is List) {
                    throw EncodingException(
                      'Standard URL encoding does not support nested values (property: '
                      r'$total'
                      ', key: ${entry.key}). Only flat key=value pairs are allowed.',
                    );
                  }
                  _$$totalPairs.add(
                    [
                      entry.key.toString().uriEncode(
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                      encodeAnyToForm(
                        value,
                        explode: true,
                        allowEmpty: true,
                        useQueryComponent: true,
                        textEncoding: utf8,
                      ),
                    ].join('='),
                  );
                }
                _$formData.files.add(
                  MapEntry(
                    (r'$total').replaceAll(r'\', r'\\'),
                    MultipartFile.fromString(
                      _$$totalPairs.join('&'),
                      contentType: DioMediaType.parse(r'application/x-www-form-urlencoded'),
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
        ),
      );
    });

    test('generates JSON-encoded file part for MapModel through alias', () {
      final mapModel = MapModel(
        valueModel: StringModel(context: testContext),
        context: testContext,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final aliasModel = AliasModel(
        name: 'MetadataAlias',
        model: mapModel,
        context: testContext,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'metadata',
          model: aliasModel,
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: null,
            explode: null,
            allowReserved: null,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.files.add(MapEntry(
                (r'metadata').replaceAll(r'\', r'\\'),
                MultipartFile.fromString(
                  jsonEncode(body.metadata),
                  contentType: DioMediaType.parse(r'application/json'),
                ),
              ));
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });
  });

  group('style-based maps and objects', () {
    test('sends an exploded form map as one part per entry', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        r'''
  final _$valueRawParts = body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded form map with commas', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        r'''
  final _$valueRawParts = body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited map with pipes', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        r'''
  final _$valueRawParts = body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded spaceDelimited map with spaces', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        r'''
  final _$valueRawParts = body.value.map((k, v) => MapEntry(k, PropertyValue.scalar(v))).toRawStyleParts(r'value', explode: false, delimiter: ' ');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('rejects an exploded pipeDelimited map', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        '''
  throw EncodingException(r'pipeDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('rejects an exploded spaceDelimited map', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        '''
  throw EncodingException(r'spaceDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends an exploded form object as one part per entry', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  final _$valueRawParts = body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded form object with commas', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  final _$valueRawParts = body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited object with pipes', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  final _$valueRawParts = body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded spaceDelimited object with spaces', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  final _$valueRawParts = body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: false, delimiter: ' ');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited oneOf object with pipes', () {
      expectPropertyCode(
        _objectOrStrings(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded spaceDelimited oneOf object with spaces', () {
      expectPropertyCode(
        _objectOrStrings(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('rejects an exploded pipeDelimited object', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        '''
  throw EncodingException(r'pipeDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('rejects an exploded spaceDelimited object', () {
      expectPropertyCode(
        ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: const [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        '''
  throw EncodingException(r'spaceDelimited encoding of objects with explode: true is not defined by the specification (property: value).');''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('rejects an exploded form map of objects', () {
      expectPropertyCode(
        _map(
          testContext,
          ClassModel(
            name: 'Address',
            isDeprecated: false,
            properties: const [],
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ),
        '''
  throw EncodingException(r'ClassModel values have no flat representation for multipart property "value"');''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends one JSON part per map of an exploded form array', () {
      expectPropertyCode(
        ListModel(
          content: _map(testContext, StringModel(context: testContext)),
          context: testContext,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  for (final item in body.value) {
    _$formData.files.add(
      MapEntry(
        (r'value').replaceAll(r'\', r'\\'),
        MultipartFile.fromString(
          jsonEncode(item),
          contentType: DioMediaType.parse(r'application/json'),
        ),
      ),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends one JSON part per map of a non-exploded form array', () {
      expectPropertyCode(
        ListModel(
          content: _map(testContext, StringModel(context: testContext)),
          context: testContext,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        r'''
  for (final item in body.value) {
    _$formData.files.add(
      MapEntry(
        (r'value').replaceAll(r'\', r'\\'),
        MultipartFile.fromString(
          jsonEncode(item),
          contentType: DioMediaType.parse(r'application/json'),
        ),
      ),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: false,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });
  });

  group('array properties', () {
    // --- Style / explode tests (text/plain contentType) ---

    test('list of strings, explode: true, style: form', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.tags) {
              _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of strings, explode: true, style: spaceDelimited', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.spaceDelimited,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.tags) {
              _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of strings, explode: false, style: form', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.fields.add(
                MapEntry(
                  (r'tags').replaceAll(r'\', r'\\'),
                  body.tags.join(','),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('list of strings, explode: false, style: spaceDelimited', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.spaceDelimited,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
                          _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), body.tags.join(' ')));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of strings, explode: false, style: pipeDelimited', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.pipeDelimited,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
                          _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), body.tags.join('|')));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('sends a deepObject list as one part per item, even with '
        'explode: false', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.deepObject,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final entry in encodeAnyToDeepObjectParts(body.tags, r'tags')) {
              _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('keeps a quote in the name of a deepObject list', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: "it's-tags",
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.deepObject,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final entry in encodeAnyToDeepObjectParts(body.itsTags, r"it's-tags")) {
                _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    // --- Enum tests ---

    test('list of string enums, explode: true', () {
      final enumModel = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'statuses',
          model: ListModel(
            content: enumModel,
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.statuses) {
                _$formData.fields.add(
                  MapEntry(
                    (r'statuses').replaceAll(r'\', r'\\'),
                    item.toJson(),
                  ),
                );
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('list of int enums, explode: false, style: form', () {
      final enumModel = EnumModel<int>(
        name: 'Code',
        values: {
          const EnumEntry(value: 1, nameOverride: null),
          const EnumEntry(value: 2, nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'codes',
          model: ListModel(
            content: enumModel,
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.fields.add(
                MapEntry(
                  (r'codes').replaceAll(r'\', r'\\'),
                  body.codes
                      .map((item) => item.toJson().toString())
                      .toList()
                      .join(','),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    // --- ContentType tests ---

    test('list of integers, text/plain, explode: true', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'scores',
          model: ListModel(
            content: IntegerModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.scores) {
              _$formData.fields.add(MapEntry((r'scores').replaceAll(r'\', r'\\'), item.toString()));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of integers, application/json, explode: true', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'scores',
          model: ListModel(
            content: IntegerModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.scores) {
              _$formData.fields.add(MapEntry((r'scores').replaceAll(r'\', r'\\'), jsonEncode(item)));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of integers, application/json, explode: false', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'scores',
          model: ListModel(
            content: IntegerModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.fields.add(
                MapEntry(
                  (r'scores').replaceAll(r'\', r'\\'),
                  body.scores
                      .map((item) => jsonEncode(item))
                      .toList()
                      .join(','),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('list of DateTimeModel, text/plain, explode: true', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'dates',
          model: ListModel(
            content: DateTimeModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.dates) {
              _$formData.fields.add(MapEntry((r'dates').replaceAll(r'\', r'\\'), item.toTimeZonedIso8601String()));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of DateTimeModel, application/json, explode: true', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'dates',
          model: ListModel(
            content: DateTimeModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.dates) {
              _$formData.fields.add(MapEntry((r'dates').replaceAll(r'\', r'\\'), jsonEncode(item.toTimeZonedIso8601String())));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    // --- Binary tests ---

    test('list of binary, explode: true', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'files',
          model: ListModel(
            content: BinaryModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.files) {
              switch (item) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), MultipartFile.fromBytes(bytes, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), await MultipartFile.fromFile(path, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of binary, explode: false (treated as exploded)', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'files',
          model: ListModel(
            content: BinaryModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: false,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.files) {
              switch (item) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), MultipartFile.fromBytes(bytes, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), await MultipartFile.fromFile(path, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    // --- Complex object tests ---

    test('list of ClassModel, explode: true', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'addresses',
          model: ListModel(
            content: innerClass,
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.addresses) {
              _$formData.files.add(MapEntry((r'addresses').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('list of ClassModel, custom contentType', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'addresses',
          model: ListModel(
            content: innerClass,
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: const PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/xml',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            for (final item in body.addresses) {
              _$formData.files.add(MapEntry((r'addresses').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/xml'))));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    // --- Nullable / optional tests ---

    test('optional list property wraps in null-check', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isRequired: false,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.tags != null) {
              for (final item in body.tags!) {
                _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('required-but-nullable list wraps in null-check', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isNullable: true,
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.tags == null) {
              throw EncodingException(r'Required multipart property "tags" is null.');
            }
            if (body.tags != null) {
              for (final item in body.tags!) {
                _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    group('content-based mode (no style fields)', () {
      test('list of strings, application/json, content-based mode', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'tags',
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.tags) {
                _$formData.files.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item), contentType: DioMediaType.parse(r'application/json'))));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test('list of integers, application/json, content-based mode', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'scores',
            model: ListModel(
              content: IntegerModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.scores) {
                _$formData.files.add(MapEntry((r'scores').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item), contentType: DioMediaType.parse(r'application/json'))));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test(
        'list of strings, no encoding at all → repeated text/plain fields',
        () {
          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'tags',
              model: ListModel(
                content: StringModel(context: testContext),
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.tags) {
                _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
            ),
          );
        },
      );

      test('list of ClassModel, content-based mode', () {
        final innerClass = ClassModel(
          name: 'Address',
          isDeprecated: false,
          properties: [],
          context: testContext,
          examples: const [],
          nameOverride: null,
          description: null,
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'addresses',
            model: ListModel(
              content: innerClass,
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.addresses) {
                _$formData.files.add(MapEntry((r'addresses').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test('list of DateTimeModel, content-based mode', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'dates',
            model: ListModel(
              content: DateTimeModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.dates) {
                _$formData.files.add(MapEntry((r'dates').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toTimeZonedIso8601String()), contentType: DioMediaType.parse(r'application/json'))));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test('optional list, content-based mode, null-wrapping applies', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'tags',
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            isRequired: false,
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
            void test() {
              final _$formData = FormData();
              if (body.tags != null) {
                for (final item in body.tags!) {
                  _$formData.files.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item), contentType: DioMediaType.parse(r'application/json'))));
                }
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
          ),
        );
      });

      test('list of strings, text/plain contentType (parser default) '
          '→ repeated text/plain fields', () {
        // In OAS 3.0/3.1 the parser computes contentType: text/plain as the
        // default for string/scalar array items. With no style fields set,
        // the default is repeated parts (one per element), not a JSON blob.

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'tags',
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                for (final item in body.tags) {
                  _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test(
        'list of integers, text/plain (parser default) → repeated form fields',
        () {
          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'scores',
              model: ListModel(
                content: IntegerModel(context: testContext),
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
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
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
              void test() {
                final _$formData = FormData();
                for (final item in body.scores) {
                  _$formData.fields.add(MapEntry((r'scores').replaceAll(r'\', r'\\'), item.toString()));
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
            ),
          );
        },
      );

      test('list of DateTimes, text/plain (parser default) → repeated ISO 8601 fields', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'dates',
            model: ListModel(
              content: DateTimeModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                for (final item in body.dates) {
                  _$formData.fields.add(MapEntry((r'dates').replaceAll(r'\', r'\\'), item.toTimeZonedIso8601String()));
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test(
        'list of enums, text/plain (parser default) → literal wire values',
        () {
          final enumModel = EnumModel<String>(
            name: 'Priority',
            isNullable: false,
            isDeprecated: false,
            values: {
              const EnumEntry(value: 'high', nameOverride: null),
              const EnumEntry(value: 'low', nameOverride: null),
            },
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'priorities',
              model: ListModel(
                content: enumModel,
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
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
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
                void test() {
                  final _$formData = FormData();
                  for (final item in body.priorities) {
                    _$formData.fields.add(
                      MapEntry(
                        (r'priorities').replaceAll(r'\', r'\\'),
                        item.toJson(),
                      ),
                    );
                  }
                  if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                    throw EncodingException(r'Multipart request body must contain at least one part.');
                  }
                  return _$formData;
                }
              '''),
            ),
          );
        },
      );

      test('optional list, no encoding → repeated fields with null guard', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'tags',
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            isRequired: false,
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                if (body.tags != null) {
                  for (final item in body.tags!) {
                    _$formData.fields.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), item));
                  }
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test(
        'list of string enums, content-based mode → repeated JSON parts',
        () {
          final enumModel = EnumModel<String>(
            name: 'Priority',
            isNullable: false,
            isDeprecated: false,
            values: {
              const EnumEntry(value: 'high', nameOverride: null),
              const EnumEntry(value: 'low', nameOverride: null),
            },
            context: testContext,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final content = multipartContentFixture(testContext, [
            multipartPartFixture(
              name: 'priorities',
              model: ListModel(
                content: enumModel,
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              encoding: const PartEncoding(
                contentType: ContentType.json,
                rawContentType: 'application/json',
                headers: null,
                style: null,
                explode: null,
                allowReserved: null,
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ]);

          final result = buildMultipartBodyStatements(
            MultipartBodyPlanner(
              backend: TransportBackend.dio,
              nameManager: _nameManager(),
              package: 'api',
            ).plan(content, bodyAccessor: 'body', isRequired: true),
          );

          final code = emitStatements(result);
          expect(
            collapseWhitespace(code),
            collapseWhitespace(
              format(r'''
            void test() {
              final _$formData = FormData();
              for (final item in body.priorities) {
                _$formData.files.add(MapEntry((r'priorities').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
            ),
          );
        },
      );

      test('list of BinaryModel, content-based mode (no style) → '
          'binary for-loop per item', () {
        // BinaryModel items bypass the content-based/style-based check and
        // always produce a for-loop, matching the plan's "one file part per
        // binary item" rule.

        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'files',
            model: ListModel(
              content: BinaryModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                for (final item in body.files) {
                  switch (item) {
                    case TonikFileBytes(:final bytes, :final fileName):
                      _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), MultipartFile.fromBytes(bytes, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
                    case TonikFilePath(:final path, :final fileName):
                      _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), await MultipartFile.fromFile(path, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
                  }
                }
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('list of ListModel items (array-of-arrays), '
          'content-based mode → EncodingException', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'matrix',
            model: ListModel(
              content: ListModel(
                content: IntegerModel(context: testContext),
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                throw EncodingException(
                  r'Arrays of arrays are not supported for multipart encoding (property: matrix).',
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('arrays-of-arrays error uses raw literal when property name '
          'has special characters', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: r'$matrix',
            model: ListModel(
              content: ListModel(
                content: IntegerModel(context: testContext),
                context: testContext,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                throw EncodingException(
                  r'Arrays of arrays are not supported for multipart encoding (property: $matrix).',
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('list with explicit unsupported contentType, '
          'content-based mode → EncodingException', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'items',
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                throw EncodingException(
                  r'Unsupported contentType "application/x-www-form-urlencoded" for array multipart property "items". Only application/json is supported for content-based array serialization.',
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });

      test('unsupported contentType error uses raw literal when property name '
          'has special characters', () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: "it's-items",
            model: ListModel(
              content: StringModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: const PartEncoding(
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              headers: null,
              style: null,
              explode: null,
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                throw EncodingException(
                  r"""Unsupported contentType "application/x-www-form-urlencoded" for array multipart property "it's-items". Only application/json is supported for content-based array serialization.""",
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      });
    });
  });

  group('buildMultipartBodyExpression', () {
    test('returns IIFE for ClassModel with string property', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'name',
          model: StringModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyExpression(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitExpressionAsMethod(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            await () async {
              final _$formData = FormData();
              _$formData.files.add(MapEntry((r'name').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.name, contentType: DioMediaType.parse(r'text/plain'))));
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }();
          }
        '''),
        ),
      );
    });
  });

  group('per-part headers', () {
    test('binary property with one required header passes headers to '
        'MultipartFile', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: {
              'X-Rate-Limit': ResponseHeaderObject(
                name: 'X-Rate-Limit',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: IntegerModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$fileHeaders = <String, List<String>>{};
            _$fileHeaders[r'X-Rate-Limit'] = [fileRateLimit.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$fileHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('binary property with optional header wraps in null check', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'X-Tag': ResponseHeaderObject(
                name: 'X-Tag',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: false,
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$fileHeaders = <String, List<String>>{};
            if (fileTag != null) {
              _$fileHeaders[r'X-Tag'] = [fileTag.toSimple(explode: false, allowEmpty: true, literal: true)];
            }
            for (final headerValue in _$fileHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('complex object with headers passes headers to MultipartFile', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'address',
          model: innerClass,
          encoding: PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$addressHeaders = <String, List<String>>{};
            _$addressHeaders[r'X-Custom'] = [addressCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$addressHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                jsonEncode(body.address.toJson()),
                contentType: DioMediaType.parse(r'application/json'),
                headers: _$addressHeaders,
              ),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('string field with headers converts to MultipartFile.fromString', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'description',
          model: StringModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            headers: {
              'X-Language': ResponseHeaderObject(
                name: 'X-Language',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$descriptionHeaders = <String, List<String>>{};
            _$descriptionHeaders[r'X-Language'] = [descriptionLanguage.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$descriptionHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'description').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(body.description, contentType: DioMediaType.parse(r'text/plain'), headers: _$descriptionHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'primitive field with headers converts to MultipartFile.fromString',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'count',
            model: IntegerModel(context: testContext),
            encoding: PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              headers: {
                'X-Source': ResponseHeaderObject(
                  name: 'X-Source',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            final _$countHeaders = <String, List<String>>{};
            _$countHeaders[r'X-Source'] = [countSource.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$countHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'count').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(body.count.toString(), contentType: DioMediaType.parse(r'text/plain'), headers: _$countHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('enum field with headers converts to MultipartFile.fromString', () {
      final enumModel = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        isDeprecated: false,
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'status',
          model: enumModel,
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$statusHeaders = <String, List<String>>{};
            _$statusHeaders[r'X-Custom'] = [statusCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$statusHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'status').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(body.status.toJson(), contentType: DioMediaType.parse(r'text/plain'), headers: _$statusHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('Content-Type header is filtered out from per-part headers', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'Content-Type': ResponseHeaderObject(
                name: 'Content-Type',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: false,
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      // No headers map since only Content-Type was present and it's filtered.
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('multiple headers on one property are all included', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'X-Rate-Limit': ResponseHeaderObject(
                name: 'X-Rate-Limit',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: IntegerModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
              'X-Tag': ResponseHeaderObject(
                name: 'X-Tag',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: false,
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$fileHeaders = <String, List<String>>{};
            _$fileHeaders[r'X-Rate-Limit'] = [fileRateLimit.toSimple(explode: false, allowEmpty: true, literal: true)];
            if (fileTag != null) {
              _$fileHeaders[r'X-Tag'] = [fileTag.toSimple(explode: false, allowEmpty: true, literal: true)];
            }
            for (final headerValue in _$fileHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('property without headers does not generate headers map', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: null,
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            switch (body.file) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'file').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('exploded string list with headers uses MultipartFile.fromString '
        'per item', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: true,
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$tagsHeaders = <String, List<String>>{};
            _$tagsHeaders[r'X-Custom'] = [tagsCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$tagsHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            for (final item in body.tags) {
              _$formData.files.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), MultipartFile.fromString(item, headers: _$tagsHeaders)));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('non-exploded string list with headers uses MultipartFile.fromString '
        'for encoded value', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.form,
            explode: false,
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              final _$tagsHeaders = <String, List<String>>{};
              _$tagsHeaders[r'X-Custom'] = [
                tagsCustom.toSimple(explode: false, allowEmpty: true, literal: true),
              ];
              for (final headerValue in _$tagsHeaders.values.expand((values) => values)) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException('Multipart header values must not contain line breaks.');
                }
              }
              _$formData.files.add(
                MapEntry(
                  (r'tags').replaceAll(r'\', r'\\'),
                  MultipartFile.fromString(
                    body.tags.join(','),
                    headers: _$tagsHeaders,
                  ),
                ),
              );
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('non-exploded space-delimited string list with headers wraps the '
        'encoded value in MultipartFile.fromString', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'tags',
          model: ListModel(
            content: StringModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: PartEncoding(
            contentType: ContentType.text,
            rawContentType: 'text/plain',
            style: EncodingStyle.spaceDelimited,
            explode: false,
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$tagsHeaders = <String, List<String>>{};
            _$tagsHeaders[r'X-Custom'] = [tagsCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$tagsHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
                          _$formData.files.add(MapEntry((r'tags').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.tags.join(' '), headers: _$tagsHeaders)));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'non-exploded pipe-delimited DateTime list with headers maps items and '
      'wraps the encoded value in MultipartFile.fromString',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'dates',
            model: ListModel(
              content: DateTimeModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              style: EncodingStyle.pipeDelimited,
              explode: false,
              headers: {
                'X-Custom': ResponseHeaderObject(
                  name: 'X-Custom',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            final _$datesHeaders = <String, List<String>>{};
            _$datesHeaders[r'X-Custom'] = [datesCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$datesHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
                          _$formData.files.add(MapEntry((r'dates').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.dates.map((item) => item.toTimeZonedIso8601String()).toList().join('|'), headers: _$datesHeaders)));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('exploded binary list with headers passes headers to '
        'MultipartFile.fromBytes', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'files',
          model: ListModel(
            content: BinaryModel(context: testContext),
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            headers: {
              'X-Checksum': ResponseHeaderObject(
                name: 'X-Checksum',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$filesHeaders = <String, List<String>>{};
            _$filesHeaders[r'X-Checksum'] = [filesChecksum.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$filesHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            for (final item in body.files) {
              switch (item) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), MultipartFile.fromBytes(bytes, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$filesHeaders)));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry((r'files').replaceAll(r'\', r'\\'), await MultipartFile.fromFile(path, filename: (fileName ?? r'files').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$filesHeaders)));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('exploded complex list with headers passes headers to '
        'MultipartFile.fromString', () {
      final innerClass = ClassModel(
        name: 'Address',
        isDeprecated: false,
        properties: [],
        context: testContext,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'addresses',
          model: ListModel(
            content: innerClass,
            context: testContext,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          encoding: PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            style: EncodingStyle.form,
            explode: true,
            headers: {
              'X-Custom': ResponseHeaderObject(
                name: 'X-Custom',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
                isRequired: true,
                isDeprecated: false,
                examples: const [],
              ),
            },
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$addressesHeaders = <String, List<String>>{};
            _$addressesHeaders[r'X-Custom'] = [addressesCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$addressesHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            for (final item in body.addresses) {
              _$formData.files.add(MapEntry((r'addresses').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'), headers: _$addressesHeaders)));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test('required header on optional property uses null assertion', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'file',
          model: BinaryModel(context: testContext),
          isRequired: false,
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'X-Rate-Limit': ResponseHeaderObject(
                name: 'X-Rate-Limit',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: IntegerModel(context: testContext),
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      // The header param is nullable because the property is optional,
      // but the header is required — so it needs ! when accessed.
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            if (body.file != null) {
              final _$fileHeaders = <String, List<String>>{};
              _$fileHeaders[r'X-Rate-Limit'] = [fileRateLimit!.toSimple(explode: false, allowEmpty: true, literal: true)];
              for (final headerValue in _$fileHeaders.values.expand((values) => values)) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException('Multipart header values must not contain line breaks.');
                }
              }
              switch (body.file!) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'file').replaceAll(r'\', r'\\'),
                    MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                  ));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'file').replaceAll(r'\', r'\\'),
                    await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                  ));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'required header on nullable required property uses null assertion',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'file',
            model: BinaryModel(context: testContext),
            isNullable: true,
            encoding: PartEncoding(
              contentType: ContentType.bytes,
              rawContentType: 'application/octet-stream',
              headers: {
                'X-Checksum': ResponseHeaderObject(
                  name: 'X-Checksum',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            if (body.file == null) {
              throw EncodingException(r'Required multipart property "file" is null.');
            }
            if (body.file != null) {
              final _$fileHeaders = <String, List<String>>{};
              _$fileHeaders[r'X-Checksum'] = [fileChecksum!.toSimple(explode: false, allowEmpty: true, literal: true)];
              for (final headerValue in _$fileHeaders.values.expand((values) => values)) {
                if (headerValue.contains('\r') || headerValue.contains('\n')) {
                  throw EncodingException('Multipart header values must not contain line breaks.');
                }
              }
              switch (body.file!) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'file').replaceAll(r'\', r'\\'),
                    MultipartFile.fromBytes(bytes, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                  ));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r'file').replaceAll(r'\', r'\\'),
                    await MultipartFile.fromFile(path, filename: (fileName ?? r'file').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$fileHeaders),
                  ));
              }
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'AnyModel field with headers converts to MultipartFile.fromString',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'data',
            model: AnyModel(context: testContext),
            encoding: PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              headers: {
                'X-Custom': ResponseHeaderObject(
                  name: 'X-Custom',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            final _$dataHeaders = <String, List<String>>{};
            _$dataHeaders[r'X-Custom'] = [dataCustom.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$dataHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'data').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(encodeAnyToText(body.data), contentType: DioMediaType.parse(r'text/plain'), headers: _$dataHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test('primitive field with json contentType and headers uses jsonEncode in '
        'MultipartFile.fromString', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'count',
          model: IntegerModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.json,
            rawContentType: 'application/json',
            headers: {
              'X-Source': ResponseHeaderObject(
                name: 'X-Source',
                context: testContext,
                description: null,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: testContext),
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
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$countHeaders = <String, List<String>>{};
            _$countHeaders[r'X-Source'] = [countSource.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$countHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'count').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(jsonEncode(body.count), contentType: DioMediaType.parse(r'application/json'), headers: _$countHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });

    test(
      'DateTimeModel field with json contentType and headers uses jsonEncode '
      'in MultipartFile.fromString',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'createdAt',
            model: DateTimeModel(context: testContext),
            encoding: PartEncoding(
              contentType: ContentType.json,
              rawContentType: 'application/json',
              headers: {
                'X-Source': ResponseHeaderObject(
                  name: 'X-Source',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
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
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
          void test() {
            final _$formData = FormData();
            final _$createdAtHeaders = <String, List<String>>{};
            _$createdAtHeaders[r'X-Source'] = [createdAtSource.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$createdAtHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            _$formData.files.add(MapEntry(
              (r'createdAt').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(jsonEncode(body.createdAt.toTimeZonedIso8601String()), contentType: DioMediaType.parse(r'application/json'), headers: _$createdAtHeaders),
            ));
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
          ),
        );
      },
    );

    test(
      'non-exploded DateTime list with headers sends one mapped encoded part',
      () {
        final content = multipartContentFixture(testContext, [
          multipartPartFixture(
            name: 'dates',
            model: ListModel(
              content: DateTimeModel(context: testContext),
              context: testContext,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            encoding: PartEncoding(
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              style: EncodingStyle.form,
              explode: false,
              headers: {
                'X-Custom': ResponseHeaderObject(
                  name: 'X-Custom',
                  context: testContext,
                  description: null,
                  serialization: const ResponseHeaderStyle(
                    encoding: ResponseHeaderEncoding.simple,
                    explode: false,
                  ),
                  model: StringModel(context: testContext),
                  isRequired: true,
                  isDeprecated: false,
                  examples: const [],
                ),
              },
              allowReserved: null,
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          ),
        ]);

        final result = buildMultipartBodyStatements(
          MultipartBodyPlanner(
            backend: TransportBackend.dio,
            nameManager: _nameManager(),
            package: 'api',
          ).plan(content, bodyAccessor: 'body', isRequired: true),
        );

        final code = emitStatements(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format(r'''
              void test() {
                final _$formData = FormData();
                final _$datesHeaders = <String, List<String>>{};
                _$datesHeaders[r'X-Custom'] = [
                  datesCustom.toSimple(explode: false, allowEmpty: true, literal: true),
                ];
                for (final headerValue in _$datesHeaders.values.expand((values) => values)) {
                  if (headerValue.contains('\r') || headerValue.contains('\n')) {
                    throw EncodingException('Multipart header values must not contain line breaks.');
                  }
                }
                _$formData.files.add(
                  MapEntry(
                    (r'dates').replaceAll(r'\', r'\\'),
                    MultipartFile.fromString(
                      body.dates
                          .map((item) => item.toTimeZonedIso8601String())
                          .toList()
                          .join(','),
                      headers: _$datesHeaders,
                    ),
                  ),
                );
                if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                  throw EncodingException(r'Multipart request body must contain at least one part.');
                }
                return _$formData;
              }
            '''),
          ),
        );
      },
    );

    test('resolves ResponseHeaderAlias to underlying header object', () {
      // Create a header alias that wraps a real header object.
      final underlyingHeader = ResponseHeaderObject(
        name: 'X-Trace-Id',
        context: testContext,
        description: 'Trace identifier',
        serialization: const ResponseHeaderStyle(
          encoding: ResponseHeaderEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: testContext),
        isRequired: true,
        isDeprecated: false,
        examples: const [],
      );

      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'document',
          model: BinaryModel(context: testContext),
          encoding: PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            headers: {
              'X-Trace-Id': ResponseHeaderAlias(
                name: 'X-Trace-Id',
                context: testContext,
                header: underlyingHeader,
                description: null,
              ),
            },
            style: null,
            explode: null,
            allowReserved: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      // Alias should resolve transparently — same output as direct header.
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
          void test() {
            final _$formData = FormData();
            final _$documentHeaders = <String, List<String>>{};
            _$documentHeaders[r'X-Trace-Id'] = [documentTraceId.toSimple(explode: false, allowEmpty: true, literal: true)];
            for (final headerValue in _$documentHeaders.values.expand((values) => values)) {
              if (headerValue.contains('\r') || headerValue.contains('\n')) {
                throw EncodingException('Multipart header values must not contain line breaks.');
              }
            }
            switch (body.document) {
              case TonikFileBytes(:final bytes, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'document').replaceAll(r'\', r'\\'),
                  MultipartFile.fromBytes(bytes, filename: (fileName ?? r'document').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$documentHeaders),
                ));
              case TonikFilePath(:final path, :final fileName):
                _$formData.files.add(MapEntry(
                  (r'document').replaceAll(r'\', r'\\'),
                  await MultipartFile.fromFile(path, filename: (fileName ?? r'document').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'), headers: _$documentHeaders),
                ));
            }
            if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
              throw EncodingException(r'Multipart request body must contain at least one part.');
            }
            return _$formData;
          }
        '''),
        ),
      );
    });
  });

  group('special characters in multipart field names and content types', () {
    test('generates valid code when rawContentType contains single quote', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: 'name',
          model: StringModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.text,
            rawContentType: "text/it's-plain",
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              _$formData.files.add(MapEntry((r'name').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.name, contentType: DioMediaType.parse(r"text/it's-plain"))));
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });

    test('generates valid code when field name contains single quote', () {
      final content = multipartContentFixture(testContext, [
        multipartPartFixture(
          name: "it's-field",
          model: BinaryModel(context: testContext),
          encoding: const PartEncoding(
            contentType: ContentType.bytes,
            rawContentType: 'application/octet-stream',
            style: EncodingStyle.form,
            explode: true,
            allowReserved: false,
            headers: null,
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          ),
        ),
      ]);

      final result = buildMultipartBodyStatements(
        MultipartBodyPlanner(
          backend: TransportBackend.dio,
          nameManager: _nameManager(),
          package: 'api',
        ).plan(content, bodyAccessor: 'body', isRequired: true),
      );

      final code = emitStatements(result);
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          format(r'''
            void test() {
              final _$formData = FormData();
              switch (body.itsField) {
                case TonikFileBytes(:final bytes, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r"it's-field").replaceAll(r'\', r'\\'),
                    MultipartFile.fromBytes(bytes, filename: (fileName ?? r"it's-field").replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
                case TonikFilePath(:final path, :final fileName):
                  _$formData.files.add(MapEntry(
                    (r"it's-field").replaceAll(r'\', r'\\'),
                    await MultipartFile.fromFile(path, filename: (fileName ?? r"it's-field").replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream')),
                  ));
              }
              if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
                throw EncodingException(r'Multipart request body must contain at least one part.');
              }
              return _$formData;
            }
          '''),
        ),
      );
    });
  });
  group('JSON and text values', () {
    test('sends an application/json string with quotes', () {
      expectPropertyCode(
        StringModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.value), contentType: DioMediaType.parse(r'application/json'))));''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'application/json',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends an application/json URI as a JSON string', () {
      expectPropertyCode(
        UriModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.value.toString()), contentType: DioMediaType.parse(r'application/json'))));''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'application/json',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends a text/plain untyped value as text', () {
      expectPropertyCode(
        AnyModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(encodeAnyToText(body.value), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of a text/plain untyped array as text', () {
      expectPropertyCode(
        _list(testContext, AnyModel(context: testContext)),
        r'''
  for (final item in body.value) { _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), encodeAnyToText(item))); }''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of an exploded form untyped array as text', () {
      expectPropertyCode(
        _list(testContext, AnyModel(context: testContext)),
        r'''
  for (final item in body.value) { _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), encodeAnyToText(item))); }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded form untyped array with commas', () {
      expectPropertyCode(
        _list(testContext, AnyModel(context: testContext)),
        r'''
  _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeAnyToText(item)).toList().join(',')));''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });
  });

  group('unions', () {
    test('sends a text/plain oneOf as plain text', () {
      expectPropertyCode(
        _oneOfText(testContext),
        r'''
  _$formData.files.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(encodeParameterValueToText(body.value.toParameterValue(), context: r'value'), contentType: DioMediaType.parse(r'text/plain'))),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends a text/plain anyOf as plain text', () {
      expectPropertyCode(
        _anyOfText(testContext),
        r'''
  _$formData.files.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(encodeParameterValueToText(body.value.toParameterValue(), context: r'value'), contentType: DioMediaType.parse(r'text/plain'))),
  );''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of a text/plain oneOf array as plain text', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), encodeParameterValueToText(item.toParameterValue(), context: r'value')),
    );
  }''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of a text/plain anyOf array as plain text', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), encodeParameterValueToText(item.toParameterValue(), context: r'value')),
    );
  }''',
        encoding: const PartEncoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of an application/json oneOf array as JSON', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.files.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))),
    );
  }''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'application/json',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of an application/json anyOf array as JSON', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.files.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))),
    );
  }''',
        encoding: const PartEncoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
          style: null,
          explode: null,
          allowReserved: null,
          headers: null,
          wireContentType: 'application/json',
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of an exploded form oneOf as text', () {
      expectPropertyCode(
        _oneOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded form oneOf as text', () {
      expectPropertyCode(
        _oneOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded pipeDelimited oneOf as text', () {
      expectPropertyCode(
        _oneOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded spaceDelimited oneOf as text', () {
      expectPropertyCode(
        _oneOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of an exploded form anyOf as text', () {
      expectPropertyCode(
        _anyOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded form anyOf as text', () {
      expectPropertyCode(
        _anyOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded pipeDelimited anyOf as text', () {
      expectPropertyCode(
        _anyOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends the value of a non-exploded spaceDelimited anyOf as text', () {
      expectPropertyCode(
        _anyOfText(testContext),
        r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: false, delimiter: ' ');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(
      MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of an exploded form oneOf array as text', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), encodeParameterValueToText(item.toParameterValue(), context: r'value')),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded form oneOf array with commas', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(',')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited oneOf array with pipes', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join('|')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded spaceDelimited oneOf array with spaces', () {
      expectPropertyCode(
        _list(testContext, _oneOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(' ')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('sends each item of an exploded form anyOf array as text', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(
      MapEntry((r'value').replaceAll(r'\', r'\\'), encodeParameterValueToText(item.toParameterValue(), context: r'value')),
    );
  }''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: true,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded form anyOf array with commas', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(',')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.form,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded pipeDelimited anyOf array with pipes', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join('|')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.pipeDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });

    test('joins a non-exploded spaceDelimited anyOf array with spaces', () {
      expectPropertyCode(
        _list(testContext, _anyOfText(testContext)),
        r'''
  _$formData.fields.add(
    MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => encodeParameterValueToText(item.toParameterValue(), context: r'value')).toList().join(' ')),
  );''',
        encoding: const PartEncoding(
          contentType: null,
          rawContentType: null,
          style: EncodingStyle.spaceDelimited,
          explode: false,
          allowReserved: null,
          headers: null,
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        ),
      );
    });
  });

  group('scalars, objects and maps with every encoding', () {
    test('sends a deepObject integer as one text part under its own name', () {
      expectPropertyCode(
        IntegerModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.value.toString(), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });

    test('sends a non-exploded form untyped value as JSON', () {
      expectPropertyCode(
        AnyModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(encodeAnyToJson(body.value)), contentType: DioMediaType.parse(r'application/json'))));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends a deepObject file as one file part', () {
      expectPropertyCode(BinaryModel(context: testContext), r'''
  switch (body.value) {
    case TonikFileBytes(:final bytes, :final fileName):
      _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromBytes(bytes, filename: (fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
    case TonikFilePath(:final path, :final fileName):
      _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), await MultipartFile.fromFile(path, filename: (fileName ?? r'value').replaceAll(r'\', r'\\'), contentType: DioMediaType.parse(r'application/octet-stream'))));
  }''', encoding: _encoding(style: EncodingStyle.deepObject, explode: true));
    });

    test('sends an integer with a binary content type as plain text', () {
      expectPropertyCode(
        IntegerModel(context: testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(body.value.toString(), contentType: DioMediaType.parse(r'application/octet-stream'))));''',
        encoding: _encoding(
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      );
    });

    test('sends a text/plain object as JSON', () {
      expectPropertyCode(
        _testClassModel(testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.value.toJson()), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a text/plain map as JSON', () {
      expectPropertyCode(
        _map(testContext, StringModel(context: testContext)),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.value), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends an exploded form allOf object as one part per property', () {
      expectPropertyCode(_allOfObject(testContext), r'''
  final _$valueRawParts = body.value.parameterProperties(allowEmpty: true).toRawStyleParts(r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)));
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('sends a text/plain allOf object as JSON', () {
      expectPropertyCode(
        _allOfObject(testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(body.value.toJson()), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends a text/plain allOf string as plain text', () {
      expectPropertyCode(
        _allOfText(testContext),
        r'''
  _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(encodeParameterValueToText(body.value.toParameterValue(), context: r'value'), contentType: DioMediaType.parse(r'text/plain'))));''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends an exploded form allOf string as text', () {
      expectPropertyCode(_allOfText(testContext), r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true);
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)));
  }''', encoding: _encoding(style: EncodingStyle.form, explode: true));
    });

    test('checks at runtime whether an exploded pipeDelimited oneOf is an '
        'object', () {
      expectPropertyCode(_objectOrStrings(testContext), r'''
  final _$valueRawParts = encodeParameterValueToParts(body.value.toParameterValue(), r'value', explode: true, delimiter: '|');
  for (final _$part in _$valueRawParts) {
    _$formData.files.add(MapEntry((_$part.name).replaceAll(r'\', r'\\'), MultipartFile.fromString(_$part.value)));
  }''', encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true));
    });
  });

  group('arrays and tuples with every encoding', () {
    test('sends one part per item of an exploded pipeDelimited array', () {
      expectPropertyCode(
        _list(testContext, StringModel(context: testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), item));
  }''',
        encoding: _encoding(style: EncodingStyle.pipeDelimited, explode: true),
      );
    });

    test('joins the null items of an integer array as empty text', () {
      expectPropertyCode(
        _list(
          testContext,
          IntegerModel(context: testContext),
          isContentNullable: true,
        ),
        r'''
  _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), body.value.map((item) => item == null ? '' : item.toString()).toList().join(',')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends one JSON part per object of a non-exploded form array', () {
      expectPropertyCode(_list(testContext, _testClassModel(testContext)), r'''
  for (final item in body.value) {
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'application/json'))));
  }''', encoding: _encoding(style: EncodingStyle.form, explode: false));
    });

    test('sends each object of a text/plain array as JSON', () {
      expectPropertyCode(
        _list(testContext, _testClassModel(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(item.toJson()), contentType: DioMediaType.parse(r'text/plain'))));
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('sends each untyped item of a JSON array as JSON', () {
      expectPropertyCode(
        _list(testContext, AnyModel(context: testContext)),
        r'''
  for (final item in body.value) {
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(encodeAnyToJson(item)), contentType: DioMediaType.parse(r'application/json'))));
  }''',
      );
    });

    test('sends each item of a text/plain allOf string array as text', () {
      expectPropertyCode(
        _list(testContext, _allOfText(testContext)),
        r'''
  for (final item in body.value) {
    _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), encodeParameterValueToText(item.toParameterValue(), context: r'value')));
  }''',
        encoding: _encoding(
          contentType: ContentType.text,
          rawContentType: 'text/plain',
        ),
      );
    });

    test('joins a non-exploded form tuple with commas', () {
      expectPropertyCode(
        _tuple(testContext, [
          IntegerModel(context: testContext),
          StringModel(context: testContext),
        ]),
        r'''
  _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), switch (body.value) { (final e0, final e1) => [e0.toString(), e1] }.join(',')));''',
        encoding: _encoding(style: EncodingStyle.form, explode: false),
      );
    });

    test('sends every position of an exploded form tuple as text', () {
      expectPropertyCode(
        _tuple(testContext, [
          IntegerModel(context: testContext),
          StringModel(context: testContext),
        ]),
        r'''
  for (final item in switch (body.value) { (final e0, final e1) => [e0.toString(), e1] }) {
    _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), item));
  }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends the object of an exploded form tuple as JSON', () {
      expectPropertyCode(
        _tuple(testContext, [
          IntegerModel(context: testContext),
          _testClassModel(testContext),
        ]),
        r'''
  {
    final (e0, e1) = body.value;
    _$formData.fields.add(MapEntry((r'value').replaceAll(r'\', r'\\'), e0.toString()));
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(e1.toJson()), contentType: DioMediaType.parse(r'application/json'))));
  }''',
        encoding: _encoding(style: EncodingStyle.form, explode: true),
      );
    });

    test('sends every position of a JSON tuple as JSON', () {
      expectPropertyCode(
        _tuple(testContext, [
          IntegerModel(context: testContext),
          StringModel(context: testContext),
        ]),
        r'''
  {
    final (e0, e1) = body.value;
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(e0), contentType: DioMediaType.parse(r'application/json'))));
    _$formData.files.add(MapEntry((r'value').replaceAll(r'\', r'\\'), MultipartFile.fromString(jsonEncode(e1), contentType: DioMediaType.parse(r'application/json'))));
  }''',
        encoding: _encoding(
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      );
    });

    test('sends the nested parts of a deepObject tuple', () {
      expectPropertyCode(
        _tuple(testContext, [IntegerModel(context: testContext)]),
        r'''
  for (final entry in encodeAnyToDeepObjectParts(switch (body.value) { (final e0,) => [e0] }, r'value')) {
    _$formData.fields.add(MapEntry((entry.name).replaceAll(r'\', r'\\'), entry.value));
  }''',
        encoding: _encoding(style: EncodingStyle.deepObject, explode: true),
      );
    });
  });
}

PartEncoding _encoding({
  ContentType? contentType,
  String? rawContentType,
  EncodingStyle? style,
  bool? explode,
}) => PartEncoding(
  contentType: contentType,
  rawContentType: rawContentType,
  wireContentType: rawContentType,
  textEncoding: TextEncoding.utf8,
  headers: null,
  style: style,
  explode: explode,
  allowReserved: null,
);

AllOfModel _allOfObject(Context context) => AllOfModel(
  name: 'Owner',
  models: [_testClassModel(context), _testClassModel(context)],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  additionalPropertiesPolicy: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

AllOfModel _allOfText(Context context) => AllOfModel(
  name: 'Code',
  models: [
    StringModel(context: context),
    StringModel(context: context),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  additionalPropertiesPolicy: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

TupleModel _tuple(Context context, List<Model> positions) => TupleModel(
  name: null,
  elements: [
    for (final model in positions)
      TupleElement(model: model, isNullable: false, isRequired: true),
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

ClassModel _testClassModel(Context context) => ClassModel(
  name: 'NestedValue',
  properties: const [],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  patternProperties: const [],
  additionalPropertiesPolicy: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

EnumModel<String> _testStringEnum(Context context) => EnumModel(
  name: 'TextValue',
  values: {const EnumEntry(value: 'value', nameOverride: null)},
  isNullable: false,
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  defaultValue: null,
  fallbackValue: null,
  isReadOnly: false,
  isWriteOnly: false,
);

OneOfModel _oneOfText(Context context) => OneOfModel(
  name: 'Reference',
  models: [
    (discriminatorValue: null, model: StringModel(context: context)),
    (discriminatorValue: null, model: IntegerModel(context: context)),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

AnyOfModel _anyOfText(Context context) => AnyOfModel(
  name: 'Label',
  models: [
    (discriminatorValue: null, model: StringModel(context: context)),
    (discriminatorValue: null, model: IntegerModel(context: context)),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

OneOfModel _objectOrStrings(Context context) => OneOfModel(
  name: 'OwnerOrNames',
  models: [
    (discriminatorValue: null, model: _testClassModel(context)),
    (
      discriminatorValue: null,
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
    ),
  ],
  context: context,
  isDeprecated: false,
  examples: const [],
  nameOverride: null,
  description: null,
  discriminator: null,
  isNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
  defaultValue: null,
);

ListModel _list(
  Context context,
  Model content, {
  bool isContentNullable = false,
}) => ListModel(
  content: content,
  context: context,
  examples: const [],
  name: null,
  nameOverride: null,
  isNullable: false,
  isContentNullable: isContentNullable,
  isReadOnly: false,
  isWriteOnly: false,
);

MapModel _map(Context context, Model valueModel) => MapModel(
  valueModel: valueModel,
  context: context,
  examples: const [],
  name: null,
  nameOverride: null,
  isNullable: false,
  isValueNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

NameManager _nameManager() => NameManager(
  generator: NameGenerator(),
  stableModelSorter: StableModelSorter(),
);
