import 'package:collection/collection.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/src/model/server_variable.dart';

@immutable
class const Server({
  required final String url,
  required final String? name,
  required final String? description,
  required final List<ServerVariable> variables,
}) {
  @override
  String toString() =>
      'Server{url: $url, name: $name, description: $description, '
      'variables: $variables}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Server &&
          runtimeType == other.runtimeType &&
          url == other.url &&
          name == other.name &&
          description == other.description &&
          const ListEquality<ServerVariable>().equals(
            variables,
            other.variables,
          );

  @override
  int get hashCode => Object.hash(
    url,
    name,
    description,
    const ListEquality<ServerVariable>().hash(variables),
  );
}
