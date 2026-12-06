import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:meta/meta.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/format_with_header.dart';
import 'package:tonik_generate/src/util/spec_literal_string.dart';

const _rawValueFieldName = r'_$rawValue';
const _rawValueGetterName = r'$rawValue';

/// A generator for creating Dart enum files from enum model definitions.
@immutable
class const EnumGenerator({required final NameManager nameManager}) {
  ({String code, String filename}) generate<T>(EnumModel<T> model) {
    final emitter = DartEmitter(
      allocator: CorePrefixedAllocator(
        additionalImports: ['package:tonik_util/tonik_util.dart'],
      ),
      orderDirectives: true,
      useNullSafetySyntax: true,
    );

    final publicEnumName = nameManager.modelName(model);
    final fileName = nameManager.fileNameForClass(publicEnumName);

    final library = Library((b) {
      final generated = generateEnum(model, publicEnumName);
      b.body.addAll([
        if (generated.typedefValue != null) generated.typedefValue!,
        generated.enumValue,
      ]);
    });

    final formatter = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    );

    final code = formatter.formatWithHeader(library.accept(emitter).toString());

    return (code: code, filename: fileName);
  }

  @visibleForTesting
  ({Enum enumValue, TypeDef? typedefValue}) generateEnum<T>(
    EnumModel<T> model,
    String enumName,
  ) {
    if (T != String && T != int) {
      throw ArgumentError(
        'EnumGenerator only supports String and int values. '
        'Got type: $T for ${model.name ?? model.context.path.join('.')}',
      );
    }

    final variantNames = nameManager.enumVariantNames(model);
    final enumValues = _generateEnumValues(
      model,
      variantNames.valueNames,
      variantNames.fallbackName,
    );
    final fallbackNormalizedName = variantNames.fallbackName;

    // Nullable enums need a Raw-prefixed concrete enum so a typedef can
    // express the nullable public type.
    final actualEnumName = model.isNullable
        ? nameManager.rawModelName(model)
        : enumName;

    // An unknown fallback must throw on encoding, so its public getter guards
    // a private field. Without a fallback the field itself is the getter.
    final storageName = fallbackNormalizedName == null
        ? _rawValueGetterName
        : _rawValueFieldName;

    final enumValue = Enum((b) {
      b
        ..name = actualEnumName
        ..docs.addAll(formatDocsWithExamples(model.description, model.examples))
        ..mixins.add(
          refer(
            T == String ? 'StringEnumEncodable' : 'IntEnumEncodable',
            'package:tonik_util/tonik_util.dart',
          ),
        );

      if (model.isDeprecated) {
        b.annotations.add(
          refer(
            'Deprecated',
            'dart:core',
          ).call([literalString('This enum is deprecated.')]),
        );
      }

      b
        ..constructors.add(
          Constructor(
            (b) => b
              ..constant = true
              ..requiredParameters.add(
                Parameter(
                  (b) => b
                    ..name = storageName
                    ..toThis = true,
                ),
              ),
          ),
        )
        ..constructors.add(
          _generateFromJsonConstructor<T>(
            enumName,
            actualEnumName,
            model,
            fallbackNormalizedName,
            storageName,
          ),
        )
        ..constructors.add(
          _generateFromSimpleConstructor<T>(enumName, actualEnumName),
        )
        ..constructors.add(
          _generateFromFormConstructor<T>(enumName, actualEnumName),
        )
        ..fields.add(
          Field(
            (b) => b
              ..annotations.addAll([
                if (fallbackNormalizedName == null)
                  refer('override', 'dart:core'),
              ])
              ..name = storageName
              ..modifier = FieldModifier.final$
              ..type = refer(T.toString(), 'dart:core'),
          ),
        )
        ..values.addAll(enumValues);

      if (fallbackNormalizedName != null) {
        b.methods.add(
          _generateGuardedRawValueGetter<T>(
            actualEnumName,
            fallbackNormalizedName,
          ),
        );
      }

      if (model is DateTimeEnumModel) {
        b.methods.add(
          _generateToDateTimeMethod(actualEnumName, fallbackNormalizedName),
        );
      }
    });

    final typedefValue = model.isNullable
        ? TypeDef(
            (b) => b
              ..name = enumName
              ..definition = refer('$actualEnumName?'),
          )
        : null;

    return (enumValue: enumValue, typedefValue: typedefValue);
  }

  Constructor _generateFromSimpleConstructor<T>(
    String publicEnumName,
    String actualEnumName,
  ) {
    const valueParam = 'value';
    const explodeParam = 'explode';
    const contextParam = 'context';
    final decodeMethod = T == String ? 'decodeSimpleString' : 'decodeSimpleInt';

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromSimple'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = valueParam
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          Parameter(
            (b) => b
              ..name = explodeParam
              ..type = refer('bool', 'dart:core')
              ..named = true
              ..required = true,
          ),
          Parameter(
            (b) => b
              ..name = contextParam
              ..type = refer('String?', 'dart:core')
              ..named = true,
          ),
        ])
        ..lambda = true
        ..body = refer(actualEnumName).property('fromJson').call([
          refer(valueParam)
              .property(decodeMethod)
              .call([], {contextParam: refer(contextParam)}),
        ]).code,
    );
  }

  Constructor _generateFromFormConstructor<T>(
    String publicEnumName,
    String actualEnumName,
  ) {
    const valueParam = 'value';
    const explodeParam = 'explode';
    const contextParam = 'context';
    final decodeMethod = T == String ? 'decodeFormString' : 'decodeFormInt';

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromForm'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = valueParam
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          Parameter(
            (b) => b
              ..name = explodeParam
              ..type = refer('bool', 'dart:core')
              ..named = true
              ..required = true,
          ),
          Parameter(
            (b) => b
              ..name = contextParam
              ..type = refer('String?', 'dart:core')
              ..named = true,
          ),
        ])
        ..lambda = true
        ..body = refer(actualEnumName).property('fromJson').call([
          refer(valueParam)
              .property(decodeMethod)
              .call([], {contextParam: refer(contextParam)}),
        ]).code,
    );
  }

  Constructor _generateFromJsonConstructor<T>(
    String publicEnumName,
    String actualEnumName,
    EnumModel<T> model,
    String? fallbackNormalizedName,
    String storageName,
  ) {
    const valueParam = 'value';
    final matchVariable = T == int ? 'decoded' : valueParam;
    final typeErrorMessage = CodeExpression(
      Block.of([
        specLiteralString('Expected $T for $publicEnumName, got ').code,
        literalString('\${$valueParam.runtimeType}').code,
      ]),
    );
    final valueErrorMessage = CodeExpression(
      Block.of([
        specLiteralString('No matching $publicEnumName for value: ').code,
        literalString('\$$matchVariable').code,
      ]),
    );

    final guard = <Code>[
      // Keep integer-enum decoding consistent with plain integer fields.
      if (T == int)
        declareFinal(matchVariable)
            .assign(
              refer(valueParam)
                  .asA(refer('Object?', 'dart:core'))
                  .property('decodeJsonInt')
                  .call(const [], {
                    'context': specLiteralString(publicEnumName),
                  }),
            )
            .statement
      else ...[
        const Code('if ('),
        refer(valueParam).isNotA(refer(T.toString(), 'dart:core')).code,
        const Code(') {'),
        refer(
          'JsonDecodingException',
          'package:tonik_util/tonik_util.dart',
        ).call([typeErrorMessage]).thrown.statement,
        const Code('}'),
      ],
    ];

    final orElse = fallbackNormalizedName != null
        ? Method(
            (mb) =>
                mb
                  ..body = refer(actualEnumName)
                      .property(fallbackNormalizedName)
                      .code,
          ).closure
        : Method(
            (mb) => mb
              ..body = refer(
                'JsonDecodingException',
                'package:tonik_util/tonik_util.dart',
              ).call([valueErrorMessage]).thrown.code,
          ).closure;

    return Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromJson'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = valueParam
              ..type = refer('dynamic', 'dart:core'),
          ),
        )
        ..body = Block.of([
          ...guard,
          refer('values')
              .property('firstWhere')
              .call(
                [
                  Method(
                    (mb) => mb
                      ..requiredParameters.add(
                        Parameter((pb) => pb..name = 'e'),
                      )
                      ..body = refer('e')
                          .property(storageName)
                          .equalTo(refer(matchVariable))
                          .code,
                  ).closure,
                ],
                {'orElse': orElse},
              )
              .returned
              .statement,
        ]),
    );
  }

  Method _generateToDateTimeMethod(
    String actualEnumName,
    String? fallbackNormalizedName,
  ) {
    return Method(
      (b) => b
        ..name = 'toDateTime'
        ..returns = refer('DateTime', 'dart:core')
        ..docs.addAll([
          '/// Parses this value as a date-time, preserving its UTC offset.',
          '///',
          '/// Conversion uses `OffsetDateTime.parse`, with Dart date-time',
          '/// normalization and microsecond precision. It does not change the',
          '/// original string used for enum identity and serialization.',
          '///',
          '/// Throws `DecodingException` if the literal cannot be parsed.',
          if (fallbackNormalizedName != null)
            '/// Throws `StateError` for the unknown fallback value.',
        ])
        ..body = Block.of([
          if (fallbackNormalizedName != null) ...[
            Code('if (this == $actualEnumName.$fallbackNormalizedName) {'),
            refer('StateError', 'dart:core')
                .call([
                  literalString(
                    'Cannot convert unknown enum value to DateTime',
                  ),
                ])
                .thrown
                .statement,
            const Code('}'),
          ],
          refer('OffsetDateTime', 'package:tonik_util/tonik_util.dart')
              .property('parse')
              .call([refer('this').property(_rawValueGetterName)])
              .returned
              .statement,
        ]),
    );
  }

  Method _generateGuardedRawValueGetter<T>(
    String actualEnumName,
    String fallbackNormalizedName,
  ) {
    return Method(
      (b) => b
        ..annotations.add(refer('override', 'dart:core'))
        ..name = _rawValueGetterName
        ..type = MethodType.getter
        ..returns = refer(T.toString(), 'dart:core')
        ..body = Block.of([
          Code('if (this == $actualEnumName.$fallbackNormalizedName) {'),
          generateEncodingExceptionExpression(
            'Cannot encode unknown enum value',
            raw: true,
          ).statement,
          const Code('}'),
          refer('this').property(_rawValueFieldName).returned.statement,
        ]),
    );
  }

  List<EnumValue> _generateEnumValues<T>(
    EnumModel<T> model,
    List<String> valueNames,
    String? fallbackName,
  ) {
    final values = model.values.toList();
    final enumValues = values.asMap().entries.map((entry) {
      final rawValue = entry.value.value;
      return EnumValue(
        (b) => b
          ..name = valueNames[entry.key]
          ..arguments.add(
            rawValue is int
                ? literalNum(rawValue)
                : specLiteralString(rawValue.toString()),
          ),
      );
    }).toList();

    final fallback = model.fallbackValue;
    if (fallback != null && fallbackName != null) {
      final fallbackRawValue = fallback.value;
      enumValues.add(
        EnumValue(
          (b) => b
            ..name = fallbackName
            ..arguments.add(
              fallbackRawValue is int
                  ? literalNum(fallbackRawValue)
                  : specLiteralString(fallbackRawValue.toString()),
            ),
        ),
      );
    }

    return enumValues;
  }
}
