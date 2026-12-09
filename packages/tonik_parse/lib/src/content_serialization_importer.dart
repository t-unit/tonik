import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/content_type_resolver.dart';
import 'package:tonik_parse/src/form_encoding_importer.dart';
import 'package:tonik_parse/src/media_type_resolver.dart';
import 'package:tonik_parse/src/model/media_type.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model_importer.dart';

class ContentSerializationImporter({
  required final ModelImporter modelImporter,
  required final MediaTypeResolver mediaTypeResolver,
  required final Map<String, core.ContentTypeMapping> contentTypes,
}) {
  final log = Logger('ContentSerializationImporter');

  // The shared resolver's unknown-type warning is wrong for parameters and
  // headers, which emit their own warning instead.
  final _silentLog = Logger.detached('ContentSerializationImporter');

  ({core.Model model, core.ContentSerialization content, Object? defaultValue})
  importContent(
    Map<String, ReferenceWrapper<MediaType>> content,
    core.Context context,
  ) {
    final MapEntry(key: rawContentType, value: wrapper) = content.entries.first;
    if (content.length > 1) {
      log.warning(
        'Content at $context declares ${content.length} media types '
        '(${content.keys.join(', ')}) but must declare exactly one. '
        'Using $rawContentType.',
      );
    }

    final mediaType = mediaTypeResolver.resolve(wrapper);
    if (wrapper is Reference<MediaType>) {
      modelImporter.registerReferencedMediaType(mediaType);
    }
    final schema = mediaType.schema;

    final core.ContentType contentType;
    final core.Model model;
    Map<core.Property, core.FieldEncoding>? formEncoding;
    switch (resolveContentType(
      rawContentType,
      contentTypes: contentTypes,
      log: _silentLog,
    )) {
      case core.ContentType.json:
        contentType = core.ContentType.json;
        model = schema == null
            ? core.AnyModel(context: context)
            : modelImporter.importSchema(schema, context);
      case core.ContentType.text:
        contentType = core.ContentType.text;
        model = schema == null
            ? core.StringModel(context: context)
            : modelImporter.importSchema(schema, context);
      case core.ContentType.form when schema != null:
        contentType = core.ContentType.form;
        model = modelImporter.importSchema(schema, context);
        final encoding = mediaType.encoding;
        if (encoding != null && encoding.isNotEmpty) {
          formEncoding = importFormEncoding(encoding, model, log: log);
        }
      case core.ContentType.form:
        log.warning(
          'Content media type $rawContentType at $context has no schema. '
          'Treating the value as a plain string.',
        );
        contentType = core.ContentType.text;
        model = core.StringModel(context: context);
      case core.ContentType.bytes || core.ContentType.multipart:
        log.warning(
          'Content media type $rawContentType at $context is not supported '
          'for parameters and headers. Treating the value as a plain string. '
          'Map it to json, text or form under contentTypes in tonik.yaml to '
          'change this.',
        );
        contentType = core.ContentType.text;
        model = core.StringModel(context: context);
    }

    final textEncoding = resolveTextEncoding(
      rawContentType,
      applicable:
          contentType == core.ContentType.text ||
          contentType == core.ContentType.form,
    );
    if (textEncoding.wireContentType != rawContentType) {
      log.warning(
        'Charset of content media type $rawContentType at $context is not '
        'supported. Encoding the value as UTF-8.',
      );
    }

    return (
      model: model,
      content: core.ContentSerialization(
        contentType: contentType,
        textEncoding: textEncoding.encoding,
        formEncoding: formEncoding,
      ),
      defaultValue: schema?.rawDefault,
    );
  }
}
