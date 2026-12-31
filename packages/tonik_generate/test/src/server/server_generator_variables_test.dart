import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/server/server_generator.dart';
import 'package:tonik_generate/src/transport/dio_backend_generator.dart';

void main() {
  late ServerGenerator generator;
  late NameManager nameManager;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    generator = ServerGenerator(
      nameManager: nameManager,
      backendGenerator: const DioBackendGenerator(),
    );
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  test('comments multiline server variable names in enum documentation', () {
    const servers = [
      Server(
        url: 'https://example.com/{region\r\nclass Injected {}\n}',
        name: null,
        variables: [
          ServerVariable(
            name: 'region\r\nclass Injected {}\n',
            defaultValue: 'eu',
            enumValues: ['eu'],
            description: null,
          ),
        ],
        description: null,
      ),
    ];

    final generatedEnum = generator.generateEnums(servers).single;
    expect(generatedEnum.docs, [
      '/// Allowed values for the region',
      '/// class Injected {}',
      '///  variable.',
    ]);
    expect(() => generator.generate(servers), returnsNormally);
  });

  test('escapes enum constants that normalize to the value field', () {
    const variable = ServerVariable(
      name: 'mode',
      defaultValue: 'value',
      enumValues: ['value', 'VALUE', '_', 'values', 'index'],
      description: null,
    );
    const servers = [
      Server(
        url: 'https://mode.example.com/{mode}',
        name: null,
        description: 'Mode server',
        variables: [variable],
      ),
    ];

    final generatedEnum = generator.generateEnums(servers).single;
    const expectedEnum = r'''
      /// Allowed values for the mode variable.
      enum ModeServerMode {
        $value(r'value'),
        $value2(r'VALUE'),
        $value3(r'_'),
        $values(r'values'),
        $index(r'index');

        const ModeServerMode(this.value);
        final String value;
      }
    ''';
    expect(
      collapseWhitespace(format(generatedEnum.accept(emitter).toString())),
      collapseWhitespace(format(expectedEnum)),
    );
    expect(generator.getNormalizedEnumValueName(variable, 'value'), r'$value');
    expect(generator.getNormalizedEnumValueName(variable, 'VALUE'), r'$value2');
    expect(generator.getNormalizedEnumValueName(variable, '_'), r'$value3');

    final serverClass = generator.generateClasses(servers)[1];
    final modeParameter = serverClass.constructors.single.optionalParameters
        .firstWhere((parameter) => parameter.name == 'mode');
    expect(
      modeParameter.defaultTo?.accept(emitter).toString(),
      r'ModeServerMode.$value',
    );
  });

  group('ServerGenerator templated URLs with enum variables', () {
    late List<Server> servers;
    late List<Class> classes;
    late List<Enum> enums;
    late Class serverClass;
    late Enum regionEnum;

    setUp(() {
      servers = [
        const Server(
          url: 'https://regional.example.com/{region}',
          name: null,
          description: 'Regional server',
          variables: [
            ServerVariable(
              name: 'region',
              defaultValue: 'us-east',
              enumValues: ['us-east', 'us-west', 'eu-central'],
              description: null,
            ),
          ],
        ),
      ];

      classes = generator.generateClasses(servers);
      enums = generator.generateEnums(servers);
      serverClass = classes[1];
      regionEnum = enums.first;
    });

    test('generates enum for constrained variable', () {
      expect(enums, hasLength(1));
      expect(regionEnum.name, 'RegionalServerRegion');
    });

    test('generates enum with value field and const constructor', () {
      final valueField = regionEnum.fields.firstWhere((f) => f.name == 'value');
      expect(valueField.type?.accept(emitter).toString(), 'String');
      expect(valueField.modifier, FieldModifier.final$);

      final enumConstructor = regionEnum.constructors.first;
      expect(enumConstructor.constant, isTrue);
      expect(enumConstructor.requiredParameters.first.name, 'value');
      expect(enumConstructor.requiredParameters.first.toThis, isTrue);
    });

    test('generates enum values with normalized names', () {
      final valueNames = regionEnum.values.map((v) => v.name).toList();
      expect(valueNames, ['usEast', 'usWest', 'euCentral']);
    });

    test('generates enum values with raw value arguments', () {
      final usEast = regionEnum.values.firstWhere((v) => v.name == 'usEast');
      expect(usEast.arguments.first.accept(emitter).toString(), "r'us-east'");
    });

    test('generates complete enum', () {
      const expectedEnum = '''
        /// Allowed values for the region variable.
        enum RegionalServerRegion {
          usEast(r'us-east'),
          usWest(r'us-west'),
          euCentral(r'eu-central');

          const RegionalServerRegion(this.value);
          final String value;
        }
      ''';

      expect(
        collapseWhitespace(format(regionEnum.accept(emitter).toString())),
        collapseWhitespace(format(expectedEnum)),
      );
    });

    test('generates server class with variable field', () {
      final regionField = serverClass.fields.firstWhere(
        (f) => f.name == 'region',
      );
      expect(
        regionField.type?.accept(emitter).toString(),
        'RegionalServerRegion',
      );
      expect(regionField.modifier, FieldModifier.final$);
    });

    test('generates constructor with enum parameter', () {
      final constructor = serverClass.constructors.first;
      final regionParam = constructor.optionalParameters.firstWhere(
        (p) => p.name == 'region',
      );
      expect(regionParam.toThis, isTrue);
      expect(regionParam.named, isTrue);
      expect(
        regionParam.defaultTo?.accept(emitter).toString(),
        'RegionalServerRegion.usEast',
      );
    });

    test('generates constructor with URL using enum value', () {
      final constructor = serverClass.constructors.first;
      final initCode = constructor.initializers.first
          .accept(emitter)
          .toString();
      expect(
        initCode,
        r"super(baseUrl: r'https://regional.example.com/' '${region.value}')",
      );
    });

    test('generates complete templated server class with enum', () {
      const expectedClass = r'''
        /// Regional server - https://regional.example.com/{region}
        class RegionalServer extends Server {
          RegionalServer({
            this.region = RegionalServerRegion.usEast,
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(
            baseUrl: r'https://regional.example.com/' '${region.value}',
          );

          final RegionalServerRegion region;
        }
      ''';

      expect(
        collapseWhitespace(format(serverClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });
  });

  group('ServerGenerator templated URLs with string variables', () {
    late List<Server> servers;
    late List<Class> classes;
    late Class serverClass;

    setUp(() {
      servers = [
        const Server(
          url: 'https://environment.example.com/{env}',
          name: null,
          description: 'Environment server',
          variables: [
            ServerVariable(
              name: 'env',
              defaultValue: 'prod',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      classes = generator.generateClasses(servers);
      serverClass = classes[1];
    });

    test('does not generate enum for unconstrained variable', () {
      final enums = generator.generateEnums(servers);
      expect(enums, isEmpty);
    });

    test('generates server class with String field', () {
      final envField = serverClass.fields.firstWhere((f) => f.name == 'env');
      expect(envField.type?.accept(emitter).toString(), 'String');
      expect(envField.modifier, FieldModifier.final$);
    });

    test('generates constructor with String parameter', () {
      final constructor = serverClass.constructors.first;
      final envParam = constructor.optionalParameters.firstWhere(
        (p) => p.name == 'env',
      );
      expect(envParam.toThis, isTrue);
      expect(envParam.named, isTrue);
      expect(envParam.defaultTo?.accept(emitter).toString(), "r'prod'");
    });

    test('generates constructor with URL using string interpolation', () {
      final constructor = serverClass.constructors.first;
      final initCode = constructor.initializers.first
          .accept(emitter)
          .toString();
      expect(
        initCode,
        r"super(baseUrl: r'https://environment.example.com/' '${env}')",
      );
    });

    test('generates complete templated server class with string variable', () {
      const expectedClass = r'''
        /// Environment server - https://environment.example.com/{env}
        class EnvironmentServer extends Server {
          EnvironmentServer({
            this.env = r'prod',
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(baseUrl: r'https://environment.example.com/' '${env}');

          final String env;
        }
      ''';

      expect(
        collapseWhitespace(format(serverClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });
  });

  test('uses a string variable directly when it is the whole URL', () {
    final serverClass = generator.generateClasses(const [
      Server(
        url: '{endpoint}',
        name: null,
        description: null,
        variables: [
          ServerVariable(
            name: 'endpoint',
            defaultValue: 'https://search.example.com',
            enumValues: null,
            description: null,
          ),
        ],
      ),
    ])[1];

    expect(
      collapseWhitespace(format(serverClass.accept(emitter).toString())),
      collapseWhitespace(
        format('''
        /// Server - {endpoint}
        class AnonymousServer extends Server {
          AnonymousServer({
            this.endpoint = r'https://search.example.com',
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(baseUrl: endpoint);

          final String endpoint;
        }
      '''),
      ),
    );
  });

  test('uses an enum variable value directly when it is the whole URL', () {
    final serverClass = generator.generateClasses(const [
      Server(
        url: '{endpoint}',
        name: null,
        description: null,
        variables: [
          ServerVariable(
            name: 'endpoint',
            defaultValue: 'https://search.example.com',
            enumValues: [
              'https://search.example.com',
              'https://test.example.com',
            ],
            description: null,
          ),
        ],
      ),
    ])[1];

    expect(
      collapseWhitespace(format(serverClass.accept(emitter).toString())),
      collapseWhitespace(
        format('''
        /// Server - {endpoint}
        class AnonymousServer extends Server {
          AnonymousServer({
            this.endpoint =
                AnonymousServerEndpoint.httpsSlashSlashSearchExampleCom,
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(baseUrl: endpoint.value);

          final AnonymousServerEndpoint endpoint;
        }
      '''),
      ),
    );
  });

  group('ServerGenerator with multiple variables', () {
    late List<Server> servers;
    late List<Class> classes;
    late List<Enum> enums;
    late Class serverClass;

    setUp(() {
      servers = [
        const Server(
          url: 'https://configurable.example.com/{host}:{port}/api',
          name: null,
          description: 'Configurable server',
          variables: [
            ServerVariable(
              name: 'host',
              defaultValue: 'localhost',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'port',
              defaultValue: '8080',
              enumValues: ['8080', '8443'],
              description: null,
            ),
          ],
        ),
      ];

      classes = generator.generateClasses(servers);
      enums = generator.generateEnums(servers);
      serverClass = classes[1];
    });

    test('generates enum only for constrained variable', () {
      expect(enums, hasLength(1));
      expect(enums.first.name, 'ConfigurableServerPort');
    });

    test('generates enum with numeric values converted to words', () {
      final portEnum = enums.first;
      final valueNames = portEnum.values.map((v) => v.name).toList();
      expect(valueNames, [
        'eightThousandEighty',
        'eightThousandFourHundredFortyThree',
      ]);
    });

    test('generates fields for both variables', () {
      final hostField = serverClass.fields.firstWhere((f) => f.name == 'host');
      expect(hostField.type?.accept(emitter).toString(), 'String');
      expect(hostField.modifier, FieldModifier.final$);

      final portField = serverClass.fields.firstWhere((f) => f.name == 'port');
      expect(
        portField.type?.accept(emitter).toString(),
        'ConfigurableServerPort',
      );
      expect(portField.modifier, FieldModifier.final$);
    });

    test('generates constructor with mixed parameter types', () {
      final constructor = serverClass.constructors.first;

      final hostParam = constructor.optionalParameters.firstWhere(
        (p) => p.name == 'host',
      );
      expect(hostParam.toThis, isTrue);
      expect(hostParam.defaultTo?.accept(emitter).toString(), "r'localhost'");

      final portParam = constructor.optionalParameters.firstWhere(
        (p) => p.name == 'port',
      );
      expect(portParam.toThis, isTrue);
      expect(
        portParam.defaultTo?.accept(emitter).toString(),
        'ConfigurableServerPort.eightThousandEighty',
      );
    });

    test('generates URL with mixed interpolation', () {
      final constructor = serverClass.constructors.first;
      final initCode = constructor.initializers.first
          .accept(emitter)
          .toString();
      expect(
        initCode,
        r"super(baseUrl: r'https://configurable.example.com/' '${host}' r':' '${port.value}' r'/api')",
      );
    });

    test('generates complete server class with multiple variables', () {
      const expectedClass = r'''
        /// Configurable server - https://configurable.example.com/{host}:{port}/api
        class ConfigurableServer extends Server {
          ConfigurableServer({
            this.host = r'localhost',
            this.port = ConfigurableServerPort.eightThousandEighty,
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(
            baseUrl: r'https://configurable.example.com/' '${host}' r':' '${port.value}' r'/api',
          );

          final String host;
          final ConfigurableServerPort port;
        }
      ''';

      expect(
        collapseWhitespace(format(serverClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });
  });

  group('ServerGenerator enum variable with default not in enum values', () {
    late List<Server> servers;

    setUp(() {
      servers = [
        const Server(
          url: 'https://regional.example.com/{region}',
          name: null,
          description: 'Regional server',
          variables: [
            ServerVariable(
              name: 'region',
              defaultValue: 'staging',
              enumValues: ['us-east', 'us-west', 'eu-central'],
              description: null,
            ),
          ],
        ),
      ];
    });

    test('generates server class with required enum parameter', () {
      final serverClass = generator.generateClasses(servers)[1];

      const expectedClass = r'''
        /// Regional server - https://regional.example.com/{region}
        class RegionalServer extends Server {
          RegionalServer({
            required this.region,
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(
            baseUrl: r'https://regional.example.com/' '${region.value}',
          );

          final RegionalServerRegion region;
        }
      ''';

      expect(
        collapseWhitespace(format(serverClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });

    test('generates enum with declared values only', () {
      final regionEnum = generator.generateEnums(servers).single;

      const expectedEnum = '''
        /// Allowed values for the region variable.
        enum RegionalServerRegion {
          usEast(r'us-east'),
          usWest(r'us-west'),
          euCentral(r'eu-central');

          const RegionalServerRegion(this.value);
          final String value;
        }
      ''';

      expect(
        collapseWhitespace(format(regionEnum.accept(emitter).toString())),
        collapseWhitespace(format(expectedEnum)),
      );
    });

    test('keeps default for sibling enum variable with member default', () {
      final mixedServers = [
        const Server(
          url: 'https://mixed.example.com/{region}:{port}',
          name: null,
          description: 'Mixed server',
          variables: [
            ServerVariable(
              name: 'region',
              defaultValue: 'staging',
              enumValues: ['us-east', 'us-west'],
              description: null,
            ),
            ServerVariable(
              name: 'port',
              defaultValue: '443',
              enumValues: ['443', '8443'],
              description: null,
            ),
          ],
        ),
      ];

      final serverClass = generator.generateClasses(mixedServers)[1];

      const expectedClass = r'''
        /// Mixed server - https://mixed.example.com/{region}:{port}
        class MixedServer extends Server {
          MixedServer({
            required this.region,
            this.port = MixedServerPort.fourHundredFortyThree,
            super.serverConfig = const ServerConfig<Dio>(),
          }) : super(
            baseUrl: r'https://mixed.example.com/' '${region.value}' r':' '${port.value}',
          );

          final MixedServerRegion region;
          final MixedServerPort port;
        }
      ''';

      expect(
        collapseWhitespace(format(serverClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });
  });

  group('ServerGenerator mixed templated and static servers', () {
    late List<Server> servers;
    late List<Class> classes;

    setUp(() {
      servers = [
        const Server(
          url: 'https://production.example.com',
          name: null,
          description: 'Production',
          variables: [],
        ),
        const Server(
          url: 'https://dynamic.example.com/{env}',
          name: null,
          description: 'Dynamic',
          variables: [
            ServerVariable(
              name: 'env',
              defaultValue: 'staging',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      classes = generator.generateClasses(servers);
    });

    test('generates static server without variable fields', () {
      final productionClass = classes[1];
      // Static server should have no fields (variables).
      expect(productionClass.fields, isEmpty);
    });

    test('generates templated server with variable field', () {
      final dynamicClass = classes[2];
      expect(dynamicClass.fields, hasLength(1));
      expect(dynamicClass.fields.first.name, 'env');
    });

    test('generates static server constructor without variable params', () {
      final productionClass = classes[1];
      final constructor = productionClass.constructors.first;
      final paramNames = constructor.optionalParameters
          .map((p) => p.name)
          .toList();
      expect(paramNames, ['serverConfig']);
    });

    test('generates templated server constructor with variable params', () {
      final dynamicClass = classes[2];
      final constructor = dynamicClass.constructors.first;
      final paramNames = constructor.optionalParameters
          .map((p) => p.name)
          .toList();
      expect(paramNames, ['env', 'serverConfig']);
    });
  });

  group('ServerGenerator full output', () {
    test('generates file with enum and templated server class', () {
      final servers = [
        const Server(
          url: 'https://regional.example.com/{region}:{port}',
          name: null,
          description: 'Regional server',
          variables: [
            ServerVariable(
              name: 'region',
              defaultValue: 'us-east',
              enumValues: ['us-east', 'us-west', 'eu-central'],
              description: null,
            ),
            ServerVariable(
              name: 'port',
              defaultValue: '443',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      final result = generator.generate(servers);
      expect(
        result.code,
        contains('// Generated code - do not modify by hand'),
      );
      expect(result.code, contains("import 'package:dio/dio.dart'"));
      expect(
        result.code,
        contains("import 'package:tonik_util/tonik_util.dart'"),
      );
      expect(result.code, contains('enum RegionalServerRegion'));
      expect(result.code, contains("usEast(r'us-east')"));
      expect(result.code, contains("usWest(r'us-west')"));
      expect(result.code, contains("euCentral(r'eu-central')"));
      expect(result.code, contains('const RegionalServerRegion(this.value)'));
      expect(result.code, contains('class RegionalServer extends Server'));
      expect(
        result.code,
        contains('this.region = RegionalServerRegion.usEast'),
      );
      expect(result.code, contains("this.port = r'443'"));
      expect(result.code, contains('final RegionalServerRegion region'));
      expect(
        collapseWhitespace(result.code),
        contains(
          r"r'https://regional.example.com/' '${region.value}' r':' '${port}'",
        ),
      );
    });
  });

  group('keyword variable names', () {
    test('escapes keyword variable name in field and constructor', () {
      final servers = [
        const Server(
          url: 'https://{class}.example.com',
          name: null,
          description: 'Keyword server',
          variables: [
            ServerVariable(
              name: 'class',
              defaultValue: 'prod',
              enumValues: ['prod', 'staging'],
              description: null,
            ),
          ],
        ),
      ];

      final classes = generator.generateClasses(servers);
      final serverClass = classes[1];
      final code = format(serverClass.accept(emitter).toString());

      expect(code, contains(r'this.$class'));
      expect(code, contains(r'$class'));
      expect(code, contains(r'${$class.value}'));
    });

    test('escapes default variable name without enum', () {
      final servers = [
        const Server(
          url: 'https://api.example.com/{default}',
          name: null,
          description: 'Default server',
          variables: [
            ServerVariable(
              name: 'default',
              defaultValue: 'v1',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      final classes = generator.generateClasses(servers);
      final serverClass = classes[1];
      final code = format(serverClass.accept(emitter).toString());

      expect(code, contains(r"this.$default = r'v1'"));
      expect(code, contains(r'final String $default'));
      expect(code, contains(r'${$default}'));
    });
  });

  group('hostile variable names', () {
    test('uses unique fallback and normalized names within one server', () {
      final servers = [
        const Server(
          url: 'https://{_}.{❤️}.example.com/{api-version}/{api_version}',
          name: null,
          description: 'Hostile variable server',
          variables: [
            ServerVariable(
              name: '_',
              defaultValue: 'one',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: '❤️',
              defaultValue: 'two',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'api-version',
              defaultValue: 'v1',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'api_version',
              defaultValue: 'v2',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      final serverClass = generator.generateClasses(servers)[1];
      final fieldNames = serverClass.fields.map((field) => field.name).toList();

      expect(fieldNames, ['field', 'field2', 'apiVersion', 'apiVersion2']);
      expect(
        serverClass.constructors.single.optionalParameters
            .map((parameter) => parameter.name)
            .toList(),
        [...fieldNames, 'serverConfig'],
      );
    });

    test('does not shadow members of the generated base server', () {
      final servers = [
        const Server(
          url: 'https://{baseUrl}.{serverConfig}.example.com/{dio}/{close}',
          name: null,
          description: 'Inherited member collision server',
          variables: [
            ServerVariable(
              name: 'baseUrl',
              defaultValue: 'base',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'serverConfig',
              defaultValue: 'config',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'dio',
              defaultValue: 'client',
              enumValues: null,
              description: null,
            ),
            ServerVariable(
              name: 'close',
              defaultValue: 'shutdown',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      final serverClass = generator.generateClasses(servers)[1];
      final fieldNames = serverClass.fields.map((field) => field.name).toList();
      final parameterNames = serverClass.constructors.single.optionalParameters
          .map((parameter) => parameter.name)
          .toList();

      expect(fieldNames, [r'$baseUrl', r'$serverConfig', r'$dio', r'$close']);
      expect(parameterNames, [
        r'$baseUrl',
        r'$serverConfig',
        r'$dio',
        r'$close',
        'serverConfig',
      ]);
    });
  });

  group('ServerGenerator templated URLs with empty url template', () {
    test('resolves empty URL when no placeholders are present', () {
      final servers = [
        const Server(
          url: '',
          name: null,
          description: 'Empty url',
          variables: [
            ServerVariable(
              name: 'env',
              defaultValue: 'prod',
              enumValues: null,
              description: null,
            ),
          ],
        ),
      ];

      final classes = generator.generateClasses(servers);
      final serverClass = classes[1];
      final initializer = serverClass.constructors.first.initializers.first;

      expect(
        initializer.accept(emitter).toString(),
        "super(baseUrl: origin.resolve('').toString())",
      );
    });
  });
}
