import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  late Context context;
  late StableModelSorter sorter;

  setUp(() {
    context = Context.initial();
    sorter = StableModelSorter();
  });

  test('oneOf stable key includes all aliases in a deterministic order', () {
    final model = OneOfModel(
      name: 'Shape',
      models: [
        (discriminatorValue: 'square', model: IntegerModel(context: context)),
      ],
      discriminator: 'kind',
      discriminatorAliases: {'crate': 'square', 'box': 'square'},
      context: context,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    expect(
      sorter.stableKeyOf(model),
      'OneOfModel{kind,square:IntegerModel,'
      'aliases:{"box":"square","crate":"square"}}',
    );
  });

  test('anyOf stable key includes aliases', () {
    final model = AnyOfModel(
      name: 'Shape',
      models: [
        (discriminatorValue: 'square', model: IntegerModel(context: context)),
      ],
      discriminator: 'kind',
      discriminatorAliases: {'box': 'square'},
      context: context,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    expect(
      sorter.stableKeyOf(model),
      'AnyOfModel{kind,square:IntegerModel,aliases:{"box":"square"}}',
    );
  });

  group('stableKeyOf cycle detection', () {
    test(
      'does not stack overflow for direct circular ClassModel reference',
      () {
        final modelA = ClassModel(
          name: 'A',
          properties: [],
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
        final modelB = ClassModel(
          name: 'B',
          properties: [],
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
        // A → B → A
        modelA.properties = [
          Property(
            name: 'b',
            model: modelB,
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ];
        modelB.properties = [
          Property(
            name: 'a',
            model: modelA,
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ];

        expect(() => sorter.stableKeyOf(modelA), returnsNormally);
        expect(sorter.stableKeyOf(modelA), contains('<cycle>'));
      },
    );

    test('does not stack overflow for self-referential ClassModel', () {
      final modelA = ClassModel(
        name: 'A',
        properties: [],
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
      // A → A
      modelA.properties = [
        Property(
          name: 'self',
          model: modelA,
          isRequired: false,
          isNullable: true,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];

      expect(() => sorter.stableKeyOf(modelA), returnsNormally);
      expect(sorter.stableKeyOf(modelA), contains('<cycle>'));
    });

    test('does not stack overflow for transitive cycle A → B → C → A', () {
      final modelA = ClassModel(
        name: 'A',
        properties: [],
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
      final modelB = ClassModel(
        name: 'B',
        properties: [],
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
      final modelC = ClassModel(
        name: 'C',
        properties: [],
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
      modelA.properties = [
        Property(
          name: 'b',
          model: modelB,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];
      modelB.properties = [
        Property(
          name: 'c',
          model: modelC,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];
      modelC.properties = [
        Property(
          name: 'a',
          model: modelA,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];

      expect(() => sorter.stableKeyOf(modelA), returnsNormally);
      expect(sorter.stableKeyOf(modelA), contains('<cycle>'));
    });

    test('cycle keys are deterministic (same result on repeated calls)', () {
      final modelA = ClassModel(
        name: 'A',
        properties: [],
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
      final modelB = ClassModel(
        name: 'B',
        properties: [],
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
      modelA.properties = [
        Property(
          name: 'b',
          model: modelB,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];
      modelB.properties = [
        Property(
          name: 'a',
          model: modelA,
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ];

      expect(sorter.stableKeyOf(modelA), sorter.stableKeyOf(modelA));
      expect(sorter.stableKeyOf(modelB), sorter.stableKeyOf(modelB));
    });
  });

  group('stableKeyOf', () {
    test('generates same key for primitive models regardless of context', () {
      final model1 = StringModel(context: context.push('path1'));
      final model2 = StringModel(context: context.push('path2'));

      expect(sorter.stableKeyOf(model1), sorter.stableKeyOf(model2));
      expect(sorter.stableKeyOf(model1), 'StringModel');
    });

    test('generates different keys for different primitive types', () {
      final stringModel = StringModel(context: context);
      final intModel = IntegerModel(context: context);
      final boolModel = BooleanModel(context: context);

      expect(sorter.stableKeyOf(stringModel), 'StringModel');
      expect(sorter.stableKeyOf(intModel), 'IntegerModel');
      expect(sorter.stableKeyOf(boolModel), 'BooleanModel');
    });

    test('generates stable key for AllOfModel with ordered children', () {
      final sharedContext = context.push('Test').push('allOf');

      final model1 = AllOfModel(
        models: [
          StringModel(context: sharedContext),
          IntegerModel(context: sharedContext),
          BooleanModel(context: sharedContext),
        ],
        context: sharedContext,
        isDeprecated: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model2 = AllOfModel(
        models: [
          BooleanModel(context: sharedContext),
          StringModel(context: sharedContext),
          IntegerModel(context: sharedContext),
        ],
        context: sharedContext,
        isDeprecated: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final key1 = sorter.stableKeyOf(model1);
      final key2 = sorter.stableKeyOf(model2);

      expect(key1, isNot(key2));
      expect(key1, contains('BooleanModel'));
      expect(key1, contains('IntegerModel'));
      expect(key1, contains('StringModel'));
    });

    test(
      'generates different keys for AllOfModels with different children',
      () {
        final sharedContext = context.push('Test').push('allOf');

        final model1 = AllOfModel(
          models: [StringModel(context: sharedContext)],
          context: sharedContext,
          isDeprecated: false,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final model2 = AllOfModel(
          models: [IntegerModel(context: sharedContext)],
          context: sharedContext,
          isDeprecated: false,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(sorter.stableKeyOf(model1), isNot(sorter.stableKeyOf(model2)));
      },
    );

    test('generates stable key for OneOfModel with discriminator', () {
      final sharedContext = context.push('Test').push('oneOf');

      final model1 = OneOfModel(
        isDeprecated: false,
        models: [
          (
            discriminatorValue: 'zebra',
            model: StringModel(context: sharedContext),
          ),
          (
            discriminatorValue: 'apple',
            model: IntegerModel(context: sharedContext),
          ),
        ],
        discriminator: 'type',
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model2 = OneOfModel(
        isDeprecated: false,
        models: [
          (
            discriminatorValue: 'apple',
            model: IntegerModel(context: sharedContext),
          ),
          (
            discriminatorValue: 'zebra',
            model: StringModel(context: sharedContext),
          ),
        ],
        discriminator: 'type',
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      expect(sorter.stableKeyOf(model1), isNot(sorter.stableKeyOf(model2)));
    });

    test('generates stable key for AnyOfModel', () {
      final sharedContext = context.push('Test').push('anyOf');

      final model1 = AnyOfModel(
        isDeprecated: false,
        models: [
          (
            discriminatorValue: null,
            model: StringModel(context: sharedContext),
          ),
          (
            discriminatorValue: null,
            model: IntegerModel(context: sharedContext),
          ),
        ],
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final model2 = AnyOfModel(
        isDeprecated: false,
        models: [
          (
            discriminatorValue: null,
            model: IntegerModel(context: sharedContext),
          ),
          (
            discriminatorValue: null,
            model: StringModel(context: sharedContext),
          ),
        ],
        context: sharedContext,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      expect(sorter.stableKeyOf(model1), isNot(sorter.stableKeyOf(model2)));
    });

    test('generates stable key for ListModel', () {
      final model1 = ListModel(
        name: 'TestList',
        content: StringModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model2 = ListModel(
        name: 'TestList',
        content: StringModel(context: context.push('other')),
        context: context.push('different'),
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(sorter.stableKeyOf(model1), sorter.stableKeyOf(model2));
      expect(sorter.stableKeyOf(model1), 'ListModel{TestList,StringModel}');
    });

    test('generates stable key for TupleModel with positions in order and '
        'rest model', () {
      final model = TupleModel(
        name: 'Pair',
        elements: [
          TupleElement(
            model: IntegerModel(context: context),
            isNullable: false,
            isRequired: true,
          ),
          TupleElement(
            model: StringModel(context: context),
            isNullable: true,
            isRequired: false,
          ),
        ],
        rest: NumberModel(context: context),
        isRestNullable: false,
        rejectsExtraItems: false,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        sorter.stableKeyOf(model),
        'TupleModel{Pair,[IntegerModel,StringModel],rest:NumberModel}',
      );
    });

    test('generates distinct stable keys for TupleModels with swapped '
        'positions', () {
      TupleModel tuple(Model first, Model second) => TupleModel(
        name: null,
        elements: [
          TupleElement(model: first, isNullable: false, isRequired: true),
          TupleElement(model: second, isNullable: false, isRequired: true),
        ],
        rest: null,
        isRestNullable: false,
        rejectsExtraItems: true,
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final intString = tuple(
        IntegerModel(context: context),
        StringModel(context: context),
      );
      final stringInt = tuple(
        StringModel(context: context),
        IntegerModel(context: context),
      );

      expect(
        sorter.stableKeyOf(intString),
        'TupleModel{null,[IntegerModel,StringModel],rest:null}',
      );
      expect(
        sorter.stableKeyOf(stringInt),
        'TupleModel{null,[StringModel,IntegerModel],rest:null}',
      );
    });

    test('generates stable key for self-referencing TupleModel without '
        'recursing forever', () {
      final node = TupleModel(
        name: 'Node',
        elements: const [],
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
      node.elements = [
        TupleElement(
          model: IntegerModel(context: context),
          isNullable: false,
          isRequired: true,
        ),
        TupleElement(model: node, isNullable: true, isRequired: false),
      ];

      expect(
        sorter.stableKeyOf(node),
        'TupleModel{Node,[IntegerModel,<cycle>],rest:null}',
      );
    });

    test('generates stable key for ClassModel with sorted properties', () {
      final model1 = ClassModel(
        isDeprecated: false,
        name: 'TestClass',
        properties: [
          Property(
            name: 'id',
            model: StringModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
          Property(
            name: 'count',
            model: IntegerModel(context: context),
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ],
        context: context,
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

      final key = sorter.stableKeyOf(model1);
      expect(key, contains('TestClass'));
      expect(key, contains('id:StringModel'));
      expect(key, contains('count:IntegerModel'));
    });

    test('distinguishes date-time enums from ordinary string enums', () {
      final plain = EnumModel<String>(
        name: 'Timestamp',
        values: {
          const EnumEntry(
            value: '2026-09-06T12:00:00.1000+02:00',
            nameOverride: null,
          ),
        },
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final dateTime = DateTimeEnumModel(
        name: 'Timestamp',
        values: {
          const EnumEntry(
            value: '2026-09-06T12:00:00.1000+02:00',
            nameOverride: null,
          ),
        },
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(
        sorter.stableKeyOf(plain),
        'EnumModel{Timestamp,2026-09-06T12:00:00.1000+02:00}',
      );
      expect(
        sorter.stableKeyOf(dateTime),
        'DateTimeEnumModel{Timestamp,2026-09-06T12:00:00.1000+02:00}',
      );
      expect(sorter.sortModels([plain, dateTime]), [dateTime, plain]);
      expect(sorter.sortModels([dateTime, plain]), [dateTime, plain]);
    });

    test('generates stable key for EnumModel with sorted values', () {
      final model1 = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'zebra', nameOverride: null),
          const EnumEntry(value: 'apple', nameOverride: null),
          const EnumEntry(value: 'banana', nameOverride: null),
        },
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model2 = EnumModel<String>(
        name: 'Status',
        values: {
          const EnumEntry(value: 'banana', nameOverride: null),
          const EnumEntry(value: 'zebra', nameOverride: null),
          const EnumEntry(value: 'apple', nameOverride: null),
        },
        isNullable: false,
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        defaultValue: null,
        fallbackValue: null,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(sorter.stableKeyOf(model1), sorter.stableKeyOf(model2));
    });

    test('generates stable key for nested composite models', () {
      final innerAllOf = AllOfModel(
        models: [
          StringModel(context: context),
          IntegerModel(context: context),
        ],
        context: context.push('inner'),
        isDeprecated: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final outerAllOf = AllOfModel(
        models: [
          innerAllOf,
          BooleanModel(context: context),
        ],
        context: context.push('outer'),
        isDeprecated: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final key = sorter.stableKeyOf(outerAllOf);
      expect(key, contains('AllOfModel'));
      expect(key, contains('BooleanModel'));
    });
  });

  group('stableKeyOf performance with circular models', () {
    test('repeated stableKeyOf calls on circular graph are efficient', () {
      const modelCount = 13;
      final classModels = <ClassModel>[];
      final sharedContext = context.push('schemas');

      for (var i = 0; i < modelCount; i++) {
        classModels.add(
          ClassModel(
            name: 'Model$i',
            properties: [],
            context: sharedContext,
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
          ),
        );
      }

      const offsets = [1, 3, 5, 7];
      for (var i = 0; i < modelCount; i++) {
        classModels[i].properties = [
          for (final offset in offsets)
            Property(
              name: 'ref$offset',
              model: classModels[(i + offset) % modelCount],
              isRequired: false,
              isNullable: true,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
        ];
      }

      const iterations = 200;
      final sw = Stopwatch()..start();
      for (var i = 0; i < iterations; i++) {
        classModels.forEach(sorter.stableKeyOf);
      }
      sw.stop();

      expect(
        sw.elapsedMilliseconds,
        lessThan(500),
        reason:
            '${iterations * modelCount} stableKeyOf calls took '
            '${sw.elapsedMilliseconds}ms. '
            'stableKeyOf is likely being recomputed on every '
            'call instead of being cached.',
      );
    });
  });

  group('sortModels', () {
    test('returns consistently ordered list', () {
      final sharedContext = context.push('Test');

      final set1 = {
        StringModel(context: sharedContext),
        IntegerModel(context: sharedContext),
        BooleanModel(context: sharedContext),
      };

      final set2 = {
        BooleanModel(context: sharedContext),
        StringModel(context: sharedContext),
        IntegerModel(context: sharedContext),
      };

      final list1 = sorter.sortModels(set1);
      final list2 = sorter.sortModels(set2);

      expect(list1.length, list2.length);
      for (var i = 0; i < list1.length; i++) {
        expect(sorter.stableKeyOf(list1[i]), sorter.stableKeyOf(list2[i]));
      }
    });

    test('sorts by stable model key', () {
      final sharedContext = context.push('Test');

      final models = {
        StringModel(context: sharedContext),
        IntegerModel(context: sharedContext),
        BooleanModel(context: sharedContext),
      };

      final sorted = sorter.sortModels(models);
      final keys = sorted.map((m) => sorter.stableKeyOf(m)).toList();

      expect(keys[0], 'BooleanModel');
      expect(keys[1], 'IntegerModel');
      expect(keys[2], 'StringModel');
    });

    test(
      'keeps semantic sort order independent of compound declaration order',
      () {
        final sharedContext = context.push('Test');
        final stringThenInt = AnyOfModel(
          isDeprecated: false,
          models: [
            (
              discriminatorValue: null,
              model: StringModel(context: sharedContext),
            ),
            (
              discriminatorValue: null,
              model: IntegerModel(context: sharedContext),
            ),
          ],
          context: sharedContext,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        final intThenString = AnyOfModel(
          isDeprecated: false,
          models: [
            (
              discriminatorValue: null,
              model: IntegerModel(context: sharedContext),
            ),
            (
              discriminatorValue: null,
              model: StringModel(context: sharedContext),
            ),
          ],
          context: sharedContext,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        final numberOnly = AnyOfModel(
          isDeprecated: false,
          models: [
            (
              discriminatorValue: null,
              model: NumberModel(context: sharedContext),
            ),
          ],
          context: sharedContext,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(
          sorter.stableKeyOf(stringThenInt),
          isNot(sorter.stableKeyOf(intThenString)),
        );
        expect(
          sorter.sortModels([stringThenInt, numberOnly]).first,
          same(stringThenInt),
        );
        expect(
          sorter.sortModels([intThenString, numberOnly]).first,
          same(intThenString),
        );
      },
    );
  });

  group('key size bounds', () {
    test('keys do not grow quadratically for densely connected models', () {
      const modelCount = 30;
      final classModels = <ClassModel>[];
      final sharedContext = context.push('schemas');

      for (var i = 0; i < modelCount; i++) {
        classModels.add(
          ClassModel(
            name: 'Model$i',
            properties: [],
            context: sharedContext.push('Model$i'),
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
          ),
        );
      }

      // Dense connectivity: each model references 5 others.
      for (var i = 0; i < modelCount; i++) {
        classModels[i].properties = [
          for (var j = 1; j <= 5; j++)
            Property(
              name: 'ref$j',
              model: classModels[(i + j) % modelCount],
              isRequired: false,
              isNullable: true,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
        ];
      }

      // Compute keys sequentially (same order a real sort would).
      final keyLengths = <int>[];
      for (final model in classModels) {
        keyLengths.add(sorter.stableKeyOf(model).length);
      }

      final maxLen = keyLengths.reduce((a, b) => a > b ? a : b);
      final minLen = keyLengths.reduce((a, b) => a < b ? a : b);

      // No single key should exceed 10 KB.
      expect(
        maxLen,
        lessThan(10 * 1024),
        reason:
            'Largest key is $maxLen chars, expected < 10240. '
            'Keys are likely embedding full cached keys of '
            'previously-computed models.',
      );

      // No quadratic growth: max/min ratio should be bounded.
      expect(
        maxLen / minLen,
        lessThan(10),
        reason:
            'Key size ratio (max/min) is ${maxLen / minLen}. '
            'Expected < 10x, indicating quadratic growth.',
      );
    });
  });

  group('depth limit', () {
    test('key truncates deep nesting instead of expanding all levels', () {
      // Create a 10-level AliasModel chain: A0 → A1 → … → A9 → StringModel
      const depth = 10;
      Model current = StringModel(context: context.push('leaf'));
      final aliases = <AliasModel>[];

      for (var i = depth - 1; i >= 0; i--) {
        final alias = AliasModel(
          name: 'Alias$i',
          model: current,
          context: context.push('Alias$i'),
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        aliases.insert(0, alias);
        current = alias;
      }

      final key = sorter.stableKeyOf(aliases.first);

      // The key should NOT contain all 10 alias names — depth limit
      // should truncate before reaching the leaf.
      var aliasCount = 0;
      for (var i = 0; i < depth; i++) {
        if (key.contains('Alias$i')) aliasCount++;
      }

      expect(
        aliasCount,
        lessThan(depth),
        reason:
            'Key contains all $depth alias levels ($aliasCount found). '
            'Expected depth limit to truncate before the leaf.',
      );
    });
  });

  group('determinism across instances', () {
    test(
      'two independent StableModelSorter instances produce identical keys',
      () {
        final sorter1 = StableModelSorter();
        final sorter2 = StableModelSorter();

        final modelA = ClassModel(
          name: 'A',
          properties: [],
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
        final modelB = ClassModel(
          name: 'B',
          properties: [],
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
        modelA.properties = [
          Property(
            name: 'b',
            model: modelB,
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ];
        modelB.properties = [
          Property(
            name: 'a',
            model: modelA,
            isRequired: true,
            isNullable: false,
            isDeprecated: false,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
        ];

        expect(sorter1.stableKeyOf(modelA), sorter2.stableKeyOf(modelA));
        expect(sorter1.stableKeyOf(modelB), sorter2.stableKeyOf(modelB));
      },
    );
  });

  group('MapModel stable key', () {
    test('generates stable key for MapModel', () {
      final mapModel = MapModel(
        name: 'Tags',
        valueModel: StringModel(context: context),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final key = sorter.stableKeyOf(mapModel);
      expect(key, 'MapModel{Tags,StringModel}');
    });

    test('generates stable key for unnamed MapModel', () {
      final mapModel = MapModel(
        valueModel: IntegerModel(context: context),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final key = sorter.stableKeyOf(mapModel);
      expect(key, 'MapModel{null,IntegerModel}');
    });

    test(
      'generates different keys for MapModels with different value types',
      () {
        final stringMap = MapModel(
          name: 'StringMap',
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final intMap = MapModel(
          name: 'IntMap',
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(
          sorter.stableKeyOf(stringMap),
          isNot(sorter.stableKeyOf(intMap)),
        );
      },
    );
  });

  group('additional properties in stable keys', () {
    ClassModel unnamedClass({
      AdditionalPropertiesPolicy? additionalPropertiesPolicy,
    }) => ClassModel(
      properties: [
        Property(
          name: 'id',
          model: StringModel(context: context),
          isRequired: true,
          isNullable: false,
          isDeprecated: false,
          examples: const [],
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
          description: null,
        ),
      ],
      context: context,
      isDeprecated: false,
      examples: const [],
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: additionalPropertiesPolicy,
      name: null,
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    test('classes differing only in additional-properties presence get '
        'different keys', () {
      final closed = unnamedClass();
      final open = unnamedClass(
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expect(sorter.stableKeyOf(closed), isNot(sorter.stableKeyOf(open)));
    });

    test('classes differing only in additional-properties value model get '
        'different keys', () {
      final stringValued = unnamedClass(
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: StringModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );
      final intValued = unnamedClass(
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: IntegerModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expect(
        sorter.stableKeyOf(stringValued),
        isNot(sorter.stableKeyOf(intValued)),
      );
    });

    test('implicit and explicit unrestricted additional properties get '
        'different keys', () {
      final implicit = unnamedClass();
      final explicit = unnamedClass(
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: AnyModel(context: context),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
      );

      expect(sorter.stableKeyOf(implicit), isNot(sorter.stableKeyOf(explicit)));
    });

    test(
      'unrestricted and forbidden additional properties get different keys',
      () {
        final unrestricted = unnamedClass(
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AnyModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
        );
        final forbidden = unnamedClass(
          additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
        );

        expect(
          sorter.stableKeyOf(unrestricted),
          isNot(sorter.stableKeyOf(forbidden)),
        );
      },
    );

    test('allOf models differing only in additional properties get '
        'different keys', () {
      final sharedContext = context.push('Test').push('allOf');
      final withoutAp = AllOfModel(
        models: [StringModel(context: sharedContext)],
        context: sharedContext,
        isDeprecated: false,
        examples: const [],
        name: null,
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final withAp = AllOfModel(
        models: [StringModel(context: sharedContext)],
        context: sharedContext,
        isDeprecated: false,
        examples: const [],
        additionalPropertiesPolicy: AllowedAdditionalProperties(
          valueModel: StringModel(context: sharedContext),
          origin: AdditionalPropertiesOrigin.explicit,
        ),
        name: null,
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      expect(sorter.stableKeyOf(withoutAp), isNot(sorter.stableKeyOf(withAp)));
    });
  });

  group('sortDiscriminatedModels', () {
    test('returns consistently ordered list', () {
      final sharedContext = context.push('Test');

      final set1 = {
        (
          discriminatorValue: 'zebra',
          model: StringModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'apple',
          model: IntegerModel(context: sharedContext),
        ),
      };

      final set2 = {
        (
          discriminatorValue: 'apple',
          model: IntegerModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'zebra',
          model: StringModel(context: sharedContext),
        ),
      };

      final list1 = sorter.sortDiscriminatedModels(set1);
      final list2 = sorter.sortDiscriminatedModels(set2);

      expect(list1.length, list2.length);
      expect(list1[0].discriminatorValue, list2[0].discriminatorValue);
      expect(list1[1].discriminatorValue, list2[1].discriminatorValue);
    });

    test('sorts by discriminator value first', () {
      final sharedContext = context.push('Test');

      final models = {
        (
          discriminatorValue: 'zebra',
          model: StringModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'apple',
          model: IntegerModel(context: sharedContext),
        ),
        (
          discriminatorValue: 'banana',
          model: BooleanModel(context: sharedContext),
        ),
      };

      final sorted = sorter.sortDiscriminatedModels(models);

      expect(sorted[0].discriminatorValue, 'apple');
      expect(sorted[1].discriminatorValue, 'banana');
      expect(sorted[2].discriminatorValue, 'zebra');
    });
  });
}
