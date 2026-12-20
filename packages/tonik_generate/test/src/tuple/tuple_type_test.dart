import 'dart:io';

import 'package:code_builder/code_builder.dart';
import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/model/enum_generator.dart';
import 'package:tonik_generate/src/model/model_file_generator.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/model/typedef_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

import 'tuple_fixtures.dart';

void main() {
  const package = 'pkg';
  late Context context;
  late NameManager nameManager;
  late DartEmitter emitter;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  String typeOf(Model model, {bool useImmutableCollections = false}) =>
      typeReference(
        model,
        nameManager,
        package,
        useImmutableCollections: useImmutableCollections,
      ).accept(emitter).toString();

  group('type reference', () {
    test('inline tuple is a positional record type', () {
      final model = tupleModel([
        tupleElement(IntegerModel(context: context)),
        tupleElement(StringModel(context: context)),
      ], context: context);

      expect(typeOf(model), '(int, String)');
    });

    test('single position record keeps the trailing comma', () {
      final model = tupleModel([
        tupleElement(IntegerModel(context: context)),
      ], context: context);

      expect(typeOf(model), '(int,)');
    });

    test('optional positions are nullable', () {
      final model = tupleModel([
        tupleElement(IntegerModel(context: context)),
        tupleElement(StringModel(context: context), isRequired: false),
      ], context: context);

      expect(typeOf(model), '(int, String?)');
    });

    test('nullable element schema makes the position nullable', () {
      final model = tupleModel([
        tupleElement(IntegerModel(context: context), isNullable: true),
        tupleElement(StringModel(context: context)),
      ], context: context);

      expect(typeOf(model), '(int?, String)');
    });

    test('rest adds a named rest list field', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        rest: NumberModel(context: context),
      );

      expect(typeOf(model), '(int, String, {List<num> rest})');
    });

    test('nullable rest items make the list content nullable', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        rest: NumberModel(context: context),
        isRestNullable: true,
      );

      expect(typeOf(model), '(int, {List<num?> rest})');
    });

    test('rest uses IList with immutable collections', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        rest: NumberModel(context: context),
      );

      expect(
        typeOf(model, useImmutableCollections: true),
        '(int, {IList<num> rest})',
      );
    });

    test('items false adds no rest field', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        rejectsExtraItems: true,
      );

      expect(typeOf(model), '(int,)');
    });

    test('nullable tuple is a nullable record type', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        isNullable: true,
      );

      expect(typeOf(model), '(int, String)?');
    });

    test('positions reference named models and collections', () {
      final user = tupleHolder(const [], context: context, name: 'User');
      final model = tupleModel([
        tupleElement(user),
        tupleElement(
          ListModel(
            content: DateTimeModel(context: context),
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
      ], context: context);

      expect(typeOf(model), '(User, List<DateTime>)');
    });

    test('named tuple is referenced by its typedef name', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        name: 'Pair',
      );

      expect(typeOf(model), 'Pair');
    });

    test('inline tuple nested in a list', () {
      final list = ListModel(
        content: tupleModel([
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ], context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(typeOf(list), 'List<(int, String)>');
    });
  });

  group('typedef', () {
    late TypedefGenerator generator;

    setUp(() {
      generator = TypedefGenerator(nameManager: nameManager, package: package);
    });

    test('named tuple becomes a record typedef file', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        name: 'Pair',
      );

      final result = generator.generateTuple(model);

      expect(result.filename, 'pair.dart');
      expect(result.code, '''
// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i1;

typedef Pair = (_i1.int, _i1.String);
''');
    });

    test('typedef carries optional positions and rest', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context), isRequired: false),
        ],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
      );

      expect(
        generator.generateTupleTypedef(model).accept(emitter).toString().trim(),
        'typedef Measurement = (int, String?, {List<num> rest});',
      );
    });

    test('nullable named tuple typedef is nullable', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'MaybeOne',
        isNullable: true,
      );

      expect(
        generator.generateTupleTypedef(model).accept(emitter).toString().trim(),
        'typedef MaybeOne = (int,)?;',
      );
    });

    test('recursive tuple erases its self reference to Object?', () {
      final node = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Node',
      );
      node.elements = [
        tupleElement(IntegerModel(context: context)),
        tupleElement(node, isRequired: false),
      ];

      expect(
        generator.generateTupleTypedef(node).accept(emitter).toString().trim(),
        'typedef Node = (int, Object?);',
      );
    });
  });

  group('model file', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('tuple_model_file_');
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test('writes a file for a named tuple', () {
      final sorter = StableModelSorter();
      final fileGenerator = ModelFileGenerator(
        classGenerator: ClassGenerator(
          nameManager: nameManager,
          package: package,
        ),
        enumGenerator: EnumGenerator(nameManager: nameManager),
        anyOfGenerator: AnyOfGenerator(
          nameManager: nameManager,
          package: package,
          stableModelSorter: sorter,
        ),
        oneOfGenerator: OneOfGenerator(
          nameManager: nameManager,
          package: package,
          stableModelSorter: sorter,
        ),
        typedefGenerator: TypedefGenerator(
          nameManager: nameManager,
          package: package,
        ),
        allOfGenerator: AllOfGenerator(
          nameManager: nameManager,
          package: package,
          stableModelSorter: sorter,
        ),
      );
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        name: 'Pair',
      );

      fileGenerator.writeOne(
        model,
        outputDirectory: tempDir.path,
        package: package,
      );

      final file = File(
        path.join(tempDir.path, package, 'lib', 'src', 'model', 'pair.dart'),
      );
      expect(file.existsSync(), isTrue);
      expect(
        file.readAsStringSync(),
        contains('typedef Pair = (_i1.int, _i1.String);'),
      );
    });
  });
}
