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
    unionKeys: const {},
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  TupleModel optionalTuple(String name, {bool isNullable = false}) =>
      TupleModel(
        name: name,
        elements: [
          TupleElement(
            model: IntegerModel(context: context),
            isNullable: false,
            isRequired: false,
          ),
        ],
        rest: null,
        isRestNullable: false,
        rejectsExtraItems: false,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: isNullable,
        isReadOnly: false,
        isWriteOnly: false,
      );

  TupleModel recursiveTuple(String name, {bool isNullable = false}) {
    final node = optionalTuple(name, isNullable: isNullable);
    node.elements = [
      TupleElement(model: node, isNullable: false, isRequired: false),
    ];
    return node;
  }

  List<Spec> generateSpecs(List<Model> models) => generator.generateClasses(
    AllOfModel(
      name: 'Shape',
      models: models,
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

  String formatSpecs(List<Spec> specs) => format(
    Library((b) => b.body.addAll(specs))
        .accept(DartEmitter(useNullSafetySyntax: true))
        .toString(),
  );

  String generate(List<Model> models) => formatSpecs(generateSpecs(models));

  String generateFromJson(List<Model> models) {
    final shape = generateSpecs(models)
        .whereType<Class>()
        .firstWhere((c) => c.name == 'Shape');
    return formatSpecs([
      Class(
        (b) => b
          ..name = 'Shape'
          ..constructors.add(
            shape.constructors.firstWhere((c) => c.name == 'fromJson'),
          ),
      ),
    ]);
  }

  test('requires all tuple members to encode to the same JSON array', () {
    const expected = r'''
      @immutable
      class Shape extends CompositeParameterEncodable {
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
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([PropertyValue.array(
              switch (this.other) {
                (final e0, final e1) => [e0.toString(), e1],
              },
            ), PropertyValue.array(
              switch (this.pair) {
                (final e0, final e1) => [e0.toString(), e1],
              },
            )], typeName: r'Shape');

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
      class Shape extends CompositeParameterEncodable {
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
        ParameterValue? toParameterValue({bool allowEmpty = true}) =>
          mergeAllOfValues([ObjectParameterValue(this.pet.parameterProperties(allowEmpty: allowEmpty)), PropertyValue.array(
              switch (this.pair) {
                (final e0, final e1) => [e0.toString(), e1],
              },
            )], typeName: r'Shape');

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

  group('fromJson with several tuples', () {
    test('omits the fallback for a tuple that accepts any list after another '
        'tuple', () {
      const expected = '''
        class Shape {
          factory Shape.fromJson(Object? json) {
            return Shape(
            first: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([optionalTuple('First'), optionalTuple('Second')]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits the fallback for every later tuple that accepts any list', () {
      const expected = '''
        class Shape {
          factory Shape.fromJson(Object? json) {
            return Shape(
            first: switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
            },
            third: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([
            tuple('First'),
            optionalTuple('Second'),
            optionalTuple('Third'),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('keeps the fallback for a later tuple with required positions', () {
      const expected = '''
        class Shape {
          factory Shape.fromJson(Object? json) {
            return Shape(
            first: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: switch (json) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Shape[0]'),
                e1.decodeJsonString(context: r'Shape[1]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Second,
                context: r'Shape',
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([optionalTuple('First'), tuple('Second')]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('omits the null case for a nullable tuple after a tuple', () {
      const expected = '''
        class Shape {
          factory Shape.fromJson(Object? json) {
            return Shape(
            first: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([
            optionalTuple('First'),
            optionalTuple('Second', isNullable: true),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('keeps the fallback for a tuple after a nullable tuple', () {
      const expected = '''
        class Shape {
          factory Shape.fromJson(Object? json) {
            return Shape(
            first: switch (json) {
              null => null,
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Second,
                context: r'Shape',
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([
            optionalTuple('First', isNullable: true),
            optionalTuple('Second'),
          ]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test('keeps the fallback for a tuple after a recursive tuple', () {
      const expected = r'''
        class Shape {
          factory Shape.fromJson(Object? json) {
          late final First Function(Object?) _$decodeFirst;
          _$decodeFirst = (Object? v) => switch (v) {
            final List<Object?> list => (
              list.elementAtOrNull(0) == null
                  ? null
                  : _$decodeFirst(list.elementAtOrNull(0)),
            ),
            _ => throw InvalidTypeException(
              value: v.toString(),
              targetType: First,
              context: r"First (at 'Shape')",
            ),
          };
            return Shape(
            first: _$decodeFirst(json),
            second: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Second,
                context: r'Shape',
              ),
            },
            );
          }
        }
      ''';

      expect(
        collapseWhitespace(
          generateFromJson([recursiveTuple('First'), optionalTuple('Second')]),
        ),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'omits the null check for a nullable recursive tuple after a tuple',
      () {
        const expected = r'''
        class Shape {
          factory Shape.fromJson(Object? json) {
          late final Second Function(Object?) _$decodeSecond;
          _$decodeSecond = (Object? v) => switch (v) {
            final List<Object?> list => (
              list.elementAtOrNull(0) == null
                  ? null
                  : _$decodeSecond(list.elementAtOrNull(0)),
            ),
            _ => throw InvalidTypeException(
              value: v.toString(),
              targetType: Second,
              context: r"Second (at 'Shape')",
            ),
          };
            return Shape(
            first: switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Shape[0]'),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: First,
                context: r'Shape',
              ),
            },
            second: _$decodeSecond(json),
            );
          }
        }
      ''';

        expect(
          collapseWhitespace(
            generateFromJson([
              optionalTuple('First'),
              recursiveTuple('Second', isNullable: true),
            ]),
          ),
          collapseWhitespace(format(expected)),
        );
      },
    );
  });
}
