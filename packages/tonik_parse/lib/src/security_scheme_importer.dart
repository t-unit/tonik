import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/local_json_pointer.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model/security_scheme.dart' as parse;

class SecuritySchemeImporter(final OpenApiObject openApiObject) {
  final log = Logger('SecuritySchemeImporter');

  late Map<String, core.SecurityScheme> securitySchemes;

  static core.Context get rootContext =>
      core.Context.initial().pushAll(['components', 'securitySchemes']);

  void import() {
    securitySchemes = <String, core.SecurityScheme>{};

    final schemes = openApiObject.components?.securitySchemes;
    if (schemes == null) return;

    final context = rootContext;

    for (final entry in schemes.entries) {
      final name = entry.key;
      final wrapper = entry.value;

      log.fine('Importing security scheme $name');

      final coreScheme = importSecurityScheme(
        name,
        wrapper,
        context.push(name),
      );
      securitySchemes[name] = coreScheme;
    }
  }

  /// Looks up a Security Requirement key: a component name first, then a
  /// same-document pointer to a component. Returns null for anything else.
  core.SecurityScheme? schemeForRequirementKey(String key) {
    final byName = securitySchemes[key];
    if (byName != null) return byName;

    if (!key.startsWith('#') ||
        !Uri.decodeComponent(key.substring(1)).startsWith('/')) {
      return null;
    }
    final name = LocalJsonPointer.parse(key).componentName('securitySchemes');
    return name == null ? null : securitySchemes[name];
  }

  core.SecurityScheme importSecurityScheme(
    String name,
    ReferenceWrapper<parse.SecurityScheme> wrapper,
    core.Context context,
  ) {
    switch (wrapper) {
      case Reference():
        throw UnimplementedError(
          'Security scheme references not yet supported',
        );
      case InlinedObject():
        return _parseSecurityScheme(name, wrapper.object, context);
    }
  }

  core.SecurityScheme _parseSecurityScheme(
    String name,
    parse.SecurityScheme scheme,
    core.Context context,
  ) {
    switch (scheme.type) {
      case parse.SecuritySchemeType.apiKey:
        return core.ApiKeySecurityScheme(
          type: core.SecuritySchemeType.apiKey,
          description: scheme.description,
          isDeprecated: scheme.deprecated ?? false,
          location: _parseApiKeyLocation(scheme.$in!),
        );
      case parse.SecuritySchemeType.http:
        return core.HttpSecurityScheme(
          type: core.SecuritySchemeType.http,
          description: scheme.description,
          isDeprecated: scheme.deprecated ?? false,
          scheme: scheme.scheme!,
          bearerFormat: scheme.bearerFormat,
        );
      case parse.SecuritySchemeType.oauth2:
        return core.OAuth2SecurityScheme(
          type: core.SecuritySchemeType.oauth2,
          description: scheme.description,
          isDeprecated: scheme.deprecated ?? false,
          flows: _parseOAuth2Flows(scheme.flows!),
          oauth2MetadataUrl: scheme.oauth2MetadataUrl,
        );
      case parse.SecuritySchemeType.openIdConnect:
        return core.OpenIdConnectSecurityScheme(
          type: core.SecuritySchemeType.openIdConnect,
          description: scheme.description,
          isDeprecated: scheme.deprecated ?? false,
          openIdConnectUrl: scheme.openIdConnectUrl!,
        );
      case parse.SecuritySchemeType.mutualTLS:
        return core.MutualTlsSecurityScheme(
          type: core.SecuritySchemeType.mutualTLS,
          description: scheme.description,
          isDeprecated: scheme.deprecated ?? false,
        );
    }
  }

  core.ApiKeyLocation _parseApiKeyLocation(parse.ApiKeyLocation location) {
    switch (location) {
      case parse.ApiKeyLocation.query:
        return core.ApiKeyLocation.query;
      case parse.ApiKeyLocation.header:
        return core.ApiKeyLocation.header;
      case parse.ApiKeyLocation.cookie:
        return core.ApiKeyLocation.cookie;
    }
  }

  core.OAuth2Flows _parseOAuth2Flows(parse.OAuth2Flows flows) =>
      core.OAuth2Flows(
        implicit: _parseOAuth2Flow(
          'implicit',
          flows.implicit,
          requiresAuthorizationUrl: true,
        ),
        password: _parseOAuth2Flow(
          'password',
          flows.password,
          requiresTokenUrl: true,
        ),
        clientCredentials: _parseOAuth2Flow(
          'clientCredentials',
          flows.clientCredentials,
          requiresTokenUrl: true,
        ),
        authorizationCode: _parseOAuth2Flow(
          'authorizationCode',
          flows.authorizationCode,
          requiresAuthorizationUrl: true,
          requiresTokenUrl: true,
        ),
        deviceAuthorization: _parseOAuth2Flow(
          'deviceAuthorization',
          flows.deviceAuthorization,
          requiresDeviceAuthorizationUrl: true,
          requiresTokenUrl: true,
        ),
      );

  core.OAuth2Flow? _parseOAuth2Flow(
    String flowName,
    parse.OAuth2Flow? flow, {
    bool requiresAuthorizationUrl = false,
    bool requiresDeviceAuthorizationUrl = false,
    bool requiresTokenUrl = false,
  }) {
    if (flow == null) return null;
    if (requiresAuthorizationUrl && flow.authorizationUrl == null) {
      log.warning('OAuth2 $flowName flow is missing authorizationUrl.');
    }
    if (requiresDeviceAuthorizationUrl && flow.deviceAuthorizationUrl == null) {
      log.warning('OAuth2 $flowName flow is missing deviceAuthorizationUrl.');
    }
    if (requiresTokenUrl && flow.tokenUrl == null) {
      log.warning('OAuth2 $flowName flow is missing tokenUrl.');
    }
    return core.OAuth2Flow(
      authorizationUrl: flow.authorizationUrl ?? '',
      deviceAuthorizationUrl: flow.deviceAuthorizationUrl,
      tokenUrl: flow.tokenUrl ?? '',
      refreshUrl: flow.refreshUrl,
      scopes: flow.scopes,
    );
  }
}
