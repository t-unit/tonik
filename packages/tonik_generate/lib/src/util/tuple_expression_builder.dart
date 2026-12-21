import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';

/// Builds a list literal with the encoded items of a tuple record, such as
/// `switch (pair) { (final e0, final e1) => [e0, e1.toJson()] }`.
///
/// Missing optional positions at the end are left off. [encodeItem] encodes
/// the local variable it is given. Items for which [isSentAsIs] returns
/// `true` are not passed to it.
Expression buildTupleItemsExpression(
  Expression receiver,
  TupleModel model, {
  required bool isNullable,
  required Expression Function(
    String variable,
    Model model, {
    required bool isNullable,
  })
  encodeItem,
  required bool Function(Model model, {required bool isNullable}) isSentAsIs,
}) {
  final elements = model.elements;
  final rest = model.rest;

  // An array cannot skip a position, so everything up to this one is sent.
  final lastAlwaysSent = elements.lastIndexWhere(
    (element) => element.isRequired || element.isNullable,
  );

  Expression encodePosition(int index, TupleElement element) {
    final variable = 'e$index';
    if (index <= lastAlwaysSent) {
      return encodeItem(
        variable,
        element.model,
        isNullable: element.isEffectivelyNullable,
      );
    }

    final presentItems = [
      for (var later = index; later < elements.length; later++)
        'e$later != null',
      if (rest != null) 'rest.isNotEmpty',
    ];
    final isLastItem = presentItems.length == 1;
    if (isLastItem && isSentAsIs(element.model, isNullable: false)) {
      return CodeExpression(Code('?$variable'));
    }
    return CodeExpression(
      Block.of([
        Code('if (${presentItems.join(' || ')}) '),
        encodeItem(variable, element.model, isNullable: !isLastItem).code,
      ]),
    );
  }

  Expression encodeRest(Model rest) {
    final isRestNullable = model.isRestNullable || rest.isEffectivelyNullable;
    if (isSentAsIs(rest, isNullable: isRestNullable)) {
      return const CodeExpression(Code('...rest'));
    }
    return CodeExpression(
      Block.of([
        const Code('for (final e in rest) '),
        encodeItem('e', rest, isNullable: isRestNullable).code,
      ]),
    );
  }

  return SwitchExpression(
    (b) => b
      ..value = receiver
      ..cases.addAll([
        if (isNullable) _nullCase,
        CaseExpression(
          (b) => b
            ..pattern = Pattern.record(
              positional: [
                for (var index = 0; index < elements.length; index++)
                  Pattern.declareFinal('e$index'),
              ],
              named: {if (rest != null) 'rest': Pattern.declareFinal('rest')},
            )
            ..body = literalList([
              for (final (index, element) in elements.indexed)
                encodePosition(index, element),
              if (rest != null) encodeRest(rest),
            ]),
        ),
      ]),
  );
}

/// Builds a `switch` that matches the shape of the list [receiver] and
/// decodes each position into a tuple record.
///
/// [itemType] is the static type of the list items. [isAlwaysList] tells
/// whether the static type of [receiver] is a list, so that a pattern for
/// any list needs no fallback. The fallback reports [rejectedValue] at
/// [location].
///
/// [decodeRest] receives the items after the last position, which are a
/// `List` when `isList` is `true` and another iterable otherwise.
Expression buildTupleFromListExpression(
  Expression receiver,
  TupleModel model, {
  required Reference itemType,
  required bool isAlwaysList,
  required bool isNullable,
  required Reference typedefReference,
  required Expression rejectedValue,
  required String location,
  required Expression Function(String value, int index, TupleElement element)
  decodePosition,
  required Expression Function(
    Expression items,
    Model rest, {
    required bool isList,
  })
  decodeRest,
}) {
  final elements = model.elements;
  final rest = model.rest;
  final requiredCount = elements.where((e) => e.isRequired).length;
  final hasOptionalElements = requiredCount < elements.length;
  final limitsLength = hasOptionalElements && model.rejectsExtraItems;
  final matchesAnyList =
      hasOptionalElements && requiredCount == 0 && !limitsLength;

  final requiredItems = Pattern.list(
    [
      for (var index = 0; index < requiredCount; index++)
        Pattern.declareFinal('e$index'),
    ],
    rest: rest != null && !hasOptionalElements
        ? Pattern.declareFinal('rest')
        : null,
    restIndex: rest == null && !hasOptionalElements && model.rejectsExtraItems
        ? null
        : requiredCount,
  );
  final wholeList = Pattern.declareFinal(
    'list',
    type: TypeReference(
      (b) => b
        ..symbol = 'List'
        ..url = 'dart:core'
        ..types.add(itemType),
    ),
  );
  final restItems = hasOptionalElements
      ? refer('list').property('skip').call([literalNum(elements.length)])
      : refer('rest');

  return SwitchExpression(
    (b) => b
      ..value = receiver
      ..cases.addAll([
        if (isNullable) _nullCase,
        CaseExpression(
          (b) => b
            ..pattern = !hasOptionalElements
                ? requiredItems
                : requiredCount == 0
                ? wholeList
                : requiredItems.and(wholeList)
            ..guard = limitsLength
                ? refer('list')
                      .property('length')
                      .lessOrEqualTo(literalNum(elements.length))
                : null
            ..body = literalRecord(
              [
                for (final (index, element) in elements.indexed)
                  decodePosition(
                    element.isRequired
                        ? 'e$index'
                        : 'list.elementAtOrNull($index)',
                    index,
                    element,
                  ),
              ],
              {
                if (rest != null)
                  'rest': decodeRest(
                    restItems,
                    rest,
                    isList: !hasOptionalElements,
                  ),
              },
            ),
        ),
        if (!isAlwaysList || !matchesAnyList)
          CaseExpression(
            (b) => b
              ..pattern = Pattern.wildcard
              ..body =
                  refer(
                    'InvalidTypeException',
                    'package:tonik_util/tonik_util.dart',
                  ).call([], {
                    'value': rejectedValue.property('toString').call([]),
                    'targetType': typedefReference,
                    'context': specLiteralString(location),
                  }).thrown,
          ),
      ]),
  );
}

final _nullCase = CaseExpression(
  (b) => b
    ..pattern = Pattern.literal(null)
    ..body = literalNull,
);
