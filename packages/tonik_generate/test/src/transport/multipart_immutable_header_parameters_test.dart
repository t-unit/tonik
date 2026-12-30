import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_data_generator.dart';
import 'package:tonik_generate/src/transport/http/http_body_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_generator.dart';

import 'multipart_test_support.dart';

void main() {
  late Context context;
  late NameManager nameManager;

  const simple = ResponseHeaderStyle(
    encoding: ResponseHeaderEncoding.simple,
    explode: false,
  );

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  ListModel tagList() => ListModel(
    content: StringModel(context: context),
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  MapModel countMap() => MapModel(
    valueModel: IntegerModel(context: context),
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  Operation operationWithPartHeader(
    Model model, {
    ResponseHeaderSerialization serialization = simple,
    bool isRequired = true,
  }) => Operation(
    operationId: 'upload',
    context: context,
    summary: null,
    description: null,
    tags: const {},
    isDeprecated: false,
    path: '/upload',
    method: HttpMethod.post,
    headers: const {},
    queryParameters: const {},
    pathParameters: const {},
    cookieParameters: const {},
    responses: const {},
    securitySchemes: const {},
    servers: const [],
    nameOverride: null,
    requestBody: RequestBodyObject(
      name: null,
      context: context,
      description: null,
      isRequired: true,
      content: {
        multipartContentFixture(context, [
          multipartPartFixture(
            name: 'label',
            model: StringModel(context: context),
            encoding: PartEncoding(
              contentType: null,
              rawContentType: null,
              headers: {
                'X-Value': ResponseHeaderObject(
                  name: null,
                  context: context,
                  description: null,
                  serialization: serialization,
                  model: model,
                  isRequired: isRequired,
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
        ]),
      },
    ),
  );

  String render(Method method) {
    final library = Library(
      (b) => b.body.add(
        Class(
          (b) => b
            ..name = 'Temp'
            ..methods.add(method),
        ),
      ),
    );
    return collapseWhitespace(
      format(library.accept(DartEmitter(useNullSafetySyntax: true)).toString()),
    );
  }

  String expected(String method) =>
      collapseWhitespace(format('class Temp { $method }'));

  Method dioMethod(Operation operation) => DioDataGenerator(
    nameManager: nameManager,
    package: 'api',
    useImmutableCollections: true,
  ).generateDataMethod(operation);

  Method httpMethod(Operation operation) => HttpBodyGenerator(
    nameManager: nameManager,
    package: 'api',
    useImmutableCollections: true,
  ).generateBodyMethod(operation);

  group('dio part header', () {
    test('unlocks an immutable list', () {
      final method = dioMethod(operationWithPartHeader(tagList()));

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          required IList<String> labelValue,
        }) async {
          final _$formData = FormData();
          final _$labelHeaders = <String, List<String>>{};
          _$labelHeaders[r'X-Value'] = [
            labelValue.unlock.toSimple(explode: false, allowEmpty: true, literal: true),
          ];
          for (final headerValue in _$labelHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$formData.files.add(
            MapEntry(
              (r'label').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                body.label,
                contentType: DioMediaType.parse(r'text/plain'),
                headers: _$labelHeaders,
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
      ''';

      expect(render(method), expected(expectedMethod));
    });

    test('unlocks an optional immutable list', () {
      final method = dioMethod(
        operationWithPartHeader(tagList(), isRequired: false),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          IList<String>? labelValue,
        }) async {
          final _$formData = FormData();
          final _$labelHeaders = <String, List<String>>{};
          if (labelValue != null) {
            _$labelHeaders[r'X-Value'] = [
              labelValue.unlock.toSimple(explode: false, allowEmpty: true, literal: true),
            ];
          }
          for (final headerValue in _$labelHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$formData.files.add(
            MapEntry(
              (r'label').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                body.label,
                contentType: DioMediaType.parse(r'text/plain'),
                headers: _$labelHeaders,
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
      ''';

      expect(render(method), expected(expectedMethod));
    });

    test('unlocks an immutable map', () {
      final method = dioMethod(operationWithPartHeader(countMap()));

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          required IMap<String, int> labelValue,
        }) async {
          final _$formData = FormData();
          final _$labelHeaders = <String, List<String>>{};
          _$labelHeaders[r'X-Value'] = [
            labelValue.unlock
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString())))
                .toSimple(explode: false, allowEmpty: true, literal: true),
          ];
          for (final headerValue in _$labelHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$formData.files.add(
            MapEntry(
              (r'label').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                body.label,
                contentType: DioMediaType.parse(r'text/plain'),
                headers: _$labelHeaders,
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
      ''';

      expect(render(method), expected(expectedMethod));
    });

    test('unlocks an immutable list with form content', () {
      final method = dioMethod(
        operationWithPartHeader(
          tagList(),
          serialization: const ContentSerialization(
            contentType: ContentType.form,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          required IList<String> labelValue,
        }) async {
          final _$formData = FormData();
          final _$labelHeaders = <String, List<String>>{};
          _$labelHeaders[r'X-Value'] = [
            labelValue.unlock
                .toForm(
                  '',
                  explode: true,
                  allowEmpty: true,
                  useQueryComponent: true,
                  textEncoding: utf8,
                )
                .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                .join('&'),
          ];
          for (final headerValue in _$labelHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$formData.files.add(
            MapEntry(
              (r'label').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                body.label,
                contentType: DioMediaType.parse(r'text/plain'),
                headers: _$labelHeaders,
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
      ''';

      expect(render(method), expected(expectedMethod));
    });

    test('unlocks an immutable list with JSON content', () {
      final method = dioMethod(
        operationWithPartHeader(
          tagList(),
          serialization: const ContentSerialization(
            contentType: ContentType.json,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          required IList<String> labelValue,
        }) async {
          final _$formData = FormData();
          final _$labelHeaders = <String, List<String>>{};
          _$labelHeaders[r'X-Value'] = [encodeJsonHeaderValue(labelValue.unlock)];
          for (final headerValue in _$labelHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$formData.files.add(
            MapEntry(
              (r'label').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                body.label,
                contentType: DioMediaType.parse(r'text/plain'),
                headers: _$labelHeaders,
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
      ''';

      expect(render(method), expected(expectedMethod));
    });
  });

  group('http part header', () {
    test('unlocks an immutable list', () {
      final method = httpMethod(operationWithPartHeader(tagList()));

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          required IList<String> labelValue,
        }) async {
          final _$multipartParts = <TonikMultipartPart>[];
          final _$labelHeaders = <String, String>{};
          _$labelHeaders[r'X-Value'] = labelValue.unlock.toSimple(
            explode: false,
            allowEmpty: true,
            literal: true,
          );
          for (final headerValue in _$labelHeaders.values) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          _$multipartParts.add(
            TonikMultipartPart(
              name: r'label',
              bytes: utf8.encode(body.label),
              contentType: r'text/plain',
              headers: _$labelHeaders,
            ),
          );
          if (_$multipartParts.isEmpty) {
            throw EncodingException(
              r'Multipart request body must contain at least one part.',
            );
          }
          return TonikMultipartBody(_$multipartParts);
        }
      ''';

      expect(render(method), expected(expectedMethod));
    });
  });

  test('declares immutable part header parameters on the operation', () {
    final parameters = generateParameters(
      operation: operationWithPartHeader(tagList(), isRequired: false),
      nameManager: nameManager,
      package: 'api',
      useImmutableCollections: true,
    );

    final header = parameters.singleWhere((p) => p.name == 'labelValue');
    expect(
      header.type?.accept(DartEmitter(useNullSafetySyntax: true)).toString(),
      'IList<String>?',
    );
  });
}
