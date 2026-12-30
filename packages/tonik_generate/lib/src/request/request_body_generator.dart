import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/format_with_header.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

/// A generator for creating Dart sealed classes and typedefs
/// from RequestBody definitions.
@immutable
class const RequestBodyGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
}) {
  ({String code, String filename}) generate(RequestBody requestBody) {
    if (requestBody.contentCount <= 1) {
      throw ArgumentError(
        'RequestBody must have at least 2 content types, '
        'got ${requestBody.contentCount}',
      );
    }

    final emitter = DartEmitter(
      allocator: CorePrefixedAllocator(),
      orderDirectives: true,
      useNullSafetySyntax: true,
    );

    final (name, _) = nameManager.requestBodyNames(requestBody);

    final library = Library((b) {
      switch (requestBody) {
        case RequestBodyAlias():
          b.body.add(generateTypedef(requestBody, name));
        case RequestBodyObject():
          b.body.addAll(generateClasses(requestBody, name));
      }
    });

    final formatter = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    );

    final code = formatter.formatWithHeader(library.accept(emitter).toString());

    return (code: code, filename: nameManager.fileNameForClass(name));
  }

  @visibleForTesting
  TypeDef generateTypedef(RequestBodyAlias requestBody, String name) {
    final (targetName, _) = nameManager.requestBodyNames(
      requestBody.requestBody,
    );

    return TypeDef(
      (b) => b
        ..name = name
        ..definition = refer(
          targetName,
          sourceFileUrl(package, 'request_body', targetName),
        ),
    );
  }

  @visibleForTesting
  List<Class> generateClasses(RequestBodyObject requestBody, String name) {
    final baseClass = _generateBaseClass(name);
    final subClasses = _generateSubClasses(requestBody, name);

    return [baseClass, ...subClasses];
  }

  Class _generateBaseClass(String className) => Class(
    (b) => b
      ..name = className
      ..sealed = true
      ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
      ..constructors.add(Constructor((b) => b..constant = true)),
  );

  List<Class> _generateSubClasses(
    RequestBodyObject requestBody,
    String parentClassName,
  ) {
    final (_, subclassNames) = nameManager.requestBodyNames(requestBody);
    return requestBody.resolvedContent.map((content) {
      final className = subclassNames[content.rawContentType]!;
      final typeRef = requestContentTypeReference(
        content,
        nameManager,
        package,
        useImmutableCollections: useImmutableCollections,
      );
      final hasCollectionValue =
          content is ModelRequestContent &&
          usesDeepCollectionEquality(
            content.model,
            useImmutableCollections: useImmutableCollections,
          );
      final tuples = deepEqualityTuples([
        if (content is ModelRequestContent) content.model,
      ], useImmutableCollections: useImmutableCollections);

      return Class(
        (b) => b
          ..name = className
          ..extend = refer(parentClassName)
          ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
          ..fields.add(
            Field(
              (b) => b
                ..name = 'value'
                ..modifier = FieldModifier.final$
                ..type = typeRef,
            ),
          )
          ..constructors.add(
            Constructor(
              (b) => b
                ..constant = true
                ..requiredParameters.add(
                  Parameter((b) => b..name = 'this.value'),
                ),
            ),
          )
          ..methods.addAll([
            generateEqualsMethod(
              className: className,
              properties: [
                (
                  normalizedName: 'value',
                  hasCollectionValue: hasCollectionValue,
                ),
              ],
              tuples: tuples,
            ),
            _buildHashCodeMethod(hasCollectionValue, tuples),
          ]),
      );
    }).toList();
  }

  Method _buildHashCodeMethod(
    bool hasCollectionValue,
    List<TupleModel> tuples,
  ) => generateHashCodeMethod(
    properties: [
      (normalizedName: 'value', hasCollectionValue: hasCollectionValue),
    ],
    tuples: tuples,
  );
}
