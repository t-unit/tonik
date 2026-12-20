import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';
import 'package:tonik_generate/src/util/to_simple_value_expression_generator.dart';

import 'tuple_fixtures.dart';

void main() {
  const package = 'pkg';
  late Context context;
  late NameManager nameManager;
  late DartEmitter emitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  /// Wraps [built] in a full method so helpers and body are compared as one
  /// formatted unit.
  String emitMethod(String name, BuiltExpression built) {
    final method = Method(
      (b) => b
        ..name = name
        ..body = Block.of([
          ...spliceInlineHelpers(built.inlineFunctions),
          built.unsafeRawBody.returned.statement,
        ]),
    );
    return format(method.accept(emitter).toString());
  }

  BuiltExpression decode(
    Model model, {
    String? contextClass,
    String? contextProperty,
    bool useImmutableCollections = false,
  }) => buildFromJsonValueExpression(
    'json',
    model: model,
    nameManager: nameManager,
    package: package,
    helperContext: InlineHelperContext(nameManager: nameManager),
    contextClass: contextClass,
    contextProperty: contextProperty,
    useImmutableCollections: useImmutableCollections,
  );

  BuiltExpression encode(Model model) => buildToJsonModelExpression(
    refer('value'),
    model,
    nameManager: nameManager,
    package: package,
  );

  TupleModel pair({String? name = 'Pair'}) => tupleModel(
    [
      tupleElement(IntegerModel(context: context)),
      tupleElement(StringModel(context: context)),
    ],
    context: context,
    name: name,
  );

  late ClassModel userModel;
  setUp(() {
    userModel = tupleHolder(const [], context: context, name: 'User');
  });
  ClassModel user() => userModel;

  group('decode', () {
    test('named tuple with required positions', () {
      expect(
        emitMethod('fromJson', decode(pair())),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonInt(context: r'Pair[0]'),
                list[1].decodeJsonString(context: r'Pair[1]'),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Pair,
                context: r'Pair',
              ),
            };
          }
        '''),
      );
    });

    test('class and property context replace the typedef name', () {
      expect(
        emitMethod(
          'fromJson',
          decode(pair(), contextClass: 'Holder', contextProperty: 'pair'),
        ),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonInt(context: r'Holder.pair[0]'),
                list[1].decodeJsonString(context: r'Holder.pair[1]'),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Pair,
                context: r'Holder.pair',
              ),
            };
          }
        '''),
      );
    });

    test('inline tuple without context reports List<Object?>', () {
      expect(
        emitMethod('fromJson', decode(pair(name: null))),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonInt(),
                list[1].decodeJsonString(),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: List<Object?>,
              ),
            };
          }
        '''),
      );
    });

    test('optional positions read past the end as null', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context), isRequired: false),
          tupleElement(BooleanModel(context: context), isRequired: false),
        ],
        context: context,
        name: 'Triple',
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.isNotEmpty => (
                list[0].decodeJsonInt(context: r'Triple[0]'),
                list.length > 1
                    ? list[1].decodeJsonString(context: r'Triple[1]')
                    : null,
                list.length > 2
                    ? list[2].decodeJsonBool(context: r'Triple[2]')
                    : null,
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Triple,
                context: r'Triple',
              ),
            };
          }
        '''),
      );
    });

    test('tuple without minItems accepts any list', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context), isRequired: false),
          tupleElement(StringModel(context: context), isRequired: false),
        ],
        context: context,
        name: 'Loose',
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list => (
                list.isNotEmpty
                    ? list[0].decodeJsonInt(context: r'Loose[0]')
                    : null,
                list.length > 1
                    ? list[1].decodeJsonString(context: r'Loose[1]')
                    : null,
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Loose,
                context: r'Loose',
              ),
            };
          }
        '''),
      );
    });

    test('nullable element schema uses the nullable decoder', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context), isNullable: true),
        ],
        context: context,
        name: 'Pair',
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonInt(context: r'Pair[0]'),
                list[1].decodeJsonNullableString(context: r'Pair[1]'),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Pair,
                context: r'Pair',
              ),
            };
          }
        '''),
      );
    });

    test('items false rejects extra items', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        name: 'Closed',
        rejectsExtraItems: true,
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length == 2 => (
                list[0].decodeJsonInt(context: r'Closed[0]'),
                list[1].decodeJsonString(context: r'Closed[1]'),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Closed,
                context: r'Closed',
              ),
            };
          }
        '''),
      );
    });

    test('items false with optional positions bounds both ends', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context), isRequired: false),
        ],
        context: context,
        name: 'Closed',
        rejectsExtraItems: true,
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list
                  when list.isNotEmpty && list.length <= 2 => (
                list[0].decodeJsonInt(context: r'Closed[0]'),
                list.length > 1
                    ? list[1].decodeJsonString(context: r'Closed[1]')
                    : null,
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Closed,
                context: r'Closed',
              ),
            };
          }
        '''),
      );
    });

    test('rest decodes the remaining items', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(StringModel(context: context)),
        ],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonInt(context: r'Measurement[0]'),
                list[1].decodeJsonString(context: r'Measurement[1]'),
                rest: list
                    .skip(2)
                    .map((e) => e.decodeJsonNum(context: r'Measurement.rest'))
                    .toList(),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Measurement,
                context: r'Measurement',
              ),
            };
          }
        '''),
      );
    });

    test('nullable rest items use the nullable decoder', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
        isRestNullable: true,
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.isNotEmpty => (
                list[0].decodeJsonInt(context: r'Measurement[0]'),
                rest: list
                    .skip(1)
                    .map(
                      (e) =>
                          e.decodeJsonNullableNum(context: r'Measurement.rest'),
                    )
                    .toList(),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Measurement,
                context: r'Measurement',
              ),
            };
          }
        '''),
      );
    });

    test('rest is wrapped in IList with immutable collections', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
      );

      expect(
        emitMethod('fromJson', decode(model, useImmutableCollections: true)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.isNotEmpty => (
                list[0].decodeJsonInt(context: r'Measurement[0]'),
                rest: IList(
                  list
                      .skip(1)
                      .map((e) => e.decodeJsonNum(context: r'Measurement.rest')),
                ),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Measurement,
                context: r'Measurement',
              ),
            };
          }
        '''),
      );
    });

    test('positions decode classes, dates and lists', () {
      final model = tupleModel(
        [
          tupleElement(user()),
          tupleElement(DateTimeModel(context: context)),
          tupleElement(
            ListModel(
              content: StringModel(context: context),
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
          tupleElement(user(), isRequired: false),
        ],
        context: context,
        name: 'Entry',
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 3 => (
                User.fromJson(list[0]),
                list[1].decodeJsonDateTime(context: r'Entry[1]'),
                list[2].decodeJsonList<String>(context: r'Entry[2]'),
                list.length > 3 ? User.fromJson(list[3]) : null,
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Entry,
                context: r'Entry',
              ),
            };
          }
        '''),
      );
    });

    test('nullable tuple maps null to null', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'MaybeOne',
        isNullable: true,
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              null => null,
              final List<Object?> list when list.isNotEmpty => (
                list[0].decodeJsonInt(context: r'MaybeOne[0]'),
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: MaybeOne,
                context: r'MaybeOne',
              ),
            };
          }
        '''),
      );
    });

    test('nested inline tuple decodes in place', () {
      final model = tupleModel(
        [
          tupleElement(StringModel(context: context)),
          tupleElement(pair(name: null)),
        ],
        context: context,
        name: 'Outer',
      );

      expect(
        emitMethod('fromJson', decode(model)),
        format('''
          fromJson() {
            return switch (json) {
              final List<Object?> list when list.length >= 2 => (
                list[0].decodeJsonString(context: r'Outer[0]'),
                switch (list[1]) {
                  final List<Object?> list when list.length >= 2 => (
                    list[0].decodeJsonInt(context: r'Outer[1][0]'),
                    list[1].decodeJsonString(context: r'Outer[1][1]'),
                  ),
                  final invalid => throw InvalidTypeException(
                    value: invalid.toString(),
                    targetType: List<Object?>,
                    context: r'Outer[1]',
                  ),
                },
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Outer,
                context: r'Outer',
              ),
            };
          }
        '''),
      );
    });

    test(r'recursive tuple decodes through a local _$decode helper', () {
      final node = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Node',
      );
      node.elements = [
        tupleElement(IntegerModel(context: context)),
        tupleElement(node, isRequired: false),
      ];

      final built = decode(node);
      expect(built.inlineFunctions, hasLength(1));
      expect(built.inlineFunctions.single.name, r'_$decodeNode');
      expect(
        emitMethod('fromJson', built),
        format(r'''
          fromJson() {
            late final Node Function(Object?) _$decodeNode;
            _$decodeNode = (Object? v) => switch (v) {
              final List<Object?> list when list.isNotEmpty => (
                list[0].decodeJsonInt(context: r'Node[0]'),
                list.length > 1 ? _$decodeNode(list[1]) : null,
              ),
              final invalid => throw InvalidTypeException(
                value: invalid.toString(),
                targetType: Node,
                context: r'Node',
              ),
            };
            return _$decodeNode(json);
          }
        '''),
      );
    });

    test('list of inline tuples maps each element', () {
      final list = ListModel(
        content: pair(name: null),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        emitMethod('fromJson', decode(list)),
        format('''
          fromJson() {
            return json
                .decodeJsonList<Object?>()
                .map(
                  (e) => switch (e) {
                    final List<Object?> list when list.length >= 2 => (
                      list[0].decodeJsonInt(),
                      list[1].decodeJsonString(),
                    ),
                    final invalid => throw InvalidTypeException(
                      value: invalid.toString(),
                      targetType: List<Object?>,
                    ),
                  },
                )
                .toList();
          }
        '''),
      );
    });
  });

  group('encode', () {
    test('required positions become a list literal', () {
      expect(
        emitMethod('toJson', encode(pair())),
        format(r'''
          toJson() {
            return [value.$1, value.$2];
          }
        '''),
      );
    });

    test('positions encode classes and dates', () {
      final model = tupleModel(
        [tupleElement(user()), tupleElement(DateTimeModel(context: context))],
        context: context,
        name: 'Entry',
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return [value.$1.toJson(), value.$2.toTimeZonedIso8601String()];
          }
        '''),
      );
    });

    test('nullable element keeps its null in a required position', () {
      final model = tupleModel(
        [
          tupleElement(user(), isNullable: true),
          tupleElement(IntegerModel(context: context)),
        ],
        context: context,
        name: 'Pair',
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return [value.$1?.toJson(), value.$2];
          }
        '''),
      );
    });

    test('rest is spread after the prefix', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Measurement',
        rest: user(),
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return [value.$1, ...value.rest.map((e) => e.toJson())];
          }
        '''),
      );
    });

    test('rest of primitives is spread as is', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context))],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return [value.$1, ...value.rest];
          }
        '''),
      );
    });

    test('optional positions go through encodeJsonTuple', () {
      final model = tupleModel(
        [
          tupleElement(IntegerModel(context: context)),
          tupleElement(user(), isRequired: false),
          tupleElement(
            StringModel(context: context),
            isRequired: false,
            isNullable: true,
          ),
        ],
        context: context,
        name: 'Triple',
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return encodeJsonTuple(
              [value.$1, value.$2?.toJson(), value.$3],
              minItems: 1,
              nullablePositions: const {2},
              context: r'Triple',
            );
          }
        '''),
      );
    });

    test('optional positions with rest pass the rest along', () {
      final model = tupleModel(
        [tupleElement(IntegerModel(context: context), isRequired: false)],
        context: context,
        name: 'Measurement',
        rest: NumberModel(context: context),
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return encodeJsonTuple(
              [value.$1],
              minItems: 0,
              rest: value.rest,
              context: r'Measurement',
            );
          }
        '''),
      );
    });

    test('nested inline tuple encodes in place', () {
      final model = tupleModel(
        [
          tupleElement(StringModel(context: context)),
          tupleElement(pair(name: null)),
        ],
        context: context,
        name: 'Outer',
      );

      expect(
        emitMethod('toJson', encode(model)),
        format(r'''
          toJson() {
            return [value.$1, [value.$2.$1, value.$2.$2]];
          }
        '''),
      );
    });

    test('list of inline tuples maps each element', () {
      final list = ListModel(
        content: pair(name: null),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        emitMethod('toJson', encode(list)),
        format(r'''
          toJson() {
            return value.map((e) => [e.$1, e.$2]).toList();
          }
        '''),
      );
    });
  });

  group('non-JSON encodings', () {
    test('simple encoding reports tuples as unsupported', () {
      expect(simpleEncodingThrowReason(pair()), isNotNull);
      expect(simpleEncodingThrowReason(pair(name: null)), isNotNull);
    });
  });
}
