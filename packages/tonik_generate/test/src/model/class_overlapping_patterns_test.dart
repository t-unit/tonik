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

  PatternProperty pattern(
    String pattern, {
    bool isReadOnly = false,
    bool isWriteOnly = false,
  }) => PatternProperty(
    pattern: pattern,
    isUnicode: true,
    model: StringModel(context: context),
    isValueNullable: false,
    isReadOnly: isReadOnly,
    isWriteOnly: isWriteOnly,
    nameOverride: null,
  );

  Class generate(List<PatternProperty> patternProperties) =>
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
        ),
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

  test('fromJson skips keys of a write-only pattern in every map', () {
    final generated = generate([
      pattern('^x-'),
      pattern(r'secret$', isWriteOnly: true),
    ]);

    expectConstructor(generated, 'fromJson', r'''
      factory Resource.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Resource');
        final _$xPropertiesValues = <String, String>{};
        for (final _$entry in _$map.entries) {
          if (_$secretPropertiesPattern.hasMatch(_$entry.key)) {
            continue;
          }
          if (_$xPropertiesPattern.hasMatch(_$entry.key)) {
            _$xPropertiesValues[_$entry.key] = _$entry.value.decodeJsonString(
              context: r'Resource.xProperties',
            );
          }
        }
        return Resource(xProperties: _$xPropertiesValues);
      }
    ''');
  });

  test('toJson leaves out keys of a read-only pattern in every map', () {
    final generated = generate([
      pattern('^x-'),
      pattern(r'created$', isReadOnly: true),
    ]);

    expectMethod(generated, 'toJson', r'''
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
        mergeJsonObject(_$map, {
          for (final _$e in this.xProperties.entries)
            if (!_$createdPropertiesPattern.hasMatch(_$e.key))
              _$e.key: _$e.value,
        });
        return _$map;
      }
    ''');
  });

  test('parameterProperties leaves out keys of a read-only pattern in every '
      'map', () {
    final generated = generate([
      pattern('^x-'),
      pattern(r'created$', isReadOnly: true),
    ]);

    expectMethod(generated, 'parameterProperties', r'''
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
          if (_$createdPropertiesPattern.hasMatch(_$e.key)) {
            continue;
          }
          _$result[_$e.key] = PropertyValue.scalar(_$e.value);
        }
        return _$result;
      }
    ''');
  });
}
