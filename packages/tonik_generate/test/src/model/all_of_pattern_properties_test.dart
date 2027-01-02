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

  PatternProperty pattern(String pattern, Model model) => PatternProperty(
    pattern: pattern,
    isUnicode: true,
    model: model,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
  );

  ClassModel object(
    String name, {
    List<String> properties = const [],
    List<PatternProperty> patternProperties = const [],
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
    bool isNullable = false,
  }) => ClassModel(
    name: name,
    properties: [
      for (final property in properties)
        Property(
          name: property,
          nameOverride: null,
          description: null,
          model: StringModel(context: context),
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
          examples: const [],
          defaultValue: null,
        ),
    ],
    patternProperties: patternProperties,
    context: context,
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: isNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AllOfModel allOf(List<Model> models) => AllOfModel(
    name: 'Combined',
    models: models,
    context: context,
    additionalPropertiesPolicy: null,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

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

  group('a member that keeps unknown keys next to its pattern', () {
    AllOfModel accountWithLabels() => allOf([
      object('Account', properties: ['id', 'name']),
      object(
        'Labels',
        patternProperties: [pattern('^x-', StringModel(context: context))],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      ),
    ]);

    test('does not send properties of another member in toJson', () {
      expectMethod(generate(accountWithLabels()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$accountJson = this.account.toJson();
          if (_$accountJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected account.toJson() to return Map<String, Object?>, got ${_$accountJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$accountJson);
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected labels.toJson() to return Map<String, Object?>, got ${_$labelsJson.runtimeType}',
            );
          }
          mergeAdditionalJson(
            _$map,
            _$labelsJson,
            memberKeys: const {r'id', r'name'},
          );
          return _$map;
        }
      ''');
    });

    test('does not send properties of another member as parameters', () {
      expectMethod(generate(accountWithLabels()), 'toParameterValue', '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([
            ObjectParameterValue(
              this.labels.parameterProperties(allowEmpty: allowEmpty)
                ..remove(r'id')
                ..remove(r'name'),
            ),
            ObjectParameterValue(
              this.account.parameterProperties(allowEmpty: allowEmpty),
            ),
          ], typeName: r'Combined');
      ''');
    });
  });

  group('a member with only additional properties', () {
    AllOfModel accountWithExtras() => allOf([
      object('Account', properties: ['id']),
      object(
        'Extras',
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: StringModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      ),
    ]);

    test('does not send properties of another member in toJson', () {
      expectMethod(generate(accountWithExtras()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$accountJson = this.account.toJson();
          if (_$accountJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected account.toJson() to return Map<String, Object?>, got ${_$accountJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$accountJson);
          final _$extrasJson = this.extras.toJson();
          if (_$extrasJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected extras.toJson() to return Map<String, Object?>, got ${_$extrasJson.runtimeType}',
            );
          }
          mergeAdditionalJson(_$map, _$extrasJson, memberKeys: const {r'id'});
          return _$map;
        }
      ''');
    });

    test('does not send properties of another member as parameters', () {
      expectMethod(generate(accountWithExtras()), 'toParameterValue', '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([
            ObjectParameterValue(
              this.extras.parameterProperties(allowEmpty: allowEmpty)
                ..remove(r'id'),
            ),
            ObjectParameterValue(
              this.account.parameterProperties(allowEmpty: allowEmpty),
            ),
          ], typeName: r'Combined');
      ''');
    });
  });

  group('a map next to a nullable member', () {
    AllOfModel accountWithExtras() => allOf([
      object('Account', properties: ['id']),
      object('Profile', properties: ['id', 'name', 'email'], isNullable: true),
      object(
        'Extras',
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: StringModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      ),
    ]);

    test('does not send properties of a present member in toJson', () {
      expectMethod(generate(accountWithExtras()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$accountJson = this.account.toJson();
          if (_$accountJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected account.toJson() to return Map<String, Object?>, got ${_$accountJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$accountJson);
          if (this.profile != null) {
            final _$profileJson = this.profile!.toJson();
            if (_$profileJson is! Map<String, Object?>) {
              throw EncodingException(
                'Expected profile.toJson() to return Map<String, Object?>, got ${_$profileJson.runtimeType}',
              );
            }
            mergeJsonObject(_$map, _$profileJson);
          }
          final _$extrasJson = this.extras.toJson();
          if (_$extrasJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected extras.toJson() to return Map<String, Object?>, got ${_$extrasJson.runtimeType}',
            );
          }
          mergeAdditionalJson(
            _$map,
            _$extrasJson,
            memberKeys: {
              r'id',
              if (this.profile != null) ...const {r'id', r'name', r'email'},
            },
          );
          return _$map;
        }
      ''');
    });

    test('does not send properties of a present member as parameters', () {
      expectMethod(generate(accountWithExtras()), 'toParameterValue', '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([
            ObjectParameterValue(
              this.extras.parameterProperties(allowEmpty: allowEmpty)
                ..remove(r'id')
                ..removeWhere(
                  (key, _) =>
                    this.profile != null &&
                    const {r'id', r'name', r'email'}.contains(key),
                ),
            ),
            ObjectParameterValue(
              this.account.parameterProperties(allowEmpty: allowEmpty),
            ),
            if (this.profile case final value?)
              ObjectParameterValue(
                value.parameterProperties(allowEmpty: allowEmpty),
              ),
          ], typeName: r'Combined');
      ''');
    });
  });

  group('a property that matches the pattern of another member', () {
    AllOfModel resourceWithLabels() => allOf([
      object('Resource', properties: ['x-id', 'x-kind', 'name']),
      object(
        'Labels',
        properties: ['x-kind'],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      ),
    ]);

    test('is sent from the property in toJson', () {
      expectMethod(generate(resourceWithLabels()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$resourceJson = this.resource.toJson();
          if (_$resourceJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected resource.toJson() to return Map<String, Object?>, got ${_$resourceJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$resourceJson);
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected labels.toJson() to return Map<String, Object?>, got ${_$labelsJson.runtimeType}',
            );
          }
          mergeAdditionalJson(_$map, _$labelsJson, memberKeys: const {r'x-id'});
          return _$map;
        }
      ''');
    });

    test('is sent from the property as a parameter', () {
      expectMethod(generate(resourceWithLabels()), 'toParameterValue', '''
        @override
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([
            ObjectParameterValue(
              this.labels.parameterProperties(allowEmpty: allowEmpty)
                ..remove(r'x-id'),
            ),
            ObjectParameterValue(
              this.resource.parameterProperties(allowEmpty: allowEmpty),
            ),
          ], typeName: r'Combined');
      ''');
    });

    test('keeps the pattern entry when only an anyOf variant has it', () {
      final choice = AnyOfModel(
        name: 'Choice',
        models: [
          (
            discriminatorValue: null,
            model: object('Ref', properties: ['x-ref']),
          ),
          (discriminatorValue: null, model: StringModel(context: context)),
        ],
        discriminator: null,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final model = allOf([...resourceWithLabels().models, choice]);

      expectMethod(generate(model), 'toJson', r'''
        @override
        Object? toJson() {
          if (this.currentEncodingShape == EncodingShape.mixed) {
            throw EncodingException(
              r'Cannot encode Combined: mixing simple values (primitives/enums) and complex types is not supported',
            );
          }
          final _$map = <String, Object?>{};
          final _$values = <Object?>[];
          var _$hasMap = false;
          final _$choiceJson = this.choice.toJson();
          if (_$choiceJson is Map<String, Object?>) {
            _$hasMap = true;
            mergeJsonObject(_$map, _$choiceJson);
          } else {
            _$values.add(_$choiceJson);
          }
          final _$resourceJson = this.resource.toJson();
          if (_$resourceJson is Map<String, Object?>) {
            _$hasMap = true;
            mergeJsonObject(_$map, _$resourceJson);
          } else {
            _$values.add(_$resourceJson);
          }
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is Map<String, Object?>) {
            _$hasMap = true;
            mergeAdditionalJson(_$map, _$labelsJson, memberKeys: const {r'x-id'});
          } else {
            _$values.add(_$labelsJson);
          }
          if (_$values.isNotEmpty) {
            if (_$hasMap) {
              throw EncodingException(
                r'Cannot encode Combined: mixing JSON objects with other values is not supported',
              );
            }
            const deepEquals = DeepCollectionEquality();
            for (var i = 1; i < _$values.length; i++) {
              if (!deepEquals.equals(_$values.first, _$values[i])) {
                throw EncodingException(
                  r'Inconsistent allOf JSON encoding: all values must encode to the same result',
                );
              }
            }
            return _$values.first;
          }
          return _$map;
        }
      ''');
    });
  });
}
