import 'package:tonik_parse/src/model/components.dart';
import 'package:tonik_parse/src/model/external_documentation.dart';
import 'package:tonik_parse/src/model/info.dart';
import 'package:tonik_parse/src/model/path_item.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model/server.dart';
import 'package:tonik_parse/src/model/tag.dart';

/// Based on https://github.com/OAI/OpenAPI-Specification/blob/main/versions/3.0.4.md
class OpenApiObject({
  required final String openapi,
  required final Info info,
  required final List<Server>? servers,
  required final Map<String, ReferenceWrapper<PathItem>> paths,
  required final Components? components,
  required final List<Tag>? tags,
  required final List<Map<String, List<String>>>? security,
  final ExternalDocumentation? externalDocs,
  final Map<String, dynamic>? source,
}) {
  factory fromJson(Map<String, dynamic> json) => OpenApiObject(
    source: json,
    openapi: (json['openapi'] as Object).toString(),
    info: Info.fromJson(json['info'] as Map<String, dynamic>),
    servers: (json['servers'] as List<dynamic>?)
        ?.map((e) => Server.fromJson(e as Map<String, dynamic>))
        .toList(),
    paths: {
      for (final entry
          in (json.containsKey('paths')
                  ? json['paths'] as Map<String, dynamic>
                  : const <String, dynamic>{})
              .entries)
        if (!entry.key.startsWith('x-'))
          entry.key: ReferenceWrapper<PathItem>.fromJson(entry.value),
    },
    components: json['components'] == null
        ? null
        : Components.fromJson(json['components'] as Map<String, dynamic>),
    tags: (json['tags'] as List<dynamic>?)
        ?.map((e) => Tag.fromJson(e as Map<String, dynamic>))
        .toList(),
    security: (json['security'] as List<dynamic>?)
        ?.map(
          (e) => (e as Map<String, dynamic>).map(
            (k, e) => MapEntry(
              k,
              (e as List<dynamic>).map((e) => e as String).toList(),
            ),
          ),
        )
        .toList(),
    externalDocs: json['externalDocs'] == null
        ? null
        : ExternalDocumentation.fromJson(
            json['externalDocs'] as Map<String, dynamic>,
          ),
  );

  @override
  String toString() =>
      'OpenApiObject{openapi: $openapi, info: $info, servers: $servers, '
      'paths: $paths, components: $components, tags: $tags, '
      'security: $security, externalDocs: $externalDocs}';
}
