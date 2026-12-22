import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/recursion_detector.dart';

void main() {
  late Context context;

  setUp(() {
    context = Context.initial();
  });

  group('isRecursive', () {
    test('returns false for primitive types', () {
      expect(isRecursive(StringModel(context: context)), isFalse);
      expect(isRecursive(IntegerModel(context: context)), isFalse);
    });

    test('returns false for unnamed MapModel', () {
      final map = MapModel(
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
      expect(isRecursive(map), isFalse);
    });

    test('returns false for non-recursive named MapModel', () {
      final map = MapModel(
        name: 'StringMap',
        valueModel: StringModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(isRecursive(map), isFalse);
    });

    test('detects direct self-referential MapModel', () {
      final treeSelfRef = MapModel(
        name: 'Tree',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      treeSelfRef.valueModel = treeSelfRef;

      expect(isRecursive(treeSelfRef), isTrue);
    });

    test('detects direct self-referential ListModel (Forest)', () {
      final forest = ListModel(
        name: 'Forest',
        content: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      forest.content = forest;

      expect(isRecursive(forest), isTrue);
    });

    test('detects nested recursion through List inside Map', () {
      final tree = MapModel(
        name: 'Tree',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      tree.valueModel = ListModel(
        content: tree,
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(isRecursive(tree), isTrue);
    });

    test('detects indirect cycle: A <-> B', () {
      final a = MapModel(
        name: 'A',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final b = MapModel(
        name: 'B',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      a.valueModel = b;
      b.valueModel = a;

      expect(isRecursive(a), isTrue);
      expect(isRecursive(b), isTrue);
    });

    test('detects three-way indirect cycle: A -> B -> C -> A', () {
      final a = MapModel(
        name: 'A',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final b = MapModel(
        name: 'B',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final c = MapModel(
        name: 'C',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      a.valueModel = b;
      b.valueModel = c;
      c.valueModel = a;

      expect(isRecursive(a), isTrue);
      expect(isRecursive(b), isTrue);
      expect(isRecursive(c), isTrue);
    });

    test('detects recursion through AliasModel chain', () {
      final tree = MapModel(
        name: 'Tree',
        valueModel: AnyModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final alias = AliasModel(
        name: 'TreeAlias',
        model: tree,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      tree.valueModel = alias;

      expect(isRecursive(tree), isTrue);
    });

    group('TupleModel', () {
      TupleModel tuple(String? name) => TupleModel(
        name: name,
        elements: const [],
        rest: null,
        isRestNullable: false,
        rejectsExtraItems: false,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      TupleElement position(Model model) =>
          TupleElement(model: model, isNullable: false, isRequired: true);

      test('returns false for a named tuple of primitives', () {
        final pair = tuple('Pair')
          ..elements = [
            position(IntegerModel(context: context)),
            position(StringModel(context: context)),
          ];

        expect(isRecursive(pair), isFalse);
      });

      test('detects a tuple that references itself in a later position', () {
        final node = tuple('Node');
        node.elements = [
          position(IntegerModel(context: context)),
          position(node),
        ];

        expect(isRecursive(node), isTrue);
      });

      test('detects a tuple that reaches itself through its rest model', () {
        final node = tuple('Node');
        node
          ..elements = [position(IntegerModel(context: context))]
          ..rest = node;

        expect(isRecursive(node), isTrue);
      });

      test('detects a named list whose content is a tuple that references '
          'the list', () {
        final entry = tuple(null);
        final forest = ListModel(
          name: 'Forest',
          content: entry,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        entry.elements = [
          position(StringModel(context: context)),
          position(forest),
        ];

        expect(isRecursive(forest), isTrue);
      });
    });
  });
}
