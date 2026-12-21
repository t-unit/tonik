import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late ClassGenerator generator;
  late Context context;
  late DartEmitter emitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    generator = ClassGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'example',
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  TupleModel tuple(String name, List<Model> positions) => TupleModel(
    name: name,
    elements: [
      for (final model in positions)
        TupleElement(model: model, isNullable: false, isRequired: true),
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

  Property property(
    String name,
    Model model, {
    bool isRequired = true,
    Object? defaultValue,
  }) => Property(
    name: name,
    model: model,
    isRequired: isRequired,
    isNullable: false,
    isDeprecated: false,
    examples: const [],
    defaultValue: defaultValue,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
    description: null,
  );

  String generate(List<Property> properties) => format(
    generator
        .generateClass(
          ClassModel(
            name: 'Place',
            properties: properties,
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        )
        .accept(emitter)
        .toString(),
  );

  test('generates a class with a required and an optional tuple property that '
      'compares with == and rejects simple and form encoding', () {
    final tags = ListModel(
      name: null,
      content: StringModel(context: context),
      context: context,
      examples: const [],
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    const expected = r'''
      @immutable
      class Place extends ObjectParameterEncodable {
        const Place({required this.pair, this.tagged}) : super(r'Place');

        factory Place.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          throw SimpleDecodingException(
            r'Simple encoding not supported for Place: contains complex types',
          );
        }

        factory Place.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Place');
          return Place(
            pair: switch (_$map[r'pair']) {
              [final e0, final e1, ...] => (
                e0.decodeJsonInt(context: r'Place.pair[0]'),
                e1.decodeJsonString(context: r'Place.pair[1]'),
              ),
              _ => throw InvalidTypeException(
                value: _$map[r'pair'].toString(),
                targetType: Pair,
                context: r'Place.pair',
              ),
            },
            tagged: switch (_$map[r'tagged']) {
              null => null,
              [final e0, ...] => (
                e0.decodeJsonList<String>(context: r'Place.tagged[0]'),
              ),
              _ => throw InvalidTypeException(
                value: _$map[r'tagged'].toString(),
                targetType: Tagged,
                context: r'Place.tagged',
              ),
            },
          );
        }

        factory Place.fromForm(String? value, {required bool explode}) {
          throw FormDecodingException(
            r'Form encoding not supported for Place: contains complex types',
          );
        }

        final Pair pair;

        final Tagged? tagged;

        @override
        Object? toJson() => {
          r'pair': switch (this.pair) {
            (final e0, final e1) => [e0, e1],
          },
          r'tagged': ?switch (this.tagged) {
            null => null,
            (final e0,) => [e0],
          },
        };

        Place Function({Pair? pair, Tagged? tagged}) get copyWith {
          const Object _sentinel = Object();
          return ({Pair? pair, Object? tagged = _sentinel}) => Place(
            pair: pair ?? this.pair,
            tagged: identical(tagged, _sentinel) ? this.tagged : (tagged as Tagged?),
          );
        }

        @override
        bool operator ==(Object other) {
          if (identical(this, other)) return true;
          return other is Place &&
              other.pair == this.pair &&
              other.tagged == this.tagged;
        }

        @override
        int get hashCode {
          return Object.hashAll([this.pair, this.tagged]);
        }

        EncodingShape get currentEncodingShape => EncodingShape.complex;
      }
    ''';

    expect(
      collapseWhitespace(
        generate([
          property(
            'pair',
            tuple('Pair', [
              IntegerModel(context: context),
              StringModel(context: context),
            ]),
          ),
          property('tagged', tuple('Tagged', [tags]), isRequired: false),
        ]),
      ),
      collapseWhitespace(format(expected)),
    );
  });

  group('defaults', () {
    test('emits a const record and uses it in the constructor and '
        'fromJson', () {
      final generated = collapseWhitespace(
        generate([
          property(
            'pair',
            tuple('Pair', [
              IntegerModel(context: context),
              StringModel(context: context),
            ]),
            defaultValue: const <Object?>[1, 'a'],
          ),
        ]),
      );

      expect(
        generated,
        contains(
          collapseWhitespace(
            "const Place({this.pair = pairDefault}) : super(r'Place');",
          ),
        ),
      );
      expect(
        generated,
        contains(
          collapseWhitespace("static const Pair pairDefault = (1, r'a');"),
        ),
      );
      expect(
        generated,
        contains(
          collapseWhitespace(r'''
            factory Place.fromJson(Object? json) {
              final _$map = json.decodeMap(context: r'Place');
              return Place(
                pair: _$map.containsKey(r'pair')
                    ? switch (_$map[r'pair']) {
                        [final e0, final e1, ...] => (
                          e0.decodeJsonInt(context: r'Place.pair[0]'),
                          e1.decodeJsonString(context: r'Place.pair[1]'),
                        ),
                        _ => throw InvalidTypeException(
                          value: _$map[r'pair'].toString(),
                          targetType: Pair,
                          context: r'Place.pair',
                        ),
                      }
                    : pairDefault,
              );
            }
          '''),
        ),
      );
    });

    test('emits a getter that decodes the default when a position has no '
        'const form', () {
      final generated = generate([
        property(
          'since',
          tuple('Since', [DateTimeModel(context: context)]),
          defaultValue: const <Object?>['2026-01-02T00:00:00Z'],
        ),
      ]);

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            static Since get sinceDefault =>
                switch (const <Object?>[r'2026-01-02T00:00:00Z']) {
                  [final e0, ...] => (e0.decodeJsonDateTime(context: r'Place.since[0]'),),
                  _ => throw InvalidTypeException(
                    value: const <Object?>[r'2026-01-02T00:00:00Z'].toString(),
                    targetType: Since,
                    context: r'Place.since',
                  ),
                };
          '''),
        ),
      );
    });
  });
}
