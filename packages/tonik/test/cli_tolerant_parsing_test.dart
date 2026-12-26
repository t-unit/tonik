import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';

void main() {
  test('generates a package from a slightly invalid YAML document', () async {
    final parser = await Isolate.resolvePackageUri(
      Uri.parse('package:tonik/src/config/cli_parser.dart'),
    );
    final executable = parser!.resolve('../../../bin/tonik.dart').toFilePath();
    final packageConfig = (await Isolate.packageConfig)!.toFilePath();
    final directory = Directory.systemTemp.createTempSync('tonik_tolerant_');
    addTearDown(() => directory.deleteSync(recursive: true));
    File(path.join(directory.path, 'openapi.yaml')).writeAsStringSync('''
openapi: 3.1
info:
  title: Test API
  version: 1.5
paths: {}
components:
  schemas:
    Pet:
      type: object
      properties:
        name:
          type: string
          required: true
      examples:
        cat:
          value:
            name: Tom
''');

    final result = await Process.run(Platform.resolvedExecutable, [
      '--packages=$packageConfig',
      executable,
      '--spec',
      'openapi.yaml',
      '--package-name',
      'test_api',
    ], workingDirectory: directory.path);

    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    expect(
      File(
        path.join(
          directory.path,
          'test_api',
          'lib',
          'src',
          'model',
          'pet.dart',
        ),
      ).existsSync(),
      isTrue,
    );
  });
}
