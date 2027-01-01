import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/from_json_value_expression_generator.dart';

import 'tuple_test_fixtures.dart';

void main() {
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

  TupleElement required(Model model, {bool isNullable = false}) =>
      TupleElement(model: model, isNullable: isNullable, isRequired: true);

  TupleElement optional(Model model) =>
      TupleElement(model: model, isNullable: false, isRequired: false);

  TupleModel tuple(
    String? name,
    List<TupleElement> elements, {
    Model? rest,
    bool isRestNullable = false,
    bool rejectsExtraItems = false,
    bool isNullable = false,
  }) => TupleModel(
    name: name,
    elements: elements,
    rest: rest,
    isRestNullable: isRestNullable,
    rejectsExtraItems: rejectsExtraItems,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: isNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ListModel list(
    Model content, {
    String? name,
    bool isContentNullable = false,
  }) => ListModel(
    name: name,
    content: content,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isContentNullable: isContentNullable,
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

  AliasModel alias(Model model, {required bool isNullable}) => AliasModel(
    name: 'Alias',
    model: model,
    context: context,
    isNullable: isNullable,
    examples: const [],
    defaultValue: null,
    nameOverride: null,
    description: null,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  BuiltExpression decode(
    Model model, {
    String? contextClass,
    String? contextProperty,
    bool isNullable = false,
    bool useImmutableCollections = false,
    Expression? receiverOverride,
  }) => buildFromJsonValueExpression(
    'json',
    model: model,
    nameManager: nameManager,
    package: 'api',
    contextClass: contextClass,
    contextProperty: contextProperty,
    isNullable: isNullable,
    useImmutableCollections: useImmutableCollections,
    receiverOverride: receiverOverride,
  );

  void expectDecoder(BuiltExpression built, String expected) {
    final method = Method(
      (b) => b
        ..name = 'decode'
        ..body = Block.of([
          ...spliceInlineHelpers(built.inlineFunctions),
          built.unsafeRawBody.returned.statement,
        ]),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expected)),
    );
  }

  group('position types', () {
    test('decode with the decoder for the type', () {
      expectDecoder(
        decode(
          tupleFixture(context, [
            ...textModels(context),
            BinaryModel(context: context),
          ]),
        ),
        '''
          decode() {
            return switch (json) {
              [final e0, final e1, final e2, final e3, final e4, final e5, final e6, final e7, final e8, final e9, final e10, final e11, final e12, final e13, final e14, ...] => (
                e0.decodeJsonString(context: r'Pair[0]'),
                e1.decodeJsonInt(context: r'Pair[1]'),
                e2.decodeJsonDouble(context: r'Pair[2]'),
                e3.decodeJsonNum(context: r'Pair[3]'),
                e4.decodeJsonBool(context: r'Pair[4]'),
                e5.decodeJsonUri(context: r'Pair[5]'),
                e6.decodeJsonDate(context: r'Pair[6]'),
                e7.decodeJsonBigDecimal(context: r'Pair[7]'),
                e8.decodeJsonDateTime(context: r'Pair[8]'),
                Color.fromJson(e9),
                Level.fromJson(e10),
                TonikFileBytes(e11.decodeJsonBase64(context: r'Pair[11]')),
                e12,
                e13.decodeJsonDateTime(context: r'Pair[13]'),
                TonikFileBytes(e14.decodeJsonBinary(context: r'Pair[14]')),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Pair',
              ),
            };
          }
        ''',
      );
    });

    test('decode with the nullable decoder for the type when optional', () {
      expectDecoder(
        decode(
          tupleFixture(context, [
            ...textModels(context),
            BinaryModel(context: context),
          ], requiredCount: 0),
        ),
        '''
          decode() {
            return switch (json) {
              final List<Object?> list => (
                list.elementAtOrNull(0).decodeJsonNullableString(context: r'Pair[0]'),
                list.elementAtOrNull(1).decodeJsonNullableInt(context: r'Pair[1]'),
                list.elementAtOrNull(2).decodeJsonNullableDouble(context: r'Pair[2]'),
                list.elementAtOrNull(3).decodeJsonNullableNum(context: r'Pair[3]'),
                list.elementAtOrNull(4).decodeJsonNullableBool(context: r'Pair[4]'),
                list.elementAtOrNull(5).decodeJsonNullableUri(context: r'Pair[5]'),
                list.elementAtOrNull(6).decodeJsonNullableDate(context: r'Pair[6]'),
                list.elementAtOrNull(7).decodeJsonNullableBigDecimal(context: r'Pair[7]'),
                list.elementAtOrNull(8).decodeJsonNullableDateTime(context: r'Pair[8]'),
                list.elementAtOrNull(9) == null ? null : Color.fromJson(list.elementAtOrNull(9)),
                list.elementAtOrNull(10) == null ? null : Level.fromJson(list.elementAtOrNull(10)),
                list.elementAtOrNull(11) == null ? null : TonikFileBytes(list.elementAtOrNull(11).decodeJsonBase64(context: r'Pair[11]')),
                list.elementAtOrNull(12),
                list.elementAtOrNull(13).decodeJsonNullableDateTime(context: r'Pair[13]'),
                list.elementAtOrNull(14) == null ? null : TonikFileBytes(list.elementAtOrNull(14).decodeJsonBinary(context: r'Pair[14]')),
              ),
              _ => throw InvalidTypeException(
                value: json.toString(),
                targetType: Pair,
                context: r'Pair',
              ),
            };
          }
        ''',
      );
    });
  });

  group('item count', () {
    test('ignores items after the last position', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        required(StringModel(context: context)),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, final e1, ...] => (
              e0.decodeJsonInt(context: r'Pair[0]'),
              e1.decodeJsonString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
    });

    test('matches the exact length when extra items are rejected', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        required(StringModel(context: context)),
      ], rejectsExtraItems: true);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, final e1] => (
              e0.decodeJsonInt(context: r'Pair[0]'),
              e1.decodeJsonString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
    });

    test('decodes a missing optional position to null', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...] && final List<Object?> list => (
              e0.decodeJsonInt(context: r'Pair[0]'),
              list.elementAtOrNull(1).decodeJsonNullableString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
    });

    test('limits the length when optional positions are followed by rejected '
        'extra items', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ], rejectsExtraItems: true);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...] && final List<Object?> list when list.length <= 2 => (
              e0.decodeJsonInt(context: r'Pair[0]'),
              list.elementAtOrNull(1).decodeJsonNullableString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
    });

    test('accepts any list when every position is optional', () {
      final model = tuple('Single', [optional(IntegerModel(context: context))]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            final List<Object?> list => (
              list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Single[0]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Single,
              context: r'Single',
            ),
          };
        }
      ''');
    });
  });

  group('rest', () {
    test('decodes items after required positions like a list', () {
      final model = tuple(
        'Row',
        [required(IntegerModel(context: context))],
        rest: DateTimeModel(context: context),
        isRestNullable: true,
      );

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...final rest] => (
              e0.decodeJsonInt(context: r'Row[0]'),
              rest: rest
                  .decodeJsonList<Object?>(context: r'Row')
                  .map((e) => e?.decodeJsonDateTime(context: r'Row'))
                  .toList(),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Row,
              context: r'Row',
            ),
          };
        }
      ''');
    });

    test('skips all positions when some are optional', () {
      final model = tuple('Row', [
        required(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ], rest: NumberModel(context: context));

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...] && final List<Object?> list => (
              e0.decodeJsonInt(context: r'Row[0]'),
              list.elementAtOrNull(1).decodeJsonNullableString(context: r'Row[1]'),
              rest: list.skip(2).toList().decodeJsonList<num>(context: r'Row'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Row,
              context: r'Row',
            ),
          };
        }
      ''');
    });

    test('wraps list positions and the rest in IList with '
        'useImmutableCollections', () {
      final model = tuple('Row', [
        required(list(StringModel(context: context))),
      ], rest: NumberModel(context: context));

      expectDecoder(decode(model, useImmutableCollections: true), '''
        decode() {
          return switch (json) {
            [final e0, ...final rest] => (
              IList(e0.decodeJsonList<String>(context: r'Row[0]')),
              rest: IList(rest.decodeJsonList<num>(context: r'Row')),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Row,
              context: r'Row',
            ),
          };
        }
      ''');
    });
  });

  group('positions', () {
    test('null-checks class positions that are nullable or optional', () {
      final petModel = pet();
      final model = tuple('Pets', [
        required(petModel),
        required(petModel, isNullable: true),
        optional(petModel),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, final e1, ...] && final List<Object?> list => (
              Pet.fromJson(e0),
              e1 == null ? null : Pet.fromJson(e1),
              list.elementAtOrNull(2) == null
                  ? null
                  : Pet.fromJson(list.elementAtOrNull(2)),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pets,
              context: r'Pets',
            ),
          };
        }
      ''');
    });

    test('does not bind a required position with a false schema', () {
      final model = tuple('Triple', [
        required(StringModel(context: context)),
        required(NeverModel(context: context, isNullable: false)),
        required(IntegerModel(context: context)),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, _, final e2, ...] => (
              e0.decodeJsonString(context: r'Triple[0]'),
              throw JsonDecodingException(
                'Cannot decode NeverModel - this type does not permit any value.',
              ),
              e2.decodeJsonInt(context: r'Triple[2]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Triple,
              context: r'Triple',
            ),
          };
        }
      ''');
    });

    test(
      'does not bind a required position with an alias to a false schema',
      () {
        final model = tuple('Pair', [
          required(
            alias(
              NeverModel(context: context, isNullable: false),
              isNullable: false,
            ),
          ),
          required(StringModel(context: context)),
        ]);

        expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [_, final e1, ...] => (
              throw JsonDecodingException(
                'Cannot decode NeverModel - this type does not permit any value.',
              ),
              e1.decodeJsonString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
      },
    );

    test('binds a required position with a nullable alias to a false '
        'schema', () {
      final model = tuple('Single', [
        required(
          alias(
            NeverModel(context: context, isNullable: false),
            isNullable: true,
          ),
        ),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...] => (
              e0 == null
                  ? null
                  : throw JsonDecodingException(
                      'Cannot decode NeverModel - this type does not permit any value.',
                    ),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Single,
              context: r'Single',
            ),
          };
        }
      ''');
    });

    test('does not bind a false position before optional positions', () {
      final model = tuple('Pair', [
        required(NeverModel(context: context, isNullable: false)),
        optional(StringModel(context: context)),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [_, ...] && final List<Object?> list => (
              throw JsonDecodingException(
                'Cannot decode NeverModel - this type does not permit any value.',
              ),
              list.elementAtOrNull(1).decodeJsonNullableString(context: r'Pair[1]'),
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Pair,
              context: r'Pair',
            ),
          };
        }
      ''');
    });

    test('decodes a tuple inside a tuple in place', () {
      final model = tuple('Outer', [
        required(tuple('Inner', [required(IntegerModel(context: context))])),
      ]);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            [final e0, ...] => (
              switch (e0) {
                [final e0, ...] => (
                  e0.decodeJsonInt(context: r'Outer[0][0]'),
                ),
                _ => throw InvalidTypeException(
                  value: e0.toString(),
                  targetType: Inner,
                  context: r'Outer[0]',
                ),
              },
            ),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Outer,
              context: r'Outer',
            ),
          };
        }
      ''');
    });
  });

  group('usage', () {
    test('returns null for a null value when the tuple is nullable', () {
      final model = tuple('Single', [
        required(IntegerModel(context: context)),
      ], isNullable: true);

      expectDecoder(decode(model), '''
        decode() {
          return switch (json) {
            null => null,
            [final e0, ...] => (e0.decodeJsonInt(context: r'Single[0]'),),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Single,
              context: r'Single',
            ),
          };
        }
      ''');
    });

    test('reports the property location instead of the typedef name', () {
      final model = tuple('Single', [required(IntegerModel(context: context))]);

      expectDecoder(
        decode(model, contextClass: 'Pet', contextProperty: 'position'),
        '''
        decode() {
          return switch (json) {
            [final e0, ...] => (e0.decodeJsonInt(context: r'Pet.position[0]'),),
            _ => throw InvalidTypeException(
              value: json.toString(),
              targetType: Single,
              context: r'Pet.position',
            ),
          };
        }
      ''',
      );
    });

    test('decodes every item of a list of nullable tuples', () {
      final model = list(
        tuple('Single', [required(IntegerModel(context: context))]),
        isContentNullable: true,
      );

      expectDecoder(decode(model), '''
        decode() {
          return json
              .decodeJsonList<Object?>()
              .map(
                (e) => switch (e) {
                  null => null,
                  [final e0, ...] => (e0.decodeJsonInt(context: r'Single[0]'),),
                  _ => throw InvalidTypeException(
                    value: e.toString(),
                    targetType: Single,
                    context: r'Single',
                  ),
                },
              )
              .toList();
        }
      ''');
    });

    test('decodes a const default literal without a null case', () {
      final model = tuple('Single', [
        required(IntegerModel(context: context)),
      ], isNullable: true);

      expectDecoder(
        decode(model, receiverOverride: literalConstList(<Object?>[1])),
        '''
        decode() {
          return switch (const [1]) {
            [final e0, ...] => (e0.decodeJsonInt(context: r'Single[0]'),),
            _ => throw InvalidTypeException(
              value: const [1].toString(),
              targetType: Single,
              context: r'Single',
            ),
          };
        }
      ''',
      );
    });
  });

  test('omits the fallback for a const default that always matches', () {
    final model = tuple('Single', [optional(IntegerModel(context: context))]);

    expectDecoder(
      decode(model, receiverOverride: literalConstList(<Object?>[1])),
      '''
      decode() {
        return switch (const [1]) {
          final List<Object?> list => (
            list.elementAtOrNull(0).decodeJsonNullableInt(context: r'Single[0]'),
          ),
        };
      }
    ''',
    );
  });

  group('recursion', () {
    test('decodes a tuple that contains itself through a local helper', () {
      final node = tuple('Node', const []);
      node.elements = [
        required(IntegerModel(context: context)),
        optional(node),
      ];

      expectDecoder(
        decode(node, contextClass: 'Tree', contextProperty: 'root'),
        r'''
        decode() {
          late final Node Function(Object?) _$decodeNode;
          _$decodeNode = (Object? v) => switch (v) {
            [final e0, ...] && final List<Object?> list => (
              e0.decodeJsonInt(context: r'Node[0]'),
              list.elementAtOrNull(1) == null
                  ? null
                  : _$decodeNode(list.elementAtOrNull(1)),
            ),
            _ => throw InvalidTypeException(
              value: v.toString(),
              targetType: Node,
              context: r"Node (at 'Tree.root')",
            ),
          };
          return _$decodeNode(json);
        }
      ''',
      );
    });

    test('uses a local helper for an unnamed tuple that contains itself', () {
      final node = tuple(null, const []);
      node.elements = [required(list(node))];

      expectDecoder(decode(node), r'''
        decode() {
          late final AnonymousModel Function(Object?) _$decodeAnonymousModel;
          _$decodeAnonymousModel = (Object? v) => switch (v) {
            [final e0, ...] => (
              e0
                  .decodeJsonList<Object?>(context: r'AnonymousModel[0]')
                  .map((e) => _$decodeAnonymousModel(e))
                  .toList(),
            ),
            _ => throw InvalidTypeException(
              value: v.toString(),
              targetType: AnonymousModel,
              context: r'AnonymousModel',
            ),
          };
          return _$decodeAnonymousModel(json);
        }
      ''');
    });
  });
}
