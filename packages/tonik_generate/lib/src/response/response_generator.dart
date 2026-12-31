import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';
import 'package:tonik_generate/src/transport/transport_backend_generator.dart';
import 'package:tonik_generate/src/util/copy_with_method_generator.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/equals_method_generator.dart';
import 'package:tonik_generate/src/util/format_with_header.dart';
import 'package:tonik_generate/src/util/hash_code_generator.dart';
import 'package:tonik_generate/src/util/response_property_normalizer.dart';
import 'package:tonik_generate/src/util/response_type_generator.dart';
import 'package:tonik_generate/src/util/source_file_url.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

/// A generator for creating Dart sealed classes and typedefs
/// from Response definitions.
@immutable
class const ResponseGenerator({
  required final NameManager nameManager,
  required final String package,
  final bool useImmutableCollections = false,
  final TransportBackendGenerator backendGenerator =
      const DioBackendGenerator(),
}) {
  ({String code, String filename}) generate(Response response) {
    if (!response.hasHeaders && response.bodyCount <= 1) {
      throw ArgumentError(
        'Response must have headers or multiple bodies, '
        'got ${response.bodyCount} bodies and no headers',
      );
    }

    final name = nameManager.responseNames(response).baseName;
    final library = Library((b) {
      switch (response) {
        case ResponseAlias():
          b.body.add(generateTypedef(response, name));
        case ResponseObject() when response.bodies.length <= 1:
          b.body.addAll(generateResponseClasses(response));
        case ResponseObject():
          b.body.addAll(generateMultiBodyResponseClasses(response));
      }
    });

    final emitter = DartEmitter(
      allocator: CorePrefixedAllocator(),
      orderDirectives: true,
      useNullSafetySyntax: true,
    );

    final formatter = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    );

    final code = formatter.formatWithHeader(library.accept(emitter).toString());

    return (code: code, filename: nameManager.fileNameForClass(name));
  }

  @visibleForTesting
  TypeDef generateTypedef(ResponseAlias response, String name) {
    final targetName = nameManager.responseNames(response.response).baseName;

    return TypeDef(
      (b) => b
        ..name = name
        ..definition = refer(
          targetName,
          sourceFileUrl(package, 'response', targetName),
        ),
    );
  }

  @visibleForTesting
  List<Spec> generateResponseClasses(ResponseObject response) {
    final className = nameManager.responseNames(response).baseName;
    final properties = normalizeResponseProperties(response);

    final copyWithGetter = _buildCopyWith(className, properties);

    return [generateResponseClass(response, copyWithGetter)];
  }

  Method? _buildCopyWith(
    String className,
    List<NormalizedResponseProperty> properties,
  ) => generateCopyWith(
    className: className,
    properties: properties.map((prop) {
      final model = prop.property.model;
      final resolvedModel = model.resolved;
      final typeRef = _propertyType(prop);
      final isStreaming = _isStreaming(prop);
      return (
        normalizedName: prop.normalizedName,
        typeRef: typeRef,
        isNullable:
            (typeRef.isNullable ?? false) ||
            (!isStreaming &&
                (model.isEffectivelyNullable || resolvedModel is AnyModel)),
        skipCast: !isStreaming && resolvedModel is AnyModel,
      );
    }).toList(),
  );

  bool _isStreaming(NormalizedResponseProperty property) =>
      property.body != null &&
      property.body!.delivery != ResponseDelivery.complete;

  TypeReference _propertyType(NormalizedResponseProperty property) =>
      property.body != null
      ? responseBodyType(
          property.body!,
          nameManager,
          package,
          backendGenerator,
          useImmutableCollections: useImmutableCollections,
        )
      : typeReference(
          property.property.model,
          nameManager,
          package,
          isNullableOverride: !property.property.isRequired,
          useImmutableCollections: useImmutableCollections,
        );

  @visibleForTesting
  Class generateResponseClass(
    ResponseObject response, [
    Method? copyWithGetter,
  ]) {
    final className = nameManager.responseNames(response).baseName;
    final properties = normalizeResponseProperties(response);

    // If no copyWithGetter provided, generate one
    final effectiveCopyWithGetter =
        copyWithGetter ?? _buildCopyWith(className, properties);

    final equalityProperties = [
      for (final prop in properties)
        if (prop.property.model.resolved is! NeverModel)
          (
            normalizedName: prop.normalizedName,
            hasCollectionValue:
                !_isStreaming(prop) &&
                usesDeepCollectionEquality(
                  prop.property.model,
                  useImmutableCollections: useImmutableCollections,
                ),
          ),
    ];
    final tuples = deepEqualityTuples([
      for (final prop in properties)
        if (!_isStreaming(prop)) prop.property.model,
    ], useImmutableCollections: useImmutableCollections);
    final equalsMethod = generateEqualsMethod(
      className: className,
      properties: equalityProperties,
      tuples: tuples,
    );
    final hashCodeMethod = generateHashCodeMethod(
      properties: equalityProperties,
      tuples: tuples,
    );

    return Class(
      (b) => b
        ..name = className
        ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
        ..constructors.add(
          Constructor(
            (b) => b
              ..constant = true
              ..optionalParameters.addAll(
                properties.map(
                  (prop) => Parameter(
                    (b) => b
                      ..name = prop.normalizedName
                      ..named = true
                      ..required = prop.property.isRequired
                      ..toThis = true,
                  ),
                ),
              ),
          ),
        )
        ..methods.addAll([
          equalsMethod,
          hashCodeMethod,
          ?effectiveCopyWithGetter,
        ])
        ..fields.addAll(
          properties.map(
            (prop) => Field((b) {
              b
                ..name = prop.normalizedName
                ..modifier = FieldModifier.final$
                ..type = _propertyType(prop);

              if (prop.property.isDeprecated) {
                b.annotations.add(
                  refer(
                    'Deprecated',
                    'dart:core',
                  ).call([literalString('This field is deprecated.')]),
                );
              }
            }),
          ),
        ),
    );
  }

  @visibleForTesting
  List<Spec> generateMultiBodyResponseClasses(ResponseObject response) {
    final className = nameManager.responseNames(response).baseName;
    final normalizedBaseProperties = normalizeResponseProperties(response);

    final baseClass = Class(
      (b) => b
        ..name = className
        ..sealed = true
        ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
        ..constructors.add(
          Constructor(
            (b) => b
              ..constant = true
              ..optionalParameters.addAll(
                normalizedBaseProperties.map(
                  (prop) => Parameter(
                    (b) => b
                      ..name = prop.normalizedName
                      ..named = true
                      ..required = prop.property.isRequired
                      ..toThis = true,
                  ),
                ),
              ),
          ),
        )
        ..fields.addAll(
          normalizedBaseProperties.map(
            (prop) => Field((b) {
              b
                ..name = prop.normalizedName
                ..modifier = FieldModifier.final$
                ..type = _propertyType(prop);

              if (prop.property.isDeprecated) {
                b.annotations.add(
                  refer(
                    'Deprecated',
                    'dart:core',
                  ).call([literalString('This field is deprecated.')]),
                );
              }
            }),
          ),
        ),
    );

    final implementationClasses = response.bodies.map((body) {
      final implementationName = nameManager
          .responseNames(response)
          .implementationNames[body.rawContentType]!;

      final allProperties = normalizeResponseProperties(response, body: body);
      final bodyProperty = allProperties.singleWhere(
        (property) => property.header == null,
      );

      final equalityProperties = [
        for (final prop in allProperties)
          if (prop.property.model.resolved is! NeverModel)
            (
              normalizedName: prop.normalizedName,
              hasCollectionValue:
                  !_isStreaming(prop) &&
                  usesDeepCollectionEquality(
                    prop.property.model,
                    useImmutableCollections: useImmutableCollections,
                  ),
            ),
      ];
      final tuples = deepEqualityTuples([
        for (final prop in allProperties)
          if (!_isStreaming(prop)) prop.property.model,
      ], useImmutableCollections: useImmutableCollections);
      final equalsMethod = generateEqualsMethod(
        className: implementationName,
        properties: equalityProperties,
        tuples: tuples,
      );
      final hashCodeMethod = generateHashCodeMethod(
        properties: equalityProperties,
        tuples: tuples,
      );

      final methods = [equalsMethod, hashCodeMethod];

      if (response.headers.isNotEmpty) {
        final copyWithGetter = _buildCopyWith(
          implementationName,
          allProperties,
        );
        if (copyWithGetter != null) {
          methods.add(copyWithGetter);
        }
      }

      return Class(
        (b) => b
          ..name = implementationName
          ..extend = refer(className)
          ..annotations.add(refer('immutable', 'package:meta/meta.dart'))
          ..constructors.add(
            Constructor(
              (b) => b
                ..constant = true
                ..optionalParameters.addAll([
                  ...normalizedBaseProperties.map(
                    (prop) => Parameter(
                      (b) => b
                        ..name = prop.normalizedName
                        ..named = true
                        ..required = prop.property.isRequired
                        ..toSuper = true,
                    ),
                  ),
                  Parameter(
                    (b) => b
                      ..name = bodyProperty.normalizedName
                      ..named = true
                      ..required = true
                      ..toThis = true,
                  ),
                ]),
            ),
          )
          ..methods.addAll(methods)
          ..fields.add(
            Field(
              (b) => b
                ..name = bodyProperty.normalizedName
                ..modifier = FieldModifier.final$
                ..type = responseBodyType(
                  body,
                  nameManager,
                  package,
                  backendGenerator,
                  useImmutableCollections: useImmutableCollections,
                ),
            ),
          ),
      );
    }).toList();

    return [baseClass, ...implementationClasses];
  }
}
