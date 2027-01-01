import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  group('EncodingShape property', () {
    test('Primitive models are simple', () {
      expect(
        StringModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        IntegerModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        DoubleModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        NumberModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        BooleanModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        DateTimeModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        DateModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        DecimalModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
      expect(
        UriModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
    });

    test('Enum models are simple', () {
      expect(
        EnumModel<String>(
          values: {
            const EnumEntry(value: 'a', nameOverride: null),
            const EnumEntry(value: 'b', nameOverride: null),
          },
          isNullable: false,
          context: Context.initial(),
          isDeprecated: false,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ).encodingShape,
        EncodingShape.simple,
      );
    });

    test('Class and List models are complex', () {
      expect(
        ClassModel(
          properties: const [],
          context: Context.initial(),
          isDeprecated: false,
          examples: const [],
          name: null,
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ).encodingShape,
        EncodingShape.complex,
      );
      expect(
        ListModel(
          content: StringModel(context: Context.initial()),
          context: Context.initial(),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ).encodingShape,
        EncodingShape.complex,
      );
    });

    test('BinaryModel is simple', () {
      expect(
        BinaryModel(context: Context.initial()).encodingShape,
        EncodingShape.simple,
      );
    });

    test('Alias reflects underlying model', () {
      expect(
        AliasModel(
          name: 'Alias',
          model: StringModel(context: Context.initial()),
          context: Context.initial(),
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ).encodingShape,
        EncodingShape.simple,
      );
      expect(
        AliasModel(
          name: 'Alias',
          model: ClassModel(
            properties: const [],
            context: Context.initial(),
            isDeprecated: false,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: Context.initial(),
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ).encodingShape,
        EncodingShape.complex,
      );
    });

    group('non-cyclic composite models', () {
      test('produce correct encodingShape', () {
        final simpleOneOf = OneOfModel(
          name: 'SimpleOneOf',
          models: [
            (
              discriminatorValue: 'a',
              model: StringModel(context: Context.initial()),
            ),
            (
              discriminatorValue: 'b',
              model: IntegerModel(context: Context.initial()),
            ),
          ],
          context: Context.initial(),
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        expect(simpleOneOf.encodingShape, EncodingShape.simple);

        final complexOneOf = OneOfModel(
          name: 'ComplexOneOf',
          models: [
            (
              discriminatorValue: null,
              model: ClassModel(
                properties: [],
                context: Context.initial(),
                isDeprecated: false,
                examples: const [],
                name: null,
                nameOverride: null,
                description: null,
                unionKeys: const {},
                patternProperties: const [],
                additionalPropertiesPolicy: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
          context: Context.initial(),
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        expect(complexOneOf.encodingShape, EncodingShape.complex);

        final mixedOneOf = OneOfModel(
          name: 'MixedOneOf',
          models: [
            (
              discriminatorValue: null,
              model: StringModel(context: Context.initial()),
            ),
            (
              discriminatorValue: null,
              model: ClassModel(
                properties: [],
                context: Context.initial(),
                isDeprecated: false,
                examples: const [],
                name: null,
                nameOverride: null,
                description: null,
                unionKeys: const {},
                patternProperties: const [],
                additionalPropertiesPolicy: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
          context: Context.initial(),
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        expect(mixedOneOf.encodingShape, EncodingShape.mixed);
      });
    });

    test('AllOf/OneOf/AnyOf: simple, complex, mixed', () {
      final simpleAllOf = AllOfModel(
        name: 'SimpleAllOf',
        models: [
          StringModel(context: Context.initial()),
          IntegerModel(context: Context.initial()),
        ],
        context: Context.initial(),
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      expect(simpleAllOf.encodingShape, EncodingShape.simple);

      final complexAllOf = AllOfModel(
        name: 'ComplexAllOf',
        models: [
          ClassModel(
            properties: const [],
            context: Context.initial(),
            isDeprecated: false,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          ListModel(
            content: StringModel(context: Context.initial()),
            context: Context.initial(),
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        context: Context.initial(),
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      expect(complexAllOf.encodingShape, EncodingShape.complex);

      final mixedAllOf = AllOfModel(
        name: 'MixedAllOf',
        models: [
          StringModel(context: Context.initial()),
          ClassModel(
            properties: const [],
            context: Context.initial(),
            isDeprecated: false,
            examples: const [],
            name: null,
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        ],
        context: Context.initial(),
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      expect(mixedAllOf.encodingShape, EncodingShape.mixed);
    });
  });
}
