import 'package:code_builder/code_builder.dart';
import 'package:tonik_generate/src/util/exception_code_generator.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

/// Shared builders for read-only and write-only guard methods used by
/// composite model generators (anyOf, allOf, oneOf).

/// Builds a read-only `currentEncodingShape` getter that throws.
Method buildReadOnlyCurrentEncodingShapeGetter(Code exceptionBody) => Method(
  (b) => b
    ..name = 'currentEncodingShape'
    ..type = MethodType.getter
    ..returns = refer('EncodingShape', 'package:tonik_util/tonik_util.dart')
    ..lambda = true
    ..body = exceptionBody,
);

/// Builds a read-only `toJson` method that throws.
Method buildReadOnlyToJsonMethod(Code exceptionBody) => Method(
  (b) => b
    ..annotations.add(refer('override', 'dart:core'))
    ..name = 'toJson'
    ..returns = refer('Object?', 'dart:core')
    ..lambda = true
    ..body = exceptionBody,
);

/// Builds a write-only `fromJson` factory constructor that throws.
Constructor buildWriteOnlyFromJsonConstructor(String className) => Constructor(
  (b) => b
    ..factory = true
    ..name = 'fromJson'
    ..requiredParameters.add(
      Parameter(
        (p) => p
          ..name = 'json'
          ..type = refer('Object?', 'dart:core'),
      ),
    )
    ..lambda = true
    ..body = generateJsonDecodingExceptionExpression(
      '$className is write-only and cannot be decoded.',
      raw: true,
    ).code,
);

/// Builds a write-only `fromSimple` factory constructor that throws.
Constructor buildWriteOnlyFromSimpleConstructor(String className) =>
    Constructor(
      (b) => b
        ..factory = true
        ..name = 'fromSimple'
        ..requiredParameters.add(
          Parameter(
            (b) => b
              ..name = 'value'
              ..type = refer('String?', 'dart:core'),
          ),
        )
        ..optionalParameters.addAll([
          buildBoolParameter('explode', required: true),
          buildBoolParameter('isHeader'),
        ])
        ..lambda = true
        ..body = generateSimpleDecodingExceptionExpression(
          '$className is write-only and cannot be decoded.',
          raw: true,
        ).code,
    );

/// Builds a write-only `fromForm` factory constructor that throws.
Constructor buildWriteOnlyFromFormConstructor(String className) => Constructor(
  (b) => b
    ..factory = true
    ..name = 'fromForm'
    ..requiredParameters.add(
      Parameter(
        (b) => b
          ..name = 'value'
          ..type = refer('String?', 'dart:core'),
      ),
    )
    ..optionalParameters.add(buildBoolParameter('explode', required: true))
    ..lambda = true
    ..body = generateFormDecodingExceptionExpression(
      '$className is write-only and cannot be decoded.',
      raw: true,
    ).code,
);
