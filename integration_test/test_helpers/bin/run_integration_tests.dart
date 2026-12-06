import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test_helpers/test_helpers.dart';

/// Runs complete packages in one process, owning one fresh JVM at a time.
Future<void> main(List<String> arguments) async {
  final separator = arguments.indexOf('--');
  final packageArguments = separator < 0
      ? arguments
      : arguments.take(separator);
  final testArguments = separator < 0
      ? <String>[]
      : arguments.skip(separator + 1).toList();
  if (packageArguments.isEmpty) {
    stderr.writeln(
      'Usage: run_integration_tests.dart <package>... [-- <dart test arguments>...]',
    );
    exitCode = 64;
    return;
  }

  final initialDirectory = Directory.current;
  final packages = [
    for (final package in packageArguments)
      path.normalize(path.absolute(package)),
  ];
  String? runnerSource;
  try {
    for (final package in packages) {
      Directory.current = package;
      stdout.writeln(
        'Testing ${path.relative(package, from: initialDirectory.path)}',
      );
      _reuseRunner(runnerSource, package);
      await _runPackage(testArguments);
      if (exitCode != 0) return;
      final compiledRunner = _runnerDirectories.any(
        (directory) => Directory(path.join(package, directory)).existsSync(),
      );
      if (compiledRunner) runnerSource ??= package;
    }
  } finally {
    Directory.current = initialDirectory;
  }
}

/// Where a package's compiled `dart test` runner is cached: by pub up to Dart
/// 3.13, by the `dart` tool itself from 3.14.
final _runnerDirectories = [
  path.join('.dart_tool', 'pub', 'bin', 'test'),
  path.join('.dart_tool', 'dartdev', 'bin', 'test'),
];

/// Copies the runner an earlier package compiled, so an identical one is not
/// compiled again for [package].
void _reuseRunner(String? source, String package) {
  if (source == null) return;
  final versions = _runnerVersions(source);
  if (versions.isEmpty || versions != _runnerVersions(package)) return;

  for (final directory in _runnerDirectories) {
    final compiled = Directory(path.join(source, directory));
    final target = Directory(path.join(package, directory));
    if (!compiled.existsSync() || target.existsSync()) continue;

    // Rename into place so a cancelled copy never leaves a truncated runner.
    final staging = Directory('${target.path}.$pid')
      ..createSync(recursive: true);
    for (final file in compiled.listSync(recursive: true).whereType<File>()) {
      final copy = File(
        path.join(staging.path, path.relative(file.path, from: compiled.path)),
      );
      copy.parent.createSync(recursive: true);
      file.copySync(copy.path);
    }
    staging.renameSync(target.path);
    stdout.writeln(
      'Reusing the test runner compiled for ${path.basename(source)}',
    );
  }
}

/// The resolved packages a compiled runner must share with the test files it
/// loads, or an empty string when [package] does not resolve them itself.
String _runnerVersions(String package) {
  final config = File(path.join(package, '.dart_tool', 'package_config.json'));
  if (!config.existsSync()) return '';
  if (jsonDecode(config.readAsStringSync()) case {
    'packages': final List<Object?> packages,
  }) {
    return [
      for (final entry in packages)
        if (entry case {
          'name': 'test' || 'test_api' || 'test_core',
          'rootUri': final String location,
        })
          location,
    ].join('\n');
  }
  return '';
}

/// Runs the current package with serial files and cleans up before returning.
Future<void> _runPackage(List<String> arguments) async {
  final server = ImposterServer();
  Process? tests;
  var cancelled = false;
  Future<void>? stopping;

  Future<void> cancel() => stopping ??= () async {
    cancelled = true;
    exitCode = 130;
    final child = tests;
    if (child != null) {
      child.kill(
        Platform.isWindows ? ProcessSignal.sigterm : ProcessSignal.sigint,
      );
      try {
        await child.exitCode.timeout(const Duration(seconds: 5));
      } on TimeoutException {
        child.kill(ProcessSignal.sigkill);
        await child.exitCode;
      }
    }
    await server.stop();
  }();

  final interrupt = ProcessSignal.sigint.watch().listen(
    (_) => unawaited(cancel()),
  );
  final terminate = Platform.isWindows
      ? null
      : ProcessSignal.sigterm.watch().listen((_) => unawaited(cancel()));
  final environment = <String, String>{};
  final elapsed = Stopwatch()..start();
  try {
    if (Directory('imposter').existsSync()) {
      await server.start();
      if (cancelled) return;
      environment.addAll({
        'TONIK_IMPOSTER_PORT': '${server.port}',
        'TONIK_IMPOSTER_PACKAGE': path.normalize(Directory.current.path),
      });
      stdout.writeln('Imposter started in ${elapsed.elapsedMilliseconds}ms');
    }
    tests = await Process.start(
      Platform.resolvedExecutable,
      ['test', ...arguments, '--concurrency=1'],
      environment: environment,
      mode: ProcessStartMode.inheritStdio,
    );
    if (cancelled) tests.kill();
    final result = await tests.exitCode;
    if (!cancelled) {
      exitCode = result;
      stdout.writeln(
        'Tests finished in ${elapsed.elapsedMilliseconds}ms (exit $result)',
      );
    }
  } on Object {
    if (!cancelled) rethrow;
  } finally {
    await stopping;
    await server.stop();
    await interrupt.cancel();
    await terminate?.cancel();
  }
}
