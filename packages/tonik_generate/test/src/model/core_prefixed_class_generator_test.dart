import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';

void main() {
  group('ClassGenerator with CorePrefixedAllocator', () {
    late ClassGenerator generator;
    late NameManager nameManager;
    late NameGenerator nameGenerator;
    late Context context;

    setUp(() {
      nameGenerator = NameGenerator();
      nameManager = NameManager(
        generator: nameGenerator,
        stableModelSorter: StableModelSorter(),
      );
      generator = ClassGenerator(nameManager: nameManager, package: 'example');
      context = Context.initial();
    });

    test('qualifies the superclass when the model has the same name', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'ObjectParameterEncodable',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.url, 'package:tonik_util/tonik_util.dart');
      expect(generatedClass.name, 'ObjectParameterEncodable');

      final allocator = CorePrefixedAllocator(
        additionalImports: ['package:tonik_util/tonik_util.dart'],
      );
      expect(
        allocator.allocate(generatedClass.extend!),
        '_i1.ObjectParameterEncodable',
      );
    });

    test('generates code with prefixed dart:core types', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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
          Property(
            name: 'isActive',
            model: BooleanModel(context: context),
            isRequired: false,
            isNullable: true,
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
        unionKeys: const {},
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final result = generator.generate(model);

      // Check that the generated code contains dart:core prefixes:
      expect(result.code, contains("import 'dart:core' as _i"));
      expect(result.code, contains('_i'));

      // Verify that core types have prefixes:
      final coreTypeRegex = RegExp(r'_i\d+\.(String|int|bool|Map|List)');
      expect(coreTypeRegex.hasMatch(result.code), isTrue);
    });
  });
}
