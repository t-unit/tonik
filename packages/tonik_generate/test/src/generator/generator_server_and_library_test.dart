import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/generator.dart';

void main() {
  group('Generator server and library', () {
    late Directory tempDir;
    late Context ctx;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      ctx = Context.initial();
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test('generates server file and library exports', () async {
      final servers = {
        const Server(
          url: 'https://api.example.com',
          name: null,
          description: 'Prod',
          variables: [],
        ),
        const Server(
          url: 'https://staging.example.com',
          name: null,
          description: 'Staging',
          variables: [],
        ),
      };

      final models = <Model>{
        ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: ctx,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      };

      final apiDoc = ApiDocument(
        title: 'Test',
        version: '0.0.1',
        description: 'Test',
        models: models,
        responseHeaders: const {},
        requestHeaders: const {},
        servers: servers,
        operations: const {},
        responses: const <Response>{},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        requestBodies: const {},
        summary: null,
        contact: null,
        license: null,
        termsOfService: null,
        externalDocs: null,
      );

      const packageName = 'test_package';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final serverDir = path.join(
        tempDir.path,
        packageName,
        'lib',
        'src',
        'server',
      );
      expect(Directory(serverDir).existsSync(), isTrue);
      expect(Directory(serverDir).listSync().length, 1);

      final libraryFile = File(
        path.join(tempDir.path, packageName, 'lib', '$packageName.dart'),
      );
      expect(libraryFile.existsSync(), isTrue);
      final content = libraryFile.readAsStringSync();
      expect(content.contains('library;'), isTrue);
      expect(content.contains("export 'src/model/user.dart';"), isTrue);
    });
  });
}
