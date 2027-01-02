import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/from_form_value_expression_generator.dart';
import 'package:tonik_generate/src/util/from_simple_value_expression_generator.dart';
import 'package:tonik_generate/src/util/raw_string_expression_generator.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';
import 'package:tonik_generate/src/util/tuple_expression_builder.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

const _tonikUtilUrl = 'package:tonik_util/tonik_util.dart';

enum FlatWireFormat() {
  simple,
  form,
}

sealed class const FlatEncodePlan();

final class const FlatScalarEncodePlan({required final Expression value})
    extends FlatEncodePlan;

final class const FlatArrayEncodePlan({required final Expression values})
    extends FlatEncodePlan;

final class const UnsupportedFlatEncodePlan({required final String reason})
    extends FlatEncodePlan;

sealed class const FlatDecodePlan();

final class const FlatScalarDecodePlan({required final Expression value})
    extends FlatDecodePlan;

final class const UnsupportedFlatDecodePlan({required final String reason})
    extends FlatDecodePlan;

FlatEncodePlan buildFlatEncodePlan(
  Expression value,
  Model model, {
  required String context,
  bool useImmutableCollections = false,
}) {
  switch (model) {
    case StringModel() ||
        IntegerModel() ||
        NumberModel() ||
        DoubleModel() ||
        BooleanModel() ||
        DecimalModel() ||
        UriModel() ||
        DateModel() ||
        DateTimeModel() ||
        EnumModel() ||
        Base64Model() ||
        EncodedTextModel():
      return FlatScalarEncodePlan(
        value: buildRawStringExpression(value, model),
      );
    case AnyModel():
      return FlatScalarEncodePlan(
        value: _unknownFlatScalarCall(value, context),
      );
    case AliasModel():
      return buildFlatEncodePlan(
        value,
        model.model,
        context: context,
        useImmutableCollections: useImmutableCollections,
      );
    case ListModel():
      return _buildArrayEncodePlan(
        value,
        model,
        context: context,
        useImmutableCollections: useImmutableCollections,
      );
    case TupleModel():
      return _buildTupleEncodePlan(value, model, context: context);
    case NeverModel():
      return const UnsupportedFlatEncodePlan(
        reason: 'NeverModel does not permit any value',
      );
    case BinaryModel():
      return const UnsupportedFlatEncodePlan(
        reason: 'Binary values have no flat representation',
      );
    default:
      return UnsupportedFlatEncodePlan(
        reason: '${model.runtimeType} values have no flat representation',
      );
  }
}

/// The raw strings of a tuple [value], or `null` when a position or rest item
/// has no text form.
Expression? buildTupleStringsExpression(
  Expression value,
  TupleModel model, {
  required String context,
}) => switch (buildFlatEncodePlan(value, model, context: context)) {
  FlatArrayEncodePlan(:final values) => values,
  FlatScalarEncodePlan() || UnsupportedFlatEncodePlan() => null,
};

/// Whether every position and rest item of [model] has a text form.
bool hasTupleStrings(TupleModel model) =>
    buildTupleStringsExpression(refer('_'), model, context: '') != null;

FlatDecodePlan buildFlatDecodePlan(
  Expression value,
  Model model, {
  required FlatWireFormat format,
  required bool isRequired,
  required NameManager nameManager,
  required Expression explode,
  String? package,
  String? contextClass,
  String? contextProperty,
}) {
  final reason = _flatSlotDecodingUnsupportedReason(model);
  if (reason != null) {
    return UnsupportedFlatDecodePlan(reason: reason);
  }

  final expression = switch (format) {
    FlatWireFormat.simple => buildSimpleValueExpression(
      value,
      model: model,
      isRequired: isRequired,
      nameManager: nameManager,
      explode: explode,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
    ).expression,
    FlatWireFormat.form => buildFromFormValueExpression(
      value,
      model: model,
      isRequired: isRequired,
      nameManager: nameManager,
      explode: explode,
      package: package,
      contextClass: contextClass,
      contextProperty: contextProperty,
    ).expression,
  };

  return FlatScalarDecodePlan(value: expression);
}

String? _flatSlotDecodingUnsupportedReason(Model model) => switch (model) {
  StringModel() ||
  IntegerModel() ||
  NumberModel() ||
  DoubleModel() ||
  DecimalModel() ||
  BooleanModel() ||
  DateTimeModel() ||
  DateModel() ||
  UriModel() ||
  BinaryModel() ||
  Base64Model() ||
  EnumModel() ||
  AnyModel() => null,
  NeverModel() => 'NeverModel does not permit any value',
  MapModel() => 'Map values cannot be decoded from a flat value',
  ListModel() => 'List values cannot be decoded from a flat value',
  AliasModel(:final model) => _flatSlotDecodingUnsupportedReason(model),
  _ => '${model.runtimeType} values cannot be decoded from a flat value',
};

Expression _unknownFlatScalarCall(Expression value, String context) => refer(
  'encodeUnknownFlatScalar',
  _tonikUtilUrl,
).call([value], {'context': specLiteralString(context)});

FlatEncodePlan _buildArrayEncodePlan(
  Expression value,
  ListModel model, {
  required String context,
  required bool useImmutableCollections,
}) {
  final content = model.content.resolved;
  final isContentNullable =
      model.isContentNullable || isNullableParameterType(model.content);
  final listExpr = useImmutableCollections ? value.property('unlock') : value;

  Expression nullGuard(Expression raw) => isContentNullable
      ? refer('e').equalTo(literalNull).conditional(literalString(''), raw)
      : raw;

  Expression mapToRaw(Expression body) => listExpr
      .property('map')
      .call([
        Method(
          (b) => b
            ..requiredParameters.add(Parameter((p) => p..name = 'e'))
            ..body = body.code,
        ).closure,
      ])
      .property('toList')
      .call([]);

  switch (content) {
    case StringModel() when isContentNullable:
      return FlatArrayEncodePlan(
        values: mapToRaw(refer('e').ifNullThen(literalString(''))),
      );
    case StringModel():
      return FlatArrayEncodePlan(values: listExpr);
    case IntegerModel() ||
        NumberModel() ||
        DoubleModel() ||
        BooleanModel() ||
        DecimalModel() ||
        UriModel() ||
        DateModel() ||
        DateTimeModel() ||
        EnumModel() ||
        Base64Model() ||
        EncodedTextModel():
      return FlatArrayEncodePlan(
        values: mapToRaw(
          nullGuard(buildRawStringExpression(refer('e'), content)),
        ),
      );
    case AnyModel():
      return FlatArrayEncodePlan(
        values: mapToRaw(
          nullGuard(_unknownFlatScalarCall(refer('e'), context)),
        ),
      );
    case NeverModel():
      return const UnsupportedFlatEncodePlan(
        reason: 'NeverModel does not permit any value',
      );
    default:
      return UnsupportedFlatEncodePlan(
        reason:
            'List elements of ${content.runtimeType} have no flat '
            'representation',
      );
  }
}

FlatEncodePlan _buildTupleEncodePlan(
  Expression value,
  TupleModel model, {
  required String context,
}) {
  var hasTextForm = true;
  final values = buildTupleItemsExpression(
    value,
    model,
    isNullable: false,
    encodeItem: (variable, item, {required isNullable}) {
      final receiver = refer(variable);
      // Planning a nested tuple would never end for one that contains itself.
      final plan = item.resolved is TupleModel
          ? null
          : buildFlatEncodePlan(receiver, item, context: context);
      if (plan is! FlatScalarEncodePlan) {
        hasTextForm = false;
        return receiver;
      }
      if (!isNullable) return plan.value;
      return item.resolved is StringModel
          ? receiver.ifNullThen(literalString(''))
          : receiver
                .equalTo(literalNull)
                .conditional(literalString(''), plan.value);
    },
    isSentAsIs: (item, {required isNullable}) =>
        item.resolved is StringModel && !isNullable,
  );
  if (!hasTextForm) {
    return const UnsupportedFlatEncodePlan(
      reason: 'Tuples with complex positions have no flat representation',
    );
  }
  return FlatArrayEncodePlan(values: values);
}
