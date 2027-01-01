import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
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

  /// Builds a User model with mixed readOnly/writeOnly properties
  /// as they would appear in the raw OpenAPI schema:
  /// - id (integer, readOnly, required)
  /// - name (string, required)
  /// - password (string, writeOnly, required)
  /// - createdAt (string, readOnly, required, nullable)
  ClassModel buildMixedModel(Context context) => ClassModel(
    isDeprecated: false,
    name: 'User',
    properties: [
      Property(
        name: 'id',
        model: IntegerModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        isReadOnly: true,
        examples: const [],
        defaultValue: null,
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
        name: 'password',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: false,
        isDeprecated: false,
        isWriteOnly: true,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        nameOverride: null,
        description: null,
      ),
      Property(
        name: 'createdAt',
        model: StringModel(context: context),
        isRequired: true,
        isNullable: true,
        isDeprecated: false,
        isReadOnly: true,
        examples: const [],
        defaultValue: null,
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

  group('readOnly/writeOnly toJson', () {
    test('toJson excludes readOnly properties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        return {r'name': this.name, r'password': this.password!};
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toJson throws when required writeOnly is null', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        Object? toJson() {
          if (this.password == null) {
            throw EncodingException(r'Required property password is null.');
          }
          return {r'name': this.name, r'password': this.password!};
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toJson produces empty map when all properties are readOnly', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'ReadOnlyModel',
        properties: [
          Property(
            name: 'id',
            model: IntegerModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isReadOnly: true,
            examples: const [],
            defaultValue: null,
            isWriteOnly: false,
            nameOverride: null,
            description: null,
          ),
          Property(
            name: 'createdAt',
            model: StringModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isReadOnly: true,
            examples: const [],
            defaultValue: null,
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
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        Object? toJson() => <String, Object?>{};
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('readOnly/writeOnly fromJson', () {
    test('fromJson excludes writeOnly properties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
        factory User.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'User');
          return User(
            id: _$map[r'id'].decodeJsonInt(context: r'User.id'),
            name: _$map[r'name'].decodeJsonString(context: r'User.name'),
            createdAt: _$map[r'createdAt'].decodeJsonNullableString(
              context: r'User.createdAt',
            ),
            password: null,
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromJson returns empty model when all properties are writeOnly', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'WriteOnlyModel',
        properties: [
          Property(
            name: 'password',
            model: StringModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isWriteOnly: true,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
            nameOverride: null,
            description: null,
          ),
          Property(
            name: 'secret',
            model: StringModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isWriteOnly: true,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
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
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        factory WriteOnlyModel.fromJson(Object? json) {
          return WriteOnlyModel(password: null, secret: null);
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('readOnly/writeOnly fromSimple', () {
    test('fromSimple excludes writeOnly properties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
        factory User.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: ',',
            expectedKeys: {r'id', r'name', r'createdAt'},
            listKeys: {},
            context: r'User',
            isHeader: isHeader,
            percentDecodeKeys: false,
          );
          return User(
            id: _$values[r'id'].decodeSimpleInt(context: r'User.id'),
            name: _$values[r'name'].decodeSimpleString(context: r'User.name'),
            createdAt: _$values[r'createdAt'].decodeSimpleNullableString(
              context: r'User.createdAt',
            ),
            password: null,
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'fromSimple returns empty model when all properties are writeOnly',
      () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'WriteOnlyModel',
          properties: [
            Property(
              name: 'password',
              model: StringModel(context: context),
              isRequired: false,
              isNullable: false,
              isDeprecated: false,
              isWriteOnly: true,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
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
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedMethod = '''
        factory WriteOnlyModel.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          return WriteOnlyModel(password: null);
        }
      ''';

        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );
  });

  group('readOnly/writeOnly fromForm', () {
    test('fromForm excludes writeOnly properties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
        factory User.fromForm(String? value, {required bool explode}) {
          final _$values = value.decodeObject(
            explode: explode,
            explodeSeparator: '&',
            expectedKeys: {r'id', r'name', r'createdAt'},
            listKeys: {},
            context: r'User',
          );
          return User(
            id: _$values[r'id'].decodeFormInt(context: r'User.id'),
            name: _$values[r'name'].decodeFormString(context: r'User.name'),
            createdAt: _$values[r'createdAt'].decodeFormNullableString(
              context: r'User.createdAt',
            ),
            password: null,
          );
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromForm returns empty model when all properties are writeOnly', () {
      final model = ClassModel(
        isDeprecated: false,
        name: 'WriteOnlyModel',
        properties: [
          Property(
            name: 'password',
            model: StringModel(context: context),
            isRequired: false,
            isNullable: false,
            isDeprecated: false,
            isWriteOnly: true,
            examples: const [],
            defaultValue: null,
            isReadOnly: false,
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
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = '''
        factory WriteOnlyModel.fromForm(String? value, {required bool explode}) {
          return WriteOnlyModel(password: null);
        }
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('readOnly/writeOnly parameterProperties', () {
    test('parameterProperties excludes readOnly properties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final classCode = format(generatedClass.accept(emitter).toString());

      const expectedMethod = r'''
@override
Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) { final _$result = <String, PropertyValue>{}; _$result[r'name'] = PropertyValue.scalar(this.name); if (this.password == null) { throw EncodingException(r'Required property password is null.'); } _$result[r'password'] = PropertyValue.scalar(this.password!); return _$result; }
''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('readOnly/writeOnly toSimple', () {
    test('toSimple inherits encoding through filtered parameterProperties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });
  });

  group('readOnly/writeOnly toForm', () {
    test('toForm inherits encoding through filtered parameterProperties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });
  });

  group('readOnly/writeOnly toLabel', () {
    test('toLabel inherits encoding through filtered parameterProperties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });
  });

  group('readOnly/writeOnly toMatrix', () {
    test('toMatrix inherits encoding through filtered parameterProperties', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
    });
  });

  group('readOnly/writeOnly toDeepObject', () {
    test(
      'toDeepObject inherits encoding through filtered parameterProperties',
      () {
        final model = buildMixedModel(context);
        final generatedClass = generator.generateClass(model);
        expect(generatedClass.extend?.symbol, 'ObjectParameterEncodable');
      },
    );
  });

  group('readOnly/writeOnly fields and constructor', () {
    test('all properties are included as fields regardless of '
        'readOnly/writeOnly', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final fieldNames = generatedClass.fields.map((f) => f.name).toList();

      expect(fieldNames, contains('id'));
      expect(fieldNames, contains('name'));
      expect(fieldNames, contains('password'));
      expect(fieldNames, contains('createdAt'));
    });

    test('constructor accepts all properties including readOnly/writeOnly', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final defaultConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == null || c.name!.isEmpty,
      );
      final paramNames = defaultConstructor.optionalParameters
          .map((p) => p.name)
          .toList();

      expect(paramNames, contains('id'));
      expect(paramNames, contains('name'));
      expect(paramNames, contains('password'));
      expect(paramNames, contains('createdAt'));
    });

    test('constructor required flags respect request-only semantics', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final defaultConstructor = generatedClass.constructors.firstWhere(
        (c) => c.name == null || c.name!.isEmpty,
      );
      final paramsByName = {
        for (final param in defaultConstructor.optionalParameters)
          param.name: param,
      };

      expect(paramsByName['name']?.required, isTrue);
      expect(paramsByName['password']?.required, isTrue);
      expect(paramsByName['id']?.required, isFalse);
      expect(paramsByName['createdAt']?.required, isFalse);
    });

    test('readOnly required fields are nullable in the model', () {
      final model = buildMixedModel(context);
      final generatedClass = generator.generateClass(model);
      final fieldsByName = {
        for (final field in generatedClass.fields) field.name: field,
      };

      final idType = fieldsByName['id']?.type?.accept(emitter).toString();
      final createdAtType = fieldsByName['createdAt']?.type
          ?.accept(emitter)
          .toString();
      final passwordType = fieldsByName['password']?.type
          ?.accept(emitter)
          .toString();

      expect(idType, equals('int?'));
      expect(createdAtType, equals('String?'));
      expect(passwordType, equals('String?'));
    });
  });

  group('no readOnly/writeOnly properties', () {
    test(
      'all methods include all properties when none are readOnly/writeOnly',
      () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Simple',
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
        final classCode = format(generatedClass.accept(emitter).toString());

        const expectedToJson = '''
        Object? toJson() => {r'name': this.name, r'age': this.age};
      ''';

        const expectedFromJson = r'''
        factory Simple.fromJson(Object? json) {
          final _$map = json.decodeMap(context: r'Simple');
          return Simple(
            name: _$map[r'name'].decodeJsonString(context: r'Simple.name'),
            age: _$map[r'age'].decodeJsonInt(context: r'Simple.age'),
          );
        }
      ''';

        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedToJson)),
        );
        expect(
          collapseWhitespace(classCode),
          contains(collapseWhitespace(expectedFromJson)),
        );
      },
    );
  });

  group('readOnly/writeOnly with colliding Dart names', () {
    Property buildStringProperty(
      String name, {
      bool isRequired = false,
      bool isReadOnly = false,
      bool isWriteOnly = false,
    }) => Property(
      name: name,
      model: StringModel(context: context),
      isRequired: isRequired,
      isNullable: false,
      isDeprecated: false,
      isReadOnly: isReadOnly,
      isWriteOnly: isWriteOnly,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
    );

    ClassModel buildUserModel(List<Property> properties) => ClassModel(
      isDeprecated: false,
      name: 'User',
      properties: properties,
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

    String generateClassCode(List<Property> properties) {
      final generatedClass = generator.generateClass(
        buildUserModel(properties),
      );
      return format(generatedClass.accept(emitter).toString());
    }

    test('toJson reads the field of the writable property when an earlier '
        'readOnly property shares its Dart name', () {
      final classCode = generateClassCode([
        buildStringProperty('user_id', isReadOnly: true),
        buildStringProperty('userId'),
      ]);

      const expectedMethod = '''
        @override
        Object? toJson() => {r'userId': ?this.userId2};
      ''';

      expect(
        collapseWhitespace(classCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    group('readable property after a writeOnly property with the same '
        'Dart name', () {
      List<Property> properties() => [
        buildStringProperty('user_id', isWriteOnly: true),
        buildStringProperty('userId'),
      ];

      test('fromJson assigns the field of the readable property', () {
        const expectedMethod = r'''
          factory User.fromJson(Object? json) {
            final _$map = json.decodeMap(context: r'User');
            return User(
              userId2: _$map[r'userId'].decodeJsonNullableString(
                context: r'User.userId',
              ),
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('fromSimple assigns the field of the readable property', () {
        const expectedMethod = r'''
          factory User.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: ',',
              expectedKeys: {r'userId'},
              listKeys: {},
              context: r'User',
              isHeader: isHeader,
              percentDecodeKeys: false,
            );
            return User(
              userId2: _$values[r'userId'].decodeSimpleNullableString(
                context: r'User.userId',
              ),
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('fromForm assigns the field of the readable property', () {
        const expectedMethod = r'''
          factory User.fromForm(String? value, {required bool explode}) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: '&',
              expectedKeys: {r'userId'},
              listKeys: {},
              context: r'User',
            );
            return User(
              userId2: _$values[r'userId'].decodeFormNullableString(
                context: r'User.userId',
              ),
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('required writeOnly property after a readable property with the '
        'same Dart name', () {
      List<Property> properties() => [
        buildStringProperty('userId'),
        buildStringProperty('user_id', isRequired: true, isWriteOnly: true),
      ];

      test('fromJson passes null for the field of the writeOnly property', () {
        const expectedMethod = r'''
          factory User.fromJson(Object? json) {
            final _$map = json.decodeMap(context: r'User');
            return User(
              userId: _$map[r'userId'].decodeJsonNullableString(
                context: r'User.userId',
              ),
              userId2: null,
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('fromSimple passes null for the field of the writeOnly '
          'property', () {
        const expectedMethod = r'''
          factory User.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: ',',
              expectedKeys: {r'userId'},
              listKeys: {},
              context: r'User',
              isHeader: isHeader,
              percentDecodeKeys: false,
            );
            return User(
              userId: _$values[r'userId'].decodeSimpleNullableString(
                context: r'User.userId',
              ),
              userId2: null,
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('fromForm passes null for the field of the writeOnly property', () {
        const expectedMethod = r'''
          factory User.fromForm(String? value, {required bool explode}) {
            final _$values = value.decodeObject(
              explode: explode,
              explodeSeparator: '&',
              expectedKeys: {r'userId'},
              listKeys: {},
              context: r'User',
            );
            return User(
              userId: _$values[r'userId'].decodeFormNullableString(
                context: r'User.userId',
              ),
              userId2: null,
            );
          }
        ''';

        expect(
          collapseWhitespace(generateClassCode(properties())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });
  });
}
