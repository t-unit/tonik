import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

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

  ListModel emptyList({String? name}) => ListModel(
    content: NeverModel(context: context, isNullable: false),
    context: context,
    examples: const [],
    name: name,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  String generateOneOf(ListModel list) {
    final classes =
        OneOfGenerator(
          nameManager: nameManager,
          package: 'example',
          stableModelSorter: StableModelSorter(),
          useImmutableCollections: true,
        ).generateClasses(
          OneOfModel(
            name: 'Roles',
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (discriminatorValue: null, model: list),
            ],
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
        );
    final baseClass = classes.firstWhere((c) => c.name == 'Roles');
    return collapseWhitespace(format(baseClass.accept(emitter).toString()));
  }

  String generateAnyOf(ListModel list) {
    final generated =
        AnyOfGenerator(
          nameManager: nameManager,
          package: 'example',
          stableModelSorter: StableModelSorter(),
          useImmutableCollections: true,
        ).generateClass(
          AnyOfModel(
            name: 'Roles',
            models: [
              (discriminatorValue: null, model: IntegerModel(context: context)),
              (discriminatorValue: null, model: list),
            ],
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
        );
    return collapseWhitespace(format(generated.accept(emitter).toString()));
  }

  String generateAllOf(ListModel list) {
    final generated =
        AllOfGenerator(
          nameManager: nameManager,
          package: 'example',
          stableModelSorter: StableModelSorter(),
          useImmutableCollections: true,
        ).generateClass(
          AllOfModel(
            name: 'Roles',
            models: [list],
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
        );
    return collapseWhitespace(format(generated.accept(emitter).toString()));
  }

  test('oneOf fromSimple wraps an inline always-empty list', () {
    const expectedMethod = '''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        try {
          return RolesList(
            IList(
              value
                  .decodeSimpleStringList(context: r'Roles', isHeader: isHeader)
                  .map(
                    (e) => throw SimpleDecodingException(
                      'Cannot decode List<NeverModel> - this type does not permit any value.',
                    ),
                  )
                  .toList(),
            ),
          );
        } on DecodingException catch (_) {
        } on FormatException catch (_) {}
        try {
          return RolesString(value.decodeSimpleString(context: r'Roles'));
        } on DecodingException catch (_) {
        } on FormatException catch (_) {}
        throw SimpleDecodingException(r'Invalid simple value for Roles');
      }
    ''';

    expect(
      generateOneOf(emptyList()),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('oneOf fromSimple wraps a named always-empty list', () {
    const expectedMethod = '''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        try {
          return RolesEmptyList(
            IList(
              value
                  .decodeSimpleStringList(context: r'Roles', isHeader: isHeader)
                  .map(
                    (e) => throw SimpleDecodingException(
                      'Cannot decode List<NeverModel> - this type does not permit any value.',
                    ),
                  )
                  .toList(),
            ),
          );
        } on DecodingException catch (_) {
        } on FormatException catch (_) {}
        try {
          return RolesString(value.decodeSimpleString(context: r'Roles'));
        } on DecodingException catch (_) {
        } on FormatException catch (_) {}
        throw SimpleDecodingException(r'Invalid simple value for Roles');
      }
    ''';

    expect(
      generateOneOf(emptyList(name: 'EmptyList')),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('anyOf fromSimple wraps an inline always-empty list', () {
    const expectedMethod = r'''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        int? _$decodedint;
        try {
          _$decodedint = value.decodeSimpleInt(context: r'Roles');
        } on Object catch (_) {
          _$decodedint = null;
        }

        IList<Never>? _$decodediList;
        try {
          _$decodediList = IList(
            value
                .decodeSimpleStringList(context: r'Roles', isHeader: isHeader)
                .map(
                  (e) => throw SimpleDecodingException(
                    'Cannot decode List<NeverModel> - this type does not permit any value.',
                  ),
                )
                .toList(),
          );
        } on Object catch (_) {
          _$decodediList = null;
        }

        if (_$decodedint == null && _$decodediList == null) {
          throw SimpleDecodingException(
            r'Invalid simple value for Roles: all variants failed to decode',
          );
        }
        return Roles(int: _$decodedint, iList: _$decodediList);
      }
    ''';

    expect(
      generateAnyOf(emptyList()),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('anyOf fromSimple wraps a named always-empty list', () {
    const expectedMethod = r'''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        int? _$decodedint;
        try {
          _$decodedint = value.decodeSimpleInt(context: r'Roles');
        } on Object catch (_) {
          _$decodedint = null;
        }

        EmptyList? _$decodedemptyList;
        try {
          _$decodedemptyList = IList(
            value
                .decodeSimpleStringList(context: r'Roles', isHeader: isHeader)
                .map(
                  (e) => throw SimpleDecodingException(
                    'Cannot decode List<NeverModel> - this type does not permit any value.',
                  ),
                )
                .toList(),
          );
        } on Object catch (_) {
          _$decodedemptyList = null;
        }

        if (_$decodedint == null && _$decodedemptyList == null) {
          throw SimpleDecodingException(
            r'Invalid simple value for Roles: all variants failed to decode',
          );
        }
        return Roles(int: _$decodedint, emptyList: _$decodedemptyList);
      }
    ''';

    expect(
      generateAnyOf(emptyList(name: 'EmptyList')),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('allOf fromSimple wraps an inline always-empty list', () {
    const expectedMethod = '''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        return Roles(
          iList: IList(
            value
                .decodeSimpleStringList(context: r'Roles.iList', isHeader: isHeader)
                .map(
                  (e) => throw SimpleDecodingException(
                    'Cannot decode List<NeverModel> - this type does not permit any value.',
                  ),
                )
                .toList(),
          ),
        );
      }
    ''';

    expect(
      generateAllOf(emptyList()),
      contains(collapseWhitespace(expectedMethod)),
    );
  });

  test('allOf fromSimple wraps a named always-empty list', () {
    const expectedMethod = '''
      factory Roles.fromSimple(
        String? value, {
        required bool explode,
        bool isHeader = false,
      }) {
        return Roles(
          emptyList: IList(
            value
                .decodeSimpleStringList(
                  context: r'Roles.emptyList',
                  isHeader: isHeader,
                )
                .map(
                  (e) => throw SimpleDecodingException(
                    'Cannot decode List<NeverModel> - this type does not permit any value.',
                  ),
                )
                .toList(),
          ),
        );
      }
    ''';

    expect(
      generateAllOf(emptyList(name: 'EmptyList')),
      contains(collapseWhitespace(expectedMethod)),
    );
  });
}
