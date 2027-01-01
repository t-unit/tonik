import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  final context = Context.initial();

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  Class generate(PatternProperty pattern) =>
      ClassGenerator(
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'example',
      ).generateClass(
        ClassModel(
          name: 'Resource',
          properties: const [],
          unionKeys: const {},
          patternProperties: [pattern],
          context: context,
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: BooleanModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      );

  final readOnlyPattern = PatternProperty(
    pattern: '^x-',
    isUnicode: true,
    model: StringModel(context: context),
    isValueNullable: false,
    isReadOnly: true,
    isWriteOnly: false,
    nameOverride: null,
  );

  final writeOnlyPattern = PatternProperty(
    pattern: '^x-',
    isUnicode: true,
    model: StringModel(context: context),
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: true,
    nameOverride: null,
  );

  final normalPattern = PatternProperty(
    pattern: '^y-',
    isUnicode: true,
    model: StringModel(context: context),
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
  );

  Class generateWithAccess(
    List<PatternProperty> patterns, {
    required bool isReadOnly,
    required bool isWriteOnly,
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  }) =>
      ClassGenerator(
        nameManager: NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        ),
        package: 'example',
      ).generateClass(
        ClassModel(
          name: 'Resource',
          properties: const [],
          unionKeys: const {},
          patternProperties: patterns,
          context: context,
          additionalPropertiesPolicy: additionalPropertiesPolicy,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: isReadOnly,
          isWriteOnly: isWriteOnly,
        ),
      );

  void expectFields(Class generated, String expected) {
    final actual = Class(
      (b) => b
        ..name = generated.name
        ..fields.addAll(generated.fields),
    ).accept(DartEmitter(useNullSafetySyntax: true)).toString();
    expect(
      collapseWhitespace(format(actual)),
      collapseWhitespace(format('class Resource { $expected }')),
    );
  }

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
      collapseWhitespace(format('class Resource { $expected }')),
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
      collapseWhitespace(format('class Resource { $expected }')),
    );
  }

  test('toJson leaves out a read-only pattern', () {
    expectMethod(generate(readOnlyPattern), 'toJson', r'''
      @override
      Object? toJson() {
        final _$map = <String, Object?>{};
        for (final _$k in this.additionalProperties.keys) {
          if (_$xPropertiesPattern.hasMatch(_$k)) {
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

  test('toJson sends a write-only pattern', () {
    expectMethod(generate(writeOnlyPattern), 'toJson', r'''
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
        _$map.addAll(this.xProperties);
        for (final _$k in this.additionalProperties.keys) {
          if (_$xPropertiesPattern.hasMatch(_$k)) {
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

  test('parameterProperties leaves out a read-only pattern', () {
    expectMethod(generate(readOnlyPattern), 'parameterProperties', r'''
      @override
      Map<String, PropertyValue> parameterProperties({
        bool allowEmpty = true,
      }) {
        final _$result = <String, PropertyValue>{};
        for (final _$e in this.additionalProperties.entries) {
          if (_$xPropertiesPattern.hasMatch(_$e.key)) {
            throw EncodingException(
              r'Keys of Resource.additionalProperties must not belong to another field',
            );
          }
          _$result[_$e.key] = PropertyValue.scalar(_$e.value.toString());
        }
        return _$result;
      }
    ''');
  });

  test('fromJson reads a read-only pattern', () {
    expectConstructor(generate(readOnlyPattern), 'fromJson', r'''
      factory Resource.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Resource');
        final _$xPropertiesValues = <String, String>{};
        final _$additional = <String, bool>{};
        for (final _$entry in _$map.entries) {
          if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
            _$xPropertiesValues[_$entry.key] = _$entry.value.decodeJsonString(
              context: r'Resource.xProperties',
            );
          } else {
            _$additional[_$entry.key] = _$entry.value.decodeJsonBool(
              context: r'Resource.additionalProperties',
            );
          }
        }
        return Resource(
          xProperties: _$xPropertiesValues,
          additionalProperties: _$additional,
        );
      }
    ''');
  });

  test('fromJson skips the keys of a write-only pattern', () {
    expectConstructor(generate(writeOnlyPattern), 'fromJson', r'''
      factory Resource.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Resource');
        final _$additional = <String, bool>{};
        for (final _$entry in _$map.entries) {
          if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
            continue;
          } else {
            _$additional[_$entry.key] = _$entry.value.decodeJsonBool(
              context: r'Resource.additionalProperties',
            );
          }
        }
        return Resource(additionalProperties: _$additional);
      }
    ''');
  });

  test('fromSimple skips the keys of a write-only pattern', () {
    expectConstructor(generate(writeOnlyPattern), 'fromSimple', r'''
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
        final _$additional = <String, bool>{};
        for (final _$entry in _$values.entries) {
          if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
            continue;
          } else {
            _$additional[_$entry.key] = _$entry.value.decodeSimpleBool(
              context: r'Resource.additionalProperties',
            );
          }
        }
        return Resource(additionalProperties: _$additional);
      }
    ''');
  });

  test('fromForm skips the keys of a write-only pattern', () {
    expectConstructor(generate(writeOnlyPattern), 'fromForm', r'''
      factory Resource.fromForm(String? value, {required bool explode}) {
        final _$values = value.decodeObject(
          explode: explode,
          explodeSeparator: '&',
          expectedKeys: {},
          listKeys: {},
          context: r'Resource',
          captureAdditionalKeys: true,
        );
        final _$additional = <String, bool>{};
        for (final _$entry in _$values.entries) {
          if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
            continue;
          } else {
            _$additional[_$entry.key] = _$entry.value.decodeFormBool(
              context: r'Resource.additionalProperties',
            );
          }
        }
        return Resource(additionalProperties: _$additional);
      }
    ''');
  });

  test('a write-only object has no regex when all patterns are read-only', () {
    final generated = generateWithAccess(
      [readOnlyPattern],
      isReadOnly: false,
      isWriteOnly: true,
    );

    expectFields(generated, '''
      /// Entries whose key matches `^x-`.
      final Map<String, String> xProperties;
    ''');
  });

  test('a read-only and write-only object has no regex', () {
    final generated = generateWithAccess(
      [normalPattern],
      isReadOnly: true,
      isWriteOnly: true,
      additionalPropertiesPolicy: AllowedAdditionalProperties(
        valueModel: BooleanModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      ),
    );

    expectFields(generated, '''
      /// Entries whose key matches `^y-`.
      final Map<String, String> yProperties;
      final Map<String, bool> additionalProperties;
    ''');
  });

  test('a write-only object keeps every regex when one pattern is sent', () {
    final generated = generateWithAccess(
      [readOnlyPattern, normalPattern],
      isReadOnly: false,
      isWriteOnly: true,
    );

    expectFields(generated, r'''
      static final RegExp _$xPropertiesPattern = RegExp(
        r'^x-',
        unicode: true,
      );
      static final RegExp _$yPropertiesPattern = RegExp(
        r'^y-',
        unicode: true,
      );
      /// Entries whose key matches `^x-`.
      final Map<String, String> xProperties;
      /// Entries whose key matches `^y-`.
      final Map<String, String> yProperties;
    ''');
  });

  test('a write-only object with additional properties keeps the regex of a '
      'read-only pattern', () {
    final generated = generateWithAccess(
      [readOnlyPattern],
      isReadOnly: false,
      isWriteOnly: true,
      additionalPropertiesPolicy: AllowedAdditionalProperties(
        valueModel: BooleanModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      ),
    );

    expectFields(generated, r'''
      static final RegExp _$xPropertiesPattern = RegExp(
        r'^x-',
        unicode: true,
      );
      /// Entries whose key matches `^x-`.
      final Map<String, String> xProperties;
      final Map<String, bool> additionalProperties;
    ''');
  });

  test('a read-only object keeps the regex of a write-only pattern', () {
    final generated = generateWithAccess(
      [writeOnlyPattern],
      isReadOnly: true,
      isWriteOnly: false,
    );

    expectFields(generated, r'''
      static final RegExp _$xPropertiesPattern = RegExp(
        r'^x-',
        unicode: true,
      );
      /// Entries whose key matches `^x-`.
      final Map<String, String> xProperties;
    ''');
  });
}
