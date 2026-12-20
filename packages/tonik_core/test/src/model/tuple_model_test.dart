import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  late Context context;

  setUp(() {
    context = Context.initial();
  });

  TupleModel tuple({
    String? name = 'Pair',
    List<TupleElement>? elements,
    Model? rest,
    bool isRestNullable = false,
    bool rejectsExtraItems = false,
    bool isNullable = false,
    Context? at,
  }) => TupleModel(
    elements:
        elements ??
        [
          TupleElement(
            model: IntegerModel(context: at ?? context),
            isNullable: false,
            isRequired: true,
          ),
          TupleElement(
            model: StringModel(context: at ?? context),
            isNullable: false,
            isRequired: true,
          ),
        ],
    rest: rest,
    isRestNullable: isRestNullable,
    rejectsExtraItems: rejectsExtraItems,
    context: at ?? context,
    examples: const [],
    name: name,
    nameOverride: null,
    isNullable: isNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  group('TupleModel', () {
    test('encoding shape is complex', () {
      expect(tuple().encodingShape, EncodingShape.complex);
    });

    test('isEffectivelyNullable follows isNullable', () {
      expect(tuple().isEffectivelyNullable, isFalse);
      expect(tuple(isNullable: true).isEffectivelyNullable, isTrue);
    });

    test('nullable elements do not make the tuple nullable', () {
      final model = tuple(
        elements: [
          TupleElement(
            model: IntegerModel(context: context),
            isNullable: true,
            isRequired: false,
          ),
        ],
      );
      expect(model.isEffectivelyNullable, isFalse);
    });

    test('is a NamedModel', () {
      expect(tuple(), isA<NamedModel>());
      expect(tuple().name, 'Pair');
    });

    test('alias of a tuple resolves to the tuple', () {
      final inner = tuple();
      final alias = AliasModel(
        name: 'Alias',
        model: inner,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isDeprecated: false,
        description: null,
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(alias.resolved, same(inner));
      expect(alias.encodingShape, EncodingShape.complex);
    });
  });

  group('stable key of TupleModel', () {
    late StableModelSorter sorter;

    setUp(() {
      sorter = StableModelSorter();
    });

    test('ignores context', () {
      expect(
        sorter.stableKeyOf(tuple()),
        sorter.stableKeyOf(tuple(at: context.push('other'))),
      );
    });

    test('differs from a ListModel with the same name', () {
      final list = ListModel(
        name: 'Pair',
        content: IntegerModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      expect(sorter.stableKeyOf(tuple()), isNot(sorter.stableKeyOf(list)));
    });

    test('depends on element order and models', () {
      final swapped = tuple(
        elements: [
          TupleElement(
            model: StringModel(context: context),
            isNullable: false,
            isRequired: true,
          ),
          TupleElement(
            model: IntegerModel(context: context),
            isNullable: false,
            isRequired: true,
          ),
        ],
      );
      expect(sorter.stableKeyOf(tuple()), isNot(sorter.stableKeyOf(swapped)));
    });

    test('depends on required and nullable flags', () {
      TupleModel single({required bool isNullable, required bool isRequired}) =>
          tuple(
            elements: [
              TupleElement(
                model: IntegerModel(context: context),
                isNullable: isNullable,
                isRequired: isRequired,
              ),
            ],
          );

      final keys = {
        sorter.stableKeyOf(single(isNullable: false, isRequired: true)),
        sorter.stableKeyOf(single(isNullable: true, isRequired: true)),
        sorter.stableKeyOf(single(isNullable: false, isRequired: false)),
        sorter.stableKeyOf(single(isNullable: true, isRequired: false)),
      };
      expect(keys, hasLength(4));
    });

    test('depends on rest and items false', () {
      final keys = {
        sorter.stableKeyOf(tuple()),
        sorter.stableKeyOf(tuple(rest: NumberModel(context: context))),
        sorter.stableKeyOf(
          tuple(rest: NumberModel(context: context), isRestNullable: true),
        ),
        sorter.stableKeyOf(tuple(rejectsExtraItems: true)),
      };
      expect(keys, hasLength(4));
    });

    test('handles a recursive tuple', () {
      final model = tuple(name: 'Node');
      model.elements = [
        TupleElement(
          model: IntegerModel(context: context),
          isNullable: false,
          isRequired: true,
        ),
        TupleElement(model: model, isNullable: false, isRequired: false),
      ];
      expect(sorter.stableKeyOf(model), isNotEmpty);
    });
  });
}
