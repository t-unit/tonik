import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/operation/path_generator.dart';

void main() {
  late PathGenerator generator;
  late Context context;
  late DartEmitter emitter;
  late NameManager nameManager;
  late NameGenerator nameGenerator;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    generator = PathGenerator(nameManager: nameManager, package: 'api');
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  test('returns path without parameters when no path parameters exist', () {
    final operation = Operation(
      operationId: 'getUsers',
      context: context,
      summary: 'Get users',
      description: 'Gets a list of users',
      tags: const {},
      isDeprecated: false,
      path: '/users',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path() {
          return [r'users'];
        }
      ''';

    final method = generator.generatePathMethod(operation, []);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(method.requiredParameters, isEmpty);
    expect(method.optionalParameters, isEmpty);
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('adds parameters when path parameters exist', () {
    final pathParam = PathParameterObject(
      name: 'userId',
      rawName: 'userId',
      description: 'User ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUser',
      context: context,
      summary: 'Get user',
      description: 'Gets a user by ID',
      tags: const {},
      isDeprecated: false,
      path: '/users/{userId}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'userId', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(method.optionalParameters, hasLength(1));
    expect(method.optionalParameters.first.name, 'userId');
    expect(method.optionalParameters.first.type?.symbol, 'String');
    expect(method.optionalParameters.first.named, isTrue);
    expect(method.optionalParameters.first.required, isTrue);
  });

  test('encodes path parameters with simple style (default)', () {
    final pathParam = PathParameterObject(
      name: 'ids',
      rawName: 'ids',
      description: 'User IDs',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUsers',
      context: context,
      summary: 'Get users',
      description: 'Gets users by IDs',
      tags: const {},
      isDeprecated: false,
      path: '/users/{ids}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<String> ids}) {
          return [r'users', ids.toSimple(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'ids', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes path parameters with label style', () {
    final pathParam = PathParameterObject(
      name: 'ids',
      rawName: 'ids',
      description: 'User IDs',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.label,
        explode: false,
      ),
      model: ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUsers',
      context: context,
      summary: 'Get users',
      description: 'Gets users by IDs',
      tags: const {},
      isDeprecated: false,
      path: '/users{ids}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<String> ids}) {
          return [r'users' + ids.toLabel(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'ids', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes path parameters with matrix style', () {
    final pathParam = PathParameterObject(
      name: 'ids',
      rawName: 'ids',
      description: 'User IDs',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUsers',
      context: context,
      summary: 'Get users',
      description: 'Gets users by IDs',
      tags: const {},
      isDeprecated: false,
      path: '/users{ids}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<String> ids}) {
          return [r'users' + ids.toMatrix(r'ids', explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'ids', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes null matrix path parameter as an empty value', () {
    final pathParam = PathParameterObject(
      name: 'status',
      rawName: 'status',
      description: 'Status filter',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: AliasModel(
        name: 'NullableStatus',
        model: StringModel(context: context),
        context: context,
        isNullable: true,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        description: null,
        isDeprecated: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByStatus',
      context: context,
      summary: 'Get by status',
      description: 'Gets items by status',
      tags: const {},
      isDeprecated: false,
      path: '/items{status}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required NullableStatus status}) {
          return [r'items' + (status == null ? r';status' : status.toMatrix(r'status', explode: false, allowEmpty: false, )), ];
        }
      ''';

    nameManager.prime(
      models: {pathParam.model},
      requestBodies: const [],
      responses: const [],
      operations: const [],
      tags: const [],
      servers: const [],
    );

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'status', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes path parameters with explode=true', () {
    final pathParam = PathParameterObject(
      name: 'filter',
      rawName: 'filter',
      description: 'Filter object',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: true,
      ),
      model: ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getFilteredUsers',
      context: context,
      summary: 'Get filtered users',
      description: 'Gets users with filter',
      tags: const {},
      isDeprecated: false,
      path: '/users/{filter}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required AnonymousModel filter}) {
          return [r'users', filter.toSimple(explode: true, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'filter', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes path parameters with allowEmpty and explode flags', () {
    final pathParam = PathParameterObject(
      name: 'filter',
      rawName: 'filter',
      description: 'Filter object',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: true,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: true,
      ),
      model: ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getFilteredUsers',
      context: context,
      summary: 'Get filtered users',
      description: 'Gets users with filter',
      tags: const {},
      isDeprecated: false,
      path: '/users/{filter}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required AnonymousModel filter}) {
          return [r'users', filter.toSimple(explode: true, allowEmpty: true, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'filter', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes multiple path parameters with different styles', () {
    final simpleParam = PathParameterObject(
      name: 'userId',
      rawName: 'userId',
      description: 'User ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final labelParam = PathParameterObject(
      name: 'type',
      rawName: 'type',
      description: 'User type',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.label,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final matrixParam = PathParameterObject(
      name: 'roles',
      rawName: 'roles',
      description: 'User roles',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      ),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUser',
      context: context,
      summary: 'Get user',
      description: 'Gets a user by ID, type and roles',
      tags: const {},
      isDeprecated: false,
      path: '/users/{userId}{type}{roles}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {simpleParam, labelParam, matrixParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String userId, required String type, required List<String> roles, }) {
          return [r'users', userId.toSimple(explode: false, allowEmpty: false, ) + type.toLabel(explode: false, allowEmpty: false, ) + roles.toMatrix(r'roles', explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'userId', parameter: simpleParam),
          (normalizedName: 'type', parameter: labelParam),
          (normalizedName: 'roles', parameter: matrixParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes different model types with appropriate encoders', () {
    final enumModel = EnumModel(
      isDeprecated: false,
      context: context,
      values: {
        const EnumEntry(value: 'admin', nameOverride: null),
        const EnumEntry(value: 'user', nameOverride: null),
        const EnumEntry(value: 'guest', nameOverride: null),
      },
      isNullable: false,
      examples: const [],
      name: null,
      nameOverride: null,
      description: null,
      defaultValue: null,
      fallbackValue: null,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final classModel = ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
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
    );

    final oneOfModel = OneOfModel(
      isDeprecated: false,
      context: context,
      models: [
        (discriminatorValue: 'string', model: StringModel(context: context)),
        (discriminatorValue: 'integer', model: IntegerModel(context: context)),
      ],
      name: 'OneOfValue',
      discriminator: 'type',
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
      defaultValue: null,
    );

    final enumParam = PathParameterObject(
      name: 'role',
      rawName: 'role',
      description: 'User role',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: enumModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final classParam = PathParameterObject(
      name: 'filter',
      rawName: 'filter',
      description: 'Filter object',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: true,
      ),
      model: classModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final oneOfParam = PathParameterObject(
      name: 'id',
      rawName: 'id',
      description: 'User ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.label,
        explode: false,
      ),
      model: oneOfModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUser',
      context: context,
      summary: 'Get user',
      description: 'Gets a user by complex parameters',
      tags: const {},
      isDeprecated: false,
      path: '/users/{role}/filter/{filter}/id/{id}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {enumParam, classParam, oneOfParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required AnonymousModel role, required AnonymousModel2 filter, required OneOfValue id, }) {
          return [r'users', role.toSimple(explode: false, allowEmpty: false, ), r'filter', filter.toMatrix(r'filter', explode: true, allowEmpty: false, ), r'id', id.toLabel(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'role', parameter: enumParam),
          (normalizedName: 'filter', parameter: classParam),
          (normalizedName: 'id', parameter: oneOfParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('encodes in correct order regardless of parameter order', () {
    final idParam = PathParameterObject(
      name: 'id',
      rawName: 'id',
      description: 'Image ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final animalIdParam = PathParameterObject(
      name: 'animal_id',
      rawName: 'animal_id',
      description: 'Animal ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getAnimalImage',
      context: context,
      summary: 'Get animal image',
      description: 'Gets a thumbnail of an animal image',
      tags: const {},
      isDeprecated: false,
      path: 'images/{id}/animals/{animal_id}/thumbs',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {animalIdParam, idParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String animalId, required String id, }) {
          return [r'images', id.toSimple(explode: false, allowEmpty: false, ), r'animals', animalId.toSimple(explode: false, allowEmpty: false, ), r'thumbs', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'animalId', parameter: animalIdParam),
          (normalizedName: 'id', parameter: idParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles repeated parameters in path correctly', () {
    final userParam = PathParameterObject(
      name: 'user',
      rawName: 'user',
      description: 'User ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUserPermissions',
      context: context,
      summary: 'Get user permissions',
      description: 'Gets permissions for a user',
      tags: const {},
      isDeprecated: false,
      path: 'users/{user}/permissions/{user}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {userParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String user}) {
          return [r'users', user.toSimple(explode: false, allowEmpty: false, ), r'permissions', user.toSimple(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'user', parameter: userParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles simple list of enums', () {
    final enumModel = EnumModel(
      isDeprecated: false,
      context: context,
      values: {
        const EnumEntry(value: 'RED', nameOverride: null),
        const EnumEntry(value: 'GREEN', nameOverride: null),
        const EnumEntry(value: 'BLUE', nameOverride: null),
      },
      isNullable: false,
      examples: const [],
      name: null,
      nameOverride: null,
      description: null,
      defaultValue: null,
      fallbackValue: null,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final listModel = ListModel(
      context: context,
      content: enumModel,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'colors',
      rawName: 'colors',
      description: 'List of colors',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: true,
      ),
      model: listModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByColors',
      context: context,
      summary: 'Get by colors',
      description: 'Gets data by colors',
      tags: const {},
      isDeprecated: false,
      path: '/data/{colors}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<AnonymousModel> colors}) {
          return [r'data', colors.map((e) => e.toSimple(explode: true, allowEmpty: false, )).toList().toSimple(explode: true, allowEmpty: false, alreadyEncoded: true, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'colors', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(method.optionalParameters.first.named, isTrue);
    expect(method.optionalParameters.first.required, isTrue);
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles nested list of class models', () {
    final innerModel = ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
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
    );
    final innerListModel = ListModel(
      context: context,
      content: innerModel,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final outerListModel = ListModel(
      context: context,
      content: innerListModel,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'matrix',
      rawName: 'matrix',
      description: 'Matrix of items',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: true,
      ),
      model: outerListModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getMatrix',
      context: context,
      summary: 'Get matrix',
      description: 'Gets matrix data',
      tags: const {},
      isDeprecated: false,
      path: '/data/{matrix}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<List<AnonymousModel>> matrix}) {
          throw EncodingException(r'Simple encoding does not support lists with unsupported element types for path parameter matrix');
          return [r'data'];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'matrix', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(method.optionalParameters.first.named, isTrue);
    expect(method.optionalParameters.first.required, isTrue);
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  group('tuple path parameter', () {
    Method generate(Model second) {
      final pairModel = TupleModel(
        name: null,
        elements: [
          TupleElement(
            model: IntegerModel(context: context),
            isNullable: false,
            isRequired: true,
          ),
          TupleElement(model: second, isNullable: false, isRequired: true),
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
      final pathParam = PathParameterObject(
        name: 'pair',
        rawName: 'pair',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: pairModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final operation = Operation(
        operationId: 'getPair',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: '/pairs/{pair}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      return generator.generatePathMethod(operation, [
        (normalizedName: 'pair', parameter: pathParam),
      ]);
    }

    test('encodes its positions as a list of strings', () {
      const expectedMethod = '''
        List<String> _path({required AnonymousModel pair}) {
          return [
            r'pairs',
            switch (pair) {
              (final e0, final e1) => [e0.toString(), e1],
            }.toSimple(explode: false, allowEmpty: false),
          ];
        }
      ''';

      expect(
        collapseWhitespace(
          format(
            generate(StringModel(context: context)).accept(emitter).toString(),
          ),
        ),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('throws for a position that has no text form', () {
      const expectedMethod = '''
        List<String> _path({required AnonymousModel pair}) {
          throw EncodingException(r'Simple encoding does not support tuples with complex positions for path parameter pair');
          return [r'pairs'];
        }
      ''';

      expect(
        collapseWhitespace(
          format(
            generate(BinaryModel(context: context)).accept(emitter).toString(),
          ),
        ),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  test('handles matrix encoding with list of strings', () {
    final listModel = ListModel(
      context: context,
      content: StringModel(context: context),
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'tags',
      rawName: 'tags',
      description: 'List of tags',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: listModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByTags',
      context: context,
      summary: 'Get by tags',
      description: 'Gets data by tags',
      tags: const {},
      isDeprecated: false,
      path: '/data{tags}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<String> tags}) {
          return [r'data' + tags.toMatrix(r'tags', explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'tags', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles matrix encoding with list of integers', () {
    final listModel = ListModel(
      context: context,
      content: IntegerModel(context: context),
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'ids',
      rawName: 'ids',
      description: 'List of IDs',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: true,
      ),
      model: listModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByIds',
      context: context,
      summary: 'Get by IDs',
      description: 'Gets data by IDs',
      tags: const {},
      isDeprecated: false,
      path: '/data{ids}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
      List<String> _path({required List<int> ids}) {
        return [
          r'data' +
          ids
              .map<String>((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
              .toList()
              .toMatrix(
                r'ids',
                explode: true,
                allowEmpty: false,
                alreadyEncoded: true,
              ),
        ];
      }
    ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'ids', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles matrix encoding with list of enums', () {
    final enumModel = EnumModel(
      isDeprecated: false,
      context: context,
      values: {
        const EnumEntry(value: 'ACTIVE', nameOverride: null),
        const EnumEntry(value: 'INACTIVE', nameOverride: null),
        const EnumEntry(value: 'PENDING', nameOverride: null),
      },
      isNullable: false,
      examples: const [],
      name: null,
      nameOverride: null,
      description: null,
      defaultValue: null,
      fallbackValue: null,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final listModel = ListModel(
      context: context,
      content: enumModel,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'statuses',
      rawName: 'statuses',
      description: 'List of statuses',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: true,
      ),
      model: listModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByStatuses',
      context: context,
      summary: 'Get by statuses',
      description: 'Gets data by statuses',
      tags: const {},
      isDeprecated: false,
      path: '/data{statuses}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
      List<String> _path({required List<AnonymousModel> statuses}) {
        return [
          r'data' +
          statuses
              .map<String>((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
              .toList()
              .toMatrix(
                r'statuses',
                explode: true,
                allowEmpty: false,
                alreadyEncoded: true,
              ),
        ];
      }
    ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'statuses', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test(
    'handles matrix encoding with list of class models throws at runtime',
    () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final listModel = ListModel(
        context: context,
        content: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'filters',
        rawName: 'filters',
        description: 'List of filters',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.matrix,
          explode: false,
        ),
        model: listModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getByFilters',
        context: context,
        summary: 'Get by filters',
        description: 'Gets data by filters',
        tags: const {},
        isDeprecated: false,
        path: '/data{filters}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required List<AnonymousModel> filters}) {
          throw EncodingException('Lists with complex content cannot be matrix-encoded');
          return [];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'filters', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expect(method, isA<Method>());
      expect(
        method.returns,
        TypeReference(
          (b) => b
            ..symbol = 'List'
            ..url = 'dart:core'
            ..types.add(refer('String', 'dart:core')),
        ),
      );
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    },
  );

  test('handles matrix encoding with nested list throws at runtime', () {
    final innerListModel = ListModel(
      context: context,
      content: StringModel(context: context),
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final outerListModel = ListModel(
      context: context,
      content: innerListModel,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    final pathParam = PathParameterObject(
      name: 'matrix',
      rawName: 'matrix',
      description: 'Nested list',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: outerListModel,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getByMatrix',
      context: context,
      summary: 'Get by matrix',
      description: 'Gets data by nested list',
      tags: const {},
      isDeprecated: false,
      path: '/data{matrix}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {pathParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required List<List<String>> matrix}) {
          throw EncodingException(r'Matrix encoding does not support arrays of objects or nested arrays for path parameter matrix');
          return [];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'matrix', parameter: pathParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('handles consecutive path parameters correctly', () {
    final param1 = PathParameterObject(
      name: 'integer',
      rawName: 'integer',
      description: 'Integer value',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: IntegerModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final param2 = PathParameterObject(
      name: 'string',
      rawName: 'string',
      description: 'String value',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final param3 = PathParameterObject(
      name: 'boolean',
      rawName: 'boolean',
      description: 'Boolean value',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: BooleanModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'testConsecutiveParams',
      context: context,
      summary: 'Test consecutive parameters',
      description: 'Tests path with consecutive parameters',
      tags: const {},
      isDeprecated: false,
      path: '/primitive/{integer}/{string}/{boolean}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {param1, param2, param3},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required int integer, required String string, required bool boolean, }) {
          return [r'primitive', integer.toSimple(explode: false, allowEmpty: false, ), string.toSimple(explode: false, allowEmpty: false, ), boolean.toSimple(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'integer', parameter: param1),
          (normalizedName: 'string', parameter: param2),
          (normalizedName: 'boolean', parameter: param3),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      method.returns,
      TypeReference(
        (b) => b
          ..symbol = 'List'
          ..url = 'dart:core'
          ..types.add(refer('String', 'dart:core')),
      ),
    );
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('generates valid code when path segment contains single quote '
      'and no path parameters exist', () {
    final operation = Operation(
      operationId: 'getQuoted',
      context: context,
      summary: 'Get quoted',
      description: 'Path with single quote',
      tags: const {},
      isDeprecated: false,
      path: "/it's/here",
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path() {
          return [r"it's", r'here'];
        }
      ''';

    final method = generator.generatePathMethod(operation, []);

    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('concatenates literal suffix with simple parameter in same segment', () {
    final sidParam = PathParameterObject(
      name: 'Sid',
      rawName: 'Sid',
      description: 'Account SID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'fetchAccount',
      context: context,
      summary: 'Fetch account',
      description: 'Fetches an account by SID',
      tags: const {},
      isDeprecated: false,
      path: '/2010-04-01/Accounts/{Sid}.json',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {sidParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String sid}) {
          return [r'2010-04-01', r'Accounts', sid.toSimple(explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'sid', parameter: sidParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('concatenates literal prefix with simple parameter in same segment', () {
    final idParam = PathParameterObject(
      name: 'id',
      rawName: 'id',
      description: 'Resource ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getResource',
      context: context,
      summary: 'Get resource',
      description: 'Gets a resource by prefixed ID',
      tags: const {},
      isDeprecated: false,
      path: '/resources/v1{id}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {idParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String id}) {
          return [r'resources', r'v1' + id.toSimple(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'id', parameter: idParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('concatenates literal prefix and suffix with simple parameter in same '
      'segment', () {
    final idParam = PathParameterObject(
      name: 'id',
      rawName: 'id',
      description: 'Resource ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getResource',
      context: context,
      summary: 'Get resource',
      description: 'Gets a resource with prefix and suffix',
      tags: const {},
      isDeprecated: false,
      path: '/resources/pre{id}suf',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {idParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String id}) {
          return [r'resources', r'pre' + id.toSimple(explode: false, allowEmpty: false, ) + r'suf', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'id', parameter: idParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test(
    'concatenates multiple simple parameters and literals in same segment',
    () {
      final aParam = PathParameterObject(
        name: 'a',
        rawName: 'a',
        description: 'First part',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final bParam = PathParameterObject(
        name: 'b',
        rawName: 'b',
        description: 'Second part',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getComposite',
        context: context,
        summary: 'Get composite',
        description: 'Gets a resource with multi-param mixed segment',
        tags: const {},
        isDeprecated: false,
        path: '/resources/{a}-{b}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {aParam, bParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required String a, required String b, }) {
          return [r'resources', a.toSimple(explode: false, allowEmpty: false, ) + r'-' + b.toSimple(explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'a', parameter: aParam),
            (normalizedName: 'b', parameter: bParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    },
  );

  test('Twilio example: /2010-04-01/Accounts/{Sid}.json', () {
    final sidParam = PathParameterObject(
      name: 'Sid',
      rawName: 'Sid',
      description: 'Account SID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'fetchAccount',
      context: context,
      summary: 'Fetch account',
      description: 'Fetches an account by SID',
      tags: const {},
      isDeprecated: false,
      path: '/2010-04-01/Accounts/{Sid}.json',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {sidParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String sid}) {
          return [r'2010-04-01', r'Accounts', sid.toSimple(explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'sid', parameter: sidParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('Shopify example: /admin/api/2020-10/products/{product_id}.json', () {
    final productIdParam = PathParameterObject(
      name: 'product_id',
      rawName: 'product_id',
      description: 'Product ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'deleteProduct',
      context: context,
      summary: 'Delete product',
      description: 'Deletes a product by ID',
      tags: const {},
      isDeprecated: false,
      path: '/admin/api/2020-10/products/{product_id}.json',
      method: HttpMethod.delete,
      headers: const {},
      queryParameters: const {},
      pathParameters: {productIdParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String productId}) {
          return [r'admin', r'api', r'2020-10', r'products', productId.toSimple(explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'productId', parameter: productIdParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('concatenates label parameter and literal suffix', () {
    final typeParam = PathParameterObject(
      name: 'type',
      rawName: 'type',
      description: 'Resource type',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.label,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getResource',
      context: context,
      summary: 'Get resource',
      description: 'Gets a resource by type',
      tags: const {},
      isDeprecated: false,
      path: '/resources/{type}.json',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {typeParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String type}) {
          return [r'resources', type.toLabel(explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'type', parameter: typeParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('concatenates matrix parameter and literal suffix', () {
    final rolesParam = PathParameterObject(
      name: 'roles',
      rawName: 'roles',
      description: 'User roles',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.matrix,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getResource',
      context: context,
      summary: 'Get resource',
      description: 'Gets a resource by roles',
      tags: const {},
      isDeprecated: false,
      path: '/resources/{roles}.json',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {rolesParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String roles}) {
          return [r'resources', roles.toMatrix(r'roles', explode: false, allowEmpty: false, ) + r'.json', ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'roles', parameter: rolesParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  test('pure literal segments are unchanged with parameters present', () {
    final idParam = PathParameterObject(
      name: 'id',
      rawName: 'id',
      description: 'User ID',
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: const PathParameterStyle(
        encoding: PathParameterEncoding.simple,
        explode: false,
      ),
      model: StringModel(context: context),
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    final operation = Operation(
      operationId: 'getUser',
      context: context,
      summary: 'Get user',
      description: 'Gets a user',
      tags: const {},
      isDeprecated: false,
      path: '/Accounts.json/users/{id}',
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: {idParam},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      cookieParameters: const {},
      nameOverride: null,
      requestBody: null,
    );

    const expectedMethod = '''
        List<String> _path({required String id}) {
          return [r'Accounts.json', r'users', id.toSimple(explode: false, allowEmpty: false, ), ];
        }
      ''';

    final pathParameters =
        <({String normalizedName, PathParameterObject parameter})>[
          (normalizedName: 'id', parameter: idParam),
        ];

    final method = generator.generatePathMethod(operation, pathParameters);

    expect(method, isA<Method>());
    expect(
      collapseWhitespace(format(method.accept(emitter).toString())),
      collapseWhitespace(format(expectedMethod)),
    );
  });

  group('trailing slash preservation', () {
    test('preserves trailing slash for path without parameters '
        'by adding empty segment', () {
      final operation = Operation(
        operationId: 'listSpaces',
        context: context,
        summary: 'List spaces',
        description: 'Lists all spaces',
        tags: const {},
        isDeprecated: false,
        path: '/api/mobile/protected/spaces/',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
          List<String> _path() {
            return [r'api', r'mobile', r'protected', r'spaces', r''];
          }
        ''';

      final method = generator.generatePathMethod(operation, []);

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('preserves trailing slash for path with parameters '
        'by adding empty segment after parameter', () {
      final pathParam = PathParameterObject(
        name: 'slug',
        rawName: 'slug',
        description: 'Keeper slug',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getKeeperBySlug',
        context: context,
        summary: 'Get keeper by slug',
        description: 'Gets a keeper by slug',
        tags: const {},
        isDeprecated: false,
        path: '/api/mobile/protected/spaces/keeper/{slug}/',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
          List<String> _path({required String slug}) {
            return [r'api', r'mobile', r'protected', r'spaces', r'keeper', slug.toSimple(explode: false, allowEmpty: false, ), r'', ];
          }
        ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'slug', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('does not add trailing segment for path without trailing slash '
        'and no parameters', () {
      final operation = Operation(
        operationId: 'getUsers',
        context: context,
        summary: 'Get users',
        description: 'Gets a list of users',
        tags: const {},
        isDeprecated: false,
        path: '/users',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: const {},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
          List<String> _path() {
            return [r'users'];
          }
        ''';

      final method = generator.generatePathMethod(operation, []);

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('does not add trailing segment for path without trailing slash '
        'and with parameters', () {
      final pathParam = PathParameterObject(
        name: 'userId',
        rawName: 'userId',
        description: 'User ID',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getUser',
        context: context,
        summary: 'Get user',
        description: 'Gets a user by ID',
        tags: const {},
        isDeprecated: false,
        path: '/users/{userId}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        cookieParameters: const {},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
          List<String> _path({required String userId}) {
            return [r'users', userId.toSimple(explode: false, allowEmpty: false, ), ];
          }
        ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'userId', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expect(method, isA<Method>());
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  group('empty segment preservation', () {
    Operation operationWithPath(
      String path, {
      Set<PathParameterObject> pathParameters = const {},
    }) => Operation(
      operationId: 'getReport',
      context: context,
      summary: null,
      description: null,
      tags: const {},
      isDeprecated: false,
      path: path,
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: pathParameters,
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    test('keeps empty segment between literals without parameters', () {
      const expectedMethod = '''
          List<String> _path() {
            return [r'reports', r'', r'weekly'];
          }
        ''';

      final method = generator.generatePathMethod(
        operationWithPath('/reports//weekly'),
        [],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('keeps empty segment before a parameter segment', () {
      final idParam = PathParameterObject(
        name: 'id',
        rawName: 'id',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      const expectedMethod = '''
          List<String> _path({required String id}) {
            return [r'reports', r'', r'daily', id.toSimple(explode: false, allowEmpty: false, ), ];
          }
        ''';

      final method = generator.generatePathMethod(
        operationWithPath('/reports//daily/{id}', pathParameters: {idParam}),
        [(normalizedName: 'id', parameter: idParam)],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('keeps empty first segment of a path starting with two slashes', () {
      const expectedMethod = '''
          List<String> _path() {
            return [r'', r'reports'];
          }
        ''';

      final method = generator.generatePathMethod(
        operationWithPath('//reports'),
        [],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('keeps both empty segments of a path ending with two slashes', () {
      const expectedMethod = '''
          List<String> _path() {
            return [r'reports', r'', r''];
          }
        ''';

      final method = generator.generatePathMethod(
        operationWithPath('/reports//'),
        [],
      );

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('returns no segments for the root path', () {
      const expectedMethod = '''
          List<String> _path() {
            return [];
          }
        ''';

      final method = generator.generatePathMethod(operationWithPath('/'), []);

      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  group('literal text that a raw string cannot hold', () {
    PathParameterObject simpleParam(String name, Model model) =>
        PathParameterObject(
          name: name,
          rawName: name,
          description: null,
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.simple,
            explode: false,
          ),
          model: model,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

    Operation operationWithPath(
      String path,
      Set<PathParameterObject> pathParameters,
    ) => Operation(
      operationId: 'getInterface',
      context: context,
      summary: null,
      description: null,
      tags: const {},
      isDeprecated: false,
      path: path,
      method: HttpMethod.get,
      headers: const {},
      queryParameters: const {},
      pathParameters: pathParameters,
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    String emitInClass(Method method) {
      final clazz = Class(
        (b) => b
          ..name = 'Temp'
          ..methods.add(method),
      );
      final library = Library((b) => b..body.add(clazz));
      return format(library.accept(emitter).toString());
    }

    test('interpolates parameters into text with both quote kinds', () {
      final nameParam = simpleParam('name', StringModel(context: context));
      final typeParam = simpleParam('type', StringModel(context: context));

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String name, required String type}) {
            return [
              'interfaces[name=\'${name.toSimple(explode: false, allowEmpty: false)}\'][type="${type.toSimple(explode: false, allowEmpty: false)}"]',
              r'status',
            ];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath(
          '''/interfaces[name='{name}'][type="{type}"]/status''',
          {nameParam, typeParam},
        ),
        [
          (normalizedName: 'name', parameter: nameParam),
          (normalizedName: 'type', parameter: typeParam),
        ],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('interpolates a parameter into text with a line break', () {
      final nameParam = simpleParam('name', StringModel(context: context));

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String name}) {
            return ['line\nbreak${name.toSimple(explode: false, allowEmpty: false)}'];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath('/line\nbreak{name}', {nameParam}),
        [(normalizedName: 'name', parameter: nameParam)],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('escapes dollars and backslashes in text with both quote kinds', () {
      final nameParam = simpleParam('name', StringModel(context: context));

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String name}) {
            return ['it\'s\$5\\"${name.toSimple(explode: false, allowEmpty: false)}\$a\\b'];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath(r'''/it's$5\"{name}$a\b''', {nameParam}),
        [(normalizedName: 'name', parameter: nameParam)],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('interpolates the null check of a nullable parameter', () {
      final nameParam = simpleParam(
        'name',
        AliasModel(
          name: null,
          model: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      );

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String? name}) {
            return ['it\'s"${(name == null ? r'' : name.toSimple(explode: false, allowEmpty: false))}'];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath('''/it's"{name}''', {nameParam}),
        [(normalizedName: 'name', parameter: nameParam)],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('keeps an undeclared placeholder as text next to a parameter', () {
      final nameParam = simpleParam('name', StringModel(context: context));

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String name}) {
            return ['it\'s"{missing}${name.toSimple(explode: false, allowEmpty: false)}'];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath('''/it's"{missing}{name}''', {nameParam}),
        [(normalizedName: 'name', parameter: nameParam)],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });

    test('keeps text with only dollars and backslashes in a raw string', () {
      final nameParam = simpleParam('name', StringModel(context: context));

      const expectedMethod = r"""
        class Temp {
          List<String> _path({required String name}) {
            return [r'$5\' + name.toSimple(explode: false, allowEmpty: false)];
          }
        }
      """;

      final method = generator.generatePathMethod(
        operationWithPath(r'/$5\{name}', {nameParam}),
        [(normalizedName: 'name', parameter: nameParam)],
      );

      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expectedMethod)),
      );
    });
  });

  group('throw-producing simple parameter with literal suffix', () {
    void expectMethodMatches(Method method, String expected) {
      expect(
        collapseWhitespace(format(method.accept(emitter).toString())),
        collapseWhitespace(format(expected)),
      );
    }

    test('nullable NeverModel emits the empty path before its suffix', () {
      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: NeverModel(context: context, isNullable: true),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generatePathMethod(operation, [
        (normalizedName: 'p', parameter: pathParam),
      ]);

      const expectedMethod = '''
        List<String> _path({required Never? p}) {
          return [r'r', (p == null ? r'' : throw EncodingException(r'Simple encoding does not support never-typed values for path parameter p')) + r'.json'];
        }
      ''';
      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with complex value type and literal suffix '
        'emits throw statement without concatenation', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map of complex values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Reproduces map+suffix bug',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, AnonymousModel> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with ListModel value type and literal suffix '
        'emits throw statement without concatenation', () {
      final listValueModel = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final mapModel = MapModel(
        context: context,
        valueModel: listValueModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map with list values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of list values with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, List<String>> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with OneOfModel value type and literal suffix '
        'emits throw statement (composite has mixed encoding shape)', () {
      final oneOfModel = OneOfModel(
        isDeprecated: false,
        name: 'StringOrInt',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (
            discriminatorValue: null,
            model: ClassModel(
              isDeprecated: false,
              context: context,
              properties: const [],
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
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final mapModel = MapModel(
        context: context,
        valueModel: oneOfModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map with oneOf values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of oneOf values with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {pathParam.model, oneOfModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, StringOrInt> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with AllOfModel value type and literal suffix '
        'emits throw statement', () {
      final allOfModel = AllOfModel(
        isDeprecated: false,
        name: 'CombinedObject',
        models: [
          ClassModel(
            isDeprecated: false,
            context: context,
            properties: const [],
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
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );
      final mapModel = MapModel(
        context: context,
        valueModel: allOfModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map with allOf values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of allOf values with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {pathParam.model, allOfModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, CombinedObject> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with String value type and literal suffix '
        'still concatenates correctly (regression guard)', () {
      final mapModel = MapModel(
        context: context,
        valueModel: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map of string values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of strings with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/x/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, String> m}) {
          return [
            r'x',
            m
                    .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                    .toSimple(explode: false, allowEmpty: false) +
                r'.json',
          ];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with AnyModel value type and literal suffix '
        'concatenates correctly (regression — AnyModel is supported)', () {
      final mapModel = MapModel(
        context: context,
        valueModel: AnyModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map of any values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of any-typed values with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, Object?> m}) {
          return [
            r'r',
            Map.fromEntries(
                  m.entries
                      .where((e) => e.value != null)
                      .map(
                        (e) => MapEntry(
                          e.key,
                          PropertyValue.scalar(
                            encodeUnknownFlatScalar(
                              e.value!,
                              context: r'map parameter value',
                            ),
                          ),
                        ),
                      ),
                )
                    .toSimple(explode: false, allowEmpty: false) +
                r'.json',
          ];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test(
      'MapModel with OneOfModel of all-simple members and literal '
      'suffix emits throw (composite has shape simple but encoder rejects)',
      () {
        final oneOfModel = OneOfModel(
          isDeprecated: false,
          name: 'StringOrIntSimple',
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: IntegerModel(context: context)),
          ],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        final mapModel = MapModel(
          context: context,
          valueModel: oneOfModel,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final pathParam = PathParameterObject(
          name: 'm',
          rawName: 'm',
          description: 'Map with all-simple oneOf values',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.simple,
            explode: false,
          ),
          model: mapModel,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final operation = Operation(
          operationId: 'getR',
          context: context,
          summary: 'Get R',
          description: 'Map of all-simple oneOf values with suffix',
          tags: const {},
          isDeprecated: false,
          path: '/r/{m}.json',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: {pathParam},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          cookieParameters: const {},
          nameOverride: null,
          requestBody: null,
        );

        nameManager.prime(
          models: {pathParam.model, oneOfModel},
          requestBodies: const [],
          responses: const [],
          operations: const [],
          tags: const [],
          servers: const [],
        );

        const expectedMethod = '''
        List<String> _path({required Map<String, StringOrIntSimple> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

        final pathParameters =
            <({String normalizedName, PathParameterObject parameter})>[
              (normalizedName: 'm', parameter: pathParam),
            ];

        final method = generator.generatePathMethod(operation, pathParameters);

        expectMethodMatches(method, expectedMethod);
      },
    );

    test(
      'MapModel with AllOfModel of all-simple members and literal '
      'suffix emits throw (composite has shape simple but encoder rejects)',
      () {
        final allOfModel = AllOfModel(
          isDeprecated: false,
          name: 'StringOnly',
          models: [StringModel(context: context)],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );
        final mapModel = MapModel(
          context: context,
          valueModel: allOfModel,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final pathParam = PathParameterObject(
          name: 'm',
          rawName: 'm',
          description: 'Map with all-simple allOf values',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.simple,
            explode: false,
          ),
          model: mapModel,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final operation = Operation(
          operationId: 'getR',
          context: context,
          summary: 'Get R',
          description: 'Map of all-simple allOf values with suffix',
          tags: const {},
          isDeprecated: false,
          path: '/r/{m}.json',
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: {pathParam},
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          cookieParameters: const {},
          nameOverride: null,
          requestBody: null,
        );

        nameManager.prime(
          models: {pathParam.model, allOfModel},
          requestBodies: const [],
          responses: const [],
          operations: const [],
          tags: const [],
          servers: const [],
        );

        const expectedMethod = '''
        List<String> _path({required Map<String, StringOnly> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

        final pathParameters =
            <({String normalizedName, PathParameterObject parameter})>[
              (normalizedName: 'm', parameter: pathParam),
            ];

        final method = generator.generatePathMethod(operation, pathParameters);

        expectMethodMatches(method, expectedMethod);
      },
    );

    test('AliasModel wrapping MapModel with complex value type and literal '
        'suffix emits throw statement without concatenation', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final aliasModel = AliasModel(
        name: 'MyMap',
        model: mapModel,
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

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Aliased map of complex values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: aliasModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Aliased map with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {aliasModel, mapModel, classModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required MyMap m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('AliasModel wrapping ListModel of nested lists and literal '
        'suffix emits throw statement without concatenation', () {
      final innerListModel = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final listModel = ListModel(
        context: context,
        content: innerListModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final aliasModel = AliasModel(
        name: 'MyList',
        model: listModel,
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

      final pathParam = PathParameterObject(
        name: 'l',
        rawName: 'l',
        description: 'Aliased list of nested lists',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: aliasModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Aliased list with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{l}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {aliasModel, listModel, innerListModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required MyList l}) {
          throw EncodingException(r'Simple encoding does not support lists with unsupported element types for path parameter l');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'l', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('matrix encoding nested arrays throw includes path parameter '
        'name', () {
      final innerListModel = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final outerListModel = ListModel(
        context: context,
        content: innerListModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Nested list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.matrix,
          explode: false,
        ),
        model: outerListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Matrix nested list',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required List<List<String>> m}) {
          throw EncodingException(r'Matrix encoding does not support arrays of objects or nested arrays for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('nullable nested matrix emits its empty marker before a suffix', () {
      final inner = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final outer = ListModel(
        context: context,
        content: inner,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: true,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final parameter = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.matrix,
          explode: false,
        ),
        model: outer,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {parameter},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      final method = generator.generatePathMethod(operation, [
        (normalizedName: 'm', parameter: parameter),
      ]);

      const expectedMethod = '''
        List<String> _path({required List<List<String>>? m}) {
          return [r'r', (m == null ? r';m' : throw EncodingException(r'Matrix encoding does not support arrays of objects or nested arrays for path parameter m')) + r'.json'];
        }
      ''';
      expectMethodMatches(method, expectedMethod);
    });

    test('matrix encoding with AliasModel-wrapped nested arrays uses '
        'rawName error message', () {
      final innerListModel = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final outerListModel = ListModel(
        context: context,
        content: innerListModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final aliasModel = AliasModel(
        name: 'NestedListAlias',
        model: outerListModel,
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

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Alias-wrapped nested list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.matrix,
          explode: false,
        ),
        model: aliasModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Matrix alias-wrapped nested list',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required NestedListAlias m}) {
          throw EncodingException(r'Matrix encoding does not support arrays of objects or nested arrays for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('matrix encoding with alias-wrapped inner list still emits '
        'rawName error message', () {
      final innerListModel = ListModel(
        context: context,
        content: StringModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final innerAlias = AliasModel(
        name: 'InnerListAlias',
        model: innerListModel,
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
      final outerListModel = ListModel(
        context: context,
        content: innerAlias,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'List with alias-wrapped inner list',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.matrix,
          explode: false,
        ),
        model: outerListModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Matrix list with alias-wrapped inner list',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required List<InnerListAlias> m}) {
          throw EncodingException(r'Matrix encoding does not support arrays of objects or nested arrays for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('MapModel with complex value type without suffix '
        'also emits throw statement', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'm',
        rawName: 'm',
        description: 'Map of complex values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Map of complex values without suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{m}',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Map<String, AnonymousModel> m}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter m');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('NeverModel with literal suffix emits throw statement '
        'without concatenation', () {
      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'Never-typed path parameter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: NeverModel(context: context, isNullable: false),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'NeverModel with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required Never p}) {
          throw EncodingException(r'Simple encoding does not support never-typed values for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('BinaryModel with literal suffix emits throw statement '
        'without concatenation', () {
      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'Binary-typed path parameter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: BinaryModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'BinaryModel with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required TonikFile p}) {
          throw EncodingException(r'Simple encoding does not support binary values for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('ListModel<NeverModel> with literal suffix emits throw statement '
        'without concatenation', () {
      final listModel = ListModel(
        context: context,
        content: NeverModel(context: context, isNullable: false),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'List of never values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: listModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'List<NeverModel> with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required List<Never> p}) {
          throw EncodingException(r'Simple encoding does not support lists with unsupported element types for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('ListModel<BinaryModel> with literal suffix emits throw statement '
        'without concatenation', () {
      final listModel = ListModel(
        context: context,
        content: BinaryModel(context: context),
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'List of binary values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: listModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'List<BinaryModel> with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({required List<TonikFile> p}) {
          throw EncodingException(r'Simple encoding does not support lists with unsupported element types for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('AliasModel(NeverModel) with literal suffix emits throw statement '
        'unwrapping at depth 1', () {
      final aliasModel = AliasModel(
        name: 'NeverAlias',
        model: NeverModel(context: context, isNullable: false),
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

      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'Aliased never value',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: aliasModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'AliasModel(NeverModel) with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {aliasModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required NeverAlias p}) {
          throw EncodingException(r'Simple encoding does not support never-typed values for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('AliasModel(AliasModel(NeverModel)) with literal suffix emits '
        'throw statement unwrapping at depth 2', () {
      final innerAlias = AliasModel(
        name: 'NeverInner',
        model: NeverModel(context: context, isNullable: false),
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
        name: 'NeverOuter',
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

      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'Doubly aliased never value',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: outerAlias,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'AliasModel(AliasModel(NeverModel)) with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {outerAlias, innerAlias},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required NeverOuter p}) {
          throw EncodingException(r'Simple encoding does not support never-typed values for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('AliasModel(AliasModel(MapModel(ClassModel))) with literal suffix '
        'emits throw statement unwrapping at depth 2', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final innerAlias = AliasModel(
        name: 'MapInner',
        model: mapModel,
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
        name: 'MapOuter',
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

      final pathParam = PathParameterObject(
        name: 'p',
        rawName: 'p',
        description: 'Doubly aliased map of complex values',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: outerAlias,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'AliasModel(AliasModel(MapModel(ClassModel))) with suffix',
        tags: const {},
        isDeprecated: false,
        path: '/r/{p}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      nameManager.prime(
        models: {outerAlias, innerAlias, mapModel, classModel},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );

      const expectedMethod = '''
        List<String> _path({required MapOuter p}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter p');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'p', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('multi-parameter same-segment with valid prefix and throwing '
        'parameter emits throw without concatenation', () {
      final goodParam = PathParameterObject(
        name: 'good',
        rawName: 'good',
        description: 'Valid string parameter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: StringModel(context: context),
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final badParam = PathParameterObject(
        name: 'badMap',
        rawName: 'badMap',
        description: 'Throw-producing map parameter',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'Multi-parameter same-segment with throwing trailing',
        tags: const {},
        isDeprecated: false,
        path: '/r/{good}-{badMap}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {goodParam, badParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = '''
        List<String> _path({
          required String good,
          required Map<String, AnonymousModel> badMap,
        }) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter badMap');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'good', parameter: goodParam),
            (normalizedName: 'badMap', parameter: badParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });

    test('preserves dollars and backslashes in rawName errors', () {
      final classModel = ClassModel(
        isDeprecated: false,
        context: context,
        properties: const [],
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
      );
      final mapModel = MapModel(
        context: context,
        valueModel: classModel,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final pathParam = PathParameterObject(
        name: 'mNorm',
        rawName: r'M-$value\name',
        description: 'Map parameter with divergent rawName',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.simple,
          explode: false,
        ),
        model: mapModel,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final operation = Operation(
        operationId: 'getR',
        context: context,
        summary: 'Get R',
        description: 'rawName divergence test',
        tags: const {},
        isDeprecated: false,
        path: r'/r/{M-$value\name}.json',
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {pathParam},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );

      const expectedMethod = r'''
        List<String> _path({required Map<String, AnonymousModel> mNorm}) {
          throw EncodingException(r'Simple encoding does not support map with complex value types for path parameter M-$value\name');
          return [r'r'];
        }
      ''';

      final pathParameters =
          <({String normalizedName, PathParameterObject parameter})>[
            (normalizedName: 'mNorm', parameter: pathParam),
          ];

      final method = generator.generatePathMethod(operation, pathParameters);

      expectMethodMatches(method, expectedMethod);
    });
  });

  group('label parameters with nested arrays', () {
    ListModel listOf(
      Model content, {
      bool isNullable = false,
      bool isContentNullable = false,
    }) => ListModel(
      context: context,
      content: content,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: isNullable,
      isContentNullable: isContentNullable,
      isReadOnly: false,
      isWriteOnly: false,
    );

    Method generatePath(String path, Model model) {
      final parameter = PathParameterObject(
        name: 'corners',
        rawName: 'corners',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final operation = Operation(
        operationId: 'getArea',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: path,
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: {parameter},
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );
      return generator.generatePathMethod(operation, [
        (normalizedName: 'corners', parameter: parameter),
      ]);
    }

    String emitInClass(Method method) {
      final clazz = Class(
        (b) => b
          ..name = 'Temp'
          ..methods.add(method),
      );
      final library = Library((b) => b..body.add(clazz));
      return format(library.accept(emitter).toString());
    }

    test('throws for an array of number arrays', () {
      final method = generatePath(
        '/areas/{corners}',
        listOf(listOf(NumberModel(context: context))),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<num>> corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('throws for an array of integer arrays', () {
      final method = generatePath(
        '/areas/{corners}',
        listOf(listOf(IntegerModel(context: context))),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<int>> corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('throws for an aliased array of aliased integer arrays', () {
      AliasModel aliasOf(String name, Model model) => AliasModel(
        name: name,
        model: model,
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
      final method = generatePath(
        '/areas/{corners}',
        aliasOf(
          'Corners',
          listOf(aliasOf('Corner', listOf(IntegerModel(context: context)))),
        ),
      );

      const expected = '''
        class Temp {
          List<String> _path({required Corners corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('throws for an array of arrays of nullable strings', () {
      final method = generatePath(
        '/areas/{corners}',
        listOf(listOf(StringModel(context: context), isContentNullable: true)),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<String?>> corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('throws for string arrays nested three levels deep', () {
      final method = generatePath(
        '/areas/{corners}',
        listOf(listOf(listOf(StringModel(context: context)))),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<List<String>>> corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('throws for a literal suffix after an array of integer arrays', () {
      final method = generatePath(
        '/areas/{corners}.json',
        listOf(listOf(IntegerModel(context: context))),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<int>> corners}) {
            throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners');
            return [r'areas'];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test(
      'nullable array of integer arrays emits its empty label before a suffix',
      () {
        final method = generatePath(
          '/areas/{corners}.json',
          listOf(listOf(IntegerModel(context: context)), isNullable: true),
        );

        const expected = '''
        class Temp {
          List<String> _path({required List<List<int>>? corners}) {
            return [r'areas', (corners == null ? r'.' : throw EncodingException(r'Label encoding does not support nested arrays of non-string items for path parameter corners')) + r'.json'];
          }
        }
      ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      },
    );

    test('encodes an array of string arrays', () {
      final method = generatePath(
        '/areas/{corners}',
        listOf(listOf(StringModel(context: context))),
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<List<String>> corners}) {
            return [
              r'areas',
              corners
                  .map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true),
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });
  });

  group('unsupported matrix and label values', () {
    ClassModel filterModel() => ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
      examples: const [],
      name: 'Filter',
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    ListModel listOf(Model content, {bool isNullable = false}) => ListModel(
      context: context,
      content: content,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: isNullable,
      isContentNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    MapModel mapOf(Model value) => MapModel(
      context: context,
      valueModel: value,
      examples: const [],
      name: null,
      nameOverride: null,
      isNullable: false,
      isValueNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    TupleModel tupleOf(Model element) => TupleModel(
      name: 'Pair',
      elements: [
        TupleElement(model: element, isNullable: false, isRequired: true),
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

    PathParameterObject pathParam(
      String name,
      Model model,
      PathParameterEncoding encoding,
    ) => PathParameterObject(
      name: name,
      rawName: name,
      description: null,
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: PathParameterStyle(encoding: encoding, explode: false),
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    String generatePath(String path, List<PathParameterObject> params) {
      final operation = Operation(
        operationId: 'exportReport',
        context: context,
        summary: null,
        description: null,
        tags: const {},
        isDeprecated: false,
        path: path,
        method: HttpMethod.get,
        headers: const {},
        queryParameters: const {},
        pathParameters: params.toSet(),
        responses: const {},
        securitySchemes: const {},
        servers: const [],
        cookieParameters: const {},
        nameOverride: null,
        requestBody: null,
      );
      final method = generator.generatePathMethod(operation, [
        for (final param in params)
          (normalizedName: param.rawName, parameter: param),
      ]);
      final clazz = Class(
        (b) => b
          ..name = 'Temp'
          ..methods.add(method),
      );
      final library = Library((b) => b..body.add(clazz));
      return collapseWhitespace(format(library.accept(emitter).toString()));
    }

    test('matrix array of objects before a literal throws as a statement', () {
      final filters = pathParam(
        'filters',
        listOf(filterModel()),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Filter> filters}) {
            throw EncodingException('Lists with complex content cannot be matrix-encoded');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('matrix alias of an array of objects before a literal throws as a '
        'statement', () {
      final filters = pathParam(
        'filters',
        AliasModel(
          name: 'Filters',
          model: listOf(filterModel()),
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required Filters filters}) {
            throw EncodingException('Lists with complex content cannot be matrix-encoded');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('matrix array of objects before another parameter throws as a '
        'statement', () {
      final filters = pathParam(
        'filters',
        listOf(filterModel()),
        PathParameterEncoding.matrix,
      );
      final extension = pathParam(
        'extension',
        StringModel(context: context),
        PathParameterEncoding.simple,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Filter> filters, required String extension}) {
            throw EncodingException('Lists with complex content cannot be matrix-encoded');
            return [r'reports', r'download'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}{extension}/download', [
          filters,
          extension,
        ]),
        collapseWhitespace(format(expected)),
      );
    });

    test('nullable matrix array of objects before a literal throws only when '
        'it is set', () {
      final filters = pathParam(
        'filters',
        listOf(filterModel(), isNullable: true),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Filter>? filters}) {
            return [r'reports', (filters == null ? r';filters' : throw EncodingException('Lists with complex content cannot be matrix-encoded')) + r'.csv'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('matrix binary value before a literal throws as a statement', () {
      final file = pathParam(
        'file',
        BinaryModel(context: context),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required TonikFile file}) {
            throw EncodingException('Binary data cannot be matrix-encoded');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{file}.csv', [file]),
        collapseWhitespace(format(expected)),
      );
    });

    test('matrix map of objects before a literal throws as a statement', () {
      final filters = pathParam(
        'filters',
        mapOf(filterModel()),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required Map<String, Filter> filters}) {
            throw EncodingException('Map with complex value types cannot be matrix-encoded.');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('matrix tuple with an object before a literal throws as a '
        'statement', () {
      final pair = pathParam(
        'pair',
        tupleOf(filterModel()),
        PathParameterEncoding.matrix,
      );

      const expected = '''
        class Temp {
          List<String> _path({required Pair pair}) {
            throw EncodingException('Tuples with complex positions cannot be matrix-encoded');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{pair}.csv', [pair]),
        collapseWhitespace(format(expected)),
      );
    });

    test('label array of objects before a literal throws as a statement', () {
      final filters = pathParam(
        'filters',
        listOf(filterModel()),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Filter> filters}) {
            throw EncodingException('Label encoding does not support arrays of complex types');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('nullable label array of objects before a literal throws only when '
        'it is set', () {
      final filters = pathParam(
        'filters',
        listOf(filterModel(), isNullable: true),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Filter>? filters}) {
            return [r'reports', (filters == null ? r'.' : throw EncodingException('Label encoding does not support arrays of complex types')) + r'.csv'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('label binary value before a literal throws as a statement', () {
      final file = pathParam(
        'file',
        BinaryModel(context: context),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required TonikFile file}) {
            throw EncodingException('Binary data cannot be label-encoded');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{file}.csv', [file]),
        collapseWhitespace(format(expected)),
      );
    });

    test('label map of objects before a literal throws as a statement', () {
      final filters = pathParam(
        'filters',
        mapOf(filterModel()),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required Map<String, Filter> filters}) {
            throw EncodingException('Map with complex value types cannot be label-encoded.');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('label array of never values before a literal throws as a '
        'statement', () {
      final filters = pathParam(
        'filters',
        listOf(NeverModel(context: context, isNullable: false)),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Never> filters}) {
            throw EncodingException('Cannot encode List<NeverModel> - this type does not permit any value.');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('nullable label array of never values before a literal throws only '
        'when it is set', () {
      final filters = pathParam(
        'filters',
        listOf(
          NeverModel(context: context, isNullable: false),
          isNullable: true,
        ),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required List<Never>? filters}) {
            return [r'reports', (filters == null ? r'.' : throw EncodingException('Cannot encode List<NeverModel> - this type does not permit any value.')) + r'.csv'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });

    test('label never value before a literal throws as a statement', () {
      final filters = pathParam(
        'filters',
        NeverModel(context: context, isNullable: false),
        PathParameterEncoding.label,
      );

      const expected = '''
        class Temp {
          List<String> _path({required Never filters}) {
            throw EncodingException('Cannot encode NeverModel - this type does not permit any value.');
            return [r'reports'];
          }
        }
      ''';
      expect(
        generatePath('/reports/{filters}.csv', [filters]),
        collapseWhitespace(format(expected)),
      );
    });
  });

  group('content parameters', () {
    const jsonContent = ContentSerialization(
      contentType: ContentType.json,
      textEncoding: TextEncoding.utf8,
      formEncoding: null,
    );

    ClassModel classModel(String name) => ClassModel(
      isDeprecated: false,
      context: context,
      properties: const [],
      examples: const [],
      name: name,
      nameOverride: null,
      description: null,
      unionKeys: const {},
      patternProperties: const [],
      additionalPropertiesPolicy: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    AliasModel nullable(Model model) => AliasModel(
      name: null,
      model: model,
      context: context,
      isNullable: true,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isReadOnly: false,
      isWriteOnly: false,
    );

    PathParameterObject contentParam({
      required String rawName,
      required Model model,
      required ContentSerialization content,
    }) => PathParameterObject(
      name: rawName,
      rawName: rawName,
      description: null,
      isRequired: true,
      isDeprecated: false,
      allowEmptyValue: false,
      serialization: content,
      model: model,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    Operation operationFor(String path, Set<PathParameterObject> params) =>
        Operation(
          operationId: 'getR',
          context: context,
          summary: null,
          description: null,
          tags: const {},
          isDeprecated: false,
          path: path,
          method: HttpMethod.get,
          headers: const {},
          queryParameters: const {},
          pathParameters: params,
          responses: const {},
          securitySchemes: const {},
          servers: const [],
          cookieParameters: const {},
          nameOverride: null,
          requestBody: null,
        );

    String emitInClass(Method method) {
      final clazz = Class(
        (b) => b
          ..name = 'Temp'
          ..methods.add(method),
      );
      final library = Library((b) => b..body.add(clazz));
      return format(library.accept(emitter).toString());
    }

    test('encodes json content as one percent-encoded segment value', () {
      final param = contentParam(
        rawName: 'filter',
        model: classModel('Filter'),
        content: jsonContent,
      );

      final method = generator.generatePathMethod(
        operationFor('/items/{filter}.json', {param}),
        [(normalizedName: 'filter', parameter: param)],
      );

      const expected = '''
        class Temp {
          List<String> _path({required Filter filter}) {
            return [
              r'items',
              jsonEncode(filter.toJson()).uriEncode(
                    allowEmpty: false,
                    textEncoding: utf8,
                  ) +
                  r'.json',
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('encodes json content of models the simple style rejects', () {
      final pet = classModel('Pet');
      final choice = contentParam(
        rawName: 'choice',
        model: OneOfModel(
          isDeprecated: false,
          context: context,
          models: [
            (discriminatorValue: null, model: StringModel(context: context)),
            (discriminatorValue: null, model: pet),
          ],
          name: 'Choice',
          discriminator: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        content: jsonContent,
      );
      final pets = contentParam(
        rawName: 'pets',
        model: ListModel(
          context: context,
          content: pet,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        content: jsonContent,
      );
      final petsByName = contentParam(
        rawName: 'petsByName',
        model: MapModel(
          name: null,
          valueModel: pet,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        content: jsonContent,
      );
      final extra = contentParam(
        rawName: 'extra',
        model: AnyModel(context: context),
        content: jsonContent,
      );

      final method = generator.generatePathMethod(
        operationFor('/r/{choice}/{pets}/{petsByName}/{extra}', {
          choice,
          pets,
          petsByName,
          extra,
        }),
        [
          (normalizedName: 'choice', parameter: choice),
          (normalizedName: 'pets', parameter: pets),
          (normalizedName: 'petsByName', parameter: petsByName),
          (normalizedName: 'extra', parameter: extra),
        ],
      );

      const expected = '''
        class Temp {
          List<String> _path({
            required Choice choice,
            required List<Pet> pets,
            required Map<String, Pet> petsByName,
            required Object? extra,
          }) {
            return [
              r'r',
              jsonEncode(
                choice.toJson(),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
              jsonEncode(
                pets.map((e) => e.toJson()).toList(),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
              jsonEncode(
                petsByName.map((k, v) => MapEntry(k, v.toJson())),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
              jsonEncode(
                encodeUnknownJson(extra, context: r'getR.extra'),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('sends JSON null for a nullable json content path parameter', () {
      final param = contentParam(
        rawName: 'filter',
        model: nullable(classModel('Filter')),
        content: jsonContent,
      );

      final method = generator.generatePathMethod(
        operationFor('/items/{filter}', {param}),
        [(normalizedName: 'filter', parameter: param)],
      );

      const expected = '''
        class Temp {
          List<String> _path({required Filter? filter}) {
            return [
              r'items',
              jsonEncode(
                filter?.toJson(),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    test('emits an empty segment for a nullable text content parameter '
        'passed null', () {
      final param = contentParam(
        rawName: 'term',
        model: nullable(StringModel(context: context)),
        content: const ContentSerialization(
          contentType: ContentType.text,
          textEncoding: TextEncoding.latin1,
          formEncoding: null,
        ),
      );

      final method = generator.generatePathMethod(
        operationFor('/search/{term}', {param}),
        [(normalizedName: 'term', parameter: param)],
      );

      const expected = '''
        class Temp {
          List<String> _path({required String? term}) {
            return [
              r'search',
              (term == null
                  ? r''
                  : term.uriEncode(allowEmpty: false, textEncoding: latin1)),
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });

    group('form content', () {
      const formContent = ContentSerialization(
        contentType: ContentType.form,
        textEncoding: TextEncoding.utf8,
        formEncoding: null,
      );

      test('percent-encodes the form string as one segment value', () {
        final param = contentParam(
          rawName: 'filter',
          model: classModel('Filter'),
          content: formContent,
        );

        final method = generator.generatePathMethod(
          operationFor('/items/{filter}', {param}),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = r'''
          class Temp {
            List<String> _path({required Filter filter}) {
              return [
                r'items',
                filter
                    .toForm(
                      '',
                      explode: true,
                      allowEmpty: true,
                      useQueryComponent: true,
                      textEncoding: utf8,
                    )
                    .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                    .join('&')
                    .uriEncode(allowEmpty: false, textEncoding: utf8),
              ];
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('emits an empty segment for a nullable form content parameter '
          'passed null', () {
        final param = contentParam(
          rawName: 'filter',
          model: nullable(classModel('Filter')),
          content: formContent,
        );

        final method = generator.generatePathMethod(
          operationFor('/items/{filter}', {param}),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = r'''
          class Temp {
            List<String> _path({required Filter? filter}) {
              return [
                r'items',
                (filter == null
                    ? r''
                    : filter
                          .toForm(
                            '',
                            explode: true,
                            allowEmpty: true,
                            useQueryComponent: true,
                            textEncoding: utf8,
                          )
                          .map((e) => e.name.isEmpty ? e.value : '${e.name}=${e.value}')
                          .join('&')
                          .uriEncode(allowEmpty: false, textEncoding: utf8)),
              ];
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      MapModel mapOfLists() => MapModel(
        name: null,
        valueModel: ListModel(
          content: StringModel(context: context),
          context: context,
          name: null,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        context: context,
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('throws for a map of lists', () {
        final param = contentParam(
          rawName: 'filter',
          model: mapOfLists(),
          content: formContent,
        );

        final method = generator.generatePathMethod(
          operationFor('/items/{filter}', {param}),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = '''
          class Temp {
            List<String> _path({required Map<String, List<String>> filter}) {
              throw EncodingException('Unsupported model type for form encoding.');
              return [r'items'];
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for a map of lists between literal text', () {
        final param = contentParam(
          rawName: 'filter',
          model: mapOfLists(),
          content: formContent,
        );

        final method = generator.generatePathMethod(
          operationFor('/items/a{filter}.json', {param}),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = '''
          class Temp {
            List<String> _path({required Map<String, List<String>> filter}) {
              throw EncodingException('Unsupported model type for form encoding.');
              return [r'items'];
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test('throws for a nullable map of lists only when it is set', () {
        final param = contentParam(
          rawName: 'filter',
          model: nullable(mapOfLists()),
          content: formContent,
        );

        final method = generator.generatePathMethod(
          operationFor('/items/{filter}', {param}),
          [(normalizedName: 'filter', parameter: param)],
        );

        const expected = '''
          class Temp {
            List<String> _path({required Map<String, List<String>>? filter}) {
              return [r'items', (filter == null ? r'' : (throw EncodingException('Unsupported model type for form encoding.')))];
            }
          }
        ''';
        expect(
          collapseWhitespace(emitInClass(method)),
          collapseWhitespace(format(expected)),
        );
      });

      test(
        'throws for a nullable map of lists between literal text only when it '
        'is set',
        () {
          final param = contentParam(
            rawName: 'filter',
            model: nullable(mapOfLists()),
            content: formContent,
          );

          final method = generator.generatePathMethod(
            operationFor('/items/a{filter}.json', {param}),
            [(normalizedName: 'filter', parameter: param)],
          );

          const expected = '''
          class Temp {
            List<String> _path({required Map<String, List<String>>? filter}) {
              return [r'items', r'a' + (filter == null ? r'' : (throw EncodingException('Unsupported model type for form encoding.'))) + r'.json'];
            }
          }
        ''';
          expect(
            collapseWhitespace(emitInClass(method)),
            collapseWhitespace(format(expected)),
          );
        },
      );
    });

    test('declares a recursive encode helper before the returned segments', () {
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
      final param = contentParam(
        rawName: 'tree',
        model: tree,
        content: jsonContent,
      );

      final method = generator.generatePathMethod(
        operationFor('/trees/{tree}', {param}),
        [(normalizedName: 'tree', parameter: param)],
      );

      const expected = r'''
        class Temp {
          List<String> _path({required Tree tree}) {
            late final Object? Function(Object?) _$encodeTree;
            _$encodeTree = (Object? raw) {
              if (raw is! Tree) {
                throw EncodingException(
                  r"Cannot encode value as Tree (at 'getR.tree'); got: "
                  '${raw.runtimeType}',
                );
              }
              final v = raw;
              return v.map((k, v) => MapEntry(k, _$encodeTree(v)));
            };
            return [
              r'trees',
              jsonEncode(
                _$encodeTree(tree),
              ).uriEncode(allowEmpty: false, textEncoding: utf8),
            ];
          }
        }
      ''';
      expect(
        collapseWhitespace(emitInClass(method)),
        collapseWhitespace(format(expected)),
      );
    });
  });
}
