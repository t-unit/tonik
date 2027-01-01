import 'dart:convert';

import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio/dio_data_generator.dart';
import 'package:tonik_generate/src/transport/http/http_body_generator.dart';
import 'package:tonik_util/tonik_util.dart';

import '../multipart_test_support.dart';

void main() {
  late HttpBodyGenerator generator;
  late Context context;
  late DartEmitter emitter;
  late String Function(String, {Object? uri}) format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
    format = DartFormatter(languageVersion: DartFormatter.latestLanguageVersion)
        .format;
    generator = HttpBodyGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'test_package',
    );
  });

  test('emits no synthetic payload when the request body is absent', () {
    final method = generator.generateBodyMethod(_operation(context));

    const expected = '''
Object? _data() {
  return null;
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('unlocks an inline immutable JSON map on both transports', () {
    final operation = _operation(
      context,
      requestBody: _body(
        context,
        model: MapModel(
          context: context,
          examples: const [],
          valueModel: StringModel(context: context),
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        contentType: ContentType.json,
        rawContentType: 'application/json',
      ),
    );
    final http = HttpBodyGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateDataMethod(operation);
    expect(
      format(http.accept(emitter).toString()),
      format('''
Object? _data({required IMap<String, String> body}) {
  return utf8.encode(jsonEncode(body.unlock));
}
'''),
    );
    expect(
      format(dio.accept(emitter).toString()),
      format('''
Object? _data({required IMap<String, String> body}) {
  return jsonEncode(body.unlock);
}
'''),
    );
  });

  test('null-checks required nullable immutable list bodies', () {
    final operation = _operation(
      context,
      requestBody: _body(
        context,
        model: ListModel(
          context: context,
          examples: const [],
          isNullable: true,
          content: IntegerModel(context: context),
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        contentType: ContentType.json,
        rawContentType: 'application/json',
      ),
    );
    final http = HttpBodyGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateDataMethod(operation);
    expect(
      format(http.accept(emitter).toString()),
      format('''
Object? _data({required IList<int>? body}) {
  return utf8.encode(jsonEncode(body?.unlock));
}
'''),
    );
    expect(
      format(dio.accept(emitter).toString()),
      format('''
Object? _data({required IList<int>? body}) {
  return jsonEncode(body?.unlock);
}
'''),
    );
  });

  test('null-checks nullable immutable lists in JSON variants', () {
    final operation = _operation(
      context,
      requestBody: RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: ListModel(
              context: context,
              examples: const [],
              isNullable: true,
              content: IntegerModel(context: context),
              name: null,
              nameOverride: null,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
    );
    final http = HttpBodyGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
      useImmutableCollections: true,
    ).generateDataMethod(operation);
    expect(
      format(http.accept(emitter).toString()),
      format('''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadJson value => utf8.encode(jsonEncode(value.value?.unlock)),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
'''),
    );
    expect(
      format(dio.accept(emitter).toString()),
      format('''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadJson value => jsonEncode(value.value?.unlock),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
'''),
    );
  });

  test('selects the variants of an aliased request body', () {
    final operation = _operation(
      context,
      requestBody: RequestBodyAlias(
        name: 'NewPet',
        context: context,
        description: null,
        requestBody: RequestBodyObject(
          name: 'Pet',
          context: context,
          description: null,
          isRequired: true,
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
      ),
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);
    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(
        format('''
Object? _data({required Pet body}) {
  return switch (body) {
    final PetJson value => utf8.encode(jsonEncode(value.value)),
    final PetPlain value => utf8.encode(value.value),
  };
}
'''),
      ),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(
        format('''
Object? _data({required Pet body}) {
  return switch (body) {
    final PetJson value => jsonEncode(value.value),
    final PetPlain value => utf8.encode(value.value),
  };
}
'''),
      ),
    );
  });

  test('JSON encodes a scalar exactly once before UTF-8 encoding', () {
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: StringModel(context: context),
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      ),
    );

    const expected = '''
Object? _data({required String body}) {
  return utf8.encode(jsonEncode(body));
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('JSON encodes a nested order object exactly once', () {
    final customer = _customerModel(context);
    final lineItem = _lineItemModel(context);
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: ClassModel(
            name: 'CreateOrderRequest',
            properties: [
              Property(
                name: 'customer',
                model: customer,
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
                name: 'lineItems',
                model: ListModel(
                  content: lineItem,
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
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      ),
    );

    const expected = '''
Object? _data({required CreateOrderRequest body}) {
  return utf8.encode(jsonEncode(body.toJson()));
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('JSON encodes grouped line items through a map and lists once', () {
    final lineItem = _lineItemModel(context);

    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: MapModel(
            valueModel: ListModel(
              content: lineItem,
              context: context,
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
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          contentType: ContentType.json,
          rawContentType: 'application/json',
        ),
      ),
    );

    const expected = '''
Object? _data({required Map<String, List<LineItem>> body}) {
  return utf8.encode(
    jsonEncode(
      body.map(
        (k, v) => MapEntry(k, v.map((e) => e.toJson()).toList()),
      ),
    ),
  );
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('semantic encoding selects HTTP text bytes for required bodies', () {
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: StringModel(context: context),
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=us-ascii',
          textEncoding: TextEncoding.latin1,
        ),
      ),
    );

    const expected = '''
Object? _data({required String body}) {
  return latin1.encode(body);
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('preserves binary body bytes unchanged', () {
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: BinaryModel(context: context),
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
        ),
      ),
    );

    const expected = '''
Object? _data({required TonikFile body}) {
  return body.toBytes();
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('omits an optional body without encoding JSON null', () {
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: StringModel(context: context),
          contentType: ContentType.json,
          rawContentType: 'application/json',
          isRequired: false,
        ),
      ),
    );

    const expected = '''
Object? _data({String? body}) {
  if (body == null) return null;
  return utf8.encode(jsonEncode(body));
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('uses a promoted optional nullable JSON model directly', () {
    final model = ClassModel(
      name: 'NullablePayload',
      properties: const [],
      context: context,
      isDeprecated: false,
      isNullable: true,
      examples: const [],
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: model,
          contentType: ContentType.json,
          rawContentType: 'application/json',
          isRequired: false,
        ),
      ),
    );

    const expected = '''
Object? _data({NullablePayload? body}) {
  if (body == null) return null;
  return utf8.encode(jsonEncode(body.toJson()));
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  group('form-urlencoded bodies', () {
    test('encodes a required nullable object on both transports', () {
      final operation = _operation(
        context,
        requestBody: _body(
          context,
          model: ClassModel(
            name: 'Form',
            isNullable: true,
            isDeprecated: false,
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
      final http = generator.generateBodyMethod(operation);
      final dio = DioDataGenerator(
        nameManager: generator.nameManager,
        package: 'test_package',
      ).generateDataMethod(operation);
      const expectedHttp = r"""
Object? _data({required Form body}) {
  return utf8.encode(() {
    final formValue = body;
    if (formValue == null) return '';
    return formValue
        .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&');
  }());
}
""";
      const expectedDio = r"""
Object? _data({required Form body}) {
  return () {
    final formValue = body;
    if (formValue == null) return '';
    return formValue
        .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&');
  }();
}
""";
      expect(
        collapseWhitespace(format(http.accept(emitter).toString())),
        collapseWhitespace(format(expectedHttp)),
      );
      expect(
        collapseWhitespace(format(dio.accept(emitter).toString())),
        collapseWhitespace(format(expectedDio)),
      );
    });

    test('checks nullable form variant values on both transports', () {
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'payload',
          context: context,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: ClassModel(
                name: 'Form',
                isNullable: true,
                isDeprecated: false,
                properties: const [],
                context: context,
                examples: const [],
                nameOverride: null,
                description: null,
                unionKeys: const {},
                patternProperties: const [],
                additionalPropertiesPolicy: null,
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
      );
      final http = generator.generateBodyMethod(operation);
      final dio = DioDataGenerator(
        nameManager: generator.nameManager,
        package: 'test_package',
      ).generateDataMethod(operation);
      const expectedHttp = r"""
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadXWwwFormUrlencoded value => utf8.encode(() {
      final formValue = value.value;
      if (formValue == null) return '';
      return formValue
          .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
          .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
          .join('&');
    }()),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
""";
      const expectedDio = r"""
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadXWwwFormUrlencoded value => () {
      final formValue = value.value;
      if (formValue == null) return '';
      return formValue
          .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
          .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
          .join('&');
    }(),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
""";
      expect(
        collapseWhitespace(format(http.accept(emitter).toString())),
        collapseWhitespace(format(expectedHttp)),
      );
      expect(
        collapseWhitespace(format(dio.accept(emitter).toString())),
        collapseWhitespace(format(expectedDio)),
      );
    });

    test('encodes a string map on both transports', () {
      final operation = _operation(
        context,
        requestBody: _body(
          context,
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
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
        ),
      );
      final http = generator.generateBodyMethod(operation);
      final dio = DioDataGenerator(
        nameManager: generator.nameManager,
        package: 'test_package',
      ).generateDataMethod(operation);
      const expectedHttp = r"""
Object? _data({required Map<String, String> body}) {
  return utf8.encode(
    body
        .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
        .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
""";
      const expectedDio = r"""
Object? _data({required Map<String, String> body}) {
  return body
      .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
      .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
      .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
      .join('&');
}
""";
      expect(
        collapseWhitespace(format(http.accept(emitter).toString())),
        collapseWhitespace(format(expectedHttp)),
      );
      expect(
        collapseWhitespace(format(dio.accept(emitter).toString())),
        collapseWhitespace(format(expectedDio)),
      );
    });

    test('does not bind the value of an unsupported form variant on both '
        'transports', () {
      final operation = _operation(
        context,
        requestBody: RequestBodyObject(
          name: 'payload',
          context: context,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: ListModel(
                content: _lineItemModel(context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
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
      );
      final http = generator.generateBodyMethod(operation);
      final dio = DioDataGenerator(
        nameManager: generator.nameManager,
        package: 'test_package',
      ).generateDataMethod(operation);
      const expected = '''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadXWwwFormUrlencoded _ => throw EncodingException('Unsupported model type for form encoding.'),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
''';
      expect(
        collapseWhitespace(format(http.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
      expect(
        collapseWhitespace(format(dio.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
    });

    test('retains optional nullable form omission on both transports', () {
      final operation = _operation(
        context,
        requestBody: _body(
          context,
          model: ClassModel(
            name: 'Form',
            isNullable: true,
            isDeprecated: false,
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          contentType: ContentType.form,
          rawContentType: 'application/x-www-form-urlencoded',
          isRequired: false,
        ),
      );
      final http = generator.generateBodyMethod(operation);
      final dio = DioDataGenerator(
        nameManager: generator.nameManager,
        package: 'test_package',
      ).generateDataMethod(operation);
      const expectedHttp = r"""
Object? _data({Form? body}) {
  if (body == null) return null;
  return utf8.encode(body
      .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
      .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
      .join('&'));
}
""";
      const expectedDio = r"""
Object? _data({Form? body}) {
  if (body == null) return null;
  return body
      .toForm('', explode: true, allowEmpty: true, useQueryComponent: true, textEncoding: utf8,)
      .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
      .join('&');
}
""";
      expect(
        collapseWhitespace(format(http.accept(emitter).toString())),
        collapseWhitespace(format(expectedHttp)),
      );
      expect(
        collapseWhitespace(format(dio.accept(emitter).toString())),
        collapseWhitespace(format(expectedDio)),
      );
    });

    test('UTF-8 encodes a scalar without inventing a field name', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _body(
            context,
            model: StringModel(context: context),
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
          ),
        ),
      );

      const expected = r'''
Object? _data({required String body}) {
  return utf8.encode(
    body
        .toForm(
          '',
          explode: true,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: utf8,
        )
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('Latin-1 percent-encodes a scalar from raw text in one pass', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _body(
            context,
            model: StringModel(context: context),
            contentType: ContentType.form,
            rawContentType:
                'application/x-www-form-urlencoded; charset=iso-8859-1',
            textEncoding: TextEncoding.latin1,
          ),
        ),
      );

      const expected = r'''
Object? _data({required String body}) {
  return utf8.encode(
    body
        .toForm(
          '',
          explode: true,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: latin1,
        )
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('UTF-8 encodes a top-level array without collapsing entries', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _body(
            context,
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
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
          ),
        ),
      );

      const expected = r'''
Object? _data({required List<String> body}) {
  return utf8.encode(
    body
        .toForm(
          '',
          explode: true,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: utf8,
        )
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'UTF-8 encodes an object with reserved and repeated field metadata',
      () {
        final form = _profileFormModel(context);
        final method = generator.generateBodyMethod(
          _operation(
            context,
            requestBody: _body(
              context,
              model: form.model,
              contentType: ContentType.form,
              rawContentType: 'application/x-www-form-urlencoded',
              formEncoding: {
                form.callback: const FieldEncoding(
                  allowReserved: true,
                  style: EncodingStyle.form,
                  explode: true,
                ),
                form.tags: const FieldEncoding(
                  allowReserved: false,
                  style: EncodingStyle.form,
                  explode: true,
                ),
              },
            ),
          ),
        );

        const expected = r'''
Object? _data({required ProfileSubmission body}) {
  return utf8.encode(
    body
        .toForm(
          '',
          explode: true,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: utf8,
          fieldEncodings: <String, FormFieldEncoding>{
            r'callback': const FormFieldEncoding(allowReserved: true),
            r'tags': const FormFieldEncoding(explode: true),
          },
        )
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
''';

        expect(
          collapseWhitespace(format('${method.accept(emitter)}')),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('omits an optional object before applying field encodings', () {
      final form = _profileFormModel(context);
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _body(
            context,
            model: form.model,
            contentType: ContentType.form,
            rawContentType: 'application/x-www-form-urlencoded',
            isRequired: false,
            formEncoding: {
              form.callback: const FieldEncoding(
                allowReserved: true,
                style: EncodingStyle.form,
                explode: true,
              ),
            },
          ),
        ),
      );

      const expected = r'''
Object? _data({ProfileSubmission? body}) {
  if (body == null) return null;
  return utf8.encode(
    body
        .toForm(
          '',
          explode: true,
          allowEmpty: true,
          useQueryComponent: true,
          textEncoding: utf8,
          fieldEncodings: <String, FormFieldEncoding>{
            r'callback': const FormFieldEncoding(allowReserved: true),
            r'tags': const FormFieldEncoding(explode: true),
          },
        )
        .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
        .join('&'),
  );
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'produces exact bytes for Unicode reserved empty and repeated values',
      () {
        final entries =
            <String, PropertyValue>{
              'display name': const PropertyValue.scalar('Zoë & Co'),
              'callback': const PropertyValue.scalar(
                'https://example.test/a/b?x=1&next=%2F',
              ),
              'tags': const PropertyValue.array(['red & blue', '', '雪']),
              'note': const PropertyValue.scalar(''),
            }.toForm(
              '',
              explode: true,
              allowEmpty: true,
              useQueryComponent: true,
              fieldEncodings: const {
                'callback': FormFieldEncoding(allowReserved: true),
                'tags': FormFieldEncoding(explode: true),
              },
              textEncoding: utf8,
            );

        final wireBody = entries
            .map(
              (entry) => entry.name.isEmpty
                  ? entry.value
                  : '${entry.name}=${entry.value}',
            )
            .join('&');
        const expected =
            'display+name=Zo%C3%AB+%26+Co'
            '&callback=https://example.test/a/b?x%3D1%26next%3D%252F'
            '&tags=red+%26+blue'
            '&tags='
            '&tags=%E9%9B%AA'
            '&note=';

        expect(wireBody, expected);
        expect(utf8.encode(wireBody), utf8.encode(expected));
      },
    );
  });

  test('semantic encoding selects HTTP text bytes for optional bodies', () {
    final method = generator.generateBodyMethod(
      _operation(
        context,
        requestBody: _body(
          context,
          model: StringModel(context: context),
          contentType: ContentType.text,
          rawContentType: 'text/plain; charset=utf-16',
          textEncoding: TextEncoding.ascii,
          isRequired: false,
        ),
      ),
    );

    const expected = '''
Object? _data({String? body}) {
  if (body == null) return null;
  return ascii.encode(body);
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('lowers each selected non-multipart content type to bytes', () {
    final requestBody = RequestBodyObject(
      name: 'payload',
      context: context,
      description: null,
      isRequired: true,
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
          wireContentType: 'text/plain',
          textEncoding: TextEncoding.latin1,
          examples: const [],
          formEncoding: null,
        ),
      },
    );
    final method = generator.generateBodyMethod(
      _operation(context, requestBody: requestBody),
    );

    const expected = '''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadJson value => utf8.encode(jsonEncode(value.value)),
    final PayloadPlain value => latin1.encode(value.value),
  };
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  test('does not bind the value of an unsupported bytes variant', () {
    final requestBody = RequestBodyObject(
      name: 'payload',
      context: context,
      description: null,
      isRequired: true,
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
          model: EnumModel<String>(
            name: 'Status',
            values: const {},
            context: context,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          contentType: ContentType.bytes,
          rawContentType: 'application/octet-stream',
          examples: const [],
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
          formEncoding: null,
        ),
      },
    );
    final method = generator.generateBodyMethod(
      _operation(context, requestBody: requestBody),
    );
    const expected = '''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadJson value => utf8.encode(jsonEncode(value.value)),
    final PayloadOctetStream _ => throw EncodingException('Unsupported model for bytes content type.'),
  };
}
''';
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  });

  test('does not bind the value of a JSON variant that permits no value', () {
    final operation = _operation(
      context,
      requestBody: RequestBodyObject(
        name: 'payload',
        context: context,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: NeverModel(context: context, isNullable: false),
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
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);
    const expected = '''
Object? _data({required Payload body}) {
  return switch (body) {
    final PayloadJson _ => throw EncodingException(
      'Cannot encode NeverModel - this type does not permit any value.',
    ),
    final PayloadPlain value => utf8.encode(value.value),
  };
}
''';
    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  });

  test('does not bind the value of an empty multipart variant', () {
    final requestBody = RequestBodyObject(
      name: 'payload',
      context: context,
      description: null,
      isRequired: true,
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
        multipartContentFixture(context, const []),
      },
    );
    final method = generator.generateBodyMethod(
      _operation(context, requestBody: requestBody),
    );
    const expected = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadJson value => utf8.encode(jsonEncode(value.value)),
    final PayloadFormData _ => await () async {
      final _$multipartFiles = <MultipartFile>[];
      if (_$multipartFiles.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$multipartFiles;
    }(),
  };
}
''';
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  });

  test('does not bind the value of a multipart variant that rejects arrays of '
      'arrays', () {
    final operation = _operation(
      context,
      requestBody: _textOrMultipartBody(context, [
        multipartPartFixture(
          name: 'cells',
          model: _listModel(
            context,
            _listModel(context, DoubleModel(context: context)),
          ),
        ),
      ]),
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);

    const expectedHttp = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$multipartFiles = <MultipartFile>[];
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      if (_$multipartFiles.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$multipartFiles;
    }(),
  };
}
''';
    const expectedDio = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$formData = FormData();
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$formData;
    }(),
  };
}
''';

    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(format(expectedHttp)),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(format(expectedDio)),
    );
  });

  test('does not bind the value of a multipart variant that rejects arrays of '
      'tuples', () {
    final operation = _operation(
      context,
      requestBody: _textOrMultipartBody(context, [
        multipartPartFixture(
          name: 'cells',
          model: _listModel(context, _pairModel(context)),
        ),
      ]),
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);

    const expectedHttp = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$multipartFiles = <MultipartFile>[];
      throw EncodingException(r'Arrays of tuples are not supported for multipart encoding (property: cells).');
      if (_$multipartFiles.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$multipartFiles;
    }(),
  };
}
''';
    const expectedDio = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$formData = FormData();
      throw EncodingException(r'Arrays of tuples are not supported for multipart encoding (property: cells).');
      if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$formData;
    }(),
  };
}
''';

    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(format(expectedHttp)),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(format(expectedDio)),
    );
  });

  test('does not bind the value of a multipart variant that only reads part '
      'headers', () {
    final operation = _operation(
      context,
      requestBody: _textOrMultipartBody(context, [
        multipartPartFixture(
          name: 'cells',
          model: _listModel(
            context,
            _listModel(context, DoubleModel(context: context)),
          ),
          encoding: PartEncoding(
            contentType: null,
            rawContentType: null,
            headers: {
              'X-Trace': ResponseHeaderObject(
                name: 'X-Trace',
                description: null,
                isRequired: true,
                isDeprecated: false,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: IntegerModel(context: context),
                context: context,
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
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);

    const expectedHttp = r'''
Future<Object?> _data({required Payload body, required int cellsTrace}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$multipartParts = <TonikMultipartPart>[];
      final _$cellsHeaders = <String, String>{};
      _$cellsHeaders[r'X-Trace'] = cellsTrace.toSimple(explode: false, allowEmpty: true, literal: true);
      for (final headerValue in _$cellsHeaders.values) {
        if (headerValue.contains('\r') || headerValue.contains('\n')) {
          throw EncodingException('Multipart header values must not contain line breaks.');
        }
      }
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      if (_$multipartParts.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return TonikMultipartBody(_$multipartParts);
    }(),
  };
}
''';
    const expectedDio = r'''
Future<Object?> _data({required Payload body, required int cellsTrace}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData _ => await () async {
      final _$formData = FormData();
      final _$cellsHeaders = <String, List<String>>{};
      _$cellsHeaders[r'X-Trace'] = [
        cellsTrace.toSimple(explode: false, allowEmpty: true, literal: true),
      ];
      for (final headerValue in _$cellsHeaders.values.expand((values) => values)) {
        if (headerValue.contains('\r') || headerValue.contains('\n')) {
          throw EncodingException('Multipart header values must not contain line breaks.');
        }
      }
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$formData;
    }(),
  };
}
''';

    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(format(expectedHttp)),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(format(expectedDio)),
    );
  });

  test('binds the value of a multipart variant that checks an optional '
      'property', () {
    final operation = _operation(
      context,
      requestBody: _textOrMultipartBody(context, [
        multipartPartFixture(
          name: 'cells',
          model: _listModel(
            context,
            _listModel(context, DoubleModel(context: context)),
          ),
          isRequired: false,
        ),
      ]),
    );
    final http = generator.generateBodyMethod(operation);
    final dio = DioDataGenerator(
      nameManager: generator.nameManager,
      package: 'test_package',
    ).generateDataMethod(operation);

    const expectedHttp = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData value => await () async {
      final _$multipartFiles = <MultipartFile>[];
      if (value.value.cells != null) {
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      }
      if (_$multipartFiles.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$multipartFiles;
    }(),
  };
}
''';
    const expectedDio = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadPlain value => utf8.encode(value.value),
    final PayloadFormData value => await () async {
      final _$formData = FormData();
      if (value.value.cells != null) {
      throw EncodingException(r'Arrays of arrays are not supported for multipart encoding (property: cells).');
      }
      if (_$formData.fields.isEmpty && _$formData.files.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$formData;
    }(),
  };
}
''';

    expect(
      collapseWhitespace(format(http.accept(emitter).toString())),
      collapseWhitespace(format(expectedHttp)),
    );
    expect(
      collapseWhitespace(format(dio.accept(emitter).toString())),
      collapseWhitespace(format(expectedDio)),
    );
  });

  test('lowers a runtime-selected JSON or multipart body', () {
    final requestBody = RequestBodyObject(
      name: 'payload',
      context: context,
      description: null,
      isRequired: true,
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
        multipartContentFixture(context, [
          multipartPartFixture(
            name: 'value',
            model: StringModel(context: context),
          ),
        ], name: 'Upload'),
      },
    );
    final method = generator.generateBodyMethod(
      _operation(context, requestBody: requestBody),
    );

    const expected = r'''
Future<Object?> _data({required Payload body}) async {
  return switch (body) {
    final PayloadJson value => utf8.encode(jsonEncode(value.value)),
    final PayloadFormData value => await () async {
      final _$multipartFiles = <MultipartFile>[];
      _$multipartFiles.add(
        MultipartFile.fromBytes(
          (r'value').replaceAll(r'\', r'\\'),
          utf8.encode(value.value.value),
          contentType: MediaType.parse(r'text/plain'),
        ),
      );
      if (_$multipartFiles.isEmpty) {
        throw EncodingException(r'Multipart request body must contain at least one part.');
      }
      return _$multipartFiles;
    }(),
  };
}
''';

    expect(
      collapseWhitespace(format('${method.accept(emitter)}')),
      collapseWhitespace(format(expected)),
    );
  });

  group('multipart bodies', () {
    test('emits a runtime error for incompatible duplicate definitions', () {
      final operation = _operation(
        context,
        requestBody: _multipartBody(context, [
          multipartPartFixture(
            name: 'item',
            model: StringModel(context: context),
          ),
          multipartPartFixture(
            name: 'item',
            model: BinaryModel(context: context),
          ),
        ], name: 'Upload'),
      );

      final method = generator.generateBodyMethod(operation);

      const expected = '''
Future<Object?> _data({required Upload body}) async {
  throw EncodingException(
    r'Multipart property "item" has incompatible definitions (StringModel and BinaryModel).',
  );
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('emits repeated scalar and file parts in collection order', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _multipartBody(context, [
            multipartPartFixture(
              name: 'tag',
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
            multipartPartFixture(
              name: 'file',
              model: ListModel(
                content: BinaryModel(context: context),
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
          ], name: 'BatchUpload'),
        ),
      );

      const expected = r'''
Future<Object?> _data({required BatchUpload body}) async {
  final _$multipartFiles = <MultipartFile>[];
  for (final item in body.tag) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'tag').replaceAll(r'\', r'\\'),
        utf8.encode(item),
        contentType: MediaType.parse(r'text/plain'),
      ),
    );
  }
  for (final item in body.file) {
    _$multipartFiles.add(
      MultipartFile.fromBytes(
        (r'file').replaceAll(r'\', r'\\'),
        item.toBytes(),
        filename: (item.fileName ?? r'file').replaceAll(r'\', r'\\'),
        contentType: MediaType.parse(r'application/octet-stream'),
      ),
    );
  }
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits an optional multipart body without emitting an empty part', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _multipartBody(
            context,
            [
              multipartPartFixture(
                name: 'value',
                model: StringModel(context: context),
              ),
            ],
            name: 'OptionalUpload',
            isRequired: false,
          ),
        ),
      );

      const expected = r'''
Future<Object?> _data({OptionalUpload? body}) async {
  if (body == null) return null;
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value),
      contentType: MediaType.parse(r'text/plain'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('uses normalized semantic fallback for HTTP multipart text', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _multipartBody(context, [
            multipartPartFixture(
              name: 'value',
              model: StringModel(context: context),
              encoding: const PartEncoding(
                contentType: ContentType.text,
                rawContentType: 'text/plain; charset=utf-16',
                wireContentType: 'text/plain; charset=utf-8',
                headers: null,
                style: null,
                explode: null,
                allowReserved: null,
                textEncoding: TextEncoding.utf8,
              ),
            ),
          ], name: 'UnsupportedTextUpload'),
        ),
      );

      const expected = r'''
Future<Object?> _data({required UnsupportedTextUpload body}) async {
  final _$multipartFiles = <MultipartFile>[];
  _$multipartFiles.add(
    MultipartFile.fromBytes(
      (r'value').replaceAll(r'\', r'\\'),
      utf8.encode(body.value),
      contentType: MediaType.parse(r'text/plain; charset=utf-8'),
    ),
  );
  if (_$multipartFiles.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return _$multipartFiles;
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });

    test('attaches required per-part headers to the encoded body', () {
      final method = generator.generateBodyMethod(
        _operation(
          context,
          requestBody: _multipartBody(context, [
            multipartPartFixture(
              name: 'value',
              model: StringModel(context: context),
              encoding: PartEncoding(
                contentType: null,
                rawContentType: null,
                headers: {
                  'X-Trace': ResponseHeaderObject(
                    name: 'X-Trace',
                    description: null,
                    isRequired: true,
                    isDeprecated: false,
                    serialization: const ResponseHeaderStyle(
                      encoding: ResponseHeaderEncoding.simple,
                      explode: false,
                    ),
                    model: IntegerModel(context: context),
                    context: context,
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
          ], name: 'HeaderUpload'),
        ),
      );

      const expected = r'''
Future<Object?> _data({
  required HeaderUpload body,
  required int valueTrace,
}) async {
  final _$multipartParts = <TonikMultipartPart>[];
  final _$valueHeaders = <String, String>{};
  _$valueHeaders[r'X-Trace'] = valueTrace.toSimple(
    explode: false,
    allowEmpty: true,
    literal: true,
  );
  for (final headerValue in _$valueHeaders.values) {
    if (headerValue.contains('\r') || headerValue.contains('\n')) {
      throw EncodingException('Multipart header values must not contain line breaks.');
    }
  }
  _$multipartParts.add(
    TonikMultipartPart(
      name: r'value',
      bytes: utf8.encode(body.value),
      contentType: r'text/plain',
      headers: _$valueHeaders,
    ),
  );
  if (_$multipartParts.isEmpty) {
    throw EncodingException(r'Multipart request body must contain at least one part.');
  }
  return TonikMultipartBody(_$multipartParts);
}
''';

      expect(
        collapseWhitespace(format('${method.accept(emitter)}')),
        collapseWhitespace(format(expected)),
      );
    });
  });
}

Operation _operation(Context context, {RequestBody? requestBody}) => Operation(
  operationId: 'sendPayload',
  path: '/payload',
  method: HttpMethod.post,
  requestBody: requestBody,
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

RequestBodyObject _body(
  Context context, {
  required Model model,
  required ContentType contentType,
  required String rawContentType,
  String? wireContentType,
  TextEncoding textEncoding = TextEncoding.utf8,
  bool isRequired = true,
  Map<Property, FieldEncoding>? formEncoding,
}) => RequestBodyObject(
  name: 'payload',
  context: context,
  description: null,
  isRequired: isRequired,
  content: {
    ModelRequestContent(
      model: model,
      contentType: contentType,
      rawContentType: rawContentType,
      wireContentType: wireContentType ?? rawContentType,
      textEncoding: textEncoding,
      examples: const [],
      formEncoding: formEncoding,
    ),
  },
);

RequestBodyObject _multipartBody(
  Context context,
  List<MultipartPartFixture> parts, {
  required String name,
  bool isRequired = true,
}) => RequestBodyObject(
  name: 'payload',
  context: context,
  description: null,
  isRequired: isRequired,
  content: {multipartContentFixture(context, parts, name: name)},
);

RequestBodyObject _textOrMultipartBody(
  Context context,
  List<MultipartPartFixture> parts,
) => RequestBodyObject(
  name: 'payload',
  context: context,
  description: null,
  isRequired: true,
  content: {
    ModelRequestContent(
      model: StringModel(context: context),
      contentType: ContentType.text,
      rawContentType: 'text/plain',
      examples: const [],
      wireContentType: null,
      textEncoding: TextEncoding.utf8,
      formEncoding: null,
    ),
    multipartContentFixture(context, parts),
  },
);

ListModel _listModel(Context context, Model content) => ListModel(
  content: content,
  context: context,
  examples: const [],
  name: null,
  nameOverride: null,
  isNullable: false,
  isContentNullable: false,
  isReadOnly: false,
  isWriteOnly: false,
);

TupleModel _pairModel(Context context) => TupleModel(
  name: null,
  elements: [
    TupleElement(
      model: DoubleModel(context: context),
      isNullable: false,
      isRequired: true,
    ),
    TupleElement(
      model: StringModel(context: context),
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

typedef _ProfileForm = ({ClassModel model, Property callback, Property tags});

_ProfileForm _profileFormModel(Context context) {
  final displayName = _formProperty(
    context,
    name: 'display name',
    model: StringModel(context: context),
  );
  final callback = _formProperty(
    context,
    name: 'callback',
    model: StringModel(context: context),
  );
  final tags = _formProperty(
    context,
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
  final note = _formProperty(
    context,
    name: 'note',
    model: StringModel(context: context),
    isRequired: false,
    isNullable: true,
  );

  return (
    model: ClassModel(
      name: 'ProfileSubmission',
      properties: [displayName, callback, tags, note],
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
    callback: callback,
    tags: tags,
  );
}

Property _formProperty(
  Context context, {
  required String name,
  required Model model,
  bool isRequired = true,
  bool isNullable = false,
}) => Property(
  name: name,
  model: model,
  isRequired: isRequired,
  isNullable: isNullable,
  isDeprecated: false,
  examples: const [],
  defaultValue: null,
  isReadOnly: false,
  isWriteOnly: false,
  nameOverride: null,
  description: null,
);

ClassModel _customerModel(Context context) => ClassModel(
  name: 'Customer',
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
);

ClassModel _lineItemModel(Context context) => ClassModel(
  name: 'LineItem',
  properties: [
    Property(
      name: 'sku',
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
      name: 'quantity',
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
);
