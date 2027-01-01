import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/known_keys_collector.dart';

void main() {
  late Context context;

  setUp(() {
    context = Context.initial();
  });

  group('collectKnownKeys', () {
    group('ClassModel', () {
      test('returns property names', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          context: context,
          properties: [
            Property(
              name: 'id',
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
            Property(
              name: 'name',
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
              name: 'email',
              model: StringModel(context: context),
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
          ],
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

        expect(collectKnownKeys(model), {'id', 'name', 'email'});
      });

      test('returns empty set for class with no properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Empty',
          context: context,
          properties: const [],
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

        expect(collectKnownKeys(model), <String>{});
      });
    });

    group('AllOfModel', () {
      test('returns union of all member known keys', () {
        final baseModel = ClassModel(
          isDeprecated: false,
          name: 'Base',
          context: context,
          properties: [
            Property(
              name: 'id',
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

        final extModel = ClassModel(
          isDeprecated: false,
          name: 'Extension',
          context: context,
          properties: [
            Property(
              name: 'extra',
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

        final allOf = AllOfModel(
          isDeprecated: false,
          name: 'Combined',
          context: context,
          models: [baseModel, extModel],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(allOf), {'id', 'extra'});
      });

      test('returns union across nested allOf models', () {
        final innerClass = ClassModel(
          isDeprecated: false,
          name: 'Inner',
          context: context,
          properties: [
            Property(
              name: 'a',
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

        final innerAllOf = AllOfModel(
          isDeprecated: false,
          name: 'InnerAllOf',
          context: context,
          models: [innerClass],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final outerClass = ClassModel(
          isDeprecated: false,
          name: 'Outer',
          context: context,
          properties: [
            Property(
              name: 'b',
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

        final outerAllOf = AllOfModel(
          isDeprecated: false,
          name: 'OuterAllOf',
          context: context,
          models: [innerAllOf, outerClass],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(outerAllOf), {'a', 'b'});
      });

      test('returns empty set for allOf with no class members', () {
        final allOf = AllOfModel(
          isDeprecated: false,
          name: 'EmptyAllOf',
          context: context,
          models: const [],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(allOf), <String>{});
      });
    });

    group('OneOfModel', () {
      test('returns discriminator key when present', () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'Pet',
          context: context,
          models: const [],
          discriminator: 'petType',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {'petType'});
      });

      test('returns empty set when no discriminator and no variants', () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'Pet',
          context: context,
          models: const [],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), <String>{});
      });

      test('returns union of variant property keys', () {
        final cat = ClassModel(
          isDeprecated: false,
          name: 'Cat',
          context: context,
          properties: [
            Property(
              name: 'whiskerLength',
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

        final dog = ClassModel(
          isDeprecated: false,
          name: 'Dog',
          context: context,
          properties: [
            Property(
              name: 'barkVolume',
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

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Pet',
          context: context,
          models: [
            (discriminatorValue: 'cat', model: cat),
            (discriminatorValue: 'dog', model: dog),
          ],
          discriminator: 'petType',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {
          'petType',
          'whiskerLength',
          'barkVolume',
        });
      });

      test('returns variant keys even without discriminator', () {
        final cat = ClassModel(
          isDeprecated: false,
          name: 'Cat',
          context: context,
          properties: [
            Property(
              name: 'whiskerLength',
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

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Pet',
          context: context,
          models: [(discriminatorValue: null, model: cat)],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {'whiskerLength'});
      });
    });

    group('AnyOfModel', () {
      test('returns discriminator key when present', () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'Content',
          context: context,
          models: const [],
          discriminator: 'contentType',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {'contentType'});
      });

      test('returns empty set when no discriminator and no variants', () {
        final model = AnyOfModel(
          isDeprecated: false,
          name: 'Content',
          context: context,
          models: const [],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), <String>{});
      });

      test('returns union of variant property keys', () {
        final text = ClassModel(
          isDeprecated: false,
          name: 'TextContent',
          context: context,
          properties: [
            Property(
              name: 'body',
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

        final image = ClassModel(
          isDeprecated: false,
          name: 'ImageContent',
          context: context,
          properties: [
            Property(
              name: 'url',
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'Content',
          context: context,
          models: [
            (discriminatorValue: 'text', model: text),
            (discriminatorValue: 'image', model: image),
          ],
          discriminator: 'kind',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {'kind', 'body', 'url'});
      });

      test('returns variant keys even without discriminator', () {
        final text = ClassModel(
          isDeprecated: false,
          name: 'TextContent',
          context: context,
          properties: [
            Property(
              name: 'body',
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'Content',
          context: context,
          models: [(discriminatorValue: null, model: text)],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(model), {'body'});
      });
    });

    group('AliasModel', () {
      test('delegates to wrapped model', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'User',
          context: context,
          properties: [
            Property(
              name: 'name',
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

        final alias = AliasModel(
          name: 'UserRef',
          model: classModel,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(collectKnownKeys(alias), {'name'});
      });

      test('delegates through nested aliases', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'User',
          context: context,
          properties: [
            Property(
              name: 'id',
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

        final innerAlias = AliasModel(
          name: 'InnerAlias',
          model: classModel,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final outerAlias = AliasModel(
          name: 'OuterAlias',
          model: innerAlias,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        expect(collectKnownKeys(outerAlias), {'id'});
      });
    });

    group('other model types', () {
      test('returns empty set for StringModel', () {
        expect(collectKnownKeys(StringModel(context: context)), <String>{});
      });

      test('returns empty set for IntegerModel', () {
        expect(collectKnownKeys(IntegerModel(context: context)), <String>{});
      });

      test('returns empty set for ListModel', () {
        final model = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(collectKnownKeys(model), <String>{});
      });

      test('returns empty set for MapModel', () {
        final model = MapModel(
          valueModel: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(collectKnownKeys(model), <String>{});
      });

      test('returns empty set for EnumModel', () {
        final model = EnumModel(
          isDeprecated: false,
          name: 'Status',
          context: context,
          values: {const EnumEntry(value: 'active', nameOverride: null)},
          isNullable: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        );
        expect(collectKnownKeys(model), <String>{});
      });
    });

    group('allOf with oneOf/anyOf members', () {
      test('includes discriminator from oneOf member', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'Base',
          context: context,
          properties: [
            Property(
              name: 'id',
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

        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'Pet',
          context: context,
          models: const [],
          discriminator: 'type',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final allOf = AllOfModel(
          isDeprecated: false,
          name: 'Combined',
          context: context,
          models: [classModel, oneOfModel],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(allOf), {'id', 'type'});
      });

      test('includes discriminator from anyOf member', () {
        final classModel = ClassModel(
          isDeprecated: false,
          name: 'Base',
          context: context,
          properties: [
            Property(
              name: 'name',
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

        final anyOfModel = AnyOfModel(
          isDeprecated: false,
          name: 'Content',
          context: context,
          models: const [],
          discriminator: 'kind',
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final allOf = AllOfModel(
          isDeprecated: false,
          name: 'Combined',
          context: context,
          models: [classModel, anyOfModel],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(allOf), {'name', 'kind'});
      });

      test('includes variant property keys from oneOf member', () {
        final cat = ClassModel(
          isDeprecated: false,
          name: 'Cat',
          context: context,
          properties: [
            Property(
              name: 'whiskerLength',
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

        final dog = ClassModel(
          isDeprecated: false,
          name: 'Dog',
          context: context,
          properties: [
            Property(
              name: 'barkVolume',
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

        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'PetVariant',
          context: context,
          models: [
            (discriminatorValue: 'cat', model: cat),
            (discriminatorValue: 'dog', model: dog),
          ],
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final baseModel = ClassModel(
          isDeprecated: false,
          name: 'Base',
          context: context,
          properties: [
            Property(
              name: 'name',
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

        final allOf = AllOfModel(
          isDeprecated: false,
          name: 'MyModel',
          context: context,
          models: [oneOfModel, baseModel],
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        expect(collectKnownKeys(allOf), {
          'name',
          'whiskerLength',
          'barkVolume',
        });
      });
    });
  });

  test('collectListKeys includes tuple properties', () {
    Property property(String name, Model model) => Property(
      name: name,
      model: model,
      isRequired: true,
      isNullable: false,
      isDeprecated: false,
      examples: const [],
      defaultValue: null,
      isReadOnly: false,
      isWriteOnly: false,
      nameOverride: null,
      description: null,
    );

    final model = ClassModel(
      isDeprecated: false,
      name: 'Place',
      context: context,
      properties: [
        property('id', IntegerModel(context: context)),
        property(
          'pair',
          TupleModel(
            name: 'Pair',
            elements: [
              TupleElement(
                model: IntegerModel(context: context),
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
          ),
        ),
      ],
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

    expect(collectListKeys(model), {'pair'});
  });

  group('collectKnownPatterns', () {
    PatternProperty pattern(String pattern, {bool isUnicode = true}) =>
        PatternProperty(
          pattern: pattern,
          isUnicode: isUnicode,
          model: StringModel(context: context),
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: null,
        );

    ClassModel object(List<PatternProperty> patternProperties) => ClassModel(
      isDeprecated: false,
      name: null,
      context: context,
      properties: const [],
      unionKeys: const {},
      patternProperties: patternProperties,
      examples: const [],
      nameOverride: null,
      description: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    AllOfModel allOf(List<Model> models) => AllOfModel(
      isDeprecated: false,
      name: null,
      context: context,
      models: models,
      examples: const [],
      nameOverride: null,
      description: null,
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    List<(String, bool)> patternsOf(Model model) => [
      for (final property in collectKnownPatterns(model))
        (property.pattern, property.isUnicode),
    ];

    test('returns the patterns of a class in order', () {
      expect(patternsOf(object([pattern('^x-'), pattern('^a-')])), [
        ('^x-', true),
        ('^a-', true),
      ]);
    });

    test('returns the patterns behind an alias', () {
      final model = AliasModel(
        name: 'Alias',
        model: object([pattern('^x-')]),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      expect(patternsOf(model), [('^x-', true)]);
    });

    test('returns the patterns of nested allOf members', () {
      final model = allOf([
        object([pattern('^x-')]),
        allOf([
          object([pattern('^y-')]),
        ]),
      ]);

      expect(patternsOf(model), [('^x-', true), ('^y-', true)]);
    });

    test('returns the patterns of all oneOf variants', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: null,
        context: context,
        models: [
          (discriminatorValue: null, model: object([pattern('^x-')])),
          (discriminatorValue: null, model: object([pattern('^y-')])),
        ],
        discriminator: null,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      expect(patternsOf(model), [('^x-', true), ('^y-', true)]);
    });

    test('returns the patterns of all anyOf variants', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: null,
        context: context,
        models: [
          (discriminatorValue: null, model: object([pattern('^x-')])),
          (discriminatorValue: null, model: object([pattern('^y-')])),
        ],
        discriminator: null,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      expect(patternsOf(model), [('^x-', true), ('^y-', true)]);
    });

    test('returns a regex once per compile mode', () {
      final model = allOf([
        object([pattern('^x-')]),
        object([pattern('^x-'), pattern('^x-', isUnicode: false)]),
      ]);

      expect(patternsOf(model), [('^x-', true), ('^x-', false)]);
    });

    test('returns nothing for other models', () {
      expect(patternsOf(StringModel(context: context)), isEmpty);
    });
  });
}
