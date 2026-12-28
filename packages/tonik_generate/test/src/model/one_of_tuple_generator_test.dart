import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late OneOfGenerator generator;
  late Context context;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    final stableModelSorter = StableModelSorter();
    generator = OneOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: stableModelSorter,
      ),
      package: 'example',
      stableModelSorter: stableModelSorter,
    );
    context = Context.initial();
  });

  TupleModel tuple(String name) => TupleModel(
    name: name,
    elements: [
      TupleElement(
        model: IntegerModel(context: context),
        isNullable: false,
        isRequired: true,
      ),
      TupleElement(
        model: StringModel(context: context),
        isNullable: false,
        isRequired: true,
      ),
    ],
    rest: null,
    isRestNullable: false,
    rejectsExtraItems: false,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ClassModel pet() => ClassModel(
    name: 'Pet',
    properties: const [],
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  String generate() {
    final specs = generator.generateClasses(
      OneOfModel(
        name: 'Shape',
        models: [
          (discriminatorValue: 'pair', model: tuple('Pair')),
          (discriminatorValue: 'pet', model: pet()),
        ],
        discriminator: 'kind',
        defaultValue: null,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
    );
    return format(
      Library((b) => b.body.addAll(specs))
          .accept(DartEmitter(useNullSafetySyntax: true))
          .toString(),
    );
  }

  test('decodes and encodes a tuple member as a JSON array, never by '
      'discriminator, and rejects parameter encodings', () {
    const expected = r'''
      @immutable
      sealed class Shape extends ObjectParameterEncodable {
        const Shape() : super(r'Shape');

        factory Shape.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          if (explode && value != null && value.isNotEmpty) {
            String? _$discriminator;
            if (isHeader) {
              _$discriminator = value.findHeaderDiscriminator(r'kind', {r'pet'});
            } else {
              final _$pairs = value.split(',');
              for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'kind') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
            }
            if (_$discriminator == r'pet') {
              return ShapePet(
                Pet.fromSimple(value, explode: explode, isHeader: isHeader),
              );
            }
          }
          try {
            return ShapePet(
              Pet.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Shape');
        }

        factory Shape.fromForm(String? value, {required bool explode}) {
          if (explode && value != null && value.isNotEmpty) {
            final _$pairs = value.split('&');
            String? _$discriminator;
            for (final pair in _$pairs) {
              final _$separator = pair.indexOf('=');
              if (_$separator >= 0) {
                final String _$key;
                try {
                  _$key = Uri.decodeQueryComponent(
                    pair.substring(0, _$separator),
                  );
                  // ignore: avoid_catching_errors
                } on ArgumentError catch (_) {
                  continue;
                } on FormatException catch (_) {
                  continue;
                }
                if (_$key == r'kind') {
                  _$discriminator = pair.substring(_$separator + 1);
                  break;
                }
              }
            }
            if (_$discriminator == r'pet') {
              return ShapePet(Pet.fromForm(value, explode: explode));
            }
          }
          try {
            return ShapePet(Pet.fromForm(value, explode: explode));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid form value for Shape');
        }

        factory Shape.fromJson(Object? json) {
          final _$discriminator = json is Map<String, Object?> ? json[r'kind'] : null;
          final _$result = switch (_$discriminator) {
            r'pet' => ShapePet(Pet.fromJson(json)),
            _ => null,
          };
          if (_$result != null) {
            return _$result;
          }
          try {
            return ShapePair(switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Shape',
              ),
            });
          } on Object catch (_) {}
          try {
            return ShapePet(Pet.fromJson(json));
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Shape');
        }

        EncodingShape get currentEncodingShape {
          return switch (this) {
            ShapePair() => EncodingShape.complex,
            ShapePet(:final value) => value.currentEncodingShape,
          };
        }

        @override
        Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
          return switch (this) {
            ShapePair() => throw EncodingException(
              'Tuples cannot be parameter encoded',
            ),
            ShapePet(:final value) => {
              ...value.parameterProperties(allowEmpty: allowEmpty),
              r'kind': PropertyValue.scalar(r'pet'),
            },
          };
        }

        @override
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return switch (this) {
            ShapePair() => throw EncodingException('Tuples cannot be simple-encoded'),
            ShapePet(:final value) => {
              ...value.parameterProperties(allowEmpty: allowEmpty),
              r'kind': PropertyValue.scalar(r'pet'),
            }.toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal),
          };
        }

        @override
        List<ParameterEntry> toForm(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
          Map<String, FormFieldEncoding> fieldEncodings = const {},
        }) {
          return switch (this) {
            ShapePair() => throw EncodingException('Tuples cannot be form-encoded'),
            ShapePet(:final value) =>
              {
                ...value.parameterProperties(allowEmpty: allowEmpty),
                r'kind': PropertyValue.scalar(r'pet'),
              }.toForm(
                paramName,
                explode: explode,
                allowEmpty: allowEmpty,
                useQueryComponent: useQueryComponent,
                allowReserved: allowReserved,
                fieldEncodings: fieldEncodings,
                textEncoding: textEncoding,
              ),
          };
        }

        @override
        String toLabel({required bool explode, required bool allowEmpty}) {
          return switch (this) {
            ShapePair() => throw EncodingException('Tuples cannot be label-encoded'),
            ShapePet(:final value) => {
              ...value.parameterProperties(allowEmpty: allowEmpty),
              r'kind': PropertyValue.scalar(r'pet'),
            }.toLabel(explode: explode, allowEmpty: allowEmpty),
          };
        }

        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return switch (this) {
            ShapePair() => throw EncodingException('Tuples cannot be matrix-encoded'),
            ShapePet(:final value) => value.toMatrix(
              paramName,
              explode: explode,
              allowEmpty: allowEmpty,
            ),
          };
        }

        @override
        String uriEncode({
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
        }) {
          return switch (this) {
            ShapePair() => throw EncodingException(
              r'Cannot uriEncode Shape: variant contains complex type',
            ),
            ShapePet() => throw EncodingException(
              r'Cannot uriEncode Shape: variant contains complex type',
            ),
          };
        }

        @override
        Object? toJson() {
          final (dynamic _$json, String? _$discriminator) = switch (this) {
            ShapePair(:final value) => (
              switch (value) {
                (final e0, final e1) => [e0, e1],
              },
              r'pair',
            ),

            ShapePet(:final value) => (value.toJson(), r'pet'),
          };
          if (_$discriminator != null && _$json is Map<String, Object?>) {
            final _$map = <String, Object?>{..._$json};
            _$map.putIfAbsent(r'kind', () => _$discriminator);
            return _$map;
          }
          return _$json;
        }
      }

      @immutable
      class ShapePair extends Shape {
        const ShapePair(this.value);

        final Pair value;

        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is ShapePair && other.value == this.value;
        }

        @override
        int get hashCode => this.value.hashCode;
      }

      @immutable
      class ShapePet extends Shape {
        const ShapePet(this.value);

        final Pet value;

        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is ShapePet && other.value == this.value;
        }

        @override
        int get hashCode => this.value.hashCode;
      }
    ''';

    expect(
      collapseWhitespace(generate()),
      collapseWhitespace(format(expected)),
    );
  });
}
