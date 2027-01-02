import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';

/// The `context` argument of a decoder call. Empty when there is no context.
Map<String, Expression> buildDecodingContextParam(
  String? contextClass,
  String? contextProperty,
) => {
  if (contextClass != null || contextProperty != null)
    'context': specLiteralString([?contextClass, ?contextProperty].join('.')),
};

/// Returns null for a null [value] unless the value [isRequired].
Expression buildNullGuardedDecoding(
  Expression value,
  Expression decoded, {
  required bool isRequired,
}) => isRequired
    ? decoded
    : value.equalTo(literalNull).conditional(literalNull, decoded);

Expression buildTonikFileDecoding(
  Expression value,
  String decodeMethod,
  Map<String, Expression> contextParam,
) => refer(
  'TonikFileBytes',
  'package:tonik_util/tonik_util.dart',
).call([value.property(decodeMethod).call([], contextParam)]);

/// Calls the decoding constructor of the class generated for [model].
Expression buildModelDecoding(
  Expression value,
  Model model, {
  required String constructorName,
  required Map<String, Expression> arguments,
  required NameManager nameManager,
  required String? package,
}) {
  final name = nameManager.modelName(model);
  final url = package != null ? sourceFileUrl(package, 'model', name) : null;
  return refer(name, url).property(constructorName).call([value], arguments);
}

/// Maps each item `e` of [listDecode] to [decodedItem].
Expression buildListItemsDecoding(
  Expression listDecode,
  Expression decodedItem, {
  required bool isRequired,
}) {
  final mapFunction = Method(
    (b) => b
      ..requiredParameters.add(Parameter((b) => b..name = 'e'))
      ..body = decodedItem.code,
  ).closure;

  // code_builder needs nullSafeProperty to emit ?.map.
  final map = isRequired
      ? listDecode.property('map')
      : listDecode.nullSafeProperty('map');
  return map.call([mapFunction]).property('toList').call([]);
}

Expression buildImmutableListDecoding(
  Expression list, {
  required bool isRequired,
}) {
  // `.lock` is an extension getter, so using it would not add the import.
  final immutableList = refer(
    'IList',
    'package:fast_immutable_collections/fast_immutable_collections.dart',
  );
  if (isRequired) return immutableList.call([list]);
  return CodeExpression(
    Block.of([
      const Code('switch ('),
      list.code,
      const Code(') { null => null, final list => '),
      immutableList.call([refer('list')]).code,
      const Code(', }'),
    ]),
  );
}
