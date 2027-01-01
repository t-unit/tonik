import 'package:logging/logging.dart';
import 'package:tonik_core/tonik_core.dart' as core;
import 'package:tonik_parse/src/local_json_pointer.dart';
import 'package:tonik_parse/src/model/example.dart';
import 'package:tonik_parse/src/model/header.dart';
import 'package:tonik_parse/src/model/media_type.dart';
import 'package:tonik_parse/src/model/open_api_object.dart';
import 'package:tonik_parse/src/model/parameter.dart';
import 'package:tonik_parse/src/model/reference.dart';
import 'package:tonik_parse/src/model/schema.dart';

class ExampleImporter({required final OpenApiObject openApiObject}) {
  final log = Logger('ExampleImporter');

  List<core.Example> fromSchema(Schema? schema) {
    if (schema == null) return const [];

    final result = <core.Example>[];
    if (schema.example != null) {
      result.add(
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          value: schema.example,
          serializedValue: null,
        ),
      );
    }
    if (schema.examples != null) {
      for (final value in schema.examples!) {
        result.add(
          core.DataExample(
            name: null,
            summary: null,
            description: null,
            value: value,
            serializedValue: null,
          ),
        );
      }
    }
    return result;
  }

  List<core.Example> fromMediaType(MediaType media) {
    final mediaLevel = _mergeMediaLevel(
      example: media.example,
      examples: media.examples,
    );
    if (mediaLevel.isNotEmpty) return mediaLevel;
    return fromSchema(media.schema);
  }

  List<core.Example> fromParameter(Parameter parameter) {
    final paramLevel = _mergeMediaLevel(
      example: parameter.example,
      examples: parameter.examples,
    );
    if (paramLevel.isNotEmpty) return paramLevel;
    return fromSchema(parameter.schema);
  }

  List<core.Example> fromHeader(Header header) {
    final headerLevel = _mergeMediaLevel(
      example: header.example,
      examples: header.examples,
    );
    if (headerLevel.isNotEmpty) return headerLevel;
    return fromSchema(header.schema);
  }

  List<core.Example> _mergeMediaLevel({
    required Object? example,
    required Map<String, ReferenceWrapper<Example>>? examples,
  }) {
    final result = <core.Example>[];
    if (example != null) {
      result.add(
        core.DataExample(
          name: null,
          summary: null,
          description: null,
          value: example,
          serializedValue: null,
        ),
      );
    }
    if (examples != null) {
      for (final entry in examples.entries) {
        final wrapper = entry.value;
        // OAS 3.1+: a Reference's summary/description override the target's.
        final summaryOverride = wrapper is Reference<Example>
            ? wrapper.summary
            : null;
        final descriptionOverride = wrapper is Reference<Example>
            ? wrapper.description
            : null;
        final resolved = _resolveExample(wrapper, <String>[]);
        if (resolved == null) continue;
        final converted = _convert(
          name: entry.key,
          example: resolved,
          summaryOverride: summaryOverride,
          descriptionOverride: descriptionOverride,
        );
        if (converted != null) {
          result.add(converted);
        }
      }
    }
    return result;
  }

  Example? _resolveExample(
    ReferenceWrapper<Example> wrapper,
    List<String> chain,
  ) {
    switch (wrapper) {
      case Reference<Example>():
        if (isExternalReference(wrapper.ref)) return null;
        final pointer = LocalJsonPointer.parse(wrapper.ref);
        if (chain.contains(pointer.reference)) {
          final cycleChain = [...chain, pointer.reference];
          throw ArgumentError(
            'Cyclic example reference: ${cycleChain.join(" -> ")}',
          );
        }

        final refExample = _lookup(pointer);
        if (refExample == null) return null;
        return _resolveExample(refExample, [...chain, pointer.reference]);

      case InlinedObject<Example>():
        return wrapper.object;
    }
  }

  ReferenceWrapper<Example>? _lookup(LocalJsonPointer pointer) {
    final name = pointer.componentName('examples');
    if (name != null) {
      return openApiObject.components?.examples?[name] ??
          (throw ArgumentError('Example $name not found'));
    }

    final target = pointer.resolve(openApiObject.source);
    if (target is! Map<String, dynamic>) {
      log.warning(
        'Skipping example reference ${pointer.reference} - '
        'the target is not an Example Object.',
      );
      return null;
    }
    return ReferenceWrapper<Example>.fromJson(target);
  }

  core.Example? _convert({
    required String name,
    required Example example,
    String? summaryOverride,
    String? descriptionOverride,
  }) {
    final summary = summaryOverride ?? example.summary;
    final description = descriptionOverride ?? example.description;
    final serializedValue = example.serializedValue;

    if (example.hasExplicitDataValue || example.hasExplicitValue) {
      return core.DataExample(
        name: name,
        summary: summary,
        description: description,
        value: example.hasExplicitDataValue ? example.dataValue : example.value,
        serializedValue: serializedValue,
      );
    }

    if (serializedValue != null) {
      return core.SerializedExample(
        name: name,
        summary: summary,
        description: description,
        serializedValue: serializedValue,
      );
    }

    // tonik doesn't fetch externalValue URLs; drop silently when it is the
    // only payload.
    if (example.externalValue == null) {
      log.warning(
        'Skipping Example "$name" - none of `value`, `dataValue`, '
        '`serializedValue`, or `externalValue` is set.',
      );
    }
    return null;
  }
}
