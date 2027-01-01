import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/to_json_value_expression_generator.dart';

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

  TupleElement optional(Model model, {bool isNullable = false}) =>
      TupleElement(model: model, isNullable: isNullable, isRequired: false);

  TupleModel tuple(
    String? name,
    List<TupleElement> elements, {
    Model? rest,
    bool isRestNullable = false,
  }) => TupleModel(
    name: name,
    elements: elements,
    rest: rest,
    isRestNullable: isRestNullable,
    rejectsExtraItems: false,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ListModel list(Model content) => ListModel(
    name: null,
    content: content,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  ClassModel pet({bool isNullable = false}) => ClassModel(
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
    isNullable: isNullable,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AliasModel alias(Model model, {bool isNullable = false}) => AliasModel(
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

  AliasModel nullableAlias(Model model) => alias(model, isNullable: true);

  EnumModel<String> nullableColor() => EnumModel<String>(
    name: 'Color',
    values: {const EnumEntry(value: 'red', nameOverride: null)},
    context: context,
    isDeprecated: false,
    isNullable: true,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    fallbackValue: null,
    isReadOnly: false,
    isWriteOnly: false,
  );

  Property property(Model model, {bool isNullable = false}) => Property(
    name: 'pair',
    model: model,
    isRequired: true,
    isNullable: isNullable,
    isDeprecated: false,
    examples: const [],
    defaultValue: null,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
    description: null,
  );

  BuiltExpression encode(Model model, {bool useImmutableCollections = false}) =>
      buildToJsonPropertyExpression(
        refer('pair'),
        property(model),
        nameManager: nameManager,
        package: 'api',
        useImmutableCollections: useImmutableCollections,
      );

  void expectEncoder(BuiltExpression built, String expected) {
    final method = Method(
      (b) => b
        ..name = 'encode'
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

  group('positions', () {
    test('encodes each position with the encoder for its type', () {
      expectEncoder(
        encode(
          tupleFixture(context, [
            ...textModels(context),
            BinaryModel(context: context),
          ]),
        ),
        '''
        encode() {
          return switch (pair) {
            (
              final e0, final e1, final e2, final e3, final e4,
              final e5, final e6, final e7, final e8, final e9,
              final e10, final e11, final e12, final e13, final e14,
            ) => [
              e0,
              e1,
              e2,
              e3,
              e4,
              e5.toString(),
              e6.toJson(),
              e7.toPlainString(),
              e8.toTimeZonedIso8601String(),
              e9.toJson(),
              e10.toJson(),
              e11.toBytes().encodeToBase64String(),
              encodeAnyToJson(e12),
              e13.toTimeZonedIso8601String(),
              e14.toBytes().decodeToString(),
            ],
          };
        }
      ''',
      );
    });

    test('encodes each required position with its own encoder', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        required(pet()),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [e0, e1.toJson()],
          };
        }
      ''');
    });

    test('keeps null for a required position with a nullable schema', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        required(pet(), isNullable: true),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [e0, e1?.toJson()],
          };
        }
      ''');
    });

    test('leaves off a missing last position that is sent as is', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [e0, ?e1],
          };
        }
      ''');
    });

    test('leaves off a missing last position that needs encoding', () {
      final model = tuple('Pair', [
        required(IntegerModel(context: context)),
        optional(pet()),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [e0, if (e1 != null) e1.toJson()],
          };
        }
      ''');
    });

    test('sends null for a missing position when a later one is present', () {
      final model = tuple('Triple', [
        optional(pet()),
        optional(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1, final e2) => [
              if (e0 != null || e1 != null || e2 != null) e0?.toJson(),
              if (e1 != null || e2 != null) e1,
              ?e2,
            ],
          };
        }
      ''');
    });

    test('leaves off a missing last position with a nullable schema', () {
      final model = tuple('Pair', [
        optional(IntegerModel(context: context)),
        optional(StringModel(context: context), isNullable: true),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [if (e0 != null || e1 != null) e0, ?e1],
          };
        }
      ''');
    });

    test('encodes a last position with a nullable alias', () {
      final model = tuple('Single', [
        optional(nullableAlias(DateTimeModel(context: context))),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [if (e0 != null) e0.toTimeZonedIso8601String()],
          };
        }
      ''');
    });

    test(
      'encodes a last position with a nullable alias after a required one',
      () {
        final model = tuple('Pair', [
          required(IntegerModel(context: context)),
          optional(nullableAlias(DateTimeModel(context: context))),
        ]);

        expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [
              e0,
              if (e1 != null) e1.toTimeZonedIso8601String(),
            ],
          };
        }
      ''');
      },
    );

    test('encodes a last position with a nullable class', () {
      final model = tuple('Single', [optional(pet(isNullable: true))]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [if (e0 != null) e0.toJson()],
          };
        }
      ''');
    });

    test('encodes a last position with a nullable enum', () {
      final model = tuple('Single', [optional(nullableColor())]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [if (e0 != null) e0.toJson()],
          };
        }
      ''');
    });

    test('encodes a last position with a nullable alias of a list', () {
      final model = tuple('Single', [
        optional(nullableAlias(list(DateTimeModel(context: context)))),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [
              if (e0 != null)
                e0.map((e) => e.toTimeZonedIso8601String()).toList(),
            ],
          };
        }
      ''');
    });

    test('encodes a last position with a nullable alias of a tuple', () {
      final model = tuple('Outer', [
        optional(
          nullableAlias(
            tuple('Inner', [required(IntegerModel(context: context))]),
          ),
        ),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [
              if (e0 != null)
                switch (e0) {
                  (final e0,) => [e0],
                },
            ],
          };
        }
      ''');
    });

    test('sends null for a missing nullable alias when a later position is '
        'present', () {
      final model = tuple('Pair', [
        optional(nullableAlias(DateTimeModel(context: context))),
        optional(IntegerModel(context: context)),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [
              if (e0 != null || e1 != null) e0?.toTimeZonedIso8601String(),
              ?e1,
            ],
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

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, _, final e2) => [
              e0,
              throw EncodingException(
                'Cannot encode NeverModel - this type does not permit any value.',
              ),
              e2,
            ],
          };
        }
      ''');
    });

    test(
      'does not bind a required position with an alias to a false schema',
      () {
        final model = tuple('Pair', [
          required(alias(NeverModel(context: context, isNullable: false))),
          required(StringModel(context: context)),
        ]);

        expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (_, final e1) => [
              throw EncodingException(
                'Cannot encode NeverModel - this type does not permit any value.',
              ),
              e1,
            ],
          };
        }
      ''');
      },
    );

    test('binds a required position with a nullable alias to a false '
        'schema', () {
      final model = tuple('Single', [
        required(
          nullableAlias(NeverModel(context: context, isNullable: false)),
        ),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0,) => [
              e0 == null
                  ? null
                  : throw EncodingException(
                      'Cannot encode NeverModel - this type does not permit any value.',
                    ),
            ],
          };
        }
      ''');
    });

    test('binds an optional position with a false schema', () {
      final model = tuple('Pair', [
        required(StringModel(context: context)),
        optional(NeverModel(context: context, isNullable: false)),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [
              e0,
              if (e1 != null)
                throw EncodingException(
                  'Cannot encode NeverModel - this type does not permit any value.',
                ),
            ],
          };
        }
      ''');
    });

    test('encodes a tuple inside a tuple in place', () {
      final model = tuple('Outer', [
        required(tuple('Inner', [required(IntegerModel(context: context))])),
        required(StringModel(context: context)),
      ]);

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1) => [
              switch (e0) {
                (final e0,) => [e0],
              },
              e1,
            ],
          };
        }
      ''');
    });
  });

  group('rest', () {
    test('spreads items that are sent as is', () {
      final model = tuple('Row', [
        required(IntegerModel(context: context)),
      ], rest: NumberModel(context: context));

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, rest: final rest) => [e0, ...rest],
          };
        }
      ''');
    });

    test('encodes every item that needs encoding', () {
      final model = tuple(
        'Row',
        [required(IntegerModel(context: context))],
        rest: DateTimeModel(context: context),
        isRestNullable: true,
      );

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, rest: final rest) => [
              e0,
              for (final e in rest) e?.toTimeZonedIso8601String(),
            ],
          };
        }
      ''');
    });

    test('does not bind rest items with a false schema', () {
      final model = tuple('Single', [
        required(StringModel(context: context)),
      ], rest: alias(NeverModel(context: context, isNullable: false)));

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, rest: final rest) => [
              e0,
              for (final _ in rest)
                throw EncodingException(
                  'Cannot encode NeverModel - this type does not permit any value.',
                ),
            ],
          };
        }
      ''');
    });

    test('sends null for a missing position when rest items follow', () {
      final model = tuple('Row', [
        required(IntegerModel(context: context)),
        optional(StringModel(context: context)),
      ], rest: NumberModel(context: context));

      expectEncoder(encode(model), '''
        encode() {
          return switch (pair) {
            (final e0, final e1, rest: final rest) => [
              e0,
              if (e1 != null || rest.isNotEmpty) e1,
              ...rest,
            ],
          };
        }
      ''');
    });

    test('unlocks list positions but not the rest with '
        'useImmutableCollections', () {
      final model = tuple('Row', [
        required(list(StringModel(context: context))),
      ], rest: NumberModel(context: context));

      expectEncoder(encode(model, useImmutableCollections: true), '''
        encode() {
          return switch (pair) {
            (final e0, rest: final rest) => [e0.unlock, ...rest],
          };
        }
      ''');
    });
  });

  group('usage', () {
    test('returns null for a null value when the property is nullable', () {
      final model = tuple('Single', [required(IntegerModel(context: context))]);

      expectEncoder(
        buildToJsonPropertyExpression(
          refer('pair'),
          property(model, isNullable: true),
          nameManager: nameManager,
          package: 'api',
        ),
        '''
        encode() {
          return switch (pair) {
            null => null,
            (final e0,) => [e0],
          };
        }
      ''',
      );
    });

    test('asserts a non-null receiver when the caller forces it', () {
      final model = tuple('Single', [required(IntegerModel(context: context))]);

      expectEncoder(
        buildToJsonPropertyExpression(
          refer('pair'),
          property(model, isNullable: true),
          nameManager: nameManager,
          package: 'api',
          forceNonNullReceiver: true,
        ),
        '''
        encode() {
          return switch (pair!) {
            (final e0,) => [e0],
          };
        }
      ''',
      );
    });

    test('encodes every tuple in a list', () {
      final model = list(
        tuple('Single', [required(IntegerModel(context: context))]),
      );

      expectEncoder(encode(model), '''
        encode() {
          return pair
              .map(
                (e) => switch (e) {
                  (final e0,) => [e0],
                },
              )
              .toList();
        }
      ''');
    });
  });

  group('recursion', () {
    test('encodes a tuple that contains a list of itself through a local '
        'helper', () {
      final node = tuple('Node', const []);
      node.elements = [
        required(IntegerModel(context: context)),
        optional(list(node)),
      ];

      expectEncoder(encode(node), r'''
        encode() {
          late final Object? Function(Object?) _$encodeNode;
          _$encodeNode = (Object? raw) {
            if (raw is! Node) {
              throw EncodingException(
                r'Cannot encode value as Node; got: ' '${raw.runtimeType}',
              );
            }
            final v = raw;
            return switch (v) {
              (final e0, final e1) => [
                e0,
                if (e1 != null) e1.map((e) => _$encodeNode(e)).toList(),
              ],
            };
          };
          return _$encodeNode(pair);
        }
      ''');
    });

    test('rejects null in the helper of a nullable tuple that contains '
        'itself', () {
      final node = tuple('Node', const [])..isNullable = true;
      node.elements = [
        required(IntegerModel(context: context)),
        required(node),
      ];

      expectEncoder(encode(node), r'''
        encode() {
          late final Object? Function(Object?) _$encodeNode;
          _$encodeNode = (Object? raw) {
            if (raw is! Node || raw == null) {
              throw EncodingException(
                r'Cannot encode value as Node; got: ' '${raw.runtimeType}',
              );
            }
            final v = raw;
            return switch (v) {
              (final e0, final e1) => [
                e0,
                e1 == null ? null : _$encodeNode(e1),
              ],
            };
          };
          return pair == null ? null : _$encodeNode(pair);
        }
      ''');
    });

    test('calls the local helper directly for a last position with a '
        'nullable alias of the tuple itself', () {
      final node = tuple('Node', const []);
      node.elements = [
        required(IntegerModel(context: context)),
        optional(nullableAlias(node)),
      ];

      expectEncoder(encode(node), r'''
        encode() {
          late final Object? Function(Object?) _$encodeNode;
          _$encodeNode = (Object? raw) {
            if (raw is! Node) {
              throw EncodingException(
                r'Cannot encode value as Node; got: ' '${raw.runtimeType}',
              );
            }
            final v = raw;
            return switch (v) {
              (final e0, final e1) => [e0, if (e1 != null) _$encodeNode(e1)],
            };
          };
          return _$encodeNode(pair);
        }
      ''');
    });

    test('uses a local helper for an unnamed tuple that contains itself', () {
      final node = tuple(null, const []);
      node.elements = [optional(node)];

      expectEncoder(encode(node), r'''
        encode() {
          late final Object? Function(Object?) _$encodeAnonymousModel;
          _$encodeAnonymousModel = (Object? raw) {
            if (raw is! AnonymousModel) {
              throw EncodingException(
                r'Cannot encode value as AnonymousModel; got: '
                '${raw.runtimeType}',
              );
            }
            final v = raw;
            return switch (v) {
              (final e0,) => [if (e0 != null) _$encodeAnonymousModel(e0)],
            };
          };
          return _$encodeAnonymousModel(pair);
        }
      ''');
    });
  });
}
