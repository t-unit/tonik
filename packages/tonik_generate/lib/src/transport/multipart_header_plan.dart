import 'package:code_builder/code_builder.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/name_utils.dart';
import 'package:tonik_generate/src/naming/parameter_name_normalizer.dart';
import 'package:tonik_generate/src/naming/property_name_normalizer.dart';
import 'package:tonik_generate/src/transport/multipart_limits.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

typedef MultipartHeaderParamInfo = ({
  MultipartRequestContent content,
  String name,
  String normalizedPropertyName,
  String rawHeaderName,
  Model model,
  bool isRequired,
  bool isDeprecated,
});

List<Parameter> buildMultipartHeaderParameters(
  List<MultipartHeaderParamInfo> headers,
  NameManager nameManager,
  String package, {
  required bool useImmutableCollections,
}) => [
  for (final header in headers)
    Parameter(
      (parameter) => parameter
        ..name = header.name
        ..type = typeReference(
          header.model,
          nameManager,
          package,
          isNullableOverride: !header.isRequired,
          useImmutableCollections: useImmutableCollections,
        )
        ..named = true
        ..required = header.isRequired,
    ),
];

List<MultipartHeaderParamInfo> extractMultipartHeaderParamInfo(
  MultipartRequestContent content, {
  required NameManager nameManager,
  required String package,
  Set<String> reservedNames = const {},
  MultipartPropertyNormalizationResult? normalization,
}) {
  normalization ??= normalizeMultipartProperties(
    content,
    nameManager: nameManager,
    package: package,
  );
  final result = <MultipartHeaderParamInfo>[];
  final usedNames = reservedNames.map((name) => name.toLowerCase()).toSet();

  for (final property in normalization.properties) {
    final headers = property.part.encoding.headers;
    if (headers == null || headers.isEmpty) continue;

    final isPropertyOptional =
        !property.part.isRequired || property.part.isNullable;

    for (final entry in headers.entries) {
      final rawHeaderName = entry.key;
      final header = entry.value.resolve(name: rawHeaderName);
      final isRequired = !isPropertyOptional && header.isRequired;

      final baseName = normalizeMultipartHeaderName(
        property.normalizedName,
        rawHeaderName,
      );
      final paramName = _uniqueMultipartHeaderParameterName(
        baseName,
        usedNames,
      );

      result.add((
        content: content,
        name: paramName,
        normalizedPropertyName: property.normalizedName,
        rawHeaderName: rawHeaderName,
        model: header.model,
        isRequired: isRequired,
        isDeprecated: header.isDeprecated,
      ));
    }
  }

  return result;
}

/// Extracts all per-part header parameters using names scoped to one operation.
List<MultipartHeaderParamInfo> extractOperationMultipartHeaderParamInfo(
  Operation operation, {
  required NameManager nameManager,
  required String package,
  Map<MultipartRequestContent, MultipartPropertyNormalizationResult>?
  normalizations,
}) {
  final hasRequestBody =
      operation.requestBody?.resolvedContent.isNotEmpty ?? false;
  if (!hasRequestBody) return const [];

  final normalized = normalizeRequestParameters(
    pathParameters: operation.pathParameters.map((p) => p.resolve()).toSet(),
    queryParameters: operation.queryParameters.map((p) => p.resolve()).toSet(),
    headers: operation.headers.map((p) => p.resolve()).toSet(),
    cookieParameters: operation.cookieParameters
        .map((p) => p.resolve())
        .toSet(),
    reservedNames: operationReservedParameterNames(hasRequestBody: true),
  );
  final usedNames = <String>{
    ...operationReservedParameterNames(hasRequestBody: true),
    ...normalized.pathParameters.map((p) => p.normalizedName),
    ...normalized.queryParameters.map((p) => p.normalizedName),
    ...normalized.headers.map((p) => p.normalizedName),
    ...normalized.cookieParameters.map((p) => p.normalizedName),
  };
  final result = <MultipartHeaderParamInfo>[];

  for (final content in operation.requestBody!.resolvedContent) {
    if (content is! MultipartRequestContent) continue;
    final parameters = extractMultipartHeaderParamInfo(
      content,
      reservedNames: usedNames,
      nameManager: nameManager,
      package: package,
      normalization: normalizations?[content],
    );
    result.addAll(parameters);
    usedNames.addAll(parameters.map((parameter) => parameter.name));
  }

  return result;
}

class const MultipartPropertyPlan({
  required final NamedMultipartPart part,
  required final String normalizedName,
  required final List<List<MultipartAccessSegment>> accessPaths,
});

typedef MultipartAccessSegment = ({String name, bool receiverNullable});

final class const MultipartDynamicSource({
  required final MultipartDynamicFields fields,

  /// Why entries of this map cannot be sent, or null if they can.
  required final String? limit,
  required final List<MultipartAccessSegment> accessPath,
  required final bool receiverNullable,
});

final class const MultipartPropertyNormalizationResult({
  required final List<MultipartPropertyPlan> properties,
  final String? runtimeEncodingError,
  final List<MultipartDynamicSource> dynamicSources = const [],
});

MultipartPropertyNormalizationResult normalizeMultipartProperties(
  MultipartRequestContent content, {
  required NameManager nameManager,
  required String package,
  bool receiverIsPromotedNonNull = false,
}) {
  final layout = content.layout;
  final bodyNullable =
      !receiverIsPromotedNonNull && multipartModelIsNullable(content.model);
  final dynamicSources = _dynamicSources(
    content,
    nameManager,
    receiverNullable: bodyNullable,
  );
  // An object with only patterns also has an untyped map for all other keys.
  // It must not block the body while it is empty.
  final hasPatterns = dynamicSources.any(
    (source) => source.fields.pattern != null,
  );
  final limit =
      multipartBodyLimit(layout) ??
      (hasPatterns ? null : dynamicSources.firstOrNull?.limit);
  if (limit != null) {
    return MultipartPropertyNormalizationResult(
      properties: const [],
      runtimeEncodingError: limit,
    );
  }
  final uniqueNames = ensureUniqueness([
    for (final part in layout.fields)
      (
        normalizedName: normalizeSingle(
          part.sources.first.property.nameOverride ?? part.wireName,
          preserveNumbers: true,
        ),
        originalValue: part,
      ),
  ], defaultPrefix: defaultFieldPrefix);
  return MultipartPropertyNormalizationResult(
    runtimeEncodingError: layout.definitionError,
    dynamicSources: dynamicSources,
    properties: [
      for (final item in uniqueNames)
        MultipartPropertyPlan(
          part: item.originalValue,
          normalizedName: item.normalizedName,
          accessPaths: [
            for (final source in item.originalValue.sources)
              _accessPath(
                content.model,
                source,
                nameManager,
                package,
                rootNullable: bodyNullable,
              ),
          ],
        ),
    ],
  );
}

List<MultipartDynamicSource> _dynamicSources(
  MultipartRequestContent content,
  NameManager nameManager, {
  required bool receiverNullable,
}) {
  final dynamicFields = content.layout.dynamicFields.where(
    (fields) => fields.members.isEmpty,
  );
  final model = content.model.resolved;
  if (model is! ClassModel) {
    return [
      for (final fields in dynamicFields)
        MultipartDynamicSource(
          fields: fields,
          limit: multipartDynamicValueLimit(fields.valueModel),
          accessPath: const [],
          receiverNullable: receiverNullable,
        ),
    ];
  }

  final properties = normalizeProperties(model.properties);
  final names = [
    ...nameManager.patternPropertiesFieldNames(
      properties,
      model.patternProperties,
    ),
    nameManager.additionalPropertiesFieldName(
      properties,
      patternProperties: model.patternProperties,
    ),
  ];
  return [
    for (final (index, fields) in dynamicFields.indexed)
      MultipartDynamicSource(
        fields: fields,
        limit: multipartDynamicValueLimit(fields.valueModel),
        accessPath: [(name: names[index], receiverNullable: receiverNullable)],
        receiverNullable: receiverNullable,
      ),
  ];
}

List<MultipartAccessSegment> _accessPath(
  Model root,
  MultipartPartSource source,
  NameManager nameManager,
  String package, {
  required bool rootNullable,
}) {
  final path = <MultipartAccessSegment>[];
  var current = root;
  var receiverNullable = rootNullable;
  for (final member in source.members) {
    final resolved = current.resolved;
    if (resolved is! AllOfModel) {
      throw StateError('Multipart source is not aligned with its model.');
    }
    final namedMembers = ensureUniqueness([
      for (final candidate in resolved.models)
        (
          normalizedName: normalizeSingle(
            typeReference(candidate, nameManager, package).symbol,
            preserveNumbers: true,
          ),
          originalValue: candidate,
        ),
    ], defaultPrefix: defaultFieldPrefix);
    final named = namedMembers[member.index];
    if (!identical(named.originalValue, member.model)) {
      throw StateError('Multipart source is not aligned with its model.');
    }
    path.add((name: named.normalizedName, receiverNullable: receiverNullable));
    current = member.model;
    receiverNullable =
        receiverNullable || multipartModelIsNullable(member.model);
  }
  final resolved = current.resolved;
  if (resolved is! ClassModel) {
    throw StateError('Multipart source property has no class model.');
  }
  final property = normalizeProperties(
    resolved.properties,
  ).firstWhere((candidate) => identical(candidate.property, source.property));
  path.add((name: property.normalizedName, receiverNullable: receiverNullable));
  return path;
}

bool multipartModelIsNullable(Model model, [Set<Model>? active]) {
  final visited = active ?? <Model>{};
  if (!visited.add(model)) return false;
  try {
    return switch (model) {
      AliasModel(:final isNullable, :final model) =>
        isNullable || multipartModelIsNullable(model, visited),
      _ => model.isEffectivelyNullable,
    };
  } finally {
    visited.remove(model);
  }
}

String _uniqueMultipartHeaderParameterName(
  String baseName,
  Set<String> usedNames,
) {
  if (usedNames.add(baseName.toLowerCase())) return baseName;

  final suffixedBase = '${baseName}PartHeader';
  var candidate = suffixedBase;
  var counter = 2;
  while (!usedNames.add(candidate.toLowerCase())) {
    candidate = '$suffixedBase$counter';
    counter++;
  }
  return candidate;
}
