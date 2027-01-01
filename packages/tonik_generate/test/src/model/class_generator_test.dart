import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  group('ClassGenerator', () {
    late ClassGenerator generator;
    late NameManager nameManager;
    late NameGenerator nameGenerator;
    late Context context;
    late DartEmitter emitter;
    final format = DartFormatter(
      languageVersion: DartFormatter.latestLanguageVersion,
    ).format;

    setUp(() {
      nameGenerator = NameGenerator();
      nameManager = NameManager(
        generator: nameGenerator,
        stableModelSorter: StableModelSorter(),
      );
      generator = ClassGenerator(nameManager: nameManager, package: 'example');
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    test('generates class with correct name', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final result = generator.generateClass(model);
      expect(result.name, 'User');
    });

    test('generates class with immutable annotation', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final result = generator.generateClass(model);

      expect(result.annotations.length, 1);

      final annotation = result.annotations.first;
      expect(annotation.accept(emitter).toString(), 'immutable');
    });

    test('generates class extending ObjectParameterEncodable', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final result = generator.generateClass(model);

      expect(result.extend?.symbol, 'ObjectParameterEncodable');
      expect(result.extend?.url, 'package:tonik_util/tonik_util.dart');
      expect(result.implements, isEmpty);

      final hook = result.methods.singleWhere(
        (method) => method.name == 'parameterProperties',
      );
      expect(
        hook.returns?.accept(emitter).toString(),
        'Map<String,PropertyValue>',
      );
      expect(hook.annotations.single.accept(emitter).toString(), 'override');
    });

    test('default constructor passes the class name to the base class', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: const [],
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

      final constructor = generator
          .generateClass(model)
          .constructors
          .singleWhere((c) => c.name == null);
      final library = Library(
        (b) => b.body.add(
          Class(
            (c) => c
              ..name = 'User'
              ..constructors.add(constructor),
          ),
        ),
      );

      expect(format(library.accept(emitter).toString()), '''
class User {
  const User() : super(r'User');
}
''');
    });

    group('Never property decoding', () {
      ClassModel buildShape() => ClassModel(
        isDeprecated: false,
        name: 'Shape',
        properties: [
          Property(
            name: 'corner',
            model: ListModel(
              content: NeverModel(context: context, isNullable: false),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isContentNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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

      test(
        'throws without reading the input when no property permits a value',
        () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Coupon',
            properties: [
              Property(
                name: 'barcode',
                model: NeverModel(context: context, isNullable: false),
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

          final generatedClass = generator.generateClass(model);
          final actual = format(
            Class(
              (b) => b
                ..name = 'Coupon'
                ..constructors.addAll(
                  generatedClass.constructors.where((c) => c.factory),
                ),
            ).accept(emitter).toString(),
          );

          const expected = '''
          class Coupon {
            factory Coupon.fromSimple(
              String? value, {
              required bool explode,
              bool isHeader = false,
            }) {
              return Coupon(
                barcode: throw SimpleDecodingException(
                  'Cannot decode NeverModel - this type does not permit any value.',
                ),
              );
            }

            factory Coupon.fromJson(Object? json) {
              return Coupon(
                barcode: throw JsonDecodingException(
                  'Cannot decode NeverModel - this type does not permit any value.',
                ),
              );
            }

            factory Coupon.fromForm(String? value, {required bool explode}) {
              return Coupon(
                barcode: throw FormDecodingException(
                  'Cannot decode NeverModel - this type does not permit any value.',
                ),
              );
            }
          }
        ''';

          expect(
            collapseWhitespace(actual),
            collapseWhitespace(format(expected)),
          );
        },
      );

      test('validates List<Never> elements after decoding the list', () {
        final generatedClass = generator.generateClass(buildShape());
        final constructors = ['fromJson', 'fromSimple', 'fromForm'].map(
          (name) => generatedClass.constructors.firstWhere(
            (constructor) => constructor.name == name,
          ),
        );
        final actual = format(
          Class(
            (b) => b
              ..name = 'Shape'
              ..constructors.addAll(constructors),
          ).accept(emitter).toString(),
        );

        const expected = r'''
          class Shape {
            factory Shape.fromJson(Object? json) {
              final _$map = json.decodeMap(context: r'Shape');
              return Shape(
                corner: _$map[r'corner']
                    .decodeJsonList<Object?>(context: r'Shape.corner')
                    .map(
                      (e) => throw JsonDecodingException(
                        'Cannot decode List<NeverModel> - this type does not permit any value.',
                      ),
                    )
                    .toList(),
              );
            }

            factory Shape.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
              final _$values = value.decodeObject(
                explode: explode,
                explodeSeparator: ',',
                expectedKeys: {r'corner'},
                listKeys: {r'corner'},
                context: r'Shape',
            isHeader: isHeader,
            percentDecodeKeys: false,
              );
              return Shape(
                corner: _$values[r'corner']
                    .decodeSimpleStringList(context: r'Shape.corner', isHeader: isHeader)
                    .map(
                      (e) => throw SimpleDecodingException(
                        'Cannot decode List<NeverModel> - this type does not permit any value.',
                      ),
                    )
                    .toList(),
              );
            }

            factory Shape.fromForm(String? value, {required bool explode}) {
              final _$values = value.decodeObject(
                explode: explode,
                explodeSeparator: '&',
                expectedKeys: {r'corner'},
                listKeys: {r'corner'},
                context: r'Shape',
              );
              return Shape(
                corner: _$values[r'corner']
                    .decodeFormStringList(context: r'Shape.corner')
                    .map(
                      (e) => throw FormDecodingException(
                        'Cannot decode List<NeverModel> - this type does not permit any value.',
                      ),
                    )
                    .toList(),
              );
            }
          }
        ''';

        expect(
          collapseWhitespace(actual),
          collapseWhitespace(format(expected)),
        );
      });
    });

    test('omits uriEncode because ObjectParameterEncodable provides it', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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

      final result = generator.generateClass(model);

      expect(result.methods.map((m) => m.name), [
        'toJson',
        'copyWith',
        'operator ==',
        'hashCode',
        'currentEncodingShape',
        'parameterProperties',
      ]);
    });

    group('doc comments', () {
      test('generates class with doc comment from description', () {
        final model = ClassModel(
          isDeprecated: false,
          description: 'A user in the system',
          name: 'User',
          properties: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, ['/// A user in the system']);
      });

      test('generates class with multiline doc comment', () {
        final model = ClassModel(
          isDeprecated: false,
          description: 'A user in the system.\nContains user details.',
          name: 'User',
          properties: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, [
          '/// A user in the system.',
          '/// Contains user details.',
        ]);
      });

      test('generates class without doc comment when description is null', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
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

        final result = generator.generateClass(model);

        expect(result.docs, isEmpty);
      });

      test('generates class without doc comment when description is empty', () {
        final model = ClassModel(
          isDeprecated: false,
          description: '',
          name: 'User',
          properties: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, isEmpty);
      });

      test('generates field with doc comment from property description', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              description: 'The unique identifier',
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.docs, ['/// The unique identifier']);
      });

      test('generates field with multiline doc comment', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              description: 'The user status.\nCan be active or inactive.',
              name: 'status',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.docs, [
          '/// The user status.',
          '/// Can be active or inactive.',
        ]);
      });

      test('generates field without doc comment when description is null', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.docs, isEmpty);
      });

      test(
        'generates field with both doc comment and deprecated annotation',
        () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'User',
            properties: [
              Property(
                description: 'Use userId instead',
                name: 'id',
                model: IntegerModel(context: context),
                isRequired: true,
                isNullable: false,
                isDeprecated: true,
                examples: const [],
                defaultValue: null,
                isReadOnly: false,
                isWriteOnly: false,
                nameOverride: null,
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

          final result = generator.generateClass(model);
          final field = result.fields.first;

          expect(field.docs, ['/// Use userId instead']);
          expect(field.annotations, hasLength(1));
        },
      );

      test('renders class-level examples', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: const [],
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: {'id': 1, 'name': 'alice'},
            ),
          ],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, [
          '/// **Example**:',
          '/// ```json',
          '/// {',
          '///   "id": 1,',
          '///   "name": "alice"',
          '/// }',
          '/// ```',
        ]);
      });

      test('appends class-level examples after description', () {
        final model = ClassModel(
          isDeprecated: false,
          description: 'A user in the system',
          name: 'User',
          properties: const [],
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: 1,
            ),
          ],
          nameOverride: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, [
          '/// A user in the system',
          '///',
          '/// **Example**:',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('renders property-level examples', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'id',
              model: IntegerModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [
                DataExample(
                  name: null,
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 42,
                ),
              ],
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.docs, [
          '/// **Example**:',
          '/// ```json',
          '/// 42',
          '/// ```',
        ]);
      });

      test('appends property-level examples after description', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              description: 'The unique identifier',
              name: 'id',
              model: IntegerModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [
                DataExample(
                  name: null,
                  summary: null,
                  description: null,
                  serializedValue: null,
                  value: 42,
                ),
              ],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.docs, [
          '/// The unique identifier',
          '///',
          '/// **Example**:',
          '/// ```json',
          '/// 42',
          '/// ```',
        ]);
      });

      test('skips example separator when example list collapses to empty', () {
        final model = ClassModel(
          isDeprecated: false,
          description: 'A user in the system',
          name: 'User',
          properties: const [],
          context: context,
          examples: const [
            DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: null,
            ),
          ],
          nameOverride: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generateClass(model);

        expect(result.docs, ['/// A user in the system']);
      });
    });

    test('generates currentEncodingShape getter for class with properties', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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

      final result = generator.generateClass(model);
      final getter = result.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );

      expect(getter.type, MethodType.getter);
      expect(getter.returns?.accept(emitter).toString(), 'EncodingShape');
      expect(getter.lambda, isTrue);
      expect(getter.body?.accept(emitter).toString(), 'EncodingShape.complex');
    });

    test('generates currentEncodingShape getter for empty class', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Empty',
        properties: const [],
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

      final result = generator.generateClass(model);
      final getter = result.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );

      expect(getter.type, MethodType.getter);
      expect(getter.returns?.accept(emitter).toString(), 'EncodingShape');
      expect(getter.lambda, isTrue);
      expect(getter.body?.accept(emitter).toString(), 'EncodingShape.complex');
    });

    test('generates currentEncodingShape getter for complex class', () {
      final nestedClass = ClassModel(
        isDeprecated: false,
        name: 'Address',
        properties: const [],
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

      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
        properties: [
          Property(
            name: 'address',
            model: nestedClass,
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

      final result = generator.generateClass(model);
      final getter = result.methods.firstWhere(
        (m) => m.name == 'currentEncodingShape',
      );

      expect(getter.type, MethodType.getter);
      expect(getter.returns?.accept(emitter).toString(), 'EncodingShape');
      expect(getter.lambda, isTrue);
      expect(getter.body?.accept(emitter).toString(), 'EncodingShape.complex');
    });

    test('generates constructor with required and optional parameters', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'User',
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

      final result = generator.generateClass(model);
      final constructor = result.constructors.first;

      expect(constructor.constant, isTrue);
      expect(constructor.optionalParameters, hasLength(2));

      final idParam = constructor.optionalParameters[0];
      expect(idParam.name, 'id');
      expect(idParam.named, isTrue);
      expect(idParam.required, isTrue);
      expect(idParam.toThis, isTrue);

      final nameParam = constructor.optionalParameters[1];
      expect(nameParam.name, 'name');
      expect(nameParam.named, isTrue);
      expect(nameParam.required, isFalse);
      expect(nameParam.toThis, isTrue);
    });

    test(
      'generates constructor with required fields before non-required fields',
      () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'nickname',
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
              name: 'bio',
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

        final result = generator.generateClass(model);
        final constructor = result.constructors.first;

        // Get the required and optional parameters
        final requiredParams = constructor.optionalParameters
            .where((p) => p.required)
            .map((p) => p.name)
            .toList();
        final optionalParams = constructor.optionalParameters
            .where((p) => !p.required)
            .map((p) => p.name)
            .toList();

        // Verify all required parameters come before optional ones
        final allParams = constructor.optionalParameters
            .map((p) => p.name)
            .toList();
        final requiredIndices = requiredParams.map(allParams.indexOf);
        final optionalIndices = optionalParams.map(allParams.indexOf);

        // Check that every required parameter index is less
        // than every optional parameter index
        for (final reqIndex in requiredIndices) {
          for (final optIndex in optionalIndices) {
            expect(reqIndex < optIndex, isTrue);
          }
        }

        // Verify the exact order: required params should be id and name,
        // optional params should be nickname and bio
        expect(requiredParams, ['id', 'name']);
        expect(optionalParams, ['nickname', 'bio']);
      },
    );

    test('generates filename in snake_case', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'UserProfile',
        properties: const [],
        context: Context.initial(),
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

      final result = generator.generate(model);
      expect(result.filename, 'user_profile.dart');
    });

    test('generates distinct filenames for class names differing only in '
        'dollar signs', () {
      final model1 = ClassModel(
        isDeprecated: false,
        name: r'$User',
        properties: const [],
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
      final model2 = ClassModel(
        isDeprecated: false,
        name: r'$$User',
        properties: const [],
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

      final result1 = generator.generate(model1);
      final result2 = generator.generate(model2);

      expect(result1.filename, 'user.dart');
      expect(result2.filename, 'user_model.dart');
    });

    group('property generation', () {
      test('generates required non-nullable int property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'id');
        expect(field.type?.accept(emitter).toString(), 'int');
        expect(field.annotations, isEmpty);
      });

      test('generates optional nullable string property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'name',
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'name');
        expect(field.type?.accept(emitter).toString(), 'String?');
        expect(field.annotations, isEmpty);
      });

      test('generates decimal property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'balance',
              model: DecimalModel(context: context),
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'balance');
        expect(field.type?.accept(emitter).toString(), 'BigDecimal');
        expect(field.annotations, isEmpty);
      });

      test('generates list of strings property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'tags');
        expect(field.type?.accept(emitter).toString(), 'List<String>');
        expect(field.annotations, isEmpty);
      });

      test('generates list of nullable strings property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Profile',
          properties: [
            Property(
              name: 'nicknames',
              model: ListModel(
                content: StringModel(context: context),
                isContentNullable: true,
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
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

        final result = generator.generateClass(model);
        final field = result.fields.first;
        final fieldType = field.type! as TypeReference;

        expect(field.name, 'nicknames');
        expect(fieldType.symbol, 'List');
        expect(fieldType.isNullable, isFalse);
        expect(fieldType.types, hasLength(1));

        final itemType = fieldType.types.first as TypeReference;
        expect(itemType.symbol, 'String');
        expect(itemType.isNullable, isTrue);
      });

      test('generates nested class property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'address',
              model: ClassModel(
                isDeprecated: false,
                name: 'Address',
                properties: const [],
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
              ),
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'address');
        expect(field.type?.accept(emitter).toString(), 'Address');
        expect(field.annotations, isEmpty);
      });

      test('generates deprecated property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'username',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: true,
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'username');
        expect(field.type?.accept(emitter).toString(), 'String');
        expect(field.annotations, hasLength(1));
        expect(
          field.annotations.first.code.accept(emitter).toString(),
          "Deprecated('This property is deprecated.')",
        );
      });

      test('generates optional non-nullable property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'photoUrl',
              model: StringModel(context: context),
              isRequired: false,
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'photoUrl');
        expect(field.type?.accept(emitter).toString(), 'String?');
        expect(field.annotations, isEmpty);
      });

      test('generates required nullable property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'photoUrl',
              model: StringModel(context: context),
              isRequired: true,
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

        final result = generator.generateClass(model);
        final field = result.fields.first;

        expect(field.name, 'photoUrl');
        expect(field.type?.accept(emitter).toString(), 'String?');
        expect(field.annotations, isEmpty);
      });
    });

    test('generates field with Uri type for UriModel property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'endpoint',
            model: UriModel(context: context),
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

      final result = generator.generateClass(model);
      final field = result.fields.first;

      expect(field.name, 'endpoint');
      expect(field.modifier, FieldModifier.final$);

      final typeRef = field.type! as TypeReference;
      expect(typeRef.symbol, 'Uri');
      expect(typeRef.url, 'dart:core');
      expect(typeRef.isNullable, isFalse);
    });

    test('generates nullable Uri field for nullable UriModel property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'optionalEndpoint',
            model: UriModel(context: context),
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

      final result = generator.generateClass(model);
      final field = result.fields.first;

      expect(field.name, 'optionalEndpoint');

      final typeRef = field.type! as TypeReference;
      expect(typeRef.symbol, 'Uri');
      expect(typeRef.url, 'dart:core');
      expect(typeRef.isNullable, isTrue);
    });

    test('generates constructor parameter for Uri property', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'Resource',
        properties: [
          Property(
            name: 'endpoint',
            model: UriModel(context: context),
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
            name: 'callback',
            model: UriModel(context: context),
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

      final result = generator.generateClass(model);
      final constructor = result.constructors.first;

      expect(constructor.optionalParameters, hasLength(2));

      final endpointParam = constructor.optionalParameters[0];
      expect(endpointParam.name, 'endpoint');
      expect(endpointParam.required, isTrue);
      expect(endpointParam.toThis, isTrue);

      final callbackParam = constructor.optionalParameters[1];
      expect(callbackParam.name, 'callback');
      expect(callbackParam.required, isFalse);
      expect(callbackParam.toThis, isTrue);
    });

    group('form encoding', () {
      test('generates fromForm constructor for simple properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'SimpleModel',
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
            Property(
              name: 'count',
              model: IntegerModel(context: context),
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

        final result = generator.generateClass(model);

        final fromFormConstructor = result.constructors.firstWhere(
          (c) => c.name == 'fromForm',
        );

        expect(fromFormConstructor.factory, isTrue);
        expect(fromFormConstructor.requiredParameters.length, 1);
        expect(fromFormConstructor.requiredParameters.first.name, 'value');
        expect(
          fromFormConstructor.requiredParameters.first.type
              ?.accept(emitter)
              .toString(),
          'String?',
        );
        expect(fromFormConstructor.optionalParameters.length, 1);
        expect(fromFormConstructor.optionalParameters.first.name, 'explode');
        expect(fromFormConstructor.optionalParameters.first.required, isTrue);
        expect(fromFormConstructor.optionalParameters.first.named, isTrue);
      });

      test('generates working fromForm constructor for list properties with '
          'simple content', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'ModelWithSimpleList',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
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

        final result = generator.generateClass(model);
        final generatedCode = format(result.accept(emitter).toString());

        const expectedFromFormConstructor = r'''
factory ModelWithSimpleList.fromForm(String? value, {required bool explode}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: '&',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'ModelWithSimpleList',
  );
  return ModelWithSimpleList(
    items: _$values[r'items'].decodeFormStringList(
      context: r'ModelWithSimpleList.items',
    ),
  );
}
        ''';

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(expectedFromFormConstructor)),
        );
      });

      test(
        'generates fromForm constructor that throws for list properties with '
        'complex content',
        () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'ModelWithComplexList',
            properties: [
              Property(
                name: 'items',
                model: ListModel(
                  content: ClassModel(
                    isDeprecated: false,
                    properties: const [],
                    context: context,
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
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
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

          final result = generator.generateClass(model);
          final generatedCode = format(result.accept(emitter).toString());

          const expectedFromFormConstructor = '''
            factory ModelWithComplexList.fromForm(
              String? value, {
              required bool explode,
            }) {
              throw FormDecodingException(
                r'Form encoding not supported for ModelWithComplexList: contains complex types',
              );
            }
          ''';

          expect(
            collapseWhitespace(generatedCode),
            contains(collapseWhitespace(expectedFromFormConstructor)),
          );
        },
      );

      test('form encoding roundtrip works for list with simple content', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'ModelWithSimpleListRoundtrip',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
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

        final result = generator.generateClass(model);
        final generatedCode = format(result.accept(emitter).toString());

        const expectedFromFormConstructor = r'''
factory ModelWithSimpleListRoundtrip.fromForm(
  String? value, {
  required bool explode,
}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: '&',
    expectedKeys: {r'tags'},
    listKeys: {r'tags'},
    context: r'ModelWithSimpleListRoundtrip',
  );
  return ModelWithSimpleListRoundtrip(
    tags: _$values[r'tags'].decodeFormStringList(
      context: r'ModelWithSimpleListRoundtrip.tags',
      ),
    );
  }
          ''';

        const expectedParameterPropertiesMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
  final _$result = <String, PropertyValue>{};
  _$result[r'tags'] = PropertyValue.array(this.tags);
  return _$result;
}
          ''';

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(expectedFromFormConstructor)),
        );

        expect(result.extend?.symbol, 'ObjectParameterEncodable');

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(expectedParameterPropertiesMethod)),
        );
      });

      test('generates fromForm constructor for empty model', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'EmptyModel',
          properties: const [],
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

        final result = generator.generateClass(model);

        const expectedFromFormBody = '''
          factory EmptyModel.fromForm(String? value, {required bool explode, }) {
            return EmptyModel();
          }
        ''';

        final constructor = result.constructors.firstWhere(
          (constructor) => constructor.name == 'fromForm',
        );
        final constructorClass = Class(
          (builder) => builder
            ..name = 'EmptyModel'
            ..constructors.add(constructor),
        );
        expect(
          collapseWhitespace(
            format(constructorClass.accept(emitter).toString()),
          ),
          collapseWhitespace(
            format('class EmptyModel {$expectedFromFormBody}'),
          ),
        );
      });

      test('inherits toForm method for simple properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'SimpleModel',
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
            Property(
              name: 'count',
              model: IntegerModel(context: context),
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('inherits toForm method for complex properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'ComplexModel',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('array property uses the inherited form encoder', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'TagContainer',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('inherits toForm method for empty model', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'EmptyModel',
          properties: const [],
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('generates fromForm constructor with mixed property types', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'UserForm',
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
            Property(
              name: 'age',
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

        final result = generator.generateClass(model);

        final fromFormConstructor = result.constructors.firstWhere(
          (c) => c.name == 'fromForm',
        );
        expect(fromFormConstructor.factory, isTrue);
        expect(fromFormConstructor.requiredParameters.length, 1);
        expect(fromFormConstructor.optionalParameters.length, 1);

        expect(
          fromFormConstructor.requiredParameters.first.type
              ?.accept(emitter)
              .toString(),
          'String?',
        );
        expect(
          fromFormConstructor.optionalParameters.first.type
              ?.accept(emitter)
              .toString(),
          'bool',
        );
        final generatedCode = result.accept(emitter).toString();
        const expectedReturnStatement = r'''
            return UserForm(name: _$values[r'name'].decodeFormString(context: r'UserForm.name'), age: _$values[r'age'].decodeFormInt(context: r'UserForm.age'), email: _$values[r'email'].decodeFormNullableString(context: r'UserForm.email'), );
          ''';

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(expectedReturnStatement)),
        );
      });

      test('generates fromForm with nullable decoder for optional '
          'non-nullable properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'OptionalForm',
          properties: [
            Property(
              name: 'required',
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
              name: 'optional',
              model: StringModel(context: context),
              isRequired: false,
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

        final result = generator.generateClass(model);
        final generatedCode = result.accept(emitter).toString();

        expect(
          collapseWhitespace(generatedCode),
          contains(
            collapseWhitespace(
              r"_$values[r'optional'].decodeFormNullableString(context: "
              "r'OptionalForm.optional')",
            ),
          ),
        );

        expect(
          collapseWhitespace(generatedCode),
          contains(
            collapseWhitespace(
              r"_$values[r'required'].decodeFormString(context: "
              "r'OptionalForm.required')",
            ),
          ),
        );
      });

      test(
        'generates fromForm with null-safe list operations for optional lists',
        () {
          // Tests that optional list fields use null-safe navigation (.?map)
          // to avoid calling methods on potentially null lists
          final model = ClassModel(
            isDeprecated: false,
            name: 'ListForm',
            properties: [
              Property(
                name: 'required',
                model: ListModel(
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
                name: 'optional',
                model: ListModel(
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
                isRequired: false,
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

          final result = generator.generateClass(model);
          final generatedCode = result.accept(emitter).toString();

          // Required list should use regular .map()
          expect(
            collapseWhitespace(generatedCode),
            contains(
              collapseWhitespace(
                r"_$values[r'required'].decodeSimpleStringList(context: "
                "r'ListForm.required').map",
              ),
            ),
          );

          // Optional list should use null-safe ?.map()
          expect(
            collapseWhitespace(generatedCode),
            contains(
              collapseWhitespace(
                r"_$values[r'optional']."
                'decodeSimpleNullableStringList(context: '
                "r'ListForm.optional')?.map",
              ),
            ),
          );
        },
      );

      test('inherits toForm method with mixed property types', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'UserForm',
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
            Property(
              name: 'age',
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('generates fromForm constructor with all primitive types', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'AllTypesForm',
          properties: [
            Property(
              name: 'text',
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
              name: 'number',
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
              name: 'decimal',
              model: DoubleModel(context: context),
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
              name: 'flag',
              model: BooleanModel(context: context),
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
              name: 'timestamp',
              model: DateTimeModel(context: context),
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
              name: 'date_only',
              model: DateModel(context: context),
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
              name: 'precise_amount',
              model: DecimalModel(context: context),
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
              name: 'website',
              model: UriModel(context: context),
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

        final result = generator.generateClass(model);

        final fromFormConstructor = result.constructors.firstWhere(
          (c) => c.name == 'fromForm',
        );
        expect(fromFormConstructor.factory, isTrue);
        expect(fromFormConstructor.requiredParameters.length, 1);
        expect(fromFormConstructor.optionalParameters.length, 1);

        const expectedReturnStatement = r'''
          return AllTypesForm(text: _$values[r'text'].decodeFormString(context: r'AllTypesForm.text'), number: _$values[r'number'].decodeFormInt(context: r'AllTypesForm.number'), decimal: _$values[r'decimal'].decodeFormDouble(context: r'AllTypesForm.decimal'), flag: _$values[r'flag'].decodeFormBool(context: r'AllTypesForm.flag'), timestamp: _$values[r'timestamp'].decodeFormDateTime(context: r'AllTypesForm.timestamp'), dateOnly: _$values[r'date_only'].decodeFormDate(context: r'AllTypesForm.date_only'), preciseAmount: _$values[r'precise_amount'].decodeFormBigDecimal(context: r'AllTypesForm.precise_amount'), website: _$values[r'website'].decodeFormUri(context: r'AllTypesForm.website'), );
        ''';

        expect(
          collapseWhitespace(result.accept(emitter).toString()),
          contains(collapseWhitespace(expectedReturnStatement)),
        );
      });

      test(
        'generates fromForm constructor with required nullable properties',
        () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'NullableForm',
            properties: [
              Property(
                name: 'required_nullable_name',
                model: StringModel(context: context),
                isRequired: true,
                isNullable: true,
                isDeprecated: false,
                examples: const [],
                defaultValue: null,
                isReadOnly: false,
                isWriteOnly: false,
                nameOverride: null,
                description: null,
              ),
              Property(
                name: 'required_nullable_count',
                model: IntegerModel(context: context),
                isRequired: true,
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

          final result = generator.generateClass(model);

          final fromFormConstructor = result.constructors.firstWhere(
            (c) => c.name == 'fromForm',
          );
          expect(fromFormConstructor.factory, isTrue);
          expect(fromFormConstructor.requiredParameters.length, 1);
          expect(fromFormConstructor.optionalParameters.length, 1);

          const expectedReturnStatement = r'''
            return NullableForm(requiredNullableName: _$values[r'required_nullable_name'].decodeFormNullableString(context: r'NullableForm.required_nullable_name'), requiredNullableCount: _$values[r'required_nullable_count'].decodeFormNullableInt(context: r'NullableForm.required_nullable_count'), );
          ''';

          expect(
            collapseWhitespace(result.accept(emitter).toString()),
            contains(collapseWhitespace(expectedReturnStatement)),
          );
        },
      );
    });

    group('toMatrix method', () {
      test('inherits toMatrix method for simple properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'SimpleModel',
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
            Property(
              name: 'count',
              model: IntegerModel(context: context),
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('inherits toMatrix method for complex properties', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'ComplexModel',
          properties: [
            Property(
              name: 'simpleProp',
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
              name: 'complexProp',
              model: ClassModel(
                isDeprecated: false,
                name: 'NestedModel',
                properties: [
                  Property(
                    name: 'value',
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('inherits toMatrix method for empty model', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'EmptyModel',
          properties: const [],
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('toMatrix method inherits encoding for single '
          'property model', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'TestModel',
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

        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
      });

      test('model-specific hook and toJson override inherited contracts', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'TestModel',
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

        final result = generator.generateClass(model);

        final hook = result.methods.singleWhere(
          (method) => method.name == 'parameterProperties',
        );
        expect(hook.annotations.single.accept(emitter).toString(), 'override');

        // Verify toJson has @override
        final toJson = result.methods.firstWhere((m) => m.name == 'toJson');
        expect(toJson.annotations, hasLength(1));
        expect(
          toJson.annotations.first.code.accept(emitter).toString(),
          'override',
        );
      });
    });

    group('nullable class generation', () {
      test('generates Raw prefix for nullable class', () {
        final model = ClassModel(
          name: 'User',
          properties: const [],
          context: context,
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final classes = generator.generateClasses(model);

        expect(classes.length, 2);
        expect(classes[0], isA<Class>());
        expect(classes[1], isA<TypeDef>());

        final classSpec = classes[0] as Class;
        expect(classSpec.extend?.symbol, 'ObjectParameterEncodable');
        expect(classSpec.name, r'$RawUser');
      });

      test('generates typedef for nullable class', () {
        final model = ClassModel(
          name: 'Product',
          properties: const [],
          context: context,
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final classes = generator.generateClasses(model);

        final typedef = classes[1] as TypeDef;
        expect(typedef.name, 'Product');
        expect(typedef.definition.accept(emitter).toString(), r'$RawProduct?');
      });

      test('non-nullable class generates only class without typedef', () {
        final model = ClassModel(
          name: 'Order',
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

        final classes = generator.generateClasses(model);

        // Without properties, no copyWith is generated.
        expect(classes.length, 1);
        expect(classes.whereType<Class>().length, 1);
        expect(classes.whereType<TypeDef>().length, 0);

        final classSpec = classes[0] as Class;
        expect(classSpec.extend?.symbol, 'ObjectParameterEncodable');
        expect(classSpec.name, 'Order');
      });

      test('generates correct filename for nullable class', () {
        final model = ClassModel(
          name: 'UserProfile',
          properties: const [],
          context: context,
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = generator.generate(model);
        expect(result.filename, 'user_profile.dart');
      });

      test('nullable class with properties uses Raw prefix', () {
        final model = ClassModel(
          name: 'Account',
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
          context: context,
          isDeprecated: false,
          isNullable: true,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final classes = generator.generateClasses(model);

        final classSpec = classes[0] as Class;
        expect(classSpec.extend?.symbol, 'ObjectParameterEncodable');
        expect(classSpec.name, r'$RawAccount');
        expect(classSpec.fields.length, 1);
        expect(classSpec.fields.first.name, 'id');

        // Typedef should be the last element.
        final typedef = classes.last as TypeDef;
        expect(typedef.name, 'Account');
        expect(typedef.definition.accept(emitter).toString(), r'$RawAccount?');
      });
    });

    group('additionalProperties', () {
      group('constructor', () {
        test(
          'includes AP parameter with const {} default for unrestricted',
          () {
            final model = ClassModel(
              isDeprecated: false,
              name: 'Config',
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
              context: context,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: AllowedAdditionalProperties(
                valueModel: AnyModel(context: context),
                origin: AdditionalPropertiesOrigin.explicit,
              ),
              examples: const [],
              nameOverride: null,
              description: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            );

            final result = generator.generateClass(model);
            final constructor = result.constructors.first;

            final apParam = constructor.optionalParameters.firstWhere(
              (p) => p.name == 'additionalProperties',
            );
            expect(apParam.named, isTrue);
            expect(apParam.required, isFalse);
            expect(apParam.toThis, isTrue);
            expect(apParam.defaultTo?.accept(emitter).toString(), 'const {}');
          },
        );

        test('includes AP parameter with const {} default for typed', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Labels',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: StringModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final constructor = result.constructors.first;

          final apParam = constructor.optionalParameters.firstWhere(
            (p) => p.name == 'additionalProperties',
          );
          expect(apParam.named, isTrue);
          expect(apParam.required, isFalse);
          expect(apParam.toThis, isTrue);
          expect(apParam.defaultTo?.accept(emitter).toString(), 'const {}');
        });

        test('omits AP parameter for forbidden additional properties', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Strict',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final constructor = result.constructors.first;

          final apParams = constructor.optionalParameters.where(
            (p) => p.name == 'additionalProperties',
          );
          expect(apParams, isEmpty);
        });

        test('omits AP parameter when additionalProperties is null', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Plain',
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

          final result = generator.generateClass(model);
          final constructor = result.constructors.first;

          final apParams = constructor.optionalParameters.where(
            (p) => p.name == 'additionalProperties',
          );
          expect(apParams, isEmpty);
        });
      });

      group('field', () {
        test('generates Map<String, Object?> field for unrestricted', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Config',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: AnyModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final apField = result.fields.firstWhere(
            (f) => f.name == 'additionalProperties',
          );

          expect(
            apField.type?.accept(emitter).toString(),
            'Map<String,Object?>',
          );
          expect(apField.modifier, FieldModifier.final$);
        });

        test('generates Map<String, String> field for typed string', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Labels',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: StringModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final apField = result.fields.firstWhere(
            (f) => f.name == 'additionalProperties',
          );

          expect(
            apField.type?.accept(emitter).toString(),
            'Map<String,String>',
          );
        });

        test('generates Map<String, Widget> field for typed complex', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'WidgetMap',
            properties: [
              Property(
                name: 'version',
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: ClassModel(
                isDeprecated: false,
                name: 'Widget',
                properties: const [],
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
              ),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final apField = result.fields.firstWhere(
            (f) => f.name == 'additionalProperties',
          );

          expect(
            apField.type?.accept(emitter).toString(),
            'Map<String,Widget>',
          );
        });

        test('omits AP field for forbidden additional properties', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Strict',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final apFields = result.fields.where(
            (f) => f.name == 'additionalProperties',
          );
          expect(apFields, isEmpty);
        });
      });

      group('collision renaming', () {
        test(
          'renames AP field when property named additionalProperties exists',
          () {
            final model = ClassModel(
              isDeprecated: false,
              name: 'Collision',
              properties: [
                Property(
                  name: 'additionalProperties',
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
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: AllowedAdditionalProperties(
                valueModel: AnyModel(context: context),
                origin: AdditionalPropertiesOrigin.explicit,
              ),
              examples: const [],
              nameOverride: null,
              description: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            );

            final result = generator.generateClass(model);

            // The regular property keeps its name
            final regularField = result.fields.firstWhere(
              (f) => f.name == 'additionalProperties',
            );
            expect(regularField.type?.accept(emitter).toString(), 'String');

            // AP field is renamed to additionalProperties2
            final apField = result.fields.firstWhere(
              (f) => f.name == 'additionalProperties2',
            );
            expect(
              apField.type?.accept(emitter).toString(),
              'Map<String,Object?>',
            );
          },
        );

        test('renames AP constructor param when collision exists', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Collision',
            properties: [
              Property(
                name: 'additionalProperties',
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: AnyModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          final result = generator.generateClass(model);
          final constructor = result.constructors.first;

          final apParam = constructor.optionalParameters.firstWhere(
            (p) => p.name == 'additionalProperties2',
          );
          expect(apParam.named, isTrue);
          expect(apParam.required, isFalse);
          expect(apParam.toThis, isTrue);
        });
      });

      group('equality', () {
        test('includes AP in equals for unrestricted', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Config',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: AnyModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    const _$deepEquals = DeepCollectionEquality();
    return other is Config &&
        other.name == this.name &&
        _$deepEquals.equals(
          other.additionalProperties,
          this.additionalProperties,
        );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('includes AP in hashCode for unrestricted', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Config',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: AnyModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedClass = '''
            class Temp {
              @override
              int get hashCode {
                const deepEquals = DeepCollectionEquality();
                return Object.hashAll([
                  this.name,
                  deepEquals.hash(this.additionalProperties),
                ]);
              }
            }
          ''';

          final generatedClass = generator.generateClass(model);
          final hashCode = generatedClass.methods.singleWhere(
            (method) => method.name == 'hashCode',
          );
          expect(
            collapseWhitespace(
              format('class Temp { ${hashCode.accept(emitter)} }'),
            ),
            collapseWhitespace(format(expectedClass)),
          );
        });

        test('excludes AP from equals for forbidden additional properties', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Strict',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = '''
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Strict && other.name == this.name;
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('excludes AP from hashCode for forbidden additional '
            'properties', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Strict',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: const ForbiddenAdditionalProperties(),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = '''
  @override
  int get hashCode => this.name.hashCode;''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });
      });

      group('parameterProperties', () {
        test('generates AP loop with uriEncode for typed simple values', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Counts',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: IntegerModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$result = <String, PropertyValue>{}; _$result[r'name'] = PropertyValue.scalar(this.name); const _$knownKeys = {r'name'}; for (final _$e in this.additionalProperties.entries) { if (_$knownKeys.contains(_$e.key)) { throw EncodingException( r'Additional property keys must not collide with declared wire keys of Counts', ); } _$result[_$e.key] = PropertyValue.scalar(_$e.value.toString()); } return _$result; }
''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test(
          'generates AP loop with EncodingException for typed complex values',
          () {
            final model = ClassModel(
              isDeprecated: false,
              name: 'WidgetMap',
              properties: [
                Property(
                  name: 'version',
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
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: AllowedAdditionalProperties(
                valueModel: ClassModel(
                  isDeprecated: false,
                  name: 'Widget',
                  properties: const [],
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
                ),
                origin: AdditionalPropertiesOrigin.explicit,
              ),
              examples: const [],
              nameOverride: null,
              description: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            );

            const expectedMethod = r"""
  @override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
    final _$result = <String, PropertyValue>{};
    _$result[r'version'] = PropertyValue.scalar(this.version.toString());
    if (this.additionalProperties.isNotEmpty) {
      throw EncodingException(
        r'ClassModel values have no flat representation at WidgetMap.additionalProperties',
      );
    }
    return _$result;
  }""";

            final generatedClass = generator.generateClass(model);
            expect(
              collapseWhitespace(
                format(generatedClass.accept(emitter).toString()),
              ),
              contains(collapseWhitespace(expectedMethod)),
            );
          },
        );
      });

      group('fromSimple', () {
        test('captures typed string AP with decode call', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Labels',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: StringModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  factory Labels.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id'},
      listKeys: {},
      context: r'Labels',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'id'};
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeSimpleString(
          context: r'Labels.additionalProperties',
        );
      }
    }
    return Labels(
      id: _$values[r'id'].decodeSimpleInt(context: r'Labels.id'),
      additionalProperties: _$additional,
    );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('throws on unknown keys for complex typed AP', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'WidgetMap',
            properties: [
              Property(
                name: 'version',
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: ClassModel(
                isDeprecated: false,
                name: 'Widget',
                properties: const [],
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
              ),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  factory WidgetMap.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'version'},
      listKeys: {},
      context: r'WidgetMap',
            isHeader: isHeader,
            percentDecodeKeys: false,
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'version'};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        throw SimpleDecodingException(
          r'ClassModel values cannot be decoded from a flat value at WidgetMap.additionalProperties',
        );
      }
    }
    return WidgetMap(
      version: _$values[r'version'].decodeSimpleInt(
        context: r'WidgetMap.version',
      ),
    );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });
      });

      group('fromForm', () {
        test('captures typed string AP with decode call', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Labels',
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
            context: context,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: StringModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  factory Labels.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id'},
      listKeys: {},
      context: r'Labels',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'id'};
    final _$additional = <String, String>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeFormString(
          context: r'Labels.additionalProperties',
        );
      }
    }
    return Labels(
      id: _$values[r'id'].decodeFormInt(context: r'Labels.id'),
      additionalProperties: _$additional,
    );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('captures typed bool AP with decode call', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'Flags',
            properties: [
              Property(
                name: 'label',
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: BooleanModel(context: context),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  factory Flags.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'label'},
      listKeys: {},
      context: r'Flags',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'label'};
    final _$additional = <String, bool>{};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        _$additional[_$entry.key] = _$entry.value.decodeFormBool(
          context: r'Flags.additionalProperties',
        );
      }
    }
    return Flags(
      label: _$values[r'label'].decodeFormString(context: r'Flags.label'),
      additionalProperties: _$additional,
    );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('throws on unknown keys for complex typed AP', () {
          final model = ClassModel(
            isDeprecated: false,
            name: 'WidgetMap',
            properties: [
              Property(
                name: 'version',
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
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: AllowedAdditionalProperties(
              valueModel: ClassModel(
                isDeprecated: false,
                name: 'Widget',
                properties: const [],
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
              ),
              origin: AdditionalPropertiesOrigin.explicit,
            ),
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          );

          const expectedMethod = r'''
  factory WidgetMap.fromForm(String? value, {required bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'version'},
      listKeys: {},
      context: r'WidgetMap',
      captureAdditionalKeys: true,
    );
    const _$knownKeys = {r'version'};
    for (final _$entry in _$values.entries) {
      if (!_$knownKeys.contains(_$entry.key)) {
        throw FormDecodingException(
          r'ClassModel values cannot be decoded from a flat value at WidgetMap.additionalProperties',
        );
      }
    }
    return WidgetMap(
      version: _$values[r'version'].decodeFormInt(
        context: r'WidgetMap.version',
      ),
    );
  }''';

          final generatedClass = generator.generateClass(model);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        });
      });
    });

    group('special characters in property names', () {
      test('toJson escapes property name containing single quote', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'FlexibleData',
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
              name: "it's-field",
              model: AnyModel(context: context),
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

        final generatedClass = generator.generateClass(model);
        final generated = format(generatedClass.accept(emitter).toString());

        const expectedToJson = '''
            Object? toJson() => {
              r'id': this.id,
              r"it's-field": encodeUnknownJson(
                this.itsField,
                context: r"FlexibleData.it's-field",
              ),
            };''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(expectedToJson)),
        );
      });
    });

    group('immutable collections — typed AP with list values in fromJson', () {
      late ClassGenerator immutableGenerator;

      setUp(() {
        immutableGenerator = ClassGenerator(
          nameManager: nameManager,
          package: 'example',
          useImmutableCollections: true,
        );
      });

      test('fromJson scratch map uses IList value type for typed AP with '
          'list values', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'TaggedItem',
          properties: [
            Property(
              name: 'name',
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
          context: context,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: ListModel(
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
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = immutableGenerator.generateClass(model);
        final generatedCode = format(result.accept(emitter).toString());

        const expectedFromJson = r'''
factory TaggedItem.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'TaggedItem');
  const _$knownKeys = {r'name'};
  final _$additional = <String, IList<String>>{};
  for (final _$entry in _$map.entries) {
    if (!_$knownKeys.contains(_$entry.key)) {
      _$additional[_$entry.key] = IList(
        _$entry.value.decodeJsonList<String>(
          context: r'TaggedItem.additionalProperties',
        ),
      );
    }
  }
  return TaggedItem(
    name: _$map[r'name'].decodeJsonNullableString(
      context: r'TaggedItem.name',
    ),
    additionalProperties: IMap(_$additional),
  );
}
            ''';

        expect(
          collapseWhitespace(generatedCode),
          contains(collapseWhitespace(expectedFromJson)),
        );
      });
    });

    group('recursion helper dedup across multiple properties', () {
      ClassModel buildTwoTrees() {
        final tree = MapModel(
          name: 'Tree',
          valueModel: AnyModel(context: context),
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        tree.valueModel = tree;
        return ClassModel(
          isDeprecated: false,
          name: 'TwoTrees',
          properties: [
            Property(
              name: 'left',
              model: tree,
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
              name: 'right',
              model: tree,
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
      }

      test(r'two Tree-typed properties splice exactly one _$decodeTree helper '
          'into fromJson', () {
        final result = generator.generateClass(buildTwoTrees());
        final fromJsonCtor = result.constructors.firstWhere(
          (c) => c.name == 'fromJson',
        );
        final actual = format(
          Class(
            (b) => b
              ..name = 'TwoTrees'
              ..constructors.add(fromJsonCtor),
          ).accept(emitter).toString(),
        );

        const expected = r'''
            class TwoTrees {
              factory TwoTrees.fromJson(Object? json) {
                late final Tree Function(Object?) _$decodeTree;
                _$decodeTree = (Object? v) => v.decodeJsonMap(
                  (v) => _$decodeTree(v),
                  context: r"Tree (at 'TwoTrees.left')",
                );
                final _$map = json.decodeMap(context: r'TwoTrees');
                return TwoTrees(
                  left: _$decodeTree(_$map[r'left']),
                  right: _$decodeTree(_$map[r'right']),
                );
              }
            }
          ''';

        expect(
          collapseWhitespace(actual),
          collapseWhitespace(format(expected)),
        );
      });

      test(r'two Tree-typed properties splice exactly one _$encodeTree helper '
          'into toJson', () {
        final result = generator.generateClass(buildTwoTrees());
        final toJson = result.methods.firstWhere((m) => m.name == 'toJson');
        final actual = format(toJson.accept(emitter).toString());

        const expected = r'''
            @override
            Object? toJson() {
              late final Object? Function(Object?) _$encodeTree;
              _$encodeTree = (Object? raw) {
                if (raw is! Tree) {
                  throw EncodingException(
                    r"Cannot encode value as Tree (at 'TwoTrees.left'); got: "
                    '${raw.runtimeType}',
                  );
                }
                final v = raw;
                return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
              };
              return {r'left': _$encodeTree(this.left), r'right': _$encodeTree(this.right)};
            }
          ''';

        expect(
          collapseWhitespace(actual),
          collapseWhitespace(format(expected)),
        );
      });
    });
  });
}
