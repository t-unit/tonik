import 'package:code_builder/code_builder.dart';
import 'package:logging/logging.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/parameter_name_normalizer.dart';
import 'package:tonik_generate/src/util/default_resolution.dart';

final Logger _log = Logger('OperationParameterDefaults');

@immutable
class const OperationParameterDefault._(
  final String memberName,
  final ({String className, String url})? _owner,
  final bool isRuntime,
) {
  const new local({required String memberName, bool isRuntime = false})
    : this._(memberName, null, isRuntime);

  const new qualified({
    required String memberName,
    required String className,
    required String url,
    bool isRuntime = false,
  }) : this._(memberName, (className: className, url: url), isRuntime);

  /// `true` when the member is a `static get` — the `call()` parameter
  /// cannot wire `defaultTo` against a non-const expression.
  OperationParameterDefault withOwner({
    required String className,
    required String url,
  }) {
    assert(
      _owner == null,
      'withOwner called on an already-qualified OperationParameterDefault — '
      'qualifying twice would silently overwrite the existing owner.',
    );
    return OperationParameterDefault.qualified(
      memberName: memberName,
      className: className,
      url: url,
      isRuntime: isRuntime,
    );
  }

  Code defaultToCode() {
    final owner = _owner;
    if (owner == null) {
      return refer(memberName).code;
    }
    return refer(owner.className, owner.url).property(memberName).code;
  }
}

typedef OperationDefaultsResult = ({
  Map<String, OperationParameterDefault> byName,
  List<Field> fields,
  List<Method> getters,
});

OperationDefaultsResult resolveOperationParameterDefaults({
  required NormalizedRequestParameters normalizedParams,
  required String operationClassName,
  required NameManager nameManager,
  required String package,
  required Set<String> initialReservedNames,
  bool useImmutableCollections = false,
}) {
  final reserved = {...initialReservedNames};
  final byName = <String, OperationParameterDefault>{};
  final fields = <Field>[];
  final getters = <Method>[];

  void process({
    required String normalizedName,
    required Model model,
    required Object? rawDefault,
    required String specName,
  }) {
    if (rawDefault == null) return;

    var dropped = false;
    final resolved = resolveSingleDefault(
      normalizedName: normalizedName,
      specName: specName,
      model: model,
      rawDefault: rawDefault,
      containerName: operationClassName,
      reservedNames: reserved,
      nameManager: nameManager,
      package: package,
      useImmutableCollections: useImmutableCollections,
      onDroppedDefault: (message) {
        dropped = true;
        _log.warning(message);
      },
    );
    if (resolved != null) {
      byName[normalizedName] = OperationParameterDefault.local(
        memberName: resolved.memberName,
      );
      fields.add(defaultField(resolved));
      return;
    }
    if (dropped) return;

    final runtime = resolveRuntimeDefault(
      normalizedName: normalizedName,
      specName: specName,
      model: model,
      rawDefault: rawDefault,
      containerName: operationClassName,
      reservedNames: reserved,
      nameManager: nameManager,
      package: package,
      useImmutableCollections: useImmutableCollections,
    );
    if (runtime == null) return;

    _log.fine(
      'Routing default to runtime fallback for $operationClassName.$specName.',
    );
    byName[normalizedName] = OperationParameterDefault.local(
      memberName: runtime.memberName,
      isRuntime: true,
    );
    getters.add(runtime.getter);
  }

  for (final p in normalizedParams.pathParameters) {
    process(
      normalizedName: p.normalizedName,
      model: p.parameter.model,
      rawDefault: p.parameter.effectiveDefaultValue,
      specName: p.parameter.rawName,
    );
  }
  for (final p in normalizedParams.queryParameters) {
    process(
      normalizedName: p.normalizedName,
      model: p.parameter.model,
      rawDefault: p.parameter.effectiveDefaultValue,
      specName: p.parameter.rawName,
    );
  }
  for (final p in normalizedParams.headers) {
    process(
      normalizedName: p.normalizedName,
      model: p.parameter.model,
      rawDefault: p.parameter.effectiveDefaultValue,
      specName: p.parameter.rawName,
    );
  }
  for (final p in normalizedParams.cookieParameters) {
    process(
      normalizedName: p.normalizedName,
      model: p.parameter.model,
      rawDefault: p.parameter.effectiveDefaultValue,
      specName: p.parameter.rawName,
    );
  }

  return (byName: byName, fields: fields, getters: getters);
}

// Normalised parameter names cannot start with `_` (see `normalizeSingle` in
// name_utils.dart), and the default-member candidate is `<paramName>Default`
// — so private operation members like `_dio` / `_path` / `_queryParameters`
// can never collide with a default and don't need to be reserved here.
Set<String> initialOperationDefaultReservedNames({
  required NormalizedRequestParameters normalizedParams,
  required bool hasRequestBody,
}) => <String>{
  'call',
  ...operationReservedParameterNames(hasRequestBody: hasRequestBody),
  for (final p in normalizedParams.pathParameters) p.normalizedName,
  for (final p in normalizedParams.queryParameters) p.normalizedName,
  for (final p in normalizedParams.headers) p.normalizedName,
  for (final p in normalizedParams.cookieParameters) p.normalizedName,
};

/// Memoizes [resolveOperationParameterDefaults] per [Operation] so warning
/// logs and default-member name allocations fire exactly once per operation
/// per generator run. Keys on [Operation] identity — callers must share the
/// same instance from the parsed [ApiDocument].
class OperationDefaultsCache({
  required final NameManager _nameManager,
  required final String _package,
  final bool _useImmutableCollections = false,
}) {
  final Map<Operation, OperationDefaultsResult> _byOperation = {};

  OperationDefaultsResult forOperation(
    Operation operation, {
    required NormalizedRequestParameters normalizedParams,
    required String operationClassName,
    required Set<String> initialReservedNames,
  }) => _byOperation.putIfAbsent(
    operation,
    () => resolveOperationParameterDefaults(
      normalizedParams: normalizedParams,
      operationClassName: operationClassName,
      nameManager: _nameManager,
      package: _package,
      initialReservedNames: initialReservedNames,
      useImmutableCollections: _useImmutableCollections,
    ),
  );
}
