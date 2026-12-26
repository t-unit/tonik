import 'package:collection/collection.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/server.dart' as parse;

/// Imports server definitions from an OpenAPI document.
class ServerImporter({required final OpenApiObject openApiObject}) {
  Set<Server> import() => _importServers(openApiObject.servers);

  /// Returns the servers that replace the root servers for one operation.
  ///
  /// The result is empty when the operation uses the root servers.
  List<Server> importOverrides({
    required List<parse.Server>? pathServers,
    required List<parse.Server>? operationServers,
  }) {
    final servers = _importServers(
      operationServers?.isNotEmpty ?? false ? operationServers : pathServers,
    );
    return const SetEquality<Server>().equals(servers, import())
        ? const []
        : servers.toList();
  }

  Set<Server> _importServers(List<parse.Server>? servers) => {
    for (final server in servers ?? const <parse.Server>[])
      _importServer(server),
  };

  Server _importServer(parse.Server server) {
    final variables = server.variables?.entries
        .map(
          (entry) => ServerVariable(
            name: entry.key,
            defaultValue: entry.value.defaultValue,
            enumValues: entry.value.enumValues,
            description: entry.value.description,
          ),
        )
        .toList();

    return Server(
      url: server.url,
      name: server.name,
      description: server.description,
      variables: variables ?? [],
    );
  }
}
