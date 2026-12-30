import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/api_client/api_client_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/transport/http_backend_generator.dart';
import 'package:tonik_generate/src/transport/transport_backend_generator.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';

void main() {
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  final tag = Tag(
    name: 'files',
    summary: null,
    description: null,
    nameOverride: null,
  );

  Operation buildOperation({
    required List<Server> servers,
    String operationId = 'uploadFile',
    Set<QueryParameter> queryParameters = const {},
  }) => Operation(
    operationId: operationId,
    context: Context.initial(),
    tags: {tag},
    isDeprecated: false,
    path: '/files',
    method: HttpMethod.post,
    headers: const {},
    queryParameters: queryParameters,
    pathParameters: const {},
    cookieParameters: const {},
    responses: const {},
    securitySchemes: const {},
    servers: servers,
    nameOverride: null,
    summary: null,
    description: null,
    requestBody: null,
  );

  Class generateClass(
    Set<Operation> operations, {
    TransportBackendGenerator backendGenerator = const DioBackendGenerator(),
  }) {
    final nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    return ApiClientGenerator(
      nameManager: nameManager,
      package: 'test_package',
      backendGenerator: backendGenerator,
      defaultsCache: OperationDefaultsCache(
        nameManager: nameManager,
        package: 'test_package',
      ),
    ).generateClass(operations, tag, const [
      Server(
        url: 'https://api.example.com',
        name: null,
        description: null,
        variables: [],
      ),
    ]);
  }

  String emit(Class generatedClass) {
    final library = Library((b) => b..body.add(generatedClass));
    final emitter = DartEmitter(useNullSafetySyntax: true);
    return collapseWhitespace(format('${library.accept(emitter)}'));
  }

  test('single server is the default and serverUrl replaces it', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: 'https://upload.example.com/v1',
            name: null,
            description: null,
            variables: [],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(
        r'https://upload.example.com/v1',
        () => server.dio,
      );

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - https://upload.example.com/v1
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('http backend passes its client getter to the override', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: 'https://upload.example.com/v1',
            name: null,
            description: null,
            variables: [],
          ),
        ],
      ),
    }, backendGenerator: const HttpBackendGenerator());

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(
        r'https://upload.example.com/v1',
        () => server.client,
      );

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - https://upload.example.com/v1
  Future<TonikResult<void, Response>> uploadFile({
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('variables in the default URL use their default values', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: '{scheme}://{region}.example.com',
            name: null,
            description: null,
            variables: [
              ServerVariable(
                name: 'scheme',
                defaultValue: 'https',
                enumValues: null,
                description: null,
              ),
              ServerVariable(
                name: 'region',
                defaultValue: 'us',
                enumValues: ['us', 'eu'],
                description: null,
              ),
            ],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(
        r'https://us.example.com',
        () => server.dio,
      );

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - {scheme}://{region}.example.com
  ///   - scheme (default: https)
  ///   - region (default: us, allowed: us, eu)
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('relative server resolves against the URL of the API server', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: '/{version}/upload',
            name: null,
            description: null,
            variables: [
              ServerVariable(
                name: 'version',
                defaultValue: 'v2',
                enumValues: null,
                description: null,
              ),
            ],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(
        Uri.parse(server.baseUrl).resolve(r'/v2/upload').toString(),
        () => server.dio,
      );

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - /{version}/upload
  ///   - version (default: v2)
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('several servers make serverUrl required', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: 'https://live.example.com',
            name: null,
            description: null,
            variables: [],
          ),
          Server(
            url: 'https://test.example.com',
            name: null,
            description: null,
            variables: [],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(server.baseUrl, () => server.dio);

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - https://live.example.com
  /// - https://test.example.com
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    required String serverUrl,
    TonikCancellation? cancellation,
  }) async => UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor)(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('several relative servers resolve the selected serverUrl', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(url: '/a', name: null, description: null, variables: []),
          Server(url: '/b', name: null, description: null, variables: []),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(server.baseUrl, () => server.dio);

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - /a
  /// - /b
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    required String serverUrl,
    TonikCancellation? cancellation,
  }) async => UploadFile(
    resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl),
    this._uploadFile.clientAccessor,
  )(cancellation: cancellation);
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('operations without their own servers do not store the server', () {
    final generatedClass = generateClass({
      buildOperation(operationId: 'listFiles', servers: const []),
    });

    const expected = '''
class FilesApi {
  FilesApi(Server server)
    : _listFiles = ListFiles(server.baseUrl, () => server.dio);

  final ListFiles _listFiles;

  Future<TonikResult<void, Response<Object?>>> listFiles({
    TonikCancellation? cancellation,
  }) async => this._listFiles(cancellation: cancellation);
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('only operations with their own servers get serverUrl', () {
    final generatedClass = generateClass({
      buildOperation(operationId: 'listFiles', servers: const []),
      buildOperation(
        servers: const [
          Server(
            url: 'https://upload.example.com',
            name: null,
            description: null,
            variables: [],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _listFiles = ListFiles(server.baseUrl, () => server.dio),
      _uploadFile = UploadFile(
        r'https://upload.example.com',
        () => server.dio,
      );

  final Server _$server;

  final ListFiles _listFiles;

  final UploadFile _uploadFile;

  Future<TonikResult<void, Response<Object?>>> listFiles({
    TonikCancellation? cancellation,
  }) async => this._listFiles(cancellation: cancellation);

  /// Servers, selected with [serverUrl]:
  /// - https://upload.example.com
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('API parameter called serverUrl gets a suffix', () {
    final context = Context.initial();
    final generatedClass = generateClass({
      buildOperation(
        queryParameters: {
          QueryParameterObject(
            name: 'serverUrl',
            rawName: 'serverUrl',
            description: null,
            isRequired: true,
            isDeprecated: false,
            allowEmptyValue: false,
            serialization: const QueryParameterStyle(
              encoding: QueryParameterEncoding.form,
              explode: true,
              allowReserved: false,
            ),
            model: StringModel(context: context),
            context: context,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
          ),
        },
        servers: const [
          Server(
            url: 'https://upload.example.com',
            name: null,
            description: null,
            variables: [],
          ),
        ],
      ),
    });

    const expected = r'''
class FilesApi {
  FilesApi(Server server)
    : _$server = server,
      _uploadFile = UploadFile(
        r'https://upload.example.com',
        () => server.dio,
      );

  final Server _$server;

  final UploadFile _uploadFile;

  /// Servers, selected with [serverUrl]:
  /// - https://upload.example.com
  Future<TonikResult<void, Response<Object?>>> uploadFile({
    required String serverUrlQuery,
    String? serverUrl,
    TonikCancellation? cancellation,
  }) async => (serverUrl == null
      ? this._uploadFile
      : UploadFile(resolveServerUrl(serverUrl, baseUrl: this._$server.baseUrl), this._uploadFile.clientAccessor))(
    serverUrlQuery: serverUrlQuery,
    cancellation: cancellation,
  );
}
''';
    expect(emit(generatedClass), collapseWhitespace(format(expected)));
  });

  test('docs keep multiline server and variable descriptions in comments', () {
    final generatedClass = generateClass({
      buildOperation(
        servers: const [
          Server(
            url: 'https://{region}.example.com',
            name: null,
            description: 'Regional server\nfor uploads',
            variables: [
              ServerVariable(
                name: 'region',
                defaultValue: 'us',
                enumValues: ['us', 'eu'],
                description: 'Upload region\nclosest to you',
              ),
            ],
          ),
        ],
      ),
    });

    expect(generatedClass.methods.single.docs, [
      '/// Servers, selected with [serverUrl]:',
      '/// - https://{region}.example.com: Regional server',
      '/// for uploads',
      '///   - region (default: us, allowed: us, eu): Upload region',
      '/// closest to you',
    ]);
  });
}
