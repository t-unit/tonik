import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

/// The conditions under which the position at [index] has to be sent, joined
/// by `or`, or an empty list when it is always sent.
///
/// An array cannot skip a position, so a missing optional position is sent
/// when anything after it is present.
List<String> tuplePresenceChecks(TupleModel model, int index) {
  final elements = model.elements;
  final lastRequired = elements.lastIndexWhere((e) => e.isRequired);
  if (index <= lastRequired) return const [];
  return [
    for (var later = index; later < elements.length; later++) 'e$later != null',
    if (model.rest != null) 'rest.isNotEmpty',
  ];
}

/// Code for an item that never has a value only throws, so a variable for it
/// would be unused.
bool _neverHasValue(Model model, {required bool isNullable}) =>
    model.resolved is NeverModel && !isNullable;

Pattern _itemPattern(int index, TupleElement element) =>
    _neverHasValue(element.model, isNullable: element.isEffectivelyNullable)
    ? Pattern.wildcard
    : Pattern.declareFinal('e$index');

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

  Expression encodePosition(int index, TupleElement element) {
    final variable = 'e$index';
    final presentItems = tuplePresenceChecks(model, index);
    if (presentItems.isEmpty) {
      return encodeItem(
        variable,
        element.model,
        isNullable:
            element.isNullable || isNullableParameterType(element.model),
      );
    }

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
    final isRestNullable =
        model.isRestNullable || isNullableParameterType(rest);
    if (isSentAsIs(rest, isNullable: isRestNullable)) {
      return const CodeExpression(Code('...rest'));
    }
    final variable = _neverHasValue(rest, isNullable: isRestNullable)
        ? '_'
        : 'e';
    return CodeExpression(
      Block.of([
        Code('for (final $variable in rest) '),
        encodeItem(variable, rest, isNullable: isRestNullable).code,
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
                for (final (index, element) in elements.indexed)
                  _itemPattern(index, element),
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
      for (final (index, element) in elements.take(requiredCount).indexed)
        _itemPattern(index, element),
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

/// Decodes the split parts of a text [value] into a tuple record.
///
/// [strings] is the list of parts. [areStringsDecoded] tells whether they are
/// ready to use as strings. If not, [decodeItem] runs for strings as well. An
/// empty part of a nullable position is read as `null`.
Expression buildTupleFromStringsExpression(
  Expression strings,
  TupleModel model, {
  required Expression value,
  required bool isNullable,
  required bool areStringsDecoded,
  required String typedefName,
  required String? package,
  required String location,
  required bool useImmutableCollections,
  required Expression Function(
    Expression item,
    Model model, {
    required bool isRequired,
    required String location,
  })
  decodeItem,
}) {
  Expression decode(
    Expression item,
    Model itemModel, {
    required String itemLocation,
    required bool isItemNullable,
    bool canBeMissing = false,
  }) {
    final resolved = itemModel.resolved;
    // Only the scalar decoders read an empty value as null on their own.
    final guardsEmpty =
        isItemNullable &&
        (resolved is StringModel ||
            resolved is EnumModel ||
            resolved is BinaryModel ||
            resolved is Base64Model);
    final isDecodedString =
        guardsEmpty && areStringsDecoded && resolved is StringModel;
    final decoded = isDecodedString
        ? item
        : decodeItem(
            item,
            itemModel,
            isRequired: !isItemNullable || guardsEmpty,
            location: itemLocation,
          );
    if (!guardsEmpty) return decoded;
    final emptyCheck = canBeMissing && !isDecodedString
        ? item.ifNullThen(literalString('')).parenthesized
        : item;
    return emptyCheck
        .equalTo(literalString(''))
        .conditional(literalNull, decoded);
  }

  return buildTupleFromListExpression(
    strings,
    model,
    itemType: refer('String', 'dart:core'),
    isAlwaysList: true,
    isNullable: isNullable,
    typedefReference: refer(
      typedefName,
      package == null ? null : sourceFileUrl(package, 'model', typedefName),
    ),
    rejectedValue: value,
    location: location,
    decodePosition: (item, index, element) => decode(
      refer(item),
      element.model,
      itemLocation: '$location[$index]',
      isItemNullable: element.isEffectivelyNullable,
      canBeMissing: !element.isRequired,
    ),
    decodeRest: (items, rest, {required isList}) {
      final isRestNullable = model.isRestNullable || rest.isEffectivelyNullable;
      final decoded =
          areStringsDecoded && rest.resolved is StringModel && !isRestNullable
          ? (isList ? items : items.property('toList').call([]))
          : items
                .property('map')
                .call([
                  Method(
                    (b) => b
                      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
                      ..body = decode(
                        refer('e'),
                        rest,
                        itemLocation: location,
                        isItemNullable: isRestNullable,
                      ).code,
                  ).closure,
                ])
                .property('toList')
                .call([]);
      if (!useImmutableCollections) return decoded;
      return refer(
        'IList',
        'package:fast_immutable_collections/fast_immutable_collections.dart',
      ).call([decoded]);
    },
  );
}

final _nullCase = CaseExpression(
  (b) => b
    ..pattern = Pattern.literal(null)
    ..body = literalNull,
);
