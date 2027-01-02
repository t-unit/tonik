import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  Model importSchema(
    Map<String, Object?> schema, {
    Map<String, SchemaContentType> contentMediaTypes = const {},
  }) {
    final document = Importer(contentMediaTypes: contentMediaTypes).import({
      'openapi': '3.1.0',
      'info': {'title': 'Test', 'version': '1.0.0'},
      'paths': <String, Object?>{},
      'components': {
        'schemas': {
          'Page': {
            'type': 'object',
            'properties': {'token': schema},
          },
        },
      },
    });
    final page = document.models.whereType<ClassModel>().single;
    return page.properties.single.model;
  }

  test('base64url string becomes encoded text', () {
    final model = importSchema({
      'type': 'string',
      'contentEncoding': 'base64url',
    });

    expect(model, isA<EncodedTextModel>());
  });

  test('quoted-printable string becomes encoded text', () {
    final model = importSchema({
      'type': 'string',
      'contentEncoding': 'quoted-printable',
    });

    expect(model, isA<EncodedTextModel>());
  });

  test('base64url string with a media type mapped to binary becomes '
      'encoded text', () {
    final model = importSchema(
      {
        'type': 'string',
        'contentEncoding': 'base64url',
        'contentMediaType': 'image/png',
      },
      contentMediaTypes: {'image/png': SchemaContentType.binary},
    );

    expect(model, isA<EncodedTextModel>());
  });

  test('format binary string stays raw binary', () {
    final model = importSchema({'type': 'string', 'format': 'binary'});

    expect(model, isA<BinaryModel>());
    expect(model, isNot(isA<EncodedTextModel>()));
  });
}
