import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/naming/parameter_name_normalizer.dart';
import 'package:tonik_generate/src/util/operation_parameter_defaults.dart';

void main() {
  late Context context;
  late NameManager nameManager;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
  });

  ListModel listOf(Model content) => ListModel(
    content: content,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  MapModel mapOf(Model value) => MapModel(
    valueModel: value,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  QueryParameterObject queryParameter({
    required String name,
    required Model model,
    required Object defaultValue,
  }) => QueryParameterObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: false,
    isDeprecated: false,
    allowEmptyValue: false,
    model: model,
    serialization: const QueryParameterStyle(
      encoding: QueryParameterEncoding.form,
      explode: true,
      allowReserved: false,
    ),
    context: context,
    examples: const [],
    defaultValue: defaultValue,
    nameOverride: null,
  );

  RequestHeaderObject headerParameter({
    required String name,
    required Model model,
    required Object defaultValue,
  }) => RequestHeaderObject(
    name: null,
    rawName: name,
    description: null,
    isRequired: false,
    isDeprecated: false,
    allowEmptyValue: false,
    model: model,
    serialization: const RequestHeaderStyle(
      encoding: HeaderParameterEncoding.simple,
      explode: false,
    ),
    context: context,
    examples: const [],
    defaultValue: defaultValue,
    nameOverride: null,
  );

  String generateDefaults({
    Set<QueryParameterObject> queryParameters = const {},
    Set<RequestHeaderObject> headers = const {},
  }) {
    final operation = Operation(
      operationId: 'listPets',
      context: context,
      summary: null,
      description: null,
      tags: const {},
      isDeprecated: false,
      path: '/pets',
      method: HttpMethod.get,
      headers: headers,
      queryParameters: queryParameters,
      pathParameters: const {},
      cookieParameters: const {},
      responses: const {},
      securitySchemes: const {},
      servers: const [],
      nameOverride: null,
      requestBody: null,
    );

    final defaults =
        OperationDefaultsCache(
          nameManager: nameManager,
          package: 'api',
          useImmutableCollections: true,
        ).forOperation(
          operation,
          normalizedParams: normalizeRequestParameters(
            pathParameters: const {},
            queryParameters: queryParameters,
            headers: headers,
          ),
          operationClassName: 'ListPets',
          initialReservedNames: const {},
        );

    final library = Library(
      (b) => b.body.add(
        Class(
          (b) => b
            ..name = 'ListPets'
            ..fields.addAll(defaults.fields)
            ..methods.addAll(defaults.getters),
        ),
      ),
    );
    return collapseWhitespace(
      format(library.accept(DartEmitter(useNullSafetySyntax: true)).toString()),
    );
  }

  test('list parameter default is a const immutable list', () {
    final generated = generateDefaults(
      queryParameters: {
        queryParameter(
          name: 'tags',
          model: listOf(StringModel(context: context)),
          defaultValue: const ['red'],
        ),
      },
    );

    const expected = '''
      class ListPets {
        static const IList<String> tagsDefault = IListConst(<String>[r'red']);
      }
    ''';

    expect(generated, collapseWhitespace(format(expected)));
  });

  test('map parameter default is a const immutable map', () {
    final generated = generateDefaults(
      headers: {
        headerParameter(
          name: 'counts',
          model: mapOf(IntegerModel(context: context)),
          defaultValue: const {'x': 1},
        ),
      },
    );

    const expected = '''
      class ListPets {
        static const IMap<String, int> countsDefault = IMapConst(<String, int>{
          r'x': 1,
        });
      }
    ''';

    expect(generated, collapseWhitespace(format(expected)));
  });

  test('computed list parameter default returns an immutable list', () {
    final generated = generateDefaults(
      queryParameters: {
        queryParameter(
          name: 'since',
          model: listOf(DateTimeModel(context: context)),
          defaultValue: const ['2024-01-01T00:00:00Z'],
        ),
      },
    );

    const expected = '''
      class ListPets {
        static IList<DateTime> get sinceDefault => IList(
          const <Object?>[r'2024-01-01T00:00:00Z']
              .decodeJsonList<String>(context: r'ListPets.since')
              .map((e) => e.decodeJsonDateTime(context: r'ListPets.since'))
              .toList(),
        );
      }
    ''';

    expect(generated, collapseWhitespace(format(expected)));
  });
}
