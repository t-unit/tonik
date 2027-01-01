import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/core_prefixed_allocator.dart';
import 'package:tonik_generate/src/util/inline_helper_context.dart';
import 'package:tonik_generate/src/util/to_deep_object_query_parameter_expression_generator.dart';

void main() {
  group('buildToDeepObjectQueryParameterCode', () {
    late Context context;
    late NameManager nameManager;
    late DartEmitter emitter;
    late DartEmitter scopedEmitter;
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
      scopedEmitter = DartEmitter(
        useNullSafetySyntax: true,
        allocator: CorePrefixedAllocator(),
      );
    });

    String methodBody(BuiltExpression built) {
      final method = Method(
        (b) => b
          ..name = 'test'
          ..body = declareFinal('result').assign(built.expression).statement,
      );
      return format(method.accept(emitter).toString());
    }

    BuiltExpression build(
      String parameterName,
      QueryParameterObject parameter, {
      required bool explode,
      bool allowReserved = false,
    }) => buildToDeepObjectQueryParameterCode(
      parameterName,
      parameter,
      explode: explode,
      nameManager: nameManager,
      package: 'api',
      helperContext: InlineHelperContext(nameManager: nameManager),
      allowReserved: allowReserved,
    );

    QueryParameterObject createParameter({
      required String name,
      required String rawName,
      required Model model,
      required bool explode,
      required bool allowEmpty,
      bool allowReserved = false,
    }) => QueryParameterObject(
      name: name,
      rawName: rawName,
      description: null,
      model: model,
      isRequired: true,
      isDeprecated: false,
      serialization: QueryParameterStyle(
        encoding: QueryParameterEncoding.deepObject,
        explode: explode,
        allowReserved: allowReserved,
      ),
      allowEmptyValue: allowEmpty,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
    );

    test('generates code for class model', () {
      final parameter = createParameter(
        name: 'user',
        rawName: 'user',
        model: ClassModel(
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
        ),
        explode: true,
        allowEmpty: false,
      );

      final result = build('user', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          "user.toDeepObject(r'user', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates code for class model with explode false', () {
      final parameter = createParameter(
        name: 'user',
        rawName: 'user',
        model: ClassModel(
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
        ),
        explode: false,
        allowEmpty: false,
      );

      final result = build('user', parameter, explode: false);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          "user.toDeepObject(r'user', explode: false, allowEmpty: false, )",
        ),
      );
    });

    test('generates code for class model with allowEmpty true', () {
      final parameter = createParameter(
        name: 'user',
        rawName: 'user',
        model: ClassModel(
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
        ),
        explode: true,
        allowEmpty: true,
      );

      final result = build('user', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          "user.toDeepObject(r'user', explode: true, allowEmpty: true, )",
        ),
      );
    });

    test('generates code for allOf model', () {
      final parameter = createParameter(
        name: 'combined',
        rawName: 'combined',
        model: AllOfModel(
          isDeprecated: false,
          name: 'Combined',
          models: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        explode: true,
        allowEmpty: false,
      );

      final result = build('combined', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          'combined.toDeepObject('
          "r'combined', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates code for oneOf model', () {
      final parameter = createParameter(
        name: 'variant',
        rawName: 'variant',
        model: OneOfModel(
          isDeprecated: false,
          name: 'Variant',
          models: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        explode: true,
        allowEmpty: false,
      );

      final result = build('variant', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          'variant.toDeepObject('
          "r'variant', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates code for anyOf model', () {
      final parameter = createParameter(
        name: 'flexible',
        rawName: 'flexible',
        model: AnyOfModel(
          isDeprecated: false,
          name: 'Flexible',
          models: const [],
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          discriminator: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        ),
        explode: true,
        allowEmpty: false,
      );

      final result = build('flexible', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          'flexible.toDeepObject('
          "r'flexible', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates code for alias model wrapping class', () {
      final parameter = createParameter(
        name: 'aliased',
        rawName: 'aliased',
        model: AliasModel(
          name: 'UserAlias',
          model: ClassModel(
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
          ),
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
        explode: true,
        allowEmpty: false,
      );

      final result = build('aliased', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          'aliased.toDeepObject('
          "r'aliased', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates runtime throw for primitive model', () {
      final parameter = createParameter(
        name: 'count',
        rawName: 'count',
        model: IntegerModel(context: context),
        explode: true,
        allowEmpty: false,
      );

      final result = build('count', parameter, explode: true);
      final code = result.accept(scopedEmitter).toString();

      expect(
        code,
        '''throw  _i1.EncodingException(r'deepObject encoding only supports object types. Parameter "count" is not supported.')''',
      );
    });

    test('generates runtime throw for enum model', () {
      final parameter = createParameter(
        name: 'status',
        rawName: 'status',
        model: EnumModel(
          isDeprecated: false,
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        explode: true,
        allowEmpty: false,
      );

      final result = build('status', parameter, explode: true);
      final code = result.accept(scopedEmitter).toString();

      expect(
        code,
        '''throw  _i1.EncodingException(r'deepObject encoding only supports object types. Parameter "status" is not supported.')''',
      );
    });

    test('generates code with special characters in parameter name', () {
      final parameter = createParameter(
        name: 'userData',
        rawName: 'user-data',
        model: ClassModel(
          isDeprecated: false,
          name: 'UserData',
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
        explode: true,
        allowEmpty: false,
      );

      final result = build('userData', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          'userData.toDeepObject('
          "r'user-data', explode: true, allowEmpty: false, )",
        ),
      );
    });

    test('generates encodeAnyToDeepObject call for AnyModel', () {
      final parameter = createParameter(
        name: 'data',
        rawName: 'data',
        model: AnyModel(context: context),
        explode: true,
        allowEmpty: false,
      );

      final result = build('data', parameter, explode: true);

      final code = result.accept(emitter).toString();
      expect(
        collapseWhitespace(code),
        collapseWhitespace(
          "encodeAnyToDeepObject(data, r'data', "
          'explode: true, allowEmpty: false, )',
        ),
      );
    });

    group('ListModel', () {
      test('encodes a list of strings', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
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
          explode: true,
          allowEmpty: false,
        );

        final result = build('items', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                items,
                r'items',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes a list of strings with allowEmpty', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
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
          explode: true,
          allowEmpty: true,
        );

        final result = build('items', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                items,
                r'items',
                explode: true,
                allowEmpty: true,
              );
            }
          '''),
          ),
        );
      });

      test('encodes a list of dates as JSON', () {
        final parameter = createParameter(
          name: 'days',
          rawName: 'days',
          model: ListModel(
            content: DateModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('days', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                days.map((e) => e.toJson()).toList(),
                r'days',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes a list of objects as JSON', () {
        final parameter = createParameter(
          name: 'users',
          rawName: 'users',
          model: ListModel(
            content: ClassModel(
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
          explode: true,
          allowEmpty: false,
        );

        final result = build('users', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                users.map((e) => e.toJson()).toList(),
                r'users',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes an alias of a list', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tag_list',
          model: AliasModel(
            name: 'TagList',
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
          explode: true,
          allowEmpty: false,
        );

        final result = build('tags', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                tags,
                r'tag_list',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'items',
          rawName: 'items',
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
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        );

        final result = build(
          'items',
          parameter,
          explode: true,
          allowReserved: true,
        );

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                items,
                r'items',
                explode: true,
                allowEmpty: false,
                allowReserved: true,
              );
            }
          '''),
          ),
        );
      });
    });

    group('MapModel', () {
      test('encodes Map<String, String>', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
          model: MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('filter', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map<String, String> '
          'with allowEmpty', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
          model: MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: true,
        );

        final result = build('filter', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: true,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map<String, int>', () {
        final parameter = createParameter(
          name: 'counts',
          rawName: 'counts',
          model: MapModel(
            valueModel: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('counts', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                counts,
                r'counts',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map<String, bool>', () {
        final parameter = createParameter(
          name: 'flags',
          rawName: 'flags',
          model: MapModel(
            valueModel: BooleanModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('flags', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                flags,
                r'flags',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map<String, Enum> values as JSON', () {
        final parameter = createParameter(
          name: 'statuses',
          rawName: 'statuses',
          model: MapModel(
            valueModel: EnumModel(
              isDeprecated: false,
              name: 'Status',
              values: {
                const EnumEntry(value: 'active', nameOverride: null),
                const EnumEntry(value: 'inactive', nameOverride: null),
              },
              isNullable: false,
              context: context,
              examples: const [],
              nameOverride: null,
              description: null,
              defaultValue: null,
              fallbackValue: null,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('statuses', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                statuses.map((k, v) => MapEntry(k, v.toJson())),
                r'statuses',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map<String, AnyModel> values as JSON', () {
        final parameter = createParameter(
          name: 'meta',
          rawName: 'meta',
          model: MapModel(
            valueModel: AnyModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('meta', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                meta.map((k, v) => MapEntry(k, encodeUnknownJson(v, context: r'meta'))),
                r'meta',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map with object values as JSON', () {
        final parameter = createParameter(
          name: 'nested',
          rawName: 'nested',
          model: MapModel(
            valueModel: ClassModel(
              isDeprecated: false,
              name: 'Inner',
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
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('nested', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                nested.map((k, v) => MapEntry(k, v.toJson())),
                r'nested',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('encodes Map with list values', () {
        final parameter = createParameter(
          name: 'tags',
          rawName: 'tags',
          model: MapModel(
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
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('tags', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                tags,
                r'tags',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('handles alias wrapping MapModel with string values', () {
        final parameter = createParameter(
          name: 'aliasedMap',
          rawName: 'aliased_map',
          model: AliasModel(
            name: 'FilterMap',
            model: MapModel(
              valueModel: StringModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
          explode: true,
          allowEmpty: false,
        );

        final result = build('aliasedMap', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                aliasedMap,
                r'aliased_map',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('handles alias wrapping MapModel with int values', () {
        final parameter = createParameter(
          name: 'aliasedCounts',
          rawName: 'aliased_counts',
          model: AliasModel(
            name: 'CountMap',
            model: MapModel(
              valueModel: IntegerModel(context: context),
              context: context,
              examples: const [],
              name: null,
              nameOverride: null,
              isNullable: false,
              isValueNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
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
          explode: true,
          allowEmpty: false,
        );

        final result = build('aliasedCounts', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                aliasedCounts,
                r'aliased_counts',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });
    });

    group('allowReserved', () {
      test('Map<String, String> carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
          model: MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        );

        final result = build(
          'filter',
          parameter,
          allowReserved: true,
          explode: true,
        );

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: false,
                allowReserved: true,
              );
            }
          '''),
          ),
        );
      });

      test('Map<String, String> omits allowReserved by default', () {
        final parameter = createParameter(
          name: 'filter',
          rawName: 'filter',
          model: MapModel(
            valueModel: StringModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
        );

        final result = build('filter', parameter, explode: true);

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                filter,
                r'filter',
                explode: true,
                allowEmpty: false,
              );
            }
          '''),
          ),
        );
      });

      test('Map<String, int> carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'counts',
          rawName: 'counts',
          model: MapModel(
            valueModel: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        );

        final result = build(
          'counts',
          parameter,
          allowReserved: true,
          explode: true,
        );

        final code = methodBody(result);
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            format('''
            test() {
              final result = encodeAnyToDeepObject(
                counts,
                r'counts',
                explode: true,
                allowEmpty: false,
                allowReserved: true,
              );
            }
          '''),
          ),
        );
      });

      test('AnyModel carries allowReserved when set', () {
        final parameter = createParameter(
          name: 'data',
          rawName: 'data',
          model: AnyModel(context: context),
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        );

        final result = build(
          'data',
          parameter,
          allowReserved: true,
          explode: true,
        );

        final code = result.accept(emitter).toString();
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            "encodeAnyToDeepObject(data, r'data', "
            'explode: true, allowEmpty: false, allowReserved: true, )',
          ),
        );
      });

      test('AnyModel omits allowReserved by default', () {
        final parameter = createParameter(
          name: 'data',
          rawName: 'data',
          model: AnyModel(context: context),
          explode: true,
          allowEmpty: false,
        );

        final result = build('data', parameter, explode: true);

        final code = result.accept(emitter).toString();
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            "encodeAnyToDeepObject(data, r'data', "
            'explode: true, allowEmpty: false, )',
          ),
        );
      });

      test('class model object path threads allowReserved into toDeepObject '
          'when set', () {
        final parameter = createParameter(
          name: 'user',
          rawName: 'user',
          model: ClassModel(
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
          ),
          explode: true,
          allowEmpty: false,
          allowReserved: true,
        );

        final result = build(
          'user',
          parameter,
          allowReserved: true,
          explode: true,
        );

        final code = result.accept(emitter).toString();
        expect(
          collapseWhitespace(code),
          collapseWhitespace(
            "user.toDeepObject(r'user', explode: true, allowEmpty: false, "
            'allowReserved: true, )',
          ),
        );
      });
    });
  });
}
