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

  AllOfModel allOf(
    List<Model> models, {
    required Model additionalProperties,
    required ClassModel? ownMember,
  }) => AllOfModel(
    name: 'Combined',
    models: models,
    ownMember: ownMember,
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

  AllOfModel withOwnMember() {
    final parent = object(
      'Parent',
      properties: [property('id', StringModel(context: context))],
    );
    final own = object(
      'Own',
      properties: [property('owner', StringModel(context: context))],
      patternProperties: [
        PatternProperty(
          pattern: '^x-',
          isUnicode: true,
          model: StringModel(context: context),
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
        ),
      ],
    );
    return allOf(
      [parent, own],
      ownMember: own,
      additionalProperties: StringModel(context: context),
    );
  }

  test('fromJson leaves only own keys out of additionalProperties', () {
    expectConstructor(generate(withOwnMember()), 'fromJson', r'''
      factory Combined.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Combined');
        const _$knownKeys = {r'owner'};
        final _$additional = <String, String>{};
        for (final _$entry in _$map.entries) {
          if (!_$knownKeys.contains(_$entry.key) &&
              !_$xPropertiesPattern.hasMatch(_$entry.key)) {
            _$additional[_$entry.key] = _$entry.value.decodeJsonString(
              context: r'Combined.additionalProperties',
            );
          }
        }
        return Combined(
          own: Own.fromJson(json),
          parent: Parent.fromJson(json),
          additionalProperties: _$additional,
        );
      }
    ''');
  });

  test('toJson rejects own keys in additionalProperties', () {
    expectMethod(generate(withOwnMember()), 'toJson', r'''
      @override
      Object? toJson() {
        final _$map = <String, Object?>{};
        final _$ownJson = this.own.toJson();
        if (_$ownJson is! Map<String, Object?>) {
          throw EncodingException(
            'Expected own.toJson() to return Map<String, Object?>, got ${_$ownJson.runtimeType}',
          );
        }
        mergeJsonObject(_$map, _$ownJson);
        final _$parentJson = this.parent.toJson();
        if (_$parentJson is! Map<String, Object?>) {
          throw EncodingException(
            'Expected parent.toJson() to return Map<String, Object?>, got ${_$parentJson.runtimeType}',
          );
        }
        mergeJsonObject(_$map, _$parentJson);
        const _$knownKeys = {r'owner'};
        for (final _$k in this.additionalProperties.keys) {
          if (_$knownKeys.contains(_$k) || _$xPropertiesPattern.hasMatch(_$k)) {
            throw EncodingException(
              r'Keys of Combined.additionalProperties must not belong to another field',
            );
          }
        }
        const _$memberKeys = {r'id'};
        mergeAdditionalJson(
          _$map,
          this.additionalProperties,
          isMemberKey: (_$k) => _$memberKeys.contains(_$k),
        );
        return _$map;
      }
    ''');
  });
}
