import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AnyOfGenerator generator;
  late Context context;

  final emitter = DartEmitter(useNullSafetySyntax: true);
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  ClassModel classWithTag(String name, Model tagModel) => ClassModel(
    name: name,
    properties: [
      Property(
        name: 'success',
        model: tagModel,
        isRequired: false,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      ),
    ],
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  String generateResult({
    required ClassModel failure,
    required ClassModel success,
  }) {
    final result = generator.generateClass(
      AnyOfModel(
        name: 'Result',
        models: [
          (discriminatorValue: 'false', model: failure),
          (discriminatorValue: 'true', model: success),
        ],
        discriminator: 'success',
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      ),
    );
    return format(
      Library((b) => b..body.add(result)).accept(emitter).toString(),
    );
  }

  setUp(() {
    final sorter = StableModelSorter();
    generator = AnyOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: sorter,
      ),
      package: 'example',
      stableModelSorter: sorter,
    );
    context = Context.initial();
  });

  test('toJson adds the tag as a boolean when members declare a boolean', () {
    final generatedCode = generateResult(
      failure: classWithTag('Failure', BooleanModel(context: context)),
      success: classWithTag('Success', BooleanModel(context: context)),
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final _$values = <Object?>{};
        final _$mapValues = <Map<String, Object?>>[];
        Object? _$discriminatorValue;
        if (this.failure != null) {
          final Object? _$failureJson = this.failure!.toJson();
          if (_$failureJson is Map<String, Object?>) {
            _$mapValues.add(_$failureJson);
            _$discriminatorValue ??= false;
          } else {
            _$values.add(_$failureJson);
          }
        }
        if (this.success != null) {
          final Object? _$successJson = this.success!.toJson();
          if (_$successJson is Map<String, Object?>) {
            _$mapValues.add(_$successJson);
            _$discriminatorValue ??= true;
          } else {
            _$values.add(_$successJson);
          }
        }
        if (_$values.isEmpty && _$mapValues.isEmpty) return null;
        if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
          throw EncodingException(
            r'Mixed encoding not supported for Result: cannot encode both simple and complex values',
          );
        }
        if (_$values.isNotEmpty) {
          return _$values.first;
        }
        if (_$mapValues.isNotEmpty) {
          final _$map = <String, Object?>{};
          for (final _$m in _$mapValues) {
            mergeJsonObject(_$map, _$m);
          }
          final _$discValue = _$discriminatorValue;
          if (_$discValue != null) {
            _$map.putIfAbsent(r'success', () => _$discValue);
          }
          return _$map;
        }
        return null;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson adds the tag as text when members declare a string', () {
    final generatedCode = generateResult(
      failure: classWithTag('Failure', StringModel(context: context)),
      success: classWithTag('Success', StringModel(context: context)),
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final _$values = <Object?>{};
        final _$mapValues = <Map<String, Object?>>[];
        String? _$discriminatorValue;
        if (this.failure != null) {
          final Object? _$failureJson = this.failure!.toJson();
          if (_$failureJson is Map<String, Object?>) {
            _$mapValues.add(_$failureJson);
            _$discriminatorValue ??= r'false';
          } else {
            _$values.add(_$failureJson);
          }
        }
        if (this.success != null) {
          final Object? _$successJson = this.success!.toJson();
          if (_$successJson is Map<String, Object?>) {
            _$mapValues.add(_$successJson);
            _$discriminatorValue ??= r'true';
          } else {
            _$values.add(_$successJson);
          }
        }
        if (_$values.isEmpty && _$mapValues.isEmpty) return null;
        if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
          throw EncodingException(
            r'Mixed encoding not supported for Result: cannot encode both simple and complex values',
          );
        }
        if (_$values.isNotEmpty) {
          return _$values.first;
        }
        if (_$mapValues.isNotEmpty) {
          final _$map = <String, Object?>{};
          for (final _$m in _$mapValues) {
            mergeJsonObject(_$map, _$m);
          }
          final _$discValue = _$discriminatorValue;
          if (_$discValue != null) {
            _$map.putIfAbsent(r'success', () => _$discValue);
          }
          return _$map;
        }
        return null;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson picks the tag type of each member on its own', () {
    final generatedCode = generateResult(
      failure: classWithTag('Failure', StringModel(context: context)),
      success: classWithTag('Success', BooleanModel(context: context)),
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final _$values = <Object?>{};
        final _$mapValues = <Map<String, Object?>>[];
        Object? _$discriminatorValue;
        if (this.failure != null) {
          final Object? _$failureJson = this.failure!.toJson();
          if (_$failureJson is Map<String, Object?>) {
            _$mapValues.add(_$failureJson);
            _$discriminatorValue ??= r'false';
          } else {
            _$values.add(_$failureJson);
          }
        }
        if (this.success != null) {
          final Object? _$successJson = this.success!.toJson();
          if (_$successJson is Map<String, Object?>) {
            _$mapValues.add(_$successJson);
            _$discriminatorValue ??= true;
          } else {
            _$values.add(_$successJson);
          }
        }
        if (_$values.isEmpty && _$mapValues.isEmpty) return null;
        if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
          throw EncodingException(
            r'Mixed encoding not supported for Result: cannot encode both simple and complex values',
          );
        }
        if (_$values.isNotEmpty) {
          return _$values.first;
        }
        if (_$mapValues.isNotEmpty) {
          final _$map = <String, Object?>{};
          for (final _$m in _$mapValues) {
            mergeJsonObject(_$map, _$m);
          }
          final _$discValue = _$discriminatorValue;
          if (_$discValue != null) {
            _$map.putIfAbsent(r'success', () => _$discValue);
          }
          return _$map;
        }
        return null;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });
}
