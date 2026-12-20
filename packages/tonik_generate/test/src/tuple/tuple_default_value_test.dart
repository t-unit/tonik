import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/default_value_materialiser.dart';

import 'tuple_fixtures.dart';

void main() {
  const package = 'example';
  late Context context;
  late NameManager nameManager;
  final formatter = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  );

  String render(Expression expression) {
    final method = Method(
      (b) => b
        ..name = '_render'
        ..lambda = true
        ..body = expression.code,
    );
    return collapseWhitespace(
      formatter.format('${method.accept(DartEmitter())};'),
    );
  }

  String body(String code) =>
      collapseWhitespace(formatter.format('_render() => $code;'));

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  Expression? materialise(
    Object? jsonValue,
    Model model, {
    bool useImmutableCollections = false,
  }) => materialiseConstDefault(
    jsonValue: jsonValue,
    targetModel: model,
    nameManager: nameManager,
    package: package,
    useImmutableCollections: useImmutableCollections,
  );

  TupleModel pair() => tupleModel(
    [
      tupleElement(IntegerModel(context: context)),
      tupleElement(StringModel(context: context)),
    ],
    context: context,
    name: 'Pair',
  );

  test('list matching the positions becomes a const record', () {
    final result = materialise(const [1, 'a'], pair());
    expect(result, isNotNull);
    expect(render(result!), body("const (1, r'a')"));
  });

  test('missing optional positions become null', () {
    final model = tupleModel([
      tupleElement(IntegerModel(context: context)),
      tupleElement(StringModel(context: context), isRequired: false),
    ], context: context);

    final result = materialise(const [1], model);
    expect(result, isNotNull);
    expect(render(result!), body('const (1, null)'));
  });

  test('extra items fill the rest list', () {
    final model = tupleModel(
      [tupleElement(IntegerModel(context: context))],
      context: context,
      rest: NumberModel(context: context),
    );

    final result = materialise(const [1, 2.5, 3], model);
    expect(result, isNotNull);
    expect(render(result!), body('const (1, rest: <num>[2.5, 3])'));
  });

  test('rest uses IListConst with immutable collections', () {
    final model = tupleModel(
      [tupleElement(IntegerModel(context: context))],
      context: context,
      rest: NumberModel(context: context),
    );

    final result = materialise(
      const [1, 2],
      model,
      useImmutableCollections: true,
    );
    expect(result, isNotNull);
    expect(render(result!), body('const (1, rest: IListConst(<num>[2]))'));
  });

  test('null in a nullable position is kept', () {
    final model = tupleModel([
      tupleElement(IntegerModel(context: context), isNullable: true),
      tupleElement(StringModel(context: context)),
    ], context: context);

    final result = materialise(const [null, 'a'], model);
    expect(result, isNotNull);
    expect(render(result!), body("const (null, r'a')"));
  });

  test('too few items for the required positions is dropped', () {
    expect(materialise(const [1], pair()), isNull);
  });

  test('extra items without rest are dropped', () {
    expect(materialise(const [1, 'a', 2], pair()), isNull);
  });

  test('wrong item type is dropped', () {
    expect(materialise(const ['a', 1], pair()), isNull);
  });

  test('null in a non-nullable position is dropped', () {
    expect(materialise(const [null, 'a'], pair()), isNull);
  });

  test('non-list default is dropped', () {
    expect(materialise(const {'a': 1}, pair()), isNull);
  });
}
