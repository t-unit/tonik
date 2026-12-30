import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';

/// Generates a hash code method for a class with the given properties.
///
/// [properties] is a list of tuples containing the normalized property name
/// and whether it's a collection.
/// [tuples] are the [deepEqualityTuples] of the properties.
Method generateHashCodeMethod({
  required List<({String normalizedName, bool hasCollectionValue})> properties,
  List<TupleModel> tuples = const [],
}) {
  final methodBuilder = MethodBuilder()
    ..name = 'hashCode'
    ..type = MethodType.getter
    ..returns = refer('int', 'dart:core')
    ..annotations.add(refer('override', 'dart:core'));

  final hasCollections = properties.any((p) => p.hasCollectionValue);
  final codeLines = <Code>[];

  if (properties.isEmpty) {
    methodBuilder
      ..lambda = true
      ..body = refer('this').property('runtimeType').property('hashCode').code;
    return methodBuilder.build();
  }

  if (properties.length == 1) {
    final prop = properties.first;
    if (prop.hasCollectionValue) {
      codeLines
        ..add(declareDeepEquality('deepEquals', tuples))
        ..add(
          refer('deepEquals')
              .property('hash')
              .call([refer('this').property(prop.normalizedName)])
              .returned
              .statement,
        );
    } else {
      methodBuilder
        ..lambda = true
        ..body = refer('this')
            .property(prop.normalizedName)
            .property('hashCode')
            .code;
      return methodBuilder.build();
    }
  } else {
    if (hasCollections) {
      codeLines.add(declareDeepEquality('deepEquals', tuples));
    }

    final hashArgs = properties.map((prop) {
      if (prop.hasCollectionValue) {
        return refer('deepEquals')
            .property('hash')
            .call([refer('this').property(prop.normalizedName)]);
      } else {
        return refer('this').property(prop.normalizedName);
      }
    }).toList();

    codeLines.add(
      refer(
        'Object',
        'dart:core',
      ).property('hashAll').call([literalList(hashArgs)]).returned.statement,
    );
  }

  methodBuilder.body = Block.of(codeLines);
  return methodBuilder.build();
}
