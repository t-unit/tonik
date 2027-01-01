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
  late NameManager nameManager;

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

  MapModel stringMap() => MapModel(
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

  ClassModel addressModel() => ClassModel(
    name: 'Address',
    isDeprecated: false,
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

  Operation operationWithPart({
    required String partName,
    required Model model,
    required String headerName,
    ContentType? contentType,
    String? rawContentType,
    EncodingStyle? style,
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
            name: partName,
            model: model,
            encoding: PartEncoding(
              contentType: contentType,
              rawContentType: rawContentType,
              headers: {
                headerName: ResponseHeaderObject(
                  name: null,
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
              style: style,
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
  ).generateDataMethod(operation);

  Method httpMethod(Operation operation) => HttpBodyGenerator(
    nameManager: nameManager,
    package: 'api',
  ).generateBodyMethod(operation);

  group('dio', () {
    test('form-encodes a map part with an X-Parts header', () {
      final method = dioMethod(
        operationWithPart(
          partName: 'metadata',
          model: stringMap(),
          headerName: 'X-Parts',
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          int? metadataParts,
        }) async {
          final _$formData = FormData();
          final _$metadataHeaders = <String, List<String>>{};
          if (metadataParts != null) {
            _$metadataHeaders[r'X-Parts'] = [
              metadataParts.toSimple(explode: false, allowEmpty: true, literal: true),
            ];
          }
          for (final headerValue in _$metadataHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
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
                contentType: DioMediaType.parse(
                  r'application/x-www-form-urlencoded',
                ),
                headers: _$metadataHeaders,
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

    test('form-encodes an object part with an X-Entries header', () {
      final method = dioMethod(
        operationWithPart(
          partName: 'address',
          model: addressModel(),
          headerName: 'X-Entries',
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          int? addressEntries,
        }) async {
          final _$formData = FormData();
          final _$addressHeaders = <String, List<String>>{};
          if (addressEntries != null) {
            _$addressHeaders[r'X-Entries'] = [
              addressEntries.toSimple(explode: false, allowEmpty: true, literal: true),
            ];
          }
          for (final headerValue in _$addressHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          final _$addressEntries = body.address.toForm(
            r'address',
            explode: true,
            allowEmpty: true,
            useQueryComponent: true,
            textEncoding: utf8,
          );
          _$formData.files.add(
            MapEntry(
              (r'address').replaceAll(r'\', r'\\'),
              MultipartFile.fromString(
                _$addressEntries.map((e) => '${e.name}=${e.value}').join('&'),
                contentType: DioMediaType.parse(
                  r'application/x-www-form-urlencoded',
                ),
                headers: _$addressHeaders,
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

    test('sends a form-style object part with an X-Raw-Parts header', () {
      final method = dioMethod(
        operationWithPart(
          partName: 'address',
          model: addressModel(),
          headerName: 'X-Raw-Parts',
          style: EncodingStyle.form,
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          int? addressRawParts,
        }) async {
          final _$formData = FormData();
          final _$addressHeaders = <String, List<String>>{};
          if (addressRawParts != null) {
            _$addressHeaders[r'X-Raw-Parts'] = [
              addressRawParts.toSimple(explode: false, allowEmpty: true, literal: true),
            ];
          }
          for (final headerValue in _$addressHeaders.values.expand(
            (values) => values,
          )) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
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

  group('http', () {
    test('form-encodes a map part named multipart with an X-Parts header', () {
      final method = httpMethod(
        operationWithPart(
          partName: 'multipart',
          model: stringMap(),
          headerName: 'X-Parts',
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );

      const expectedMethod = r'''
        Future<Object?> _data({
          required MultipartBody body,
          int? multipartParts,
        }) async {
          final _$multipartParts = <TonikMultipartPart>[];
          final _$multipartHeaders = <String, String>{};
          if (multipartParts != null) {
            _$multipartHeaders[r'X-Parts'] = multipartParts.toSimple(
              explode: false,
              allowEmpty: true,
              literal: true,
            );
          }
          for (final headerValue in _$multipartHeaders.values) {
            if (headerValue.contains('\r') || headerValue.contains('\n')) {
              throw EncodingException(
                'Multipart header values must not contain line breaks.',
              );
            }
          }
          final _$multipartPairs = <String>[];
          for (final entry in ((body.multipart as Map)).entries) {
            final value = entry.value;
            if (value == null) continue;
            if (value is Map || value is List) {
              throw EncodingException(
                'Standard URL encoding does not support nested values (property: '
                r'multipart'
                ', key: ${entry.key}). Only flat key=value pairs are allowed.',
              );
            }
            _$multipartPairs.add(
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
          _$multipartParts.add(
            TonikMultipartPart(
              name: r'multipart',
              bytes: utf8.encode(_$multipartPairs.join('&')),
              contentType: r'application/x-www-form-urlencoded',
              headers: _$multipartHeaders,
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
}
