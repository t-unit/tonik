import 'package:tonik_parse/src/local_json_pointer.dart';
import 'package:tonik_parse/src/model/media_type.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model_importer.dart';

class MediaTypeResolver(
  final OpenApiObject openApiObject,
  final ModelImporter modelImporter,
) {
  MediaType resolve(ReferenceWrapper<MediaType> wrapper) {
    final chain = <String>{};
    var current = wrapper;
    LocalJsonPointer? target;
    while (current is Reference<MediaType>) {
      final ref = current.ref;
      if (isExternalReference(ref)) {
        throw UnimplementedError(
          'Only local media type references are supported, found $ref',
        );
      }
      final pointer = LocalJsonPointer.parse(ref);
      if (!chain.add(pointer.reference)) {
        throw ArgumentError(
          'Cyclic media type reference: ${[...chain, ref].join(" -> ")}',
        );
      }
      current = _lookup(pointer, ref);
      target = pointer;
    }
    final mediaType = (current as InlinedObject<MediaType>).object;
    if (target != null) {
      modelImporter.registerReferencedMediaType(mediaType, target);
    }
    return mediaType;
  }

  ReferenceWrapper<MediaType> _lookup(LocalJsonPointer pointer, String ref) {
    final name = pointer.componentName('mediaTypes');
    if (name == null) {
      return ReferenceWrapper<MediaType>.fromJson(
        pointer.resolve(openApiObject.source),
      );
    }
    return openApiObject.components?.mediaTypes?[name] ??
        (throw ArgumentError('Media type $ref not found'));
  }
}
