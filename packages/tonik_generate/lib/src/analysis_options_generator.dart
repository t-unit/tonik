import 'package:tonik_generate/src/generated_artifact_writer.dart';

void generateAnalysisOptions({
  required String outputDirectory,
  required String package,
}) {
  const content = '''
include: package:lints/recommended.yaml

analyzer:
  errors:
    lines_longer_than_80_chars: ignore
    unnecessary_raw_strings: ignore
    unnecessary_brace_in_string_interps: ignore
    no_leading_underscores_for_local_identifiers: ignore
    cascade_invocations: ignore
    deprecated_member_use_from_same_package: ignore
    no_leading_underscores_for_library_prefixes: ignore
    unused_import: ignore
    prefer_is_empty: ignore
    unnecessary_nullable_for_final_variable_declarations: ignore
    dead_code: ignore
    unnecessary_this: ignore
    unintended_html_in_doc_comment: ignore
    doc_directive_unknown: ignore
''';

  writeGeneratedArtifact(
    outputDirectory: outputDirectory,
    package: package,
    relativePath: 'analysis_options.yaml',
    content: content,
  );
}
