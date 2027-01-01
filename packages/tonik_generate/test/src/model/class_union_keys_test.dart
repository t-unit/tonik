import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late Class generated;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    final context = Context.initial();
    generated =
        ClassGenerator(
          nameManager: NameManager(
            generator: NameGenerator(),
            stableModelSorter: StableModelSorter(),
          ),
          package: 'example',
        ).generateClass(
          ClassModel(
            name: 'Contact',
            properties: [
              Property(
                name: 'name',
                model: StringModel(context: context),
                isRequired: true,
                isNullable: false,
                isDeprecated: false,
                isReadOnly: false,
                isWriteOnly: false,
                examples: const [],
                defaultValue: null,
                nameOverride: null,
                description: null,
              ),
            ],
            unionKeys: const {'email', 'phone'},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: IntegerModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        );
  });

  String formatClass(void Function(ClassBuilder) updates) => format(
    Class(updates).accept(DartEmitter(useNullSafetySyntax: true)).toString(),
  );

  void expectConstructor(String name, String expected) {
    expect(
      collapseWhitespace(
        formatClass(
          (b) => b
            ..name = 'Contact'
            ..constructors.add(
              generated.constructors.singleWhere((c) => c.name == name),
            ),
        ),
      ),
      collapseWhitespace(format('class Contact { $expected }')),
    );
  }

  void expectMethod(String name, String expected) {
    expect(
      collapseWhitespace(
        formatClass(
          (b) => b
            ..name = 'Contact'
            ..methods.add(generated.methods.singleWhere((m) => m.name == name)),
        ),
      ),
      collapseWhitespace(format('class Contact { $expected }')),
    );
  }

  test('fromJson leaves the keys of a union out of the map', () {
    expectConstructor('fromJson', r'''
      factory Contact.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Contact');
        const _$knownKeys = {r'name', r'email', r'phone'};
        final _$additional = <String, int>{};
        for (final _$entry in _$map.entries) {
          if (!_$knownKeys.contains(_$entry.key)) {
            _$additional[_$entry.key] = _$entry.value.decodeJsonInt(
              context: r'Contact.additionalProperties',
            );
          }
        }
        return Contact(
          name: _$map[r'name'].decodeJsonString(context: r'Contact.name'),
          additionalProperties: _$additional,
        );
      }
    ''');
  });

  test('fromSimple leaves the keys of a union out of the map', () {
    expectConstructor('fromSimple', r'''
      factory Contact.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        final _$values = value.decodeObject(
          explode: explode,
          explodeSeparator: ',',
          expectedKeys: {r'name'},
          listKeys: {},
          context: r'Contact',
          isHeader: isHeader,
          percentDecodeKeys: false,
          captureAdditionalKeys: true,
        );
        const _$knownKeys = {r'name', r'email', r'phone'};
        final _$additional = <String, int>{};
        for (final _$entry in _$values.entries) {
          if (!_$knownKeys.contains(_$entry.key)) {
            _$additional[_$entry.key] = _$entry.value.decodeSimpleInt(
              context: r'Contact.additionalProperties',
            );
          }
        }
        return Contact(
          name: _$values[r'name'].decodeSimpleString(context: r'Contact.name'),
          additionalProperties: _$additional,
        );
      }
    ''');
  });

  test('toJson rejects the keys of a union in the map', () {
    expectMethod('toJson', r'''
      @override
      Object? toJson() {
        final _$map = <String, Object?>{r'name': this.name};
        const _$knownKeys = {r'name', r'email', r'phone'};
        for (final _$k in this.additionalProperties.keys) {
          if (_$knownKeys.contains(_$k)) {
            throw EncodingException(
              r'Additional property keys must not collide with declared wire keys of Contact',
            );
          }
        }
        _$map.addAll(this.additionalProperties);
        return _$map;
      }
    ''');
  });

  test('parameterProperties rejects the keys of a union in the map', () {
    expectMethod('parameterProperties', r'''
      @override
      Map<String, PropertyValue> parameterProperties({
        bool allowEmpty = true,
      }) {
        final _$result = <String, PropertyValue>{};
        _$result[r'name'] = PropertyValue.scalar(this.name);
        const _$knownKeys = {r'name', r'email', r'phone'};
        for (final _$e in this.additionalProperties.entries) {
          if (_$knownKeys.contains(_$e.key)) {
            throw EncodingException(
              r'Additional property keys must not collide with declared wire keys of Contact',
            );
          }
          _$result[_$e.key] = PropertyValue.scalar(_$e.value.toString());
        }
        return _$result;
      }
    ''');
  });
}
