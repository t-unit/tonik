import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late OneOfGenerator generator;
  late Context context;
  late ClassModel failure;
  late ClassModel success;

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
    required List<DiscriminatedModel> members,
    required Map<String, String> aliases,
  }) {
    final classes = generator.generateClasses(
      OneOfModel(
        name: 'Result',
        models: members,
        discriminator: 'success',
        discriminatorAliases: aliases,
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
      Library((b) => b..body.addAll(classes)).accept(emitter).toString(),
    );
  }

  setUp(() {
    final sorter = StableModelSorter();
    generator = OneOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: sorter,
      ),
      package: 'example',
      stableModelSorter: sorter,
    );
    context = Context.initial();
    failure = classWithTag('Failure', BooleanModel(context: context));
    success = classWithTag('Success', BooleanModel(context: context));
  });

  test('fromJson matches true and false as text and as JSON booleans', () {
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'false', model: failure),
        (discriminatorValue: 'true', model: success),
      ],
      aliases: const {},
    );

    const expectedMethod = r'''
      factory Result.fromJson(Object? json) {
        final _$discriminator = json is Map<String, Object?>
            ? json[r'success']
            : null;
        final _$result = switch (_$discriminator) {
          r'false' || false => ResultFailure(Failure.fromJson(json)),
          r'true' || true => ResultSuccess(Success.fromJson(json)),
          _ => null,
        };
        if (_$result != null) {
          return _$result;
        }
        try {
          return ResultFailure(Failure.fromJson(json));
        } on Object catch (_) {}
        try {
          return ResultSuccess(Success.fromJson(json));
        } on Object catch (_) {}
        throw JsonDecodingException(r'Invalid JSON for Result');
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('fromJson matches a JSON boolean when true is an alias', () {
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'no', model: failure),
        (discriminatorValue: 'yes', model: success),
      ],
      aliases: const {'true': 'yes'},
    );

    const expectedMethod = r'''
      factory Result.fromJson(Object? json) {
        final _$discriminator = json is Map<String, Object?>
            ? json[r'success']
            : null;
        final _$result = switch (_$discriminator) {
          r'no' => ResultFailure(Failure.fromJson(json)),
          r'yes' || r'true' || true => ResultSuccess(Success.fromJson(json)),
          _ => null,
        };
        if (_$result != null) {
          return _$result;
        }
        try {
          return ResultFailure(Failure.fromJson(json));
        } on Object catch (_) {}
        try {
          return ResultSuccess(Success.fromJson(json));
        } on Object catch (_) {}
        throw JsonDecodingException(r'Invalid JSON for Result');
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson adds the tag as a boolean when members declare a boolean', () {
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'false', model: failure),
        (discriminatorValue: 'true', model: success),
      ],
      aliases: const {},
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final (dynamic _$json, Object? _$discriminator) = switch (this) {
          ResultFailure(:final value) => (value.toJson(), false),
          ResultSuccess(:final value) => (value.toJson(), true),
        };
        if (_$discriminator != null && _$json is Map<String, Object?>) {
          final _$map = <String, Object?>{..._$json};
          _$map.putIfAbsent(r'success', () => _$discriminator);
          return _$map;
        }
        return _$json;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson adds the tag as text when members declare a string', () {
    failure = classWithTag('Failure', StringModel(context: context));
    success = classWithTag('Success', StringModel(context: context));
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'false', model: failure),
        (discriminatorValue: 'true', model: success),
      ],
      aliases: const {},
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final (dynamic _$json, String? _$discriminator) = switch (this) {
          ResultFailure(:final value) => (value.toJson(), r'false'),
          ResultSuccess(:final value) => (value.toJson(), r'true'),
        };
        if (_$discriminator != null && _$json is Map<String, Object?>) {
          final _$map = <String, Object?>{..._$json};
          _$map.putIfAbsent(r'success', () => _$discriminator);
          return _$map;
        }
        return _$json;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson picks the tag type of each member on its own', () {
    failure = classWithTag('Failure', StringModel(context: context));
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'false', model: failure),
        (discriminatorValue: 'true', model: success),
      ],
      aliases: const {},
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final (dynamic _$json, Object? _$discriminator) = switch (this) {
          ResultFailure(:final value) => (value.toJson(), r'false'),
          ResultSuccess(:final value) => (value.toJson(), true),
        };
        if (_$discriminator != null && _$json is Map<String, Object?>) {
          final _$map = <String, Object?>{..._$json};
          _$map.putIfAbsent(r'success', () => _$discriminator);
          return _$map;
        }
        return _$json;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('toJson finds a boolean tag behind an alias and inside an allOf', () {
    failure = classWithTag(
      'Failure',
      AliasModel(
        name: 'Flag',
        model: BooleanModel(context: context),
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
    final inherited = AllOfModel(
      name: 'Success',
      models: [classWithTag('Base', BooleanModel(context: context))],
      additionalPropertiesPolicy: null,
      context: context,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );
    final generatedCode = generateResult(
      members: [
        (discriminatorValue: 'false', model: failure),
        (discriminatorValue: 'true', model: inherited),
      ],
      aliases: const {},
    );

    const expectedMethod = r'''
      @override
      Object? toJson() {
        final (dynamic _$json, Object? _$discriminator) = switch (this) {
          ResultFailure(:final value) => (value.toJson(), false),
          ResultSuccess(:final value) => (value.toJson(), true),
        };
        if (_$discriminator != null && _$json is Map<String, Object?>) {
          final _$map = <String, Object?>{..._$json};
          _$map.putIfAbsent(r'success', () => _$discriminator);
          return _$map;
        }
        return _$json;
      }
''';

    expect(
      collapseWhitespace(generatedCode),
      contains(collapseWhitespace(expectedMethod)),
    );
  });
}
