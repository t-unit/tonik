import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/contact_importer.dart';
import 'package:tonik_parse/src/content_serialization_importer.dart';
import 'package:tonik_parse/src/example_importer.dart';
import 'package:tonik_parse/src/external_documentation_importer.dart';
import 'package:tonik_parse/src/license_importer.dart';
import 'package:tonik_parse/src/media_type_resolver.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model_importer.dart';
import 'package:tonik_parse/src/operation_importer.dart';
import 'package:tonik_parse/src/request_body_importer.dart';
import 'package:tonik_parse/src/request_parameter_importer.dart';
import 'package:tonik_parse/src/response_header_importer.dart';
import 'package:tonik_parse/src/response_importer.dart';
import 'package:tonik_parse/src/security_scheme_importer.dart';
import 'package:tonik_parse/src/server_importer.dart';

class Importer({
  final Map<String, core.ContentTypeMapping> contentTypes = const {},

  /// Maps contentMediaType values to SchemaContentType for content-encoded
  /// string schemas. When a schema has contentEncoding set, this config
  /// determines whether it generates a StringModel or a binary-backed model.
  /// Binary mappings and unmatched media types generate a Base64Model for
  /// base64 content and an EncodedTextModel for other encodings.
  final Map<String, core.SchemaContentType> contentMediaTypes = const {},
}) {
  static final _log = Logger('Importer');

  core.ApiDocument import(Map<String, dynamic> fileContent) {
    final openApiObject = OpenApiObject.fromJson(fileContent);

    // Detect and log OpenAPI version (permissive, no validation)
    _detectAndLogVersion(openApiObject.openapi);

    final exampleImporter = ExampleImporter(openApiObject: openApiObject);
    final modelImporter = ModelImporter(
      openApiObject,
      contentMediaTypes: contentMediaTypes,
      exampleImporter: exampleImporter,
    );
    final mediaTypeResolver = MediaTypeResolver(openApiObject, modelImporter);
    final securitySchemeImporter = SecuritySchemeImporter(openApiObject);
    final contentSerializationImporter = ContentSerializationImporter(
      modelImporter: modelImporter,
      mediaTypeResolver: mediaTypeResolver,
      contentTypes: contentTypes,
    );
    final responseHeaderImporter = ResponseHeaderImporter(
      openApiObject: openApiObject,
      modelImporter: modelImporter,
      exampleImporter: exampleImporter,
      contentSerializationImporter: contentSerializationImporter,
    );
    final responseImporter = ResponseImporter(
      openApiObject: openApiObject,
      modelImporter: modelImporter,
      headerImporter: responseHeaderImporter,
      contentTypes: contentTypes,
      exampleImporter: exampleImporter,
      mediaTypeResolver: mediaTypeResolver,
    );
    final parameterImporter = RequestParameterImporter(
      openApiObject: openApiObject,
      modelImporter: modelImporter,
      exampleImporter: exampleImporter,
      contentSerializationImporter: contentSerializationImporter,
    );
    final requestBodyImporter = RequestBodyImporter(
      openApiObject: openApiObject,
      modelImporter: modelImporter,
      contentTypes: contentTypes,
      responseHeaderImporter: responseHeaderImporter,
      exampleImporter: exampleImporter,
      mediaTypeResolver: mediaTypeResolver,
    );
    final serverImporter = ServerImporter(openApiObject: openApiObject);
    final operationImporter = OperationImporter(
      openApiObject: openApiObject,
      modelImporter: modelImporter,
      parameterImporter: parameterImporter,
      responseImporter: responseImporter,
      requestBodyImporter: requestBodyImporter,
      securitySchemeImporter: securitySchemeImporter,
      serverImporter: serverImporter,
    );

    modelImporter.import();
    responseHeaderImporter.import();
    responseImporter.import();
    parameterImporter.import();
    requestBodyImporter.import();
    securitySchemeImporter.import();
    operationImporter.import();
    modelImporter.resolveAnyOfNullability();

    return core.ApiDocument(
      title: openApiObject.info.title,
      version: openApiObject.info.version,
      summary: openApiObject.info.summary,
      description: openApiObject.info.description,
      contact: ContactImporter(openApiObject: openApiObject).import(),
      license: LicenseImporter(openApiObject: openApiObject).import(),
      termsOfService: openApiObject.info.termsOfService,
      externalDocs: ExternalDocumentationImporter(openApiObject: openApiObject)
          .import(),
      models: modelImporter.models,
      responseHeaders: responseHeaderImporter.headers,
      servers: serverImporter.import(),
      operations: operationImporter.operations,
      responses: responseImporter.responses,
      requestHeaders: parameterImporter.headers,
      queryParameters: parameterImporter.queryParameters,
      pathParameters: parameterImporter.pathParameters,
      cookieParameters: parameterImporter.cookieParameters,
      requestBodies: requestBodyImporter.requestBodies,
    );
  }

  static void _detectAndLogVersion(String version) {
    if (version.startsWith('3.0')) {
      _log.info('Parsing OpenAPI 3.0.x specification (version: $version)');
    } else if (version.startsWith('3.1')) {
      _log.info('Parsing OpenAPI 3.1.x specification (version: $version)');
    } else if (version.startsWith('3.2')) {
      _log.info('Parsing OpenAPI 3.2.x specification (version: $version)');
    } else {
      _log.warning(
        'Unknown or unsupported OpenAPI version: $version - '
        'attempting to parse permissively',
      );
    }
  }
}
