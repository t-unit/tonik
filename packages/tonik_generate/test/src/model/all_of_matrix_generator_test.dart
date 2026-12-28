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

  group('AllOfGenerator toMatrix generation', () {
    test('generates toMatrix method with correct signature', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfPrimitive',
        models: [
          StringModel(context: context),
          IntegerModel(context: context),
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

      final generatedClass = generator.generateClass(model);
      final toMatrixMethod = generatedClass.methods.firstWhere(
        (m) => m.name == 'toMatrix',
      );

      expect(toMatrixMethod.returns?.accept(emitter).toString(), 'String');
      expect(toMatrixMethod.requiredParameters.length, 1);
      expect(toMatrixMethod.requiredParameters.first.name, 'paramName');
      expect(
        toMatrixMethod.requiredParameters.first.type
            ?.accept(emitter)
            .toString(),
        'String',
      );
      expect(toMatrixMethod.optionalParameters.length, 2);
      expect(
        toMatrixMethod.optionalParameters.map((p) => p.name),
        containsAll(['explode', 'allowEmpty']),
      );
    });

    test('generates toMatrix for complex-only AllOf', () {
      final class1 = ClassModel(
        isDeprecated: false,
        name: 'Class1',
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
      );

      final class2 = ClassModel(
        isDeprecated: false,
        name: 'Class2',
        properties: [
          Property(
            name: 'number',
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
      );

      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfComplex',
        models: [class1, class2],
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
String toMatrix( String paramName, { required bool explode, required bool allowEmpty, }) { return parameterProperties(allowEmpty: allowEmpty) .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty); }
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for primitive-only AllOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfPrimitive',
        models: [
          StringModel(context: context),
          IntegerModel(context: context),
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          final _$values = <String>{};
          final _$intMatrix = this.int.toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
          _$values.add(_$intMatrix);
          final _$stringMatrix = this.string.toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
          _$values.add(_$stringMatrix);
          if (_$values.length > 1) {
            throw EncodingException(
              r'Inconsistent allOf matrix encoding for AllOfPrimitive: all values must encode to the same result',
            );
          }
          return _$values.first;
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix with runtime validation for dynamic models', () {
      final anyOfModel = AnyOfModel(
        isDeprecated: false,
        name: 'AnyOfModel',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (
            discriminatorValue: 'complex',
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
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classModel = ClassModel(
        isDeprecated: false,
        name: 'ClassModel',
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
      );

      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfWithDynamic',
        models: [anyOfModel, classModel],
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          if (this.currentEncodingShape == EncodingShape.mixed) {
            throw EncodingException(
              'Simple encoding not supported: contains complex types',
            );
          }
          return parameterProperties(allowEmpty: allowEmpty).toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test('generates toMatrix for empty AllOf', () {
      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfEmpty',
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return ''.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for AllOf with enum', () {
      final enumModel = EnumModel(
        isDeprecated: false,
        name: 'Status',
        values: {
          const EnumEntry(value: 'active', nameOverride: null),
          const EnumEntry(value: 'inactive', nameOverride: null),
        },
        isNullable: false,
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfEnum',
        models: [
          enumModel,
          StringModel(context: context),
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          final _$values = <String>{};
          final _$statusMatrix = this.status.toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
          _$values.add(_$statusMatrix);
          final _$stringMatrix = this.string.toMatrix(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
          );
          _$values.add(_$stringMatrix);
          if (_$values.length > 1) {
            throw EncodingException(
              r'Inconsistent allOf matrix encoding for AllOfEnum: all values must encode to the same result',
            );
          }
          return _$values.first;
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix for AllOf with nested composition types', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'OneOfType',
        models: [
          (discriminatorValue: 'string', model: StringModel(context: context)),
          (discriminatorValue: 'int', model: IntegerModel(context: context)),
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

      final classModel = ClassModel(
        isDeprecated: false,
        name: 'ClassModel',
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
      );

      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfNested',
        models: [oneOfModel, classModel],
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          throw EncodingException(
            'Simple encoding not supported: contains complex types',
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('generates toMatrix that throws for cannotBeSimplyEncoded', () {
      final classModel = ClassModel(
        isDeprecated: false,
        name: 'ClassModel',
        properties: [
          Property(
            name: 'nested',
            model: ClassModel(
              isDeprecated: false,
              name: 'NestedClass',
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
      );

      final model = AllOfModel(
        isDeprecated: false,
        name: 'AllOfComplex',
        models: [classModel],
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

      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
String toMatrix( String paramName, { required bool explode, required bool allowEmpty, }) { return parameterProperties( allowEmpty: allowEmpty, ).toMatrix(paramName, explode: explode, allowEmpty: allowEmpty); }
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    group('toMatrix with list models', () {
      test('generates toMatrix for AllOf with List<String> model', () {
        final listModel = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AllOfModel(
          isDeprecated: false,
          name: 'AllOfList',
          models: [listModel],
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

        final generatedClass = generator.generateClass(model);
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = r'''
          String toMatrix(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
          }) {
            final _$values = <String>{};
            final _$listMatrix = this.list.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            );
            _$values.add(_$listMatrix);
            if (_$values.length > 1) {
              throw EncodingException(
                r'Inconsistent allOf matrix encoding for AllOfList: all values must encode to the same result',
              );
            }
            return _$values.first;
          }
        ''';
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates toMatrix for AllOf with List<int> model', () {
        final listModel = ListModel(
          content: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AllOfModel(
          isDeprecated: false,
          name: 'AllOfIntList',
          models: [listModel],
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

        final generatedClass = generator.generateClass(model);
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = r'''
          String toMatrix(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
          }) {
            final _$values = <String>{};
            final _$listMatrix = this.list
                .map<String>(
                  (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                )
                .toList()
                .toMatrix(
                  paramName,
                  explode: explode,
                  allowEmpty: allowEmpty,
                  alreadyEncoded: true,
                );
            _$values.add(_$listMatrix);
            if (_$values.length > 1) {
              throw EncodingException(
                r'Inconsistent allOf matrix encoding for AllOfIntList: all values must encode to the same result',
              );
            }
            return _$values.first;
          }
        ''';
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates toMatrix delegating to parameterProperties for '
          'ListModel with complex content', () {
        final complexListModel = ListModel(
          content: ClassModel(
            isDeprecated: false,
            name: 'ComplexItem',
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
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AllOfModel(
          isDeprecated: false,
          name: 'AllOfComplexList',
          models: [complexListModel],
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

        final generatedClass = generator.generateClass(model);
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = '''
String toMatrix( String paramName, { required bool explode, required bool allowEmpty, }) { return parameterProperties(allowEmpty: allowEmpty) .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty); }
''';
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test(
        'generates toMatrix delegating to parameterProperties for MapModel',
        () {
          final mapModel = MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final model = AllOfModel(
            isDeprecated: false,
            name: 'AllOfMap',
            models: [mapModel],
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

          final generatedClass = generator.generateClass(model);
          final classCode = format(generatedClass.accept(emitter).toString());

          const expectedMethod = '''
String toMatrix( String paramName, { required bool explode, required bool allowEmpty, }) { return parameterProperties(allowEmpty: allowEmpty) .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty); }
''';
          expect(
            collapseWhitespace(classCode),
            contains(collapseWhitespace(expectedMethod)),
          );
        },
      );

      test('generates toMatrix for AllOf with multiple list models', () {
        final listStringModel = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final listIntModel = ListModel(
          content: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AllOfModel(
          isDeprecated: false,
          name: 'AllOfMultipleLists',
          models: [listStringModel, listIntModel],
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

        final generatedClass = generator.generateClass(model);
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = r'''
          String toMatrix(
            String paramName, {
            required bool explode,
            required bool allowEmpty,
          }) {
            final _$values = <String>{};
            final _$list2Matrix = this.list2
                .map<String>(
                  (e) => e.uriEncode(allowEmpty: allowEmpty, textEncoding: utf8),
                )
                .toList()
                .toMatrix(
                  paramName,
                  explode: explode,
                  allowEmpty: allowEmpty,
                  alreadyEncoded: true,
                );
            _$values.add(_$list2Matrix);
            final _$listMatrix = this.list.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            );
            _$values.add(_$listMatrix);
            if (_$values.length > 1) {
              throw EncodingException(
                r'Inconsistent allOf matrix encoding for AllOfMultipleLists: all values must encode to the same result',
              );
            }
            return _$values.first;
          }
        ''';
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });
  });
}
