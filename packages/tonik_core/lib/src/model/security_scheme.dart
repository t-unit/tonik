import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

@immutable
sealed class const SecurityScheme({
  required final SecuritySchemeType type,
  required final String? description,
  required final bool isDeprecated,
}) {
  @override
  String toString() =>
      'SecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated}';
}

enum SecuritySchemeType() {
  apiKey,
  http,
  mutualTLS,
  oauth2,
  openIdConnect,
}

class const ApiKeySecurityScheme({
  required super.type,
  required final ApiKeyLocation location,
  required super.description,
  required super.isDeprecated,
}) extends SecurityScheme {
  @override
  String toString() =>
      'ApiKeySecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated, location: $location}';
}

enum ApiKeyLocation() {
  query,
  header,
  cookie,
}

class const HttpSecurityScheme({
  required super.type,
  required final String scheme,
  required super.description,
  required super.isDeprecated,
  required final String? bearerFormat,
}) extends SecurityScheme {
  @override
  String toString() =>
      'HttpSecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated, scheme: $scheme, '
      'bearerFormat: $bearerFormat}';
}

class const OAuth2SecurityScheme({
  required super.type,
  required final OAuth2Flows flows,
  required final String? oauth2MetadataUrl,
  required super.description,
  required super.isDeprecated,
}) extends SecurityScheme {
  @override
  String toString() =>
      'OAuth2SecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated, flows: $flows, '
      'oauth2MetadataUrl: $oauth2MetadataUrl}';
}

class const OpenIdConnectSecurityScheme({
  required super.type,
  required final String openIdConnectUrl,
  required super.description,
  required super.isDeprecated,
}) extends SecurityScheme {
  @override
  String toString() =>
      'OpenIdConnectSecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated, openIdConnectUrl: $openIdConnectUrl}';
}

class const MutualTlsSecurityScheme({
  required super.type,
  required super.description,
  required super.isDeprecated,
}) extends SecurityScheme {
  @override
  String toString() =>
      'MutualTlsSecurityScheme{type: $type, description: $description, '
      'isDeprecated: $isDeprecated}';
}

@immutable
class const OAuth2Flows({
  required final OAuth2Flow? implicit,
  required final OAuth2Flow? password,
  required final OAuth2Flow? clientCredentials,
  required final OAuth2Flow? authorizationCode,
  required final OAuth2Flow? deviceAuthorization,
}) {
  @override
  String toString() =>
      'OAuth2Flows{implicit: $implicit, password: $password, '
      'clientCredentials: $clientCredentials, '
      'authorizationCode: $authorizationCode, '
      'deviceAuthorization: $deviceAuthorization}';
}

@immutable
class const OAuth2Flow({
  required final String authorizationUrl,
  required final String? deviceAuthorizationUrl,
  required final String tokenUrl,
  required final Map<String, String> scopes,
  required final String? refreshUrl,
}) {
  @override
  String toString() =>
      'OAuth2Flow{authorizationUrl: $authorizationUrl, '
      'deviceAuthorizationUrl: $deviceAuthorizationUrl, '
      'tokenUrl: $tokenUrl, refreshUrl: $refreshUrl, scopes: $scopes}';
}

@immutable
class const SecurityRequirement({
  required final SecurityScheme scheme,
  required final List<String> scopes,
}) {
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SecurityRequirement) return false;
    return scheme == other.scheme &&
        const ListEquality<String>().equals(scopes, other.scopes);
  }

  @override
  int get hashCode => Object.hash(scheme, Object.hashAll(scopes));

  @override
  String toString() => 'SecurityRequirement{scheme: $scheme, scopes: $scopes}';
}
