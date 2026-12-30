import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';

/// Free-form values can contain mutable collections in either collection mode.
bool usesDeepCollectionEquality(
  Model model, {
  required bool useImmutableCollections,
}) {
  final visited = <Model>{};

  bool needsDeepEquality(Model model) => switch (model.resolved) {
    AnyModel() => true,
    ListModel() || MapModel() => !useImmutableCollections,
    final TupleModel tuple when visited.add(tuple) =>
      (tuple.rest != null && !useImmutableCollections) ||
          tuple.itemModels.any(needsDeepEquality),
    _ => false,
  };

  return needsDeepEquality(model);
}

/// The tuples inside [models] that plain record equality cannot compare.
List<TupleModel> deepEqualityTuples(
  Iterable<Model> models, {
  required bool useImmutableCollections,
}) {
  final visited = <Model>{};
  final tuples = <TupleModel>[];

  void visit(Model model) {
    final resolved = model.resolved;
    if (!visited.add(resolved)) return;
    switch (resolved) {
      case ListModel(:final content):
        visit(content);
      case MapModel(:final valueModel):
        visit(valueModel);
      case TupleModel(:final itemModels):
        if (usesDeepCollectionEquality(
          resolved,
          useImmutableCollections: useImmutableCollections,
        )) {
          tuples.add(resolved);
        }
        itemModels.forEach(visit);
      case _:
        break;
    }
  }

  models.forEach(visit);
  return tuples;
}

/// Declares [name] as an equality that compares collections by value and
/// looks inside [tuples].
Code declareDeepEquality(String name, List<TupleModel> tuples) {
  final deepCollectionEquality = refer(
    'DeepCollectionEquality',
    'package:collection/collection.dart',
  );
  if (tuples.isEmpty) {
    return declareConst(name).assign(deepCollectionEquality.call([])).statement;
  }

  final shapes = {
    for (final tuple in tuples)
      (positions: tuple.elements.length, hasRest: tuple.rest != null),
  };
  final fieldsOf = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'value'))
      ..body = SwitchExpression(
        (b) => b
          ..value = refer('value')
          ..cases.addAll([
            for (final (:positions, :hasRest) in shapes)
              CaseExpression(
                (b) => b
                  ..pattern = Pattern.record(
                    positional: [
                      for (var i = 0; i < positions; i++)
                        Pattern.declareFinal('e$i'),
                    ],
                    named: {if (hasRest) 'rest': Pattern.declareFinal('rest')},
                  )
                  ..body = literalList([
                    for (var i = 0; i < positions; i++) refer('e$i'),
                    if (hasRest) refer('rest'),
                  ]),
              ),
            CaseExpression(
              (b) => b
                ..pattern = Pattern.wildcard
                ..body = literalNull,
            ),
          ]),
      ).code,
  ).closure;

  return declareFinal(name)
      .assign(
        deepCollectionEquality.call([
          refer(
            'TupleEquality',
            'package:tonik_util/tonik_util.dart',
          ).call([fieldsOf]),
        ]),
      )
      .statement;
}

/// Generates an equals method for a class with the given properties.
///
/// [className] is the name of the class to generate the equals method for.
/// [properties] is a list of tuples containing the normalized property name
/// and whether it's a collection.
/// [tuples] are the [deepEqualityTuples] of the properties.
Method generateEqualsMethod({
  required String className,
  required List<({String normalizedName, bool hasCollectionValue})> properties,
  List<TupleModel> tuples = const [],
}) {
  var hasCollectionProperties = false;
  final comparisons = <String>[];

  for (final prop in properties) {
    final name = prop.normalizedName;

    if (prop.hasCollectionValue) {
      hasCollectionProperties = true;
      comparisons.add('_\$deepEquals.equals(other.$name, this.$name)');
    } else {
      comparisons.add('other.$name == this.$name');
    }
  }

  final methodBuilder = MethodBuilder()
    ..name = 'operator =='
    ..returns = refer('bool', 'dart:core')
    ..annotations.add(refer('override', 'dart:core'))
    ..requiredParameters.add(
      Parameter(
        (b) => b
          ..name = 'other'
          ..type = refer('Object', 'dart:core'),
      ),
    );

  final codeLines = <Code>[
    Code.scope((allocate) {
      final identical = allocate(refer('identical', 'dart:core'));
      return 'if ($identical(this, other)) return true;';
    }),
  ];

  if (hasCollectionProperties) {
    codeLines.add(declareDeepEquality(r'_$deepEquals', tuples));
  }

  if (properties.isEmpty) {
    codeLines.add(Code('return other is $className;'));
  } else {
    codeLines
      ..add(Code('return other is $className && '))
      ..add(Code('  ${comparisons.join(' && ')};'));
  }

  methodBuilder.body = Block.of(codeLines);

  return methodBuilder.build();
}
