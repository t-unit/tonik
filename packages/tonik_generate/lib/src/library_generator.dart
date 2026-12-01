import 'package:path/path.dart' as path;
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/generated_artifact_writer.dart';
import 'package:tonik_generate/src/util/doc_comment_formatter.dart';

void generateLibraryFile({
  required ApiDocument apiDocument,
  required String outputDirectory,
  required String package,
  required Iterable<String> publicArtifacts,
}) {
  final exports =
      publicArtifacts
          .map(normalizeGeneratedArtifactPath)
          .map((artifact) {
            if (!artifact.startsWith('lib/')) {
              throw ArgumentError.value(
                artifact,
                'publicArtifacts',
                'must be inside lib',
              );
            }
            return artifact.substring('lib/'.length);
          })
          .toSet()
          .toList()
        ..sort();

  final docComments = _formatApiDocumentation(apiDocument);

  final buffer = StringBuffer()
    ..writeln('// Generated code - do not modify by hand')
    ..writeln('// ignore_for_file: lines_longer_than_80_chars')
    ..writeln()
    ..writeln();

  docComments.forEach(buffer.writeln);

  buffer
    ..writeln()
    ..writeln()
    ..writeln('library;')
    ..writeln();

  for (final export in exports) {
    buffer.writeln("export '$export';");
  }

  writeGeneratedArtifact(
    outputDirectory: outputDirectory,
    package: package,
    relativePath: path.posix.join('lib', '$package.dart'),
    content: buffer.toString(),
  );
}

List<String> _formatApiDocumentation(ApiDocument apiDocument) {
  final lines = <String>[];

  if (apiDocument.title.isNotEmpty) {
    lines.addAll(formatDocComment(apiDocument.title));
  }

  if (apiDocument.version.isNotEmpty) {
    lines.addAll(formatDocComment('Version ${apiDocument.version}'));
  }

  if (apiDocument.summary != null && apiDocument.summary!.isNotEmpty) {
    lines.addAll(formatDocComment(apiDocument.summary));
  }

  if (apiDocument.description != null && apiDocument.description!.isNotEmpty) {
    lines.addAll(formatDocComment(apiDocument.description));
  }

  if (apiDocument.contact != null) {
    lines
      ..add('///')
      ..addAll(
        formatDocCommentWithPrefix(
          'Contact: ',
          apiDocument.contact!.name ?? 'N/A',
        ),
      );

    if (apiDocument.contact!.email != null) {
      lines.addAll(formatDocComment('Email: ${apiDocument.contact!.email}'));
    }

    if (apiDocument.contact!.url != null) {
      lines.addAll(formatDocComment('URL: ${apiDocument.contact!.url}'));
    }
  }

  if (apiDocument.license != null) {
    lines
      ..add('///')
      ..addAll(
        formatDocCommentWithPrefix(
          'License: ',
          apiDocument.license!.name ?? 'N/A',
        ),
      );

    if (apiDocument.license!.url != null) {
      lines.addAll(
        formatDocComment('License URL: ${apiDocument.license!.url}'),
      );
    }

    if (apiDocument.license!.identifier != null) {
      lines.addAll(
        formatDocComment('SPDX Identifier: ${apiDocument.license!.identifier}'),
      );
    }
  }

  if (apiDocument.termsOfService != null) {
    lines
      ..add('///')
      ..addAll(
        formatDocCommentWithPrefix(
          'Terms of Service: ',
          apiDocument.termsOfService,
        ),
      );
  }

  if (apiDocument.externalDocs != null) {
    lines
      ..add('///')
      ..addAll(
        formatDocCommentWithPrefix(
          'Documentation: ',
          apiDocument.externalDocs!.description ?? 'N/A',
        ),
      );

    if (apiDocument.externalDocs!.url.isNotEmpty) {
      lines.addAll(
        formatDocComment('Documentation URL: ${apiDocument.externalDocs!.url}'),
      );
    }
  }

  final securitySchemes = apiDocument.securitySchemes;
  if (securitySchemes.isNotEmpty) {
    lines
      ..add('///')
      ..add('/// Security Schemes:');

    for (final scheme in securitySchemes) {
      final schemeInfo = _formatSecurityScheme(scheme);
      lines.addAll(schemeInfo);
    }
  }

  return lines;
}

List<String> _formatSecurityScheme(SecurityScheme scheme) {
  final lines = <String>[];
  final deprecated = scheme.isDeprecated ? ' (deprecated)' : '';

  switch (scheme) {
    case ApiKeySecurityScheme():
      final location = switch (scheme.location) {
        ApiKeyLocation.header => 'header',
        ApiKeyLocation.query => 'query',
        ApiKeyLocation.cookie => 'cookie',
      };
      if (scheme.description != null && scheme.description!.isNotEmpty) {
        lines.addAll(
          formatDocCommentWithPrefix(
            '- API Key ($location)$deprecated: ',
            scheme.description,
          ),
        );
      } else {
        lines.add('/// - API Key ($location)$deprecated');
      }

    case HttpSecurityScheme():
      final schemeName = switch (scheme.scheme.toLowerCase()) {
        'bearer' => 'Bearer',
        'basic' => 'Basic',
        _ => scheme.scheme.toUpperCase(),
      };
      if (scheme.description != null && scheme.description!.isNotEmpty) {
        lines.addAll(
          formatDocCommentWithPrefix(
            '- HTTP $schemeName$deprecated: ',
            scheme.description,
          ),
        );
      } else {
        lines.addAll(formatDocComment('- HTTP $schemeName$deprecated'));
      }
      if (scheme.bearerFormat != null) {
        lines.addAll(formatDocComment('  Format: ${scheme.bearerFormat}'));
      }

    case OAuth2SecurityScheme():
      if (scheme.description != null && scheme.description!.isNotEmpty) {
        lines.addAll(
          formatDocCommentWithPrefix(
            '- OAuth2$deprecated: ',
            scheme.description,
          ),
        );
      } else {
        lines.add('/// - OAuth2$deprecated');
      }
      if (scheme.oauth2MetadataUrl != null) {
        lines.addAll(
          formatDocComment('  Metadata URL: ${scheme.oauth2MetadataUrl}'),
        );
      }
      final flows = scheme.flows;

      if (flows.authorizationCode != null) {
        final flow = flows.authorizationCode!;
        lines
          ..addAll(
            formatDocComment('  Authorization URL: ${flow.authorizationUrl}'),
          )
          ..addAll(formatDocComment('  Token URL: ${flow.tokenUrl}'));
        if (flow.scopes.isNotEmpty) {
          lines.addAll(
            formatDocComment('  Scopes: ${flow.scopes.keys.join(', ')}'),
          );
        }
      } else if (flows.implicit != null) {
        final flow = flows.implicit!;
        lines.addAll(
          formatDocComment('  Authorization URL: ${flow.authorizationUrl}'),
        );
        if (flow.scopes.isNotEmpty) {
          lines.addAll(
            formatDocComment('  Scopes: ${flow.scopes.keys.join(', ')}'),
          );
        }
      } else if (flows.clientCredentials != null) {
        final flow = flows.clientCredentials!;
        lines.addAll(formatDocComment('  Token URL: ${flow.tokenUrl}'));
        if (flow.scopes.isNotEmpty) {
          lines.addAll(
            formatDocComment('  Scopes: ${flow.scopes.keys.join(', ')}'),
          );
        }
      } else if (flows.password != null) {
        final flow = flows.password!;
        lines.addAll(formatDocComment('  Token URL: ${flow.tokenUrl}'));
        if (flow.scopes.isNotEmpty) {
          lines.addAll(
            formatDocComment('  Scopes: ${flow.scopes.keys.join(', ')}'),
          );
        }
      } else if (flows.deviceAuthorization != null) {
        final flow = flows.deviceAuthorization!;
        lines
          ..addAll(
            formatDocComment(
              '  Device Authorization URL: ${flow.deviceAuthorizationUrl}',
            ),
          )
          ..addAll(formatDocComment('  Token URL: ${flow.tokenUrl}'));
        if (flow.scopes.isNotEmpty) {
          lines.addAll(
            formatDocComment('  Scopes: ${flow.scopes.keys.join(', ')}'),
          );
        }
      }

    case OpenIdConnectSecurityScheme():
      if (scheme.description != null && scheme.description!.isNotEmpty) {
        lines.addAll(
          formatDocCommentWithPrefix(
            '- OpenID Connect$deprecated: ',
            scheme.description,
          ),
        );
      } else {
        lines.add('/// - OpenID Connect$deprecated');
      }
      lines.addAll(
        formatDocComment('  Discovery URL: ${scheme.openIdConnectUrl}'),
      );

    case MutualTlsSecurityScheme():
      if (scheme.description != null && scheme.description!.isNotEmpty) {
        lines.addAll(
          formatDocCommentWithPrefix(
            '- Mutual TLS$deprecated: ',
            scheme.description,
          ),
        );
      } else {
        lines.add('/// - Mutual TLS$deprecated');
      }
  }

  return lines;
}
