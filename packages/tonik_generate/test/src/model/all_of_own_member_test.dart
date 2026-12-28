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

  test('own properties stay out of additionalProperties', () {
    final parent = object(
      'Parent',
      properties: [property('details', details())],
    );
    final own = object('Own', properties: [property('owner', details())]);
    final model = allOf(
      [parent, own],
      ownMember: own,
      additionalProperties: extra(),
    );

    expectConstructor(generate(model), 'fromJson', r'''
      factory Combined.fromJson(Object? json) {
        final _$map = json.decodeMap(context: r'Combined');
        const _$knownKeys = {r'owner'};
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
          own: Own.fromJson(json),
          parent: Parent.fromJson(json),
          additionalProperties: _$additional,
        );
      }
    ''');
  });
}
