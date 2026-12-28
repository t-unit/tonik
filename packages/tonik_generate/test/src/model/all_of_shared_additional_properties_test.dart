import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late Context context;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() => context = Context.initial());

  Class generate(AllOfModel model) => AllOfGenerator(
    nameManager: NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    ),
    package: 'example',
    stableModelSorter: StableModelSorter(),
  ).generateClass(model);

  Property property(String name, Model model) => Property(
    name: name,
    nameOverride: null,
    description: null,
    model: model,
    isRequired: false,
    isNullable: false,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
    examples: const [],
    defaultValue: null,
  );

  ClassModel object(
    String name, {
    List<Property> properties = const [],
    List<PatternProperty> patternProperties = const [],
  }) => ClassModel(
    name: name,
    properties: properties,
    patternProperties: patternProperties,
    context: context,
    additionalPropertiesPolicy: null,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ClassModel details() => object(
    'Details',
    properties: [property('name', StringModel(context: context))],
  );

  ClassModel extra() => object(
    'Extra',
    properties: [property('level', IntegerModel(context: context))],
  );

  AllOfModel allOf(List<Model> models, {required Model additionalProperties}) =>
      AllOfModel(
        name: 'Combined',
        models: models,
        ownMember: null,
        context: context,
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: additionalProperties,
          origin: AdditionalPropertiesOrigin.explicit,
        ),
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

  void expectConstructor(Class generated, String name, String expected) {
    final actual = Class(
      (b) => b
        ..name = generated.name
        ..constructors.add(
          generated.constructors.singleWhere((c) => c.name == name),
        ),
    ).accept(DartEmitter(useNullSafetySyntax: true)).toString();
    expect(
      collapseWhitespace(format(actual)),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  void expectMethod(Class generated, String name, String expected) {
    final actual = Class(
      (b) => b
        ..name = generated.name
        ..methods.add(generated.methods.singleWhere((m) => m.name == name)),
    ).accept(DartEmitter(useNullSafetySyntax: true)).toString();
    expect(
      collapseWhitespace(format(actual)),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  AllOfModel withInheritedProperty() => allOf([
    object(
      'Parent',
      properties: [
        property('id', StringModel(context: context)),
        property('details', details()),
      ],
    ),
  ], additionalProperties: extra());

  AllOfModel withInheritedPattern() => allOf([
    object(
      'Parent',
      patternProperties: [
        PatternProperty(
          pattern: '^part_',
          isUnicode: true,
          model: details(),
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
        ),
      ],
    ),
  ], additionalProperties: extra());

  group('an inherited property that is an object', () {
    test('is also decoded into additionalProperties', () {
      expectConstructor(generate(withInheritedProperty()), 'fromJson', r'''
        factory Combined.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Combined');
          const _$knownKeys = {r'id'};
          const _$sharedKeys = {r'details'};
          final _$additional = <String, Extra>{};
          for (final _$entry in _$map.entries) {
            if (!_$knownKeys.contains(_$entry.key) &&
                (!_$sharedKeys.contains(_$entry.key) ||
                    _$entry.value is Map<String, Object?>)) {
              _$additional[_$entry.key] = Extra.fromJson(_$entry.value);
            }
          }
          return Combined(
            parent: Parent.fromJson(json),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('is merged with its additionalProperties entry in toJson', () {
      expectMethod(generate(withInheritedProperty()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$parentJson = this.parent.toJson();
          if (_$parentJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected parent.toJson() to return Map<String, Object?>, got ${_$parentJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$parentJson);
          const _$knownKeys = {r'id'};
          const _$sharedKeys = {r'details'};
          for (final _$k in this.additionalProperties.keys) {
            if (_$knownKeys.contains(_$k)) {
              throw EncodingException(
                r'Additional property keys must not collide with declared wire keys of Combined',
              );
            }
          }
          mergeAdditionalJson(
            _$map,
            this.additionalProperties.map((k, v) => MapEntry(k, v.toJson())),
            isShared: _$sharedKeys.contains,
          );
          return _$map;
        }
      ''');
    });
  });

  group('an inherited pattern whose values are objects', () {
    test('is also decoded into additionalProperties', () {
      expectConstructor(generate(withInheritedPattern()), 'fromJson', r'''
        factory Combined.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Combined');
          final _$additional = <String, Extra>{};
          for (final _$entry in _$map.entries) {
            if (!_$partPropertiesPattern.hasMatch(_$entry.key) ||
                _$entry.value is Map<String, Object?>) {
              _$additional[_$entry.key] = Extra.fromJson(_$entry.value);
            }
          }
          return Combined(
            parent: Parent.fromJson(json),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('is merged with its additionalProperties entries in toJson', () {
      expectMethod(generate(withInheritedPattern()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$parentJson = this.parent.toJson();
          if (_$parentJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected parent.toJson() to return Map<String, Object?>, got ${_$parentJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$parentJson);
          mergeAdditionalJson(
            _$map,
            this.additionalProperties.map((k, v) => MapEntry(k, v.toJson())),
            isShared: _$partPropertiesPattern.hasMatch,
          );
          return _$map;
        }
      ''');
    });
  });

  test('an inherited property and pattern are both merged in toJson', () {
    final model = allOf([
      object(
        'Parent',
        properties: [property('details', details())],
        patternProperties: [
          PatternProperty(
            pattern: '^part_',
            isUnicode: true,
            model: details(),
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
          ),
        ],
      ),
    ], additionalProperties: extra());

    expectMethod(generate(model), 'toJson', r'''
      @override
      Object? toJson() {
        final _$map = <String, Object?>{};
        final _$parentJson = this.parent.toJson();
        if (_$parentJson is! Map<String, Object?>) {
          throw EncodingException(
            'Expected parent.toJson() to return Map<String, Object?>, got ${_$parentJson.runtimeType}',
          );
        }
        mergeJsonObject(_$map, _$parentJson);
        const _$sharedKeys = {r'details'};
        mergeAdditionalJson(
          _$map,
          this.additionalProperties.map((k, v) => MapEntry(k, v.toJson())),
          isShared: (_$k) =>
              _$sharedKeys.contains(_$k) ||
              _$partPropertiesPattern.hasMatch(_$k),
        );
        return _$map;
      }
    ''');
  });

  group('untyped additionalProperties', () {
    test('leave out an inherited property that is an object', () {
      final model = allOf([
        object('Parent', properties: [property('details', details())]),
      ], additionalProperties: AnyModel(context: context));

      expectConstructor(generate(model), 'fromJson', r'''
        factory Combined.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Combined');
          const _$knownKeys = {r'details'};
          final _$additional = <String, Object?>{};
          for (final _$entry in _$map.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              _$additional[_$entry.key] = _$entry.value;
            }
          }
          return Combined(
            parent: Parent.fromJson(json),
            additionalProperties: _$additional,
          );
        }
      ''');
    });
  });
}
