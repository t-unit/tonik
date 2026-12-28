import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AnyOfGenerator generator;
  late Context context;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    final stableModelSorter = StableModelSorter();
    generator = AnyOfGenerator(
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
      AnyOfModel(
        name: 'Shape',
        models: [
          (discriminatorValue: null, model: tuple('Pair')),
          (discriminatorValue: null, model: pet()),
        ],
        discriminator: null,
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

  test('decodes and encodes a tuple member as a JSON array and rejects '
      'parameter encodings', () {
    const expected = r'''
      @immutable
      class Shape extends ObjectParameterEncodable {
        const Shape({this.pair, this.pet}) : super(r'Shape');

        factory Shape.fromJson(Object? json) {
          Pet? _$decodedpet;

          try {
            _$decodedpet = Pet.fromJson(json);
          } on Object catch (_) {
            _$decodedpet = null;
          }

          Pair? _$decodedpair;

          try {
            _$decodedpair = switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Shape',
              ),
            };
          } on Object catch (_) {
            _$decodedpair = null;
          }

          if (_$decodedpet == null && _$decodedpair == null) {
            throw JsonDecodingException(
              r'Invalid JSON for Shape: all variants failed to decode',
            );
          }
          return Shape(pet: _$decodedpet, pair: _$decodedpair);
        }

        factory Shape.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          Pet? _$decodedpet;

          try {
            _$decodedpet = Pet.fromSimple(
              value,
              explode: explode,
              isHeader: isHeader,
            );
          } on Object catch (_) {
            _$decodedpet = null;
          }

          if (_$decodedpet == null) {
            throw SimpleDecodingException(
              r'Invalid simple value for Shape: all variants failed to decode',
            );
          }
          return Shape(pet: _$decodedpet, pair: null);
        }

        factory Shape.fromForm(String? value, {required bool explode}) {
          Pet? _$decodedpet;

          try {
            _$decodedpet = Pet.fromForm(value, explode: explode);
          } on Object catch (_) {
            _$decodedpet = null;
          }

          if (_$decodedpet == null) {
            throw FormDecodingException(
              r'Invalid form value for Shape: all variants failed to decode',
            );
          }
          return Shape(pet: _$decodedpet, pair: null);
        }

        final Pair? pair;

        final Pet? pet;

        EncodingShape get currentEncodingShape {
          final _$shapes = <EncodingShape>{};
          if (this.pet != null) {
            _$shapes.add(this.pet!.currentEncodingShape);
          }
          if (this.pair != null) {
            _$shapes.add(EncodingShape.complex);
          }
          if (_$shapes.isEmpty) {
            throw StateError('At least one field must be non-null in anyOf');
          }
          if (_$shapes.length > 1) return EncodingShape.mixed;
          return _$shapes.first;
        }

        @override
        Object? toJson() {
          final _$values = <Object?>{};
          final _$mapValues = <Map<String, Object?>>[];
          if (this.pet != null) {
            final Object? _$petJson = this.pet!.toJson();
            if (_$petJson is Map<String, Object?>) {
              _$mapValues.add(_$petJson);
            } else {
              _$values.add(_$petJson);
            }
          }
          if (this.pair != null) {
            final Object? _$pairJson = switch (this.pair!) {
              (final e0, final e1) => [e0, e1],
            };
            if (_$pairJson is Map<String, Object?>) {
              _$mapValues.add(_$pairJson);
            } else {
              _$values.add(_$pairJson);
            }
          }
          if (_$values.isEmpty && _$mapValues.isEmpty) return null;
          if (_$values.isNotEmpty && _$mapValues.isNotEmpty) {
            throw EncodingException(
              r'Mixed encoding not supported for Shape: cannot encode both simple and complex values',
            );
          }
          if (_$values.isNotEmpty) {
            return _$values.first;
          }
          if (_$mapValues.isNotEmpty) {
            final _$map = <String, Object?>{};
            for (final _$m in _$mapValues) {
              mergeJsonObject(_$map, _$m);
            }
            return _$map;
          }
          return null;
        }

        @override
        Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.pet != null) {
            _$mapValues.add(this.pet!.parameterProperties(allowEmpty: allowEmpty));
          }
          if (this.pair != null) {
            throw EncodingException('Tuples cannot be parameter encoded');
          }
          final _$map = <String, PropertyValue>{};
          for (final _$m in _$mapValues) {
            _$map.addAll(_$m);
          }
          return _$map;
        }

        @override
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.pet != null) {
            final _$petSimple = this.pet!.parameterProperties(allowEmpty: allowEmpty);
            _$mapValues.add(_$petSimple);
          }
          if (this.pair != null) {
            throw EncodingException('Tuples cannot be simple-encoded');
          }
          final _$map = <String, PropertyValue>{};
          for (final _$m in _$mapValues) {
            _$map.addAll(_$m);
          }
          return _$map.toSimple(
            explode: explode,
            allowEmpty: allowEmpty,
            literal: literal,
          );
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
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.pet != null) {
            final _$petForm = this.pet!.parameterProperties(allowEmpty: allowEmpty);
            _$mapValues.add(_$petForm);
          }
          if (this.pair != null) {
            throw EncodingException('Tuples cannot be form-encoded');
          }
          final _$map = <String, PropertyValue>{};
          for (final _$m in _$mapValues) {
            _$map.addAll(_$m);
          }
          return _$map.toForm(
            paramName,
            explode: explode,
            allowEmpty: allowEmpty,
            useQueryComponent: useQueryComponent,
            allowReserved: allowReserved,
            fieldEncodings: fieldEncodings,
            textEncoding: textEncoding,
          );
        }

        @override
        String toLabel({required bool explode, required bool allowEmpty}) {
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.pet != null) {
            final _$petLabel = this.pet!.parameterProperties(allowEmpty: allowEmpty);
            _$mapValues.add(_$petLabel);
          }
          if (this.pair != null) {
            throw EncodingException('Tuples cannot be label-encoded');
          }
          final _$map = <String, PropertyValue>{};
          for (final _$m in _$mapValues) {
            _$map.addAll(_$m);
          }
          return _$map.toLabel(explode: explode, allowEmpty: allowEmpty);
        }

        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          final _$mapValues = <Map<String, PropertyValue>>[];
          if (this.pet != null) {
            final _$petMatrix = this.pet!.parameterProperties(allowEmpty: allowEmpty);
            _$mapValues.add(_$petMatrix);
          }
          if (this.pair != null) {
            throw EncodingException('Tuples cannot be matrix-encoded');
          }
          final _$map = <String, PropertyValue>{};
          for (final _$m in _$mapValues) {
            _$map.addAll(_$m);
          }
          return _$map.toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
        }

        @override
        String uriEncode({
          required bool allowEmpty,
          required Encoding textEncoding,
          bool useQueryComponent = false,
          bool allowReserved = false,
        }) {
          if (this.pet != null) {
            throw EncodingException(r'Cannot uriEncode Shape: contains complex type');
          }
          if (this.pair != null) {
            throw EncodingException(r'Cannot uriEncode Shape: contains complex type');
          }
          throw EncodingException(r'Cannot uriEncode Shape: no value set');
        }

        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is Shape && other.pair == this.pair && other.pet == this.pet;
        }

        @override
        int get hashCode {
          return Object.hashAll([this.pair, this.pet]);
        }

        Shape Function({Pair? pair, Pet? pet}) get copyWith {
          const Object _sentinel = Object();
          return ({Object? pair = _sentinel, Object? pet = _sentinel}) => Shape(
            pair: identical(pair, _sentinel) ? this.pair : (pair as Pair?),
            pet: identical(pet, _sentinel) ? this.pet : (pet as Pet?),
          );
        }
      }
    ''';

    expect(
      collapseWhitespace(generate()),
      collapseWhitespace(format(expected)),
    );
  });
}
