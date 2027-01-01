import 'dart:convert';

import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/doc_comment_formatter.dart';

const _jsonEncoder = JsonEncoder.withIndent('  ', _encodeNonFinite);

// JSON has no infinity or NaN, so JsonEncoder passes them on to this callback.
Object? _encodeNonFinite(Object? value) =>
    value is double ? value.toString() : value;

List<String> formatDocsWithExamples(
  String? description,
  List<Example> examples,
) {
  final descriptionDocs = formatDocComment(description);
  final exampleDocs = formatExamplesAsDocs(examples);
  return [
    ...descriptionDocs,
    if (descriptionDocs.isNotEmpty && exampleDocs.isNotEmpty) '///',
    ...exampleDocs,
  ];
}

List<String> formatExamplesAsDocs(List<Example> examples) {
  if (examples.isEmpty) return const [];

  final entries = <List<String>>[];
  for (final example in examples) {
    final entry = _formatExample(example);
    if (entry != null) entries.add(entry);
  }

  if (entries.isEmpty) return const [];

  final result = <String>[];
  for (var i = 0; i < entries.length; i++) {
    if (i > 0) result.add('///');
    result.addAll(entries[i]);
  }
  return result;
}

List<String>? _formatExample(Example example) {
  String? sanitized(String? text) =>
      text == null ? null : sanitizeDocText(text);

  final name = sanitized(example.name);
  final summary = switch (sanitized(example.summary)) {
    null || '' => null,
    final s => s,
  };
  final description = switch (sanitized(example.description)) {
    null || '' => null,
    final s => s,
  };

  final serializedValue = sanitized(example.serializedValue);

  if (example case DataExample(value: null, serializedValue: null)
      when name == null && summary == null && description == null) {
    return null;
  }

  final lines = formatDocComment(_heading(name: name, summary: summary));

  if (description != null) {
    for (final line in description.split('\n')) {
      if (line.isEmpty) {
        lines.add('///');
      } else {
        // Escape a line that would open a markdown fenced code block,
        // otherwise the example's own fence below would render as content.
        final escaped = line.startsWith('```') ? r'\' + line : line;
        lines.add('/// $escaped');
      }
    }
    lines.add('///');
  }

  if (example case DataExample(:final value)) {
    lines.addAll(_renderValue(value));
  }
  if (serializedValue != null) {
    lines
      ..add('/// Serialized:')
      ..addAll(_renderFence(serializedValue, ''));
  }
  return lines;
}

String _heading({required String? name, required String? summary}) {
  final buf = StringBuffer('**Example**');
  if (name != null) {
    buf.write(' "$name"');
  }
  if (summary != null) {
    buf.write(' — $summary');
  }
  buf.write(':');
  return buf.toString();
}

List<String> _renderValue(Object? value) => value is String
    ? _renderFence(sanitizeDocText(value), '')
    : _renderFence(sanitizeDocText(_jsonEncoder.convert(value)), 'json');

List<String> _renderFence(String payload, String fenceLang) {
  final fenceLen = _maxBacktickRun(payload) + 1;
  final fence = '`' * (fenceLen < 3 ? 3 : fenceLen);

  final lines = <String>['/// $fence$fenceLang'];
  for (final line in payload.split('\n')) {
    lines.add(line.isEmpty ? '///' : '/// $line');
  }
  lines.add('/// $fence');
  return lines;
}

int _maxBacktickRun(String s) {
  var max = 0;
  var current = 0;
  for (var i = 0; i < s.length; i++) {
    if (s.codeUnitAt(i) == 0x60) {
      current++;
      if (current > max) max = current;
    } else {
      current = 0;
    }
  }
  return max;
}
