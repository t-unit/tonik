import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late Context context;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() => context = Context.initial());

  ClassGenerator generator({bool useImmutableCollections = false}) =>
      ClassGenerator(
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'example',
        useImmutableCollections: useImmutableCollections,
      );

  PatternProperty pattern(
    String pattern,
    Model model, {
    bool isUnicode = true,
    bool isValueNullable = false,
    String? nameOverride,
  }) => PatternProperty(
    pattern: pattern,
    isUnicode: isUnicode,
    model: model,
    isValueNullable: isValueNullable,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: nameOverride,
  );

  Property field(
    String name,
    Model model, {
    bool isRequired = true,
    bool isWriteOnly = false,
    Object? defaultValue,
  }) => Property(
    name: name,
    nameOverride: null,
    description: null,
    model: model,
    isRequired: isRequired,
    isNullable: false,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: isWriteOnly,
    examples: const [],
    defaultValue: defaultValue,
  );

  ClassModel object(
    String name, {
    required List<PatternProperty> patternProperties,
    List<Property> properties = const [],
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  }) => ClassModel(
    name: name,
    properties: properties,
    unionKeys: const {},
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

  // `id`, two patterns and typed additional properties.
  ClassModel resource() => object(
    'Resource',
    properties: [field('id', StringModel(context: context))],
    patternProperties: [
      pattern('^x-', StringModel(context: context)),
      pattern('^count_', IntegerModel(context: context)),
    ],
    additionalPropertiesPolicy: AllowedAdditionalProperties(
      valueModel: BooleanModel(context: context),
      origin: AdditionalPropertiesOrigin.explicit,
    ),
  );

  ClassModel toggles() => object(
    'Toggles',
    patternProperties: [
      pattern(
        '^toggle_',
        EnumModel<String>(
          name: 'Toggle',
          values: {const EnumEntry(value: 'enabled', nameOverride: null)},
          isNullable: false,
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isValueNullable: true,
      ),
      pattern('^file_', BinaryModel(context: context), isValueNullable: true),
      pattern('^data_', Base64Model(context: context), isValueNullable: true),
    ],
  );

  String formatClass(void Function(ClassBuilder) updates) => format(
    Class(updates).accept(DartEmitter(useNullSafetySyntax: true)).toString(),
  );

  void expectConstructor(Class generated, String? name, String expected) {
    expect(
      collapseWhitespace(
        formatClass(
          (b) => b
            ..name = generated.name
            ..constructors.add(
              generated.constructors.singleWhere((c) => c.name == name),
            ),
        ),
      ),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  void expectMethod(Class generated, String name, String expected) {
    expect(
      collapseWhitespace(
        formatClass(
          (b) => b
            ..name = generated.name
            ..methods.add(generated.methods.singleWhere((m) => m.name == name)),
        ),
      ),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  void expectFields(Class generated, String expected) {
    expect(
      collapseWhitespace(
        formatClass(
          (b) => b
            ..name = generated.name
            ..fields.addAll(generated.fields),
        ),
      ),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  group('fields', () {
    test('hold one documented map and one compiled regex per pattern', () {
      expectFields(generator().generateClass(resource()), r'''
        static final RegExp _$xPropertiesPattern = RegExp(
          r'^x-',
          unicode: true,
        );
        static final RegExp _$countPropertiesPattern = RegExp(
          r'^count_',
          unicode: true,
        );
        final String id;
        /// Entries whose key matches `^x-`.
        final Map<String, String> xProperties;
        /// Entries whose key matches `^count_`.
        final Map<String, int> countProperties;
        final Map<String, bool> additionalProperties;
      ''');
    });

    test('compile a regex without unicode mode when it needs that', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern(r'^x\-', StringModel(context: context), isUnicode: false),
        ],
      );

      expectFields(generator().generateClass(model), r'''
        static final RegExp _$xPropertiesPattern = RegExp(r'^x\-');
        /// Entries whose key matches `^x\-`.
        final Map<String, String> xProperties;
      ''');
    });

    test('keep special characters of the regex', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern(r"^it's_\$", StringModel(context: context)),
        ],
      );

      expectFields(generator().generateClass(model), r'''
        static final RegExp _$itPropertiesPattern = RegExp(
          r"^it's_\$",
          unicode: true,
        );
        /// Entries whose key matches `^it's_\$`.
        final Map<String, String> itProperties;
      ''');
    });

    test('allow null values when the pattern does', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', StringModel(context: context), isValueNullable: true),
        ],
      );

      expectFields(generator().generateClass(model), r'''
        static final RegExp _$xPropertiesPattern = RegExp(
          r'^x-',
          unicode: true,
        );
        /// Entries whose key matches `^x-`.
        final Map<String, String?> xProperties;
      ''');
    });

    test('use IMap with immutable collections', () {
      expectFields(
        generator(useImmutableCollections: true).generateClass(resource()),
        r'''
        static final RegExp _$xPropertiesPattern = RegExp(
          r'^x-',
          unicode: true,
        );
        static final RegExp _$countPropertiesPattern = RegExp(
          r'^count_',
          unicode: true,
        );
        final String id;
        /// Entries whose key matches `^x-`.
        final IMap<String, String> xProperties;
        /// Entries whose key matches `^count_`.
        final IMap<String, int> countProperties;
        final IMap<String, bool> additionalProperties;
      ''',
      );
    });

    test('for additional properties avoid the name of a pattern map', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^additional_', StringModel(context: context)),
        ],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: IntegerModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expectFields(generator().generateClass(model), r'''
        static final RegExp _$additionalPropertiesPattern = RegExp(
          r'^additional_',
          unicode: true,
        );
        /// Entries whose key matches `^additional_`.
        final Map<String, String> additionalProperties;
        final Map<String, int> additionalProperties2;
      ''');
    });

    test('for defaults avoid the name of a pattern map', () {
      final model = object(
        'Resource',
        properties: [
          field('color', StringModel(context: context), defaultValue: 'red'),
        ],
        patternProperties: [
          pattern(
            '^x-',
            StringModel(context: context),
            nameOverride: 'colorDefault',
          ),
        ],
      );

      final names = generator().generateClass(model).fields.map((f) => f.name);

      expect(names, [
        'colorDefault2',
        r'_$colorDefaultPattern',
        'color',
        'colorDefault',
      ]);
    });
  });

  group('constructor', () {
    test('defaults pattern maps to empty', () {
      expectConstructor(generator().generateClass(resource()), null, '''
        const Resource({
          required this.id,
          this.xProperties = const {},
          this.countProperties = const {},
          this.additionalProperties = const {},
        }) : super(r'Resource');
      ''');
    });

    test('defaults pattern maps to an empty IMap with immutable '
        'collections', () {
      expectConstructor(
        generator(useImmutableCollections: true).generateClass(resource()),
        null,
        '''
        const Resource({
          required this.id,
          this.xProperties = const IMapConst({}),
          this.countProperties = const IMapConst({}),
          this.additionalProperties = const IMapConst({}),
        }) : super(r'Resource');
      ''',
      );
    });
  });

  group('fromJson', () {
    test('sorts keys into properties, patterns and additional '
        'properties', () {
      expectConstructor(generator().generateClass(resource()), 'fromJson', r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          final _$countPropertiesValues = <String, int>{};
          final _$additional = <String, bool>{};
          for (final _$entry in _$map.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value.decodeJsonString(
                  context: r'Resource.xProperties',
                );
              }
              if (_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$countPropertiesValues[_$entry.key] = _$entry.value.decodeJsonInt(
                  context: r'Resource.countProperties',
                );
              }
              if (!_$xPropertiesPattern.hasMatch(_$entry.key) &&
                  !_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$additional[_$entry.key] = _$entry.value.decodeJsonBool(
                  context: r'Resource.additionalProperties',
                );
              }
            }
          }
          return Resource(
            id: _$map[r'id'].decodeJsonString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
            countProperties: _$countPropertiesValues,
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('ignores other keys without additional properties', () {
      final model = object(
        'Resource',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromJson', r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$map.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value.decodeJsonString(
                  context: r'Resource.xProperties',
                );
              }
            }
          }
          return Resource(
            id: _$map[r'id'].decodeJsonString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
          );
        }
      ''');
    });

    test('decodes a class that has only a pattern', () {
      final model = object('Tree', patternProperties: const []);
      model.patternProperties = [pattern('^child_', model)];

      expectConstructor(generator().generateClass(model), 'fromJson', r'''
        factory Tree.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Tree');
          final _$childPropertiesValues = <String, Tree>{};
          for (final _$entry in _$map.entries) {
            if (_$childPropertiesPattern.hasMatch(_$entry.key)) {
              _$childPropertiesValues[_$entry.key] = Tree.fromJson(_$entry.value);
            }
          }
          return Tree(childProperties: _$childPropertiesValues);
        }
      ''');
    });

    test('accepts null when the pattern does', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', StringModel(context: context), isValueNullable: true),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromJson', r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          final _$xPropertiesValues = <String, String?>{};
          for (final _$entry in _$map.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeJsonNullableString(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('keeps untyped values as they are', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', AnyModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromJson', r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          final _$xPropertiesValues = <String, Object?>{};
          for (final _$entry in _$map.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value;
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('keeps custom names apart from other variables', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', StringModel(context: context), nameOverride: 'map'),
          pattern(
            '^y-',
            StringModel(context: context),
            nameOverride: 'mapPattern',
          ),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromJson', r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          final _$mapValues = <String, String>{};
          final _$mapPatternValues = <String, String>{};
          for (final _$entry in _$map.entries) {
            if (_$mapPattern.hasMatch(_$entry.key)) {
              _$mapValues[_$entry.key] = _$entry.value.decodeJsonString(
                context: r'Resource.map',
              );
            }
              if (_$mapPatternPattern.hasMatch(_$entry.key)) {
              _$mapPatternValues[_$entry.key] = _$entry.value.decodeJsonString(
                context: r'Resource.mapPattern',
              );
            }
          }
          return Resource(map: _$mapValues, mapPattern: _$mapPatternValues);
        }
      ''');
    });

    test('wraps the maps with immutable collections', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(
        generator(useImmutableCollections: true).generateClass(model),
        'fromJson',
        r'''
        factory Resource.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Resource');
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$map.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value.decodeJsonString(
                context: r'Resource.xProperties',
              );
            }
          }
          return Resource(xProperties: IMap(_$xPropertiesValues));
        }
      ''',
      );
    });
  });

  group('toJson', () {
    test('rejects keys that belong to another field', () {
      expectMethod(generator().generateClass(resource()), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{r'id': this.id};
          const _$knownKeys = {r'id'};
          for (final _$k in this.xProperties.keys) {
            if (_$knownKeys.contains(_$k) ||
                !_$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            if (_$countPropertiesPattern.hasMatch(_$k) &&
                !this.countProperties.containsKey(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties that match ^count_ must also be in Resource.countProperties',
              );
            }
          }
          mergeJsonObject(_$map, this.xProperties);
          for (final _$k in this.countProperties.keys) {
            if (_$knownKeys.contains(_$k) ||
                !_$countPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.countProperties must match ^count_ and must not belong to another field',
              );
            }
            if (_$xPropertiesPattern.hasMatch(_$k) &&
                !this.xProperties.containsKey(_$k)) {
              throw EncodingException(
                r'Keys of Resource.countProperties that match ^x- must also be in Resource.xProperties',
              );
            }
          }
          mergeJsonObject(_$map, this.countProperties);
          for (final _$k in this.additionalProperties.keys) {
            if (_$knownKeys.contains(_$k) ||
                _$xPropertiesPattern.hasMatch(_$k) ||
                _$countPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.additionalProperties must not belong to another field',
              );
            }
          }
          _$map.addAll(this.additionalProperties);
          return _$map;
        }
      ''');
    });

    test('encodes a class that has only a pattern', () {
      final model = object('Tree', patternProperties: const []);
      model.patternProperties = [pattern('^child_', model)];

      expectMethod(generator().generateClass(model), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          for (final _$k in this.childProperties.keys) {
            if (!_$childPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Tree.childProperties must match ^child_ and must not belong to another field',
              );
            }
          }
          _$map.addAll(
            this.childProperties.map((k, v) => MapEntry(k, v.toJson())),
          );
          return _$map;
        }
      ''');
    });

    test('encodes nullable objects', () {
      final tag = object('Tag', patternProperties: const []);
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', tag, isValueNullable: true)],
      );

      expectMethod(generator().generateClass(model), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          for (final _$k in this.xProperties.keys) {
            if (!_$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
          }
          _$map.addAll(
            this.xProperties.map((k, v) => MapEntry(k, v?.toJson())),
          );
          return _$map;
        }
      ''');
    });

    test('names the pattern map when an untyped value fails', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', AnyModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'toJson', r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          for (final _$k in this.xProperties.keys) {
            if (!_$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
          }
          _$map.addAll(
            this.xProperties.map(
              (k, v) => MapEntry(
                k,
                encodeUnknownJson(v, context: r'Resource.xProperties'),
              ),
            ),
          );
          return _$map;
        }
      ''');
    });

    test('still requires write-only properties', () {
      final model = object(
        'Resource',
        properties: [
          field('secret', StringModel(context: context), isWriteOnly: true),
        ],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'toJson', r'''
        @override
        Object? toJson() {
          if (this.secret == null) {
            throw EncodingException(r'Required property secret is null.');
          }
          final _$map = <String, Object?>{r'secret': this.secret!};
          const _$knownKeys = {r'secret'};
          for (final _$k in this.xProperties.keys) {
            if (_$knownKeys.contains(_$k) ||
                !_$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
          }
          _$map.addAll(this.xProperties);
          return _$map;
        }
      ''');
    });

    test('unlocks the maps with immutable collections', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(
        generator(useImmutableCollections: true).generateClass(model),
        'toJson',
        r'''
        @override
        Object? toJson() {
          final _$map = <String, Object?>{};
          for (final _$k in this.xProperties.keys) {
            if (!_$xPropertiesPattern.hasMatch(_$k)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
          }
          _$map.addAll(this.xProperties.unlock);
          return _$map;
        }
      ''',
      );
    });
  });

  group('fromSimple', () {
    test('sorts keys into properties, patterns and additional '
        'properties', () {
      expectConstructor(
        generator().generateClass(resource()),
        'fromSimple',
        r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          final _$countPropertiesValues = <String, int>{};
          final _$additional = <String, bool>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeSimpleString(context: r'Resource.xProperties');
              }
              if (_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$countPropertiesValues[_$entry.key] = _$entry.value
                    .decodeSimpleInt(context: r'Resource.countProperties');
              }
              if (!_$xPropertiesPattern.hasMatch(_$entry.key) &&
                  !_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$additional[_$entry.key] = _$entry.value.decodeSimpleBool(
                  context: r'Resource.additionalProperties',
                );
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeSimpleString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
            countProperties: _$countPropertiesValues,
            additionalProperties: _$additional,
          );
        }
      ''',
      );
    });

    test('decodes a class that has only a pattern', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromSimple', r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeSimpleString(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('accepts empty values when the pattern allows null', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', IntegerModel(context: context), isValueNullable: true),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromSimple', r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, int?>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeSimpleNullableInt(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('decodes nullable enum, binary and base64 values', () {
      expectConstructor(generator().generateClass(toggles()), 'fromSimple', r'''
        factory Toggles.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {},
            listKeys: {},
            context: r'Toggles',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          final _$togglePropertiesValues = <String, Toggle?>{};
          final _$filePropertiesValues = <String, TonikFile?>{};
          final _$dataPropertiesValues = <String, TonikFile?>{};
          for (final _$entry in _$values.entries) {
            if (_$togglePropertiesPattern.hasMatch(_$entry.key)) {
              _$togglePropertiesValues[_$entry.key] = Toggle.fromSimple(
                _$entry.value,
                explode: explode,
              );
            }
            if (_$filePropertiesPattern.hasMatch(_$entry.key)) {
              _$filePropertiesValues[_$entry.key] = TonikFileBytes(
                _$entry.value.decodeSimpleBinary(
                  context: r'Toggles.fileProperties',
                ),
              );
            }
            if (_$dataPropertiesPattern.hasMatch(_$entry.key)) {
              _$dataPropertiesValues[_$entry.key] = TonikFileBytes(
                _$entry.value.decodeSimpleBase64(
                  context: r'Toggles.dataProperties',
                ),
              );
            }
          }
          return Toggles(
            toggleProperties: _$togglePropertiesValues,
            fileProperties: _$filePropertiesValues,
            dataProperties: _$dataPropertiesValues,
          );
        }
      ''');
    });

    test('rejects only the keys of a pattern with object values', () {
      final model = object(
        'Resource',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [
          pattern('^tag_', object('Tag', patternProperties: const [])),
          pattern('^x-', StringModel(context: context)),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromSimple', r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$tagPropertiesPattern.hasMatch(_$entry.key)) {
                throw SimpleDecodingException(
                  r'ClassModel values cannot be decoded from a flat value at Resource.tagProperties',
                );
              }
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeSimpleString(context: r'Resource.xProperties');
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeSimpleString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
          );
        }
      ''');
    });

    test('rejects other keys when additional properties are objects', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: object('Tag', patternProperties: const []),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expectConstructor(generator().generateClass(model), 'fromSimple', r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeSimpleString(context: r'Resource.xProperties');
            } else {
              throw SimpleDecodingException(
                r'ClassModel values cannot be decoded from a flat value at Resource.additionalProperties',
              );
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('keeps write-only properties out of the pattern map', () {
      final model = object(
        'Resource',
        properties: [
          field('id', StringModel(context: context)),
          field(
            'x-secret',
            StringModel(context: context),
            isRequired: false,
            isWriteOnly: true,
          ),
        ],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromSimple', r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id', r'x-secret'};
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeSimpleString(context: r'Resource.xProperties');
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeSimpleString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
          );
        }
      ''');
    });

    test('wraps the maps with immutable collections', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(
        generator(useImmutableCollections: true).generateClass(model),
        'fromSimple',
        r'''
        factory Resource.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            isHeader: isHeader,
            percentDecodeKeys: false,
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeSimpleString(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: IMap(_$xPropertiesValues));
        }
      ''',
      );
    });
  });

  group('fromForm', () {
    test('sorts keys into properties, patterns and additional '
        'properties', () {
      expectConstructor(generator().generateClass(resource()), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          final _$countPropertiesValues = <String, int>{};
          final _$additional = <String, bool>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeFormString(context: r'Resource.xProperties');
              }
              if (_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$countPropertiesValues[_$entry.key] = _$entry.value
                    .decodeFormInt(context: r'Resource.countProperties');
              }
              if (!_$xPropertiesPattern.hasMatch(_$entry.key) &&
                  !_$countPropertiesPattern.hasMatch(_$entry.key)) {
                _$additional[_$entry.key] = _$entry.value.decodeFormBool(
                  context: r'Resource.additionalProperties',
                );
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeFormString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
            countProperties: _$countPropertiesValues,
            additionalProperties: _$additional,
          );
        }
      ''');
    });

    test('decodes a class that has only a pattern', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeFormString(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('accepts empty values when the pattern allows null', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', IntegerModel(context: context), isValueNullable: true),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, int?>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeFormNullableInt(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('decodes nullable enum, binary and base64 values', () {
      expectConstructor(generator().generateClass(toggles()), 'fromForm', r'''
        factory Toggles.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {},
            listKeys: {},
            context: r'Toggles',
            captureAdditionalKeys: true,
          );
          final _$togglePropertiesValues = <String, Toggle?>{};
          final _$filePropertiesValues = <String, TonikFile?>{};
          final _$dataPropertiesValues = <String, TonikFile?>{};
          for (final _$entry in _$values.entries) {
            if (_$togglePropertiesPattern.hasMatch(_$entry.key)) {
              _$togglePropertiesValues[_$entry.key] = Toggle.fromForm(
                _$entry.value,
                explode: explode,
              );
            }
            if (_$filePropertiesPattern.hasMatch(_$entry.key)) {
              _$filePropertiesValues[_$entry.key] = TonikFileBytes(
                _$entry.value.decodeFormBinary(
                  context: r'Toggles.fileProperties',
                ),
              );
            }
            if (_$dataPropertiesPattern.hasMatch(_$entry.key)) {
              _$dataPropertiesValues[_$entry.key] = TonikFileBytes(
                _$entry.value.decodeFormBase64(
                  context: r'Toggles.dataProperties',
                ),
              );
            }
          }
          return Toggles(
            toggleProperties: _$togglePropertiesValues,
            fileProperties: _$filePropertiesValues,
            dataProperties: _$dataPropertiesValues,
          );
        }
      ''');
    });

    test('rejects only the keys of a pattern with object values', () {
      final model = object(
        'Resource',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [
          pattern('^tag_', object('Tag', patternProperties: const [])),
          pattern('^x-', StringModel(context: context)),
        ],
      );

      expectConstructor(generator().generateClass(model), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id'};
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$tagPropertiesPattern.hasMatch(_$entry.key)) {
                throw FormDecodingException(
                  r'ClassModel values cannot be decoded from a flat value at Resource.tagProperties',
                );
              }
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeFormString(context: r'Resource.xProperties');
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeFormString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
          );
        }
      ''');
    });

    test('rejects other keys when additional properties are objects', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: object('Tag', patternProperties: const []),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expectConstructor(generator().generateClass(model), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeFormString(context: r'Resource.xProperties');
            } else {
              throw FormDecodingException(
                r'ClassModel values cannot be decoded from a flat value at Resource.additionalProperties',
              );
            }
          }
          return Resource(xProperties: _$xPropertiesValues);
        }
      ''');
    });

    test('keeps write-only properties out of the pattern map', () {
      final model = object(
        'Resource',
        properties: [
          field('id', StringModel(context: context)),
          field(
            'x-secret',
            StringModel(context: context),
            isRequired: false,
            isWriteOnly: true,
          ),
        ],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(generator().generateClass(model), 'fromForm', r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'id'},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          const _$knownKeys = {r'id', r'x-secret'};
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (!_$knownKeys.contains(_$entry.key)) {
              if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
                _$xPropertiesValues[_$entry.key] = _$entry.value
                    .decodeFormString(context: r'Resource.xProperties');
              }
            }
          }
          return Resource(
            id: _$values[r'id'].decodeFormString(context: r'Resource.id'),
            xProperties: _$xPropertiesValues,
          );
        }
      ''');
    });

    test('wraps the maps with immutable collections', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectConstructor(
        generator(useImmutableCollections: true).generateClass(model),
        'fromForm',
        r'''
        factory Resource.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {},
            listKeys: {},
            context: r'Resource',
            captureAdditionalKeys: true,
          );
          final _$xPropertiesValues = <String, String>{};
          for (final _$entry in _$values.entries) {
            if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
              _$xPropertiesValues[_$entry.key] = _$entry.value
                  .decodeFormString(context: r'Resource.xProperties');
            }
          }
          return Resource(xProperties: IMap(_$xPropertiesValues));
        }
      ''',
      );
    });
  });

  group('parameterProperties', () {
    test('contains properties, patterns and additional properties in '
        'order', () {
      expectMethod(
        generator().generateClass(resource()),
        'parameterProperties',
        r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          _$result[r'id'] = PropertyValue.scalar(this.id);
          const _$knownKeys = {r'id'};
          for (final _$e in this.xProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                !_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            if (_$countPropertiesPattern.hasMatch(_$e.key) &&
                !this.countProperties.containsKey(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties that match ^count_ must also be in Resource.countProperties',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value);
          }
          for (final _$e in this.countProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                !_$countPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.countProperties must match ^count_ and must not belong to another field',
              );
            }
            if (_$xPropertiesPattern.hasMatch(_$e.key) &&
                !this.xProperties.containsKey(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.countProperties that match ^x- must also be in Resource.xProperties',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value.toString());
          }
          for (final _$e in this.additionalProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                _$xPropertiesPattern.hasMatch(_$e.key) ||
                _$countPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.additionalProperties must not belong to another field',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value.toString());
          }
          return _$result;
        }
      ''',
      );
    });

    test('encodes a class that has only a pattern', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          for (final _$e in this.xProperties.entries) {
            if (!_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value);
          }
          return _$result;
        }
      ''');
    });

    test('leaves out null values', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern('^x-', StringModel(context: context), isValueNullable: true),
        ],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          for (final _$e in this.xProperties.entries) {
            if (!_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            final _$v = _$e.value;
            if (_$v == null) continue;
            _$result[_$e.key] = PropertyValue.scalar(_$v);
          }
          return _$result;
        }
      ''');
    });

    test('names the pattern map when an untyped value fails', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', AnyModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          for (final _$e in this.xProperties.entries) {
            if (!_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            final _$v = _$e.value;
            if (_$v == null) continue;
            _$result[_$e.key] = PropertyValue.scalar(
              encodeUnknownFlatScalar(_$v, context: r'Resource.xProperties'),
            );
          }
          return _$result;
        }
      ''');
    });

    test('encodes list values', () {
      final model = object(
        'Resource',
        patternProperties: [
          pattern(
            '^x-',
            ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
        ],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          for (final _$e in this.xProperties.entries) {
            if (!_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            _$result[_$e.key] = PropertyValue.array(_$e.value);
          }
          return _$result;
        }
      ''');
    });

    test('rejects only the entries of a pattern with object values', () {
      final model = object(
        'Resource',
        properties: [field('id', StringModel(context: context))],
        patternProperties: [
          pattern('^tag_', object('Tag', patternProperties: const [])),
          pattern('^x-', StringModel(context: context)),
        ],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          _$result[r'id'] = PropertyValue.scalar(this.id);
          if (this.tagProperties.isNotEmpty) {
            throw EncodingException(
              r'ClassModel values have no flat representation at Resource.tagProperties',
            );
          }
          const _$knownKeys = {r'id'};
          for (final _$e in this.xProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                !_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            if (_$tagPropertiesPattern.hasMatch(_$e.key) &&
                !this.tagProperties.containsKey(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties that match ^tag_ must also be in Resource.tagProperties',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value);
          }
          return _$result;
        }
      ''');
    });

    test('contains patterns beside a list property', () {
      final model = object(
        'Resource',
        properties: [
          field(
            'value',
            ListModel(
              content: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
        ],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          _$result[r'value'] = PropertyValue.array(this.value);
          const _$knownKeys = {r'value'};
          for (final _$e in this.xProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                !_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value);
          }
          return _$result;
        }
      ''');
    });

    test('contains patterns beside a oneOf property', () {
      final model = object(
        'Resource',
        properties: [
          field(
            'value',
            OneOfModel(
              name: 'Choice',
              nameOverride: null,
              description: null,
              discriminator: null,
              defaultValue: null,
              models: [
                (
                  discriminatorValue: null,
                  model: StringModel(context: context),
                ),
                (
                  discriminatorValue: null,
                  model: object('Tag', patternProperties: const []),
                ),
              ],
              context: context,
              isDeprecated: false,
              examples: const [],
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
        ],
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(generator().generateClass(model), 'parameterProperties', r'''
        @override
        Map<String, PropertyValue> parameterProperties({
          bool allowEmpty = true,
        }) {
          final _$result = <String, PropertyValue>{};
          _$result[r'value'] = encodeAnyValueToPropertyValue(
            this.value.toJson(),
            allowEmpty: allowEmpty,
          );
          const _$knownKeys = {r'value'};
          for (final _$e in this.xProperties.entries) {
            if (_$knownKeys.contains(_$e.key) ||
                !_$xPropertiesPattern.hasMatch(_$e.key)) {
              throw EncodingException(
                r'Keys of Resource.xProperties must match ^x- and must not belong to another field',
              );
            }
            _$result[_$e.key] = PropertyValue.scalar(_$e.value);
          }
          return _$result;
        }
      ''');
    });
  });

  group('value members', () {
    test('copyWith replaces a pattern map', () {
      expectMethod(generator().generateClass(resource()), 'copyWith', '''
        Resource Function({
          String? id,
          Map<String, String>? xProperties,
          Map<String, int>? countProperties,
          Map<String, bool>? additionalProperties,
        }) get copyWith {
          return ({
            String? id,
            Map<String, String>? xProperties,
            Map<String, int>? countProperties,
            Map<String, bool>? additionalProperties,
          }) => Resource(
            id: id ?? this.id,
            xProperties: xProperties ?? this.xProperties,
            countProperties: countProperties ?? this.countProperties,
            additionalProperties:
                additionalProperties ?? this.additionalProperties,
          );
        }
      ''');
    });

    test('equality compares the entries of pattern maps', () {
      expectMethod(generator().generateClass(resource()), 'operator ==', r'''
        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          const _$deepEquals = DeepCollectionEquality();
          return other is Resource &&
              other.id == this.id &&
              _$deepEquals.equals(other.xProperties, this.xProperties) &&
              _$deepEquals.equals(
                other.countProperties,
                this.countProperties,
              ) &&
              _$deepEquals.equals(
                other.additionalProperties,
                this.additionalProperties,
              );
        }
      ''');
    });

    test('hashCode uses the entries of pattern maps', () {
      expectMethod(generator().generateClass(resource()), 'hashCode', '''
        @override
        int get hashCode {
          const deepEquals = DeepCollectionEquality();
          return Object.hashAll([
            this.id,
            deepEquals.hash(this.xProperties),
            deepEquals.hash(this.countProperties),
            deepEquals.hash(this.additionalProperties),
          ]);
        }
      ''');
    });

    test('equality compares IMaps directly with immutable collections', () {
      final model = object(
        'Resource',
        patternProperties: [pattern('^x-', StringModel(context: context))],
      );

      expectMethod(
        generator(useImmutableCollections: true).generateClass(model),
        'operator ==',
        '''
        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is Resource && other.xProperties == this.xProperties;
        }
      ''',
      );
    });
  });
}
