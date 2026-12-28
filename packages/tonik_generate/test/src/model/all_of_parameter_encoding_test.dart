import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AllOfGenerator generator;
  late NameManager nameManager;
  late NameGenerator nameGenerator;
  late Context context;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    generator = AllOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('parameterProperties', () {
    test('method exists with correct signature for allOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'Combined',
        models: [
          ClassModel(
            isDeprecated: false,
            name: 'Base',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);
      final method = combinedClass.methods.firstWhere(
        (m) => m.name == 'parameterProperties',
        orElse: () => throw StateError('parameterProperties method not found'),
      );

      expect(method.name, 'parameterProperties');
      expect(
        method.returns?.accept(emitter).toString().replaceAll(' ', ''),
        'Map<String,PropertyValue>',
      );
      expect(method.optionalParameters.length, 1);
      expect(
        method.optionalParameters.map((p) => p.name),
        containsAll(['allowEmpty']),
      );
    });

    test('omits parameterProperties for primitive-only allOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'Combined',
        models: [StringModel(context: context)],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);

      expect(combinedClass.methods.map((m) => m.name), [
        'currentEncodingShape',
        'toJson',
        'toSimple',
        'toForm',
        'toLabel',
        'toMatrix',
        'uriEncode',
        'operator ==',
        'hashCode',
        'copyWith',
      ]);
    });

    test('encodes allOf with only complex types by merging properties', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'ComplexOnly',
        models: [
          ClassModel(
            isDeprecated: false,
            name: 'Base',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);
      final classCode = format(combinedClass.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mergedProperties = <String, PropertyValue>{};
  _$mergedProperties.addAll(
    this.$base.parameterProperties(allowEmpty: allowEmpty),
  );
  return _$mergedProperties;
}
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('omits parameterProperties for simple and complex allOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'Mixed',
        models: [
          StringModel(context: context),
          ClassModel(
            isDeprecated: false,
            name: 'Base',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);

      expect(combinedClass.methods.map((m) => m.name), [
        'currentEncodingShape',
        'toJson',
        'toSimple',
        'toForm',
        'toLabel',
        'toMatrix',
        'operator ==',
        'hashCode',
        'copyWith',
      ]);
    });

    test('merges properties for allOf with multiple complex models', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'CombinedModels',
        models: [
          ClassModel(
            isDeprecated: false,
            name: 'FirstModel',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          ClassModel(
            isDeprecated: false,
            name: 'SecondModel',
            properties: const [],
            context: context,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);
      final classCode = format(combinedClass.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mergedProperties = <String, PropertyValue>{};
  _$mergedProperties.addAll(
    this.firstModel.parameterProperties(allowEmpty: allowEmpty),
  );
  _$mergedProperties.addAll(
    this.secondModel.parameterProperties(allowEmpty: allowEmpty),
  );
  return _$mergedProperties;
}
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'merges a duplicate property that is an array in one member and a scalar '
      'in another as a plain last-member-wins overwrite',
      () {
        final model = AllOfModel(
          isDeprecated: false,
          name: 'DuplicateShapeAllOf',
          models: [
            ClassModel(
              isDeprecated: false,
              name: 'ArrayMember',
              properties: [
                Property(
                  name: 'value',
                  model: ListModel(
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
                  isRequired: true,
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
              examples: const [],
              nameOverride: null,
              description: null,
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            ClassModel(
              isDeprecated: false,
              name: 'ScalarMember',
              properties: [
                Property(
                  name: 'value',
                  model: StringModel(context: context),
                  isRequired: true,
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
              examples: const [],
              nameOverride: null,
              description: null,
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ],
          ownMember: null,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final combinedClass = generator.generateClass(model);
        final classCode = format(combinedClass.accept(emitter).toString());

        const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mergedProperties = <String, PropertyValue>{};
  _$mergedProperties.addAll(
    this.arrayMember.parameterProperties(allowEmpty: allowEmpty),
  );
  _$mergedProperties.addAll(
    this.scalarMember.parameterProperties(allowEmpty: allowEmpty),
  );
  return _$mergedProperties;
}
''';

        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test(
      'runtime check for allOf with complex class and mixed encoding anyOf',
      () {
        final anyOfModel = AnyOfModel(
          isDeprecated: false,
          name: 'StringOrComplex',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (
              discriminatorValue: null,
              model: ClassModel(
                isDeprecated: false,
                name: 'ComplexData',
                properties: [
                  Property(
                    name: 'id',
                    model: IntegerModel(context: context),
                    isRequired: true,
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
                examples: const [],
                nameOverride: null,
                description: null,
                patternProperties: const [],
                additionalPropertiesPolicy: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model = AllOfModel(
          isDeprecated: false,
          name: 'MixedEncodingAllOf',
          models: [
            ClassModel(
              isDeprecated: false,
              name: 'SimpleModel',
              properties: [
                Property(
                  name: 'name',
                  model: StringModel(context: context),
                  isRequired: true,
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
              examples: const [],
              nameOverride: null,
              description: null,
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            anyOfModel,
          ],
          ownMember: null,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final combinedClass = generator.generateClass(model);
        final classCode = format(combinedClass.accept(emitter).toString());

        const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$mergedProperties = <String, PropertyValue>{};
  _$mergedProperties.addAll(
    this.stringOrComplex.parameterProperties(allowEmpty: allowEmpty),
  );
  _$mergedProperties.addAll(
    this.simpleModel.parameterProperties(allowEmpty: allowEmpty),
  );
  return _$mergedProperties;
}
''';

        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test('returns empty map for empty allOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'Empty',
        models: const [],
        ownMember: null,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final combinedClass = generator.generateClass(model);
      final classCode = format(combinedClass.accept(emitter).toString());

      const expectedMethod = '''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { return <String, PropertyValue>{}; }
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
