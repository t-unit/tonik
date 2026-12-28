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

  Class generate(AllOfModel model, {bool useImmutableCollections = false}) =>
      AllOfGenerator(
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'example',
        stableModelSorter: StableModelSorter(),
        useImmutableCollections: useImmutableCollections,
      ).generateClass(model);

  PatternProperty pattern(
    String pattern,
    Model model, {
    bool isUnicode = true,
  }) => PatternProperty(
    pattern: pattern,
    isUnicode: isUnicode,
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
    bool isRequired = true,
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  }) => ClassModel(
    name: name,
    properties: [
      for (final property in properties)
        Property(
          name: property,
          nameOverride: null,
          description: null,
          model: StringModel(context: context),
          isRequired: isRequired,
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
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AllOfModel allOf(List<Model> models, {Model? additionalProperties}) =>
      AllOfModel(
        name: 'Combined',
        models: models,
        ownMember: null,
        context: context,
        additionalPropertiesPolicy: additionalProperties == null
            ? null
            : AllowedAdditionalProperties(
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

  // `x-team` belongs to `Labels`, any other key to `additionalProperties`.
  AllOfModel labelsWithIntegers() => allOf([
    object(
      'Labels',
      properties: ['id'],
      patternProperties: [pattern('^x-', StringModel(context: context))],
    ),
  ], additionalProperties: IntegerModel(context: context));

  void expectMembers(
    Class generated,
    String expected, {
    Iterable<Constructor> constructors = const [],
    Iterable<Method> methods = const [],
    Iterable<Field> fields = const [],
  }) {
    final actual = Class(
      (b) => b
        ..name = generated.name
        ..constructors.addAll(constructors)
        ..methods.addAll(methods)
        ..fields.addAll(fields),
    ).accept(DartEmitter(useNullSafetySyntax: true)).toString();
    expect(
      collapseWhitespace(format(actual)),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  void expectConstructor(Class generated, String name, String expected) =>
      expectMembers(
        generated,
        expected,
        constructors: [
          generated.constructors.singleWhere((c) => c.name == name),
        ],
      );

  void expectMethod(Class generated, String name, String expected) =>
      expectMembers(
        generated,
        expected,
        methods: [generated.methods.singleWhere((m) => m.name == name)],
      );

  group('additional properties', () {
    test('get one compiled regex per pattern of the members', () {
      final model = allOf([
        object(
          'Labels',
          patternProperties: [
            pattern('^x-', StringModel(context: context)),
            pattern(r'^y\-', StringModel(context: context), isUnicode: false),
          ],
        ),
        object(
          'MoreLabels',
          patternProperties: [pattern('^x-', StringModel(context: context))],
        ),
      ], additionalProperties: IntegerModel(context: context));

      final generated = generate(model);
      expectMembers(generated, r'''
        static final RegExp _$xPropertiesPattern = RegExp(
          r'^x-',
          unicode: true,
        );
        static final RegExp _$yPropertiesPattern = RegExp(r'^y\-');
        final Labels labels;
        final MoreLabels moreLabels;
        final Map<String, int> additionalProperties;
      ''', fields: generated.fields);
    });

    test('need no regex when the allOf has none', () {
      final model = allOf([
        object(
          'Labels',
          patternProperties: [pattern('^x-', StringModel(context: context))],
        ),
      ]);

      final generated = generate(model);
      expectMembers(
        generated,
        'final Labels labels;',
        fields: generated.fields,
      );
    });

    test('leave pattern keys to the member in fromJson', () {
      expectConstructor(generate(labelsWithIntegers()), 'fromJson', r'''
        factory Combined.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Combined');
          const _$knownKeys = {r'id'};
          final _$additional = <String, int>{};
          for (final _$entry in _$map.entries) {
            if (!_$knownKeys.contains(_$entry.key) &&
                !_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$additional[_$entry.key] = _$entry.value.decodeJsonInt(
                context: r'Combined.additionalProperties',
              );
            }
          }
          return Combined(
            labels: Labels.fromJson(json),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('leave pattern keys to a member that has only patterns', () {
      final model = allOf([
        object(
          'Labels',
          patternProperties: [
            pattern('^x-', StringModel(context: context)),
            pattern('^y-', StringModel(context: context)),
          ],
        ),
      ], additionalProperties: IntegerModel(context: context));

      expectConstructor(generate(model), 'fromJson', r'''
        factory Combined.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Combined');
          final _$additional = <String, int>{};
          for (final _$entry in _$map.entries) {
            if (!_$xPropertiesPattern.hasMatch(_$entry.key) &&
                !_$yPropertiesPattern.hasMatch(_$entry.key)) {
              _$additional[_$entry.key] = _$entry.value.decodeJsonInt(
                context: r'Combined.additionalProperties',
              );
            }
          }
          return Combined(
            labels: Labels.fromJson(json),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('leave pattern keys to the member in fromSimple', () {
      expectConstructor(generate(labelsWithIntegers()), 'fromSimple', r'''
        factory Combined.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Combined',
            captureAdditionalKeys: true,
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          const _$knownKeys = {r'id'};
          final _$additional = <String, int>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key) &&
                !_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$additional[_$entry.key] = _$entry.value.decodeSimpleInt(
                context: r'Combined.additionalProperties',
              );
            }
          }
          return Combined(
            labels: Labels.fromSimple(
              value,
              explode: explode,
              isHeader: isHeader,
            ),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('leave pattern keys to the member in fromForm', () {
      expectConstructor(generate(labelsWithIntegers()), 'fromForm', r'''
        factory Combined.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Combined',
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id'};
          final _$additional = <String, int>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key) &&
                !_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$additional[_$entry.key] = _$entry.value.decodeFormInt(
                context: r'Combined.additionalProperties',
              );
            }
          }
          return Combined(
            labels: Labels.fromForm(value, explode: explode),
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('reject pattern keys in toJson', () {
      expectMethod(generate(labelsWithIntegers()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected labels.toJson() to return Map<String, Object?>, got ${_$labelsJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$labelsJson);
          const _$knownKeys = {r'id'};
          for (final _$k in this.additionalProperties.keys) {
            if (_$knownKeys.contains(_$k) ||
                _$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Combined.additionalProperties must not belong to another field',
              );
            }
          }
          _$map.addAll(this.additionalProperties);
          return _$map;
        }
      ''');
    });

    test('reject pattern keys in parameterProperties', () {
      expectMethod(generate(labelsWithIntegers()), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$mergedProperties = <String, PropertyValue>{};
          _$mergedProperties.addAll(
            this.labels.parameterProperties(allowEmpty: allowEmpty),
          );
          const _$knownKeys = {r'id'};
          for (final _$e in this.additionalProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                _$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Combined.additionalProperties must not belong to another field',
              );
            }
            _$mergedProperties[_$e.key] = PropertyValue.scalar(
              _$e.value.toString(),
            );
          }
          return _$mergedProperties;
        }
      ''');
    });
  });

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
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected labels.toJson() to return Map<String, Object?>, got ${_$labelsJson.runtimeType}',
            );
          }
          mergeJsonObject(
            _$map,
            _$labelsJson
              ..remove(r'id')
              ..remove(r'name'),
          );
          final _$accountJson = this.account.toJson();
          if (_$accountJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected account.toJson() to return Map<String, Object?>, got ${_$accountJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$accountJson);
          return _$map;
        }
      ''');
    });

    test('does not send properties of another member as parameters', () {
      expectMethod(generate(accountWithLabels()), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$mergedProperties = <String, PropertyValue>{};
          _$mergedProperties.addAll(
            this.labels.parameterProperties(allowEmpty: allowEmpty)
              ..remove(r'id')
              ..remove(r'name'),
          );
          _$mergedProperties.addAll(
            this.account.parameterProperties(allowEmpty: allowEmpty),
          );
          return _$mergedProperties;
        }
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
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected labels.toJson() to return Map<String, Object?>, got ${_$labelsJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$labelsJson..remove(r'x-id'));
          final _$resourceJson = this.resource.toJson();
          if (_$resourceJson is! Map<String, Object?>) {
            throw EncodingException(
              'Expected resource.toJson() to return Map<String, Object?>, got ${_$resourceJson.runtimeType}',
            );
          }
          mergeJsonObject(_$map, _$resourceJson);
          return _$map;
        }
      ''');
    });

    test('is sent from the property in parameterProperties', () {
      expectMethod(generate(resourceWithLabels()), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$mergedProperties = <String, PropertyValue>{};
          _$mergedProperties.addAll(
            this.labels.parameterProperties(allowEmpty: allowEmpty)
              ..remove(r'x-id'),
          );
          _$mergedProperties.addAll(
            this.resource.parameterProperties(allowEmpty: allowEmpty),
          );
          return _$mergedProperties;
        }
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
          final _$labelsJson = this.labels.toJson();
          if (_$labelsJson is Map<String, Object?>) {
            _$hasMap = true;
            mergeJsonObject(_$map, _$labelsJson..remove(r'x-id'));
          } else {
            _$values.add(_$labelsJson);
          }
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
