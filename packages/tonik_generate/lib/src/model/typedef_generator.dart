import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/format_with_header.dart';
import 'package:tonik_generate/src/util/recursion_detector.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

const _ficUrl =
    'package:fast_immutable_collections/fast_immutable_collections.dart';

/// A generator for creating Dart typedef files from
/// alias, list, map and tuple model definitions.
@immutable
class const TypedefGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  ({String code, String filename}) generateAlias(AliasModel model) =>
      _generateFile(generateAliasTypedef(model));

  ({String code, String filename}) generateList(ListModel model) =>
      _generateFile(generateListTypedef(model));

  ({String code, String filename}) generateMap(MapModel model) =>
      _generateFile(generateMapTypedef(model));

  ({String code, String filename}) generateTuple(TupleModel model) =>
      _generateFile(generateTupleTypedef(model));

  @visibleForTesting
  TypeDef generateAliasTypedef(AliasModel model) {
    final isNullable = model.isNullable;

    final baseType = typeReference(
      model.model,
      nameManager,
      package,
      isNullableOverride: isNullable,
      useImmutableCollections: useImmutableCollections,
    );

    return TypeDef((b) {
      b
        ..name = nameManager.modelName(model)
        ..definition = baseType
        ..docs.addAll(
          formatDocsWithExamples(model.description, model.examples),
        );

      if (model.isDeprecated) {
        b.annotations.add(
          refer(
            'Deprecated',
            'dart:core',
          ).call([literalString('This typedef is deprecated.')]),
        );
      }
    });
  }

  @visibleForTesting
  TypeDef generateListTypedef(ListModel model) => TypeDef(
    (b) => b
      ..name = nameManager.modelName(model)
      ..definition = _listTypeReference(
        _safeContentTypeReference(
          model,
          model.content,
          isNullable: model.isContentNullable,
        ),
        isNullable: model.isNullable,
      )
      ..docs.addAll(formatDocsWithExamples(null, model.examples)),
  );

  @visibleForTesting
  TypeDef generateMapTypedef(MapModel model) => TypeDef(
    (b) => b
      ..name = nameManager.modelName(model)
      ..definition = _mapTypeReference(
        _safeContentTypeReference(
          model,
          model.valueModel,
          isNullable: model.isValueNullable,
        ),
        isNullable: model.isNullable,
      )
      ..docs.addAll(formatDocsWithExamples(null, model.examples)),
  );

  @visibleForTesting
  TypeDef generateTupleTypedef(TupleModel model) {
    final rest = model.rest;
    final recordType = RecordType(
      (b) => b
        ..positionalFieldTypes.addAll([
          for (final element in model.elements)
            _safeContentTypeReference(
              model,
              element.model,
              isNullable: element.isEffectivelyNullable,
            ),
        ])
        ..namedFieldTypes.addAll({
          if (rest != null)
            'rest': _listTypeReference(
              _safeContentTypeReference(
                model,
                rest,
                isNullable: model.isRestNullable,
              ),
              isNullable: false,
            ),
        })
        ..isNullable = model.isNullable,
    );

    return TypeDef(
      (b) => b
        ..name = nameManager.modelName(model)
        ..definition = recordType
        ..docs.addAll(formatDocsWithExamples(null, model.examples)),
    );
  }

  TypeReference _listTypeReference(
    Reference content, {
    required bool isNullable,
  }) => TypeReference(
    (b) => b
      ..symbol = useImmutableCollections ? 'IList' : 'List'
      ..url = useImmutableCollections ? _ficUrl : 'dart:core'
      ..types.add(content)
      ..isNullable = isNullable,
  );

  TypeReference _mapTypeReference(
    Reference value, {
    required bool isNullable,
  }) => TypeReference(
    (b) => b
      ..symbol = useImmutableCollections ? 'IMap' : 'Map'
      ..url = useImmutableCollections ? _ficUrl : 'dart:core'
      ..types.addAll([refer('String', 'dart:core'), value])
      ..isNullable = isNullable,
  );

  /// Returns a [TypeReference] for the content/value model of a typedef'd
  /// collection. When the content reaches back to a recursive named typedef
  /// (directly or through any chain), Dart forbids the self-reference; in
  /// that case we erase the recursive part to `Object?` for the typedef RHS
  /// only — runtime recursion is broken by the inline `_decode<Type>` /
  /// `_encode<Type>` helpers emitted at every use site.
  ///
  /// Inline lists and maps around the recursive part keep their type, because
  /// the encode helpers iterate them.
  TypeReference _safeContentTypeReference(
    Model owner,
    Model content, {
    required bool isNullable,
  }) {
    if (!_reachesRecursiveTypedef(content, owner)) {
      return typeReference(
        content,
        nameManager,
        package,
        isNullableOverride: isNullable,
        useImmutableCollections: useImmutableCollections,
      );
    }

    final isInlineNullable = isNullable || content.isEffectivelyNullable;
    return switch (content.resolved) {
      ListModel(name: null, :final content, :final isContentNullable) =>
        _listTypeReference(
          _safeContentTypeReference(
            owner,
            content,
            isNullable: isContentNullable,
          ),
          isNullable: isInlineNullable,
        ),
      MapModel(name: null, :final valueModel, :final isValueNullable) =>
        _mapTypeReference(
          _safeContentTypeReference(
            owner,
            valueModel,
            isNullable: isValueNullable,
          ),
          isNullable: isInlineNullable,
        ),
      _ => TypeReference(
        (b) => b
          ..symbol = 'Object?'
          ..url = 'dart:core',
      ),
    };
  }

  bool _reachesRecursiveTypedef(Model start, Model self) {
    final visited = <Model>{};

    bool walk(Model m) {
      if (identical(m, self)) return true;
      if (!visited.add(m)) return false;
      if (m is AliasModel) return walk(m.model);
      if (m is MapModel) {
        if (m.name != null && isRecursive(m)) return true;
        return walk(m.valueModel);
      }
      if (m is ListModel) {
        if (m.name != null && isRecursive(m)) return true;
        return walk(m.content);
      }
      if (m is TupleModel) return isRecursive(m) || m.itemModels.any(walk);
      return false;
    }

    return walk(start);
  }

  ({String code, String filename}) _generateFile(TypeDef typedef) {
    final emitter = DartEmitter(
      allocator: CorePrefixedAllocator(),
      orderDirectives: true,
      useNullSafetySyntax: true,
    );

    final fileName = nameManager.fileNameForClass(typedef.name);
    final library = Library((b) => b.body.add(typedef));

    final formatter = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    );

    final code = formatter.formatWithHeader(library.accept(emitter).toString());

    return (code: code, filename: fileName);
  }
}
