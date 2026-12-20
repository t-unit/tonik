import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

import 'tuple_fixtures.dart';

void main() {
  late ClassGenerator generator;
  late NameManager nameManager;
  late Context context;
  late DartEmitter emitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    generator = ClassGenerator(nameManager: nameManager, package: 'example');
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  String generate(ClassModel model) => collapseWhitespace(
    format(generator.generateClass(model).accept(emitter).toString()),
  );

  /// Formats [code] as members of a class so the line breaks match the
  /// generated class, then drops the wrapper.
  Matcher containsCode(String code) {
    final lines = format('class Holder {\n$code\n}').trim().split('\n');
    return contains(
      collapseWhitespace(lines.sublist(1, lines.length - 1).join('\n')),
    );
  }

  TupleModel namedPair() => tupleModel(
    [
      tupleElement(IntegerModel(context: context)),
      tupleElement(StringModel(context: context)),
    ],
    context: context,
    name: 'Pair',
  );

  TupleModel inlineEntry() => tupleModel([
    tupleElement(StringModel(context: context)),
    tupleElement(
      ListModel(
        content: IntegerModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
    ),
  ], context: context);

  TupleModel inlineMeasurement() => tupleModel(
    [
      tupleElement(IntegerModel(context: context)),
      tupleElement(StringModel(context: context), isRequired: false),
    ],
    context: context,
    rest: NumberModel(context: context),
  );

  group('required named tuple property', () {
    late ClassModel model;

    setUp(() {
      model = tupleHolder([
        tupleProperty('pair', namedPair()),
      ], context: context);
    });

    test('field uses the typedef', () {
      expect(generate(model), containsCode('final Pair pair;'));
    });

    test('fromJson decodes the record', () {
      expect(
        generate(model),
        containsCode(r'''
          factory Holder.fromJson(Object? json) {
            final _$map = json.decodeMap(context: r'Holder');
            return Holder(
              pair: switch (_$map[r'pair']) {
                final List<Object?> list when list.length >= 2 => (
                  list[0].decodeJsonInt(context: r'Holder.pair[0]'),
                  list[1].decodeJsonString(context: r'Holder.pair[1]'),
                ),
                final invalid => throw InvalidTypeException(
                  value: invalid.toString(),
                  targetType: Pair,
                  context: r'Holder.pair',
                ),
              },
            );
          }
        '''),
      );
    });

    test('toJson encodes the record as a list', () {
      expect(
        generate(model),
        containsCode(r'''
          Object? toJson() => {r'pair': [this.pair.$1, this.pair.$2]};
        '''),
      );
    });

    test('equality compares the record directly', () {
      expect(
        generate(model),
        containsCode('''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is Holder && other.pair == this.pair;
          }
        '''),
      );
      expect(
        generate(model),
        containsCode('''
          @override
          int get hashCode => this.pair.hashCode;
        '''),
      );
    });
  });

  group('inline tuple with a list position', () {
    late ClassModel model;

    setUp(() {
      model = tupleHolder([
        tupleProperty('entry', inlineEntry()),
      ], context: context);
    });

    test('field uses the record type', () {
      expect(generate(model), containsCode('final (String, List<int>) entry;'));
    });

    test('fromJson decodes the record', () {
      expect(
        generate(model),
        containsCode(r'''
          factory Holder.fromJson(Object? json) {
            final _$map = json.decodeMap(context: r'Holder');
            return Holder(
              entry: switch (_$map[r'entry']) {
                final List<Object?> list when list.length >= 2 => (
                  list[0].decodeJsonString(context: r'Holder.entry[0]'),
                  list[1].decodeJsonList<int>(context: r'Holder.entry[1]'),
                ),
                final invalid => throw InvalidTypeException(
                  value: invalid.toString(),
                  targetType: List<Object?>,
                  context: r'Holder.entry',
                ),
              },
            );
          }
        '''),
      );
    });

    test('equality compares the positions deeply', () {
      expect(
        generate(model),
        containsCode(r'''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            const _$deepEquals = DeepCollectionEquality();
            return other is Holder &&
              _$deepEquals.equals(
                [other.entry.$1, other.entry.$2],
                [this.entry.$1, this.entry.$2],
              );
          }
        '''),
      );
    });

    test('hashCode hashes the positions deeply', () {
      expect(
        generate(model),
        containsCode(r'''
          @override
          int get hashCode {
            const deepEquals = DeepCollectionEquality();
            return deepEquals.hash([this.entry.$1, this.entry.$2]);
          }
        '''),
      );
    });

    test('immutable collections compare the record directly', () {
      final immutableGenerator = ClassGenerator(
        nameManager: nameManager,
        package: 'example',
        useImmutableCollections: true,
      );
      final code = collapseWhitespace(
        format(
          immutableGenerator.generateClass(model).accept(emitter).toString(),
        ),
      );
      expect(code, containsCode('final (String, IList<int>) entry;'));
      expect(
        code,
        containsCode('''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is Holder && other.entry == this.entry;
          }
        '''),
      );
    });
  });

  group('optional tuple with optional positions and rest', () {
    late ClassModel model;

    setUp(() {
      model = tupleHolder([
        tupleProperty('measurement', inlineMeasurement(), isRequired: false),
      ], context: context);
    });

    test('field is a nullable record', () {
      expect(
        generate(model),
        containsCode('final (int, String?, {List<num> rest})? measurement;'),
      );
    });

    test('fromJson maps a missing value to null', () {
      expect(
        generate(model),
        containsCode(r'''
          factory Holder.fromJson(Object? json) {
            final _$map = json.decodeMap(context: r'Holder');
            return Holder(
              measurement: switch (_$map[r'measurement']) {
                null => null,
                final List<Object?> list when list.isNotEmpty => (
                  list[0].decodeJsonInt(context: r'Holder.measurement[0]'),
                  list.length > 1
                      ? list[1].decodeJsonString(
                          context: r'Holder.measurement[1]',
                        )
                      : null,
                  rest: list
                      .skip(2)
                      .map(
                        (e) => e.decodeJsonNum(
                          context: r'Holder.measurement.rest',
                        ),
                      )
                      .toList(),
                ),
                final invalid => throw InvalidTypeException(
                  value: invalid.toString(),
                  targetType: List<Object?>,
                  context: r'Holder.measurement',
                ),
              },
            );
          }
        '''),
      );
    });

    test('toJson leaves out a null tuple and trims optional positions', () {
      expect(
        generate(model),
        containsCode(r'''
          Object? toJson() => {
            r'measurement': ?switch (this.measurement) {
              null => null,
              final value => encodeJsonTuple(
                [value.$1, value.$2],
                minItems: 1,
                rest: value.rest,
                context: r'Holder.measurement',
              ),
            },
          };
        '''),
      );
    });

    test('equality compares positions and rest deeply', () {
      expect(
        generate(model),
        containsCode(r'''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            const _$deepEquals = DeepCollectionEquality();
            return other is Holder &&
              (other.measurement == null) == (this.measurement == null) &&
              _$deepEquals.equals(
                [
                  other.measurement?.$1,
                  other.measurement?.$2,
                  other.measurement?.rest,
                ],
                [
                  this.measurement?.$1,
                  this.measurement?.$2,
                  this.measurement?.rest,
                ],
              );
          }
        '''),
      );
    });

    test('hashCode hashes positions and rest deeply', () {
      expect(
        generate(model),
        containsCode(r'''
          @override
          int get hashCode {
            const deepEquals = DeepCollectionEquality();
            return deepEquals.hash([
              this.measurement?.$1,
              this.measurement?.$2,
              this.measurement?.rest,
            ]);
          }
        '''),
      );
    });
  });

  group('default value', () {
    test('named tuple default becomes a const record', () {
      final model = tupleHolder([
        tupleProperty(
          'pair',
          namedPair(),
          isRequired: false,
          defaultValue: const [1, 'a'],
        ),
      ], context: context);

      final code = generate(model);
      expect(code, containsCode("static const Pair pairDefault = (1, r'a');"));
      expect(code, containsCode('final Pair? pair;'));
      expect(
        code,
        containsCode(
          "const Holder({this.pair = pairDefault}) : super(r'Holder');",
        ),
      );
    });

    test('inline tuple default fills missing optional positions', () {
      final model = tupleHolder([
        tupleProperty(
          'measurement',
          inlineMeasurement(),
          isRequired: false,
          defaultValue: const [1],
        ),
      ], context: context);

      expect(
        generate(model),
        containsCode(
          'static const (int, String?, {List<num> rest}) measurementDefault = '
          '(1, null, rest: <num>[]);',
        ),
      );
    });
  });
}
