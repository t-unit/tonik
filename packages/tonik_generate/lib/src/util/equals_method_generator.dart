import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';

/// Free-form values can contain mutable collections in either collection mode.
bool usesDeepCollectionEquality(
  Model model, {
  required bool useImmutableCollections,
}) {
  final resolved = model.resolved;
  return resolved is AnyModel ||
      (!useImmutableCollections &&
          (resolved is ListModel || resolved is MapModel));
}

/// How to compare a tuple-typed property whose record holds collections.
///
/// Records compare their fields with `==`, which is identity for `List` and
/// `Map`, so such tuples compare their `fields` as a list instead.
typedef TupleComparison = ({List<String> fields, bool isNullable});

/// Returns how to compare [model] when it is a tuple that holds mutable
/// collections, or `null` when plain `==` is correct.
TupleComparison? tupleComparison(
  Model model, {
  required bool useImmutableCollections,
  required bool isNullable,
}) {
  final resolved = model.resolved;
  if (resolved is! TupleModel) return null;
  if (!_tupleNeedsDeepEquality(
    resolved,
    useImmutableCollections: useImmutableCollections,
    visited: {},
  )) {
    return null;
  }
  return (
    fields: [
      for (var i = 1; i <= resolved.elements.length; i++) '\$$i',
      if (resolved.rest != null) 'rest',
    ],
    isNullable: isNullable || resolved.isNullable,
  );
}

bool _tupleNeedsDeepEquality(
  TupleModel tuple, {
  required bool useImmutableCollections,
  required Set<TupleModel> visited,
}) {
  if (!visited.add(tuple)) return false;
  if (tuple.rest != null && !useImmutableCollections) return true;
  return tuple.elements.any((element) {
    final resolved = element.model.resolved;
    if (resolved is TupleModel) {
      return _tupleNeedsDeepEquality(
        resolved,
        useImmutableCollections: useImmutableCollections,
        visited: visited,
      );
    }
    return usesDeepCollectionEquality(
      element.model,
      useImmutableCollections: useImmutableCollections,
    );
  });
}

/// The positions of the tuple in [receiver] as a list literal, for deep
/// comparison and hashing.
String tupleFieldsList(String receiver, TupleComparison comparison) {
  final access = comparison.isNullable ? '?.' : '.';
  return '[${comparison.fields.map((f) => '$receiver$access$f').join(', ')}]';
}

/// Generates an equals method for a class with the given properties.
///
/// [className] is the name of the class to generate the equals method for.
/// [properties] is a list of tuples containing the normalized property name
/// and whether it's a collection.
Method generateEqualsMethod({
  required String className,
  required List<({String normalizedName, bool hasCollectionValue})> properties,
  Map<String, TupleComparison> tupleComparisons = const {},
}) {
  var hasCollectionProperties = false;
  final comparisons = <String>[];

  for (final prop in properties) {
    final name = prop.normalizedName;
    final tuple = tupleComparisons[name];

    if (tuple != null) {
      hasCollectionProperties = true;
      if (tuple.isNullable) {
        comparisons.add('(other.$name == null) == (this.$name == null)');
      }
      comparisons.add(
        '_\$deepEquals.equals(${tupleFieldsList('other.$name', tuple)}, '
        '${tupleFieldsList('this.$name', tuple)})',
      );
    } else if (prop.hasCollectionValue) {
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
    codeLines.add(
      declareConst(r'_$deepEquals')
          .assign(
            refer(
              'DeepCollectionEquality',
              'package:collection/collection.dart',
            ).call([]),
          )
          .statement,
    );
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
