import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AllOfGenerator generator;
  late Context context;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    final stableModelSorter = StableModelSorter();
    generator = AllOfGenerator(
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

  String generate(List<Model> models) {
    final specs = generator.generateClasses(
      AllOfModel(
        name: 'Shape',
        models: models,
        ownMember: null,
        additionalPropertiesPolicy: null,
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

  test('requires all tuple members to encode to the same JSON array', () {
    const expected = r'''
      @immutable
      class Shape extends ObjectParameterEncodable {
        const Shape({required this.pair, required this.other}) : super(r'Shape');

        factory Shape.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return Shape(
            other: switch (value.decodeSimpleStringList(context: r'Shape.other', isHeader: isHeader)) {
            [final e0, final e1, ...] => (
              e0.decodeSimpleInt(context: r'Shape.other[0]'),
              e1.decodeSimpleString(context: r'Shape.other[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Other,
              context: r'Shape.other',
            ),
          },
            pair: switch (value.decodeSimpleStringList(context: r'Shape.pair', isHeader: isHeader)) {
            [final e0, final e1, ...] => (
              e0.decodeSimpleInt(context: r'Shape.pair[0]'),
              e1.decodeSimpleString(context: r'Shape.pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Pair,
              context: r'Shape.pair',
            ),
          },
          );
        }

        factory Shape.fromForm(String? value, {required bool explode}) {
          return Shape(
            other: switch (value.decodeSimpleStringList(context: r'Shape.other')) {
            [final e0, final e1, ...] => (
              e0.decodeFormInt(context: r'Shape.other[0]'),
              e1.decodeFormString(context: r'Shape.other[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Other,
              context: r'Shape.other',
            ),
          },
            pair: switch (value.decodeSimpleStringList(context: r'Shape.pair')) {
            [final e0, final e1, ...] => (
              e0.decodeFormInt(context: r'Shape.pair[0]'),
              e1.decodeFormString(context: r'Shape.pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Pair,
              context: r'Shape.pair',
            ),
          },
          );
        }

        factory Shape.fromJson(Object? json) {
          return Shape(
            other: switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Other,
                context: r'Shape',
              ),
            },
            pair: switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Shape',
              ),
            },
          );
        }

        final Pair pair;

        final Other other;

        EncodingShape get currentEncodingShape => EncodingShape.complex;

        @override
        Object? toJson() {
          final _$values = <Object?>[];
          final _$otherJson = switch (this.other) {
            (final e0, final e1) => [e0, e1],
          };
          _$values.add(_$otherJson);
          final _$pairJson = switch (this.pair) {
            (final e0, final e1) => [e0, e1],
          };
          _$values.add(_$pairJson);
          const deepEquals = DeepCollectionEquality();
          for (var i = 1; i < _$values.length; i++) {
            if (!deepEquals.equals(_$values[0], _$values[i])) {
              throw EncodingException(
                'Inconsistent allOf JSON encoding: all arrays must encode to the same result',
              );
            }
          }
          return _$values.first;
        }

        @override
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return parameterProperties(allowEmpty: allowEmpty)
              .toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal);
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
          return parameterProperties(allowEmpty: allowEmpty).toForm(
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
          return parameterProperties(allowEmpty: allowEmpty)
              .toLabel(explode: explode, allowEmpty: allowEmpty);
        }

        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return parameterProperties(allowEmpty: allowEmpty)
              .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
        }

        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is Shape &&
              other.pair == this.pair &&
              other.other == this.other;
        }

        @override
        int get hashCode {
          return Object.hashAll([this.pair, this.other]);
        }

        Shape Function({Pair? pair, Other? other}) get copyWith {
          return ({Pair? pair, Other? other}) =>
              Shape(pair: pair ?? this.pair, other: other ?? this.other);
        }
      }
    ''';

    expect(
      collapseWhitespace(generate([tuple('Pair'), tuple('Other')])),
      collapseWhitespace(format(expected)),
    );
  });

  test('rejects encoding a tuple mixed with an object', () {
    const expected = '''
      @immutable
      class Shape extends ObjectParameterEncodable {
        const Shape({required this.pair, required this.pet}) : super(r'Shape');

        factory Shape.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return Shape(
            pet: Pet.fromSimple(value, explode: explode, isHeader: isHeader),
            pair: switch (value.decodeSimpleStringList(context: r'Shape.pair', isHeader: isHeader)) {
            [final e0, final e1, ...] => (
              e0.decodeSimpleInt(context: r'Shape.pair[0]'),
              e1.decodeSimpleString(context: r'Shape.pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Pair,
              context: r'Shape.pair',
            ),
          },
          );
        }

        factory Shape.fromForm(String? value, {required bool explode}) {
          return Shape(
            pet: Pet.fromForm(value, explode: explode),
            pair: switch (value.decodeSimpleStringList(context: r'Shape.pair')) {
            [final e0, final e1, ...] => (
              e0.decodeFormInt(context: r'Shape.pair[0]'),
              e1.decodeFormString(context: r'Shape.pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: value.toString(),
              targetType: Pair,
              context: r'Shape.pair',
            ),
          },
          );
        }

        factory Shape.fromJson(Object? json) {
          return Shape(
            pet: Pet.fromJson(json),
            pair: switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Shape',
              ),
            },
          );
        }

        final Pair pair;

        final Pet pet;

        EncodingShape get currentEncodingShape => EncodingShape.complex;

        @override
        Object? toJson() => throw EncodingException(
          r'Cannot encode Shape to JSON: allOf mixing arrays with other types is not supported',
        );

        @override
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return parameterProperties(allowEmpty: allowEmpty)
              .toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal);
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
          return parameterProperties(allowEmpty: allowEmpty).toForm(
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
          return parameterProperties(allowEmpty: allowEmpty)
              .toLabel(explode: explode, allowEmpty: allowEmpty);
        }

        @override
        String toMatrix(
          String paramName, {
          required bool explode,
          required bool allowEmpty,
        }) {
          return parameterProperties(allowEmpty: allowEmpty)
              .toMatrix(paramName, explode: explode, allowEmpty: allowEmpty);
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
          return ({Pair? pair, Pet? pet}) =>
              Shape(pair: pair ?? this.pair, pet: pet ?? this.pet);
        }
      }
    ''';

    expect(
      collapseWhitespace(generate([tuple('Pair'), pet()])),
      collapseWhitespace(format(expected)),
    );
  });
}
