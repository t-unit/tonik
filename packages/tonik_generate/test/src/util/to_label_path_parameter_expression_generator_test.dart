import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/built_expression.dart';
import 'package:tonik_generate/src/util/to_label_path_parameter_expression_generator.dart';

import 'tuple_test_fixtures.dart';

void main() {
  late Context context;
  late DartEmitter emitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  String emit(BuiltExpression built) =>
      built.expression.accept(emitter).toString();

  String methodBody(BuiltExpression built) {
    final method = Method(
      (b) => b
        ..name = 'test'
        ..body = declareFinal('result').assign(built.expression).statement,
    );
    return format(method.accept(emitter).toString());
  }

  group('buildToLabelPathParameterExpression', () {
    test('uses the arbitrary-value encoder for an alias to AnyModel', () {
      final parameter = PathParameterObject(
        name: 'label',
        rawName: 'label',
        description: null,
        model: AliasModel(
          name: 'AnyData',
          model: AnyModel(context: context),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        emit(
          buildToLabelPathParameterExpression(
            'label',
            parameter,
            explode: false,
          ),
        ),
        'encodeAnyToLabel(label, explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for primitive path parameter', () {
      final parameter = PathParameterObject(
        name: 'userId',
        rawName: 'userId',
        description: 'User ID parameter',
        model: StringModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'userId',
            parameter,
            explode: false,
          ),
        ),
        'userId.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for array path parameter with '
        'explode=false', () {
      final parameter = PathParameterObject(
        name: 'ids',
        rawName: 'ids',
        description: 'User IDs parameter',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression('ids', parameter, explode: false),
        ),
        'ids.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test(
      'generates toLabel expression for array path parameter with explode=true',
      () {
        final parameter = PathParameterObject(
          name: 'ids',
          rawName: 'ids',
          description: 'User IDs parameter',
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
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.label,
            explode: true,
          ),
          allowEmptyValue: false,
          isRequired: true,
          isDeprecated: false,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );
        expect(
          emit(
            buildToLabelPathParameterExpression(
              'ids',
              parameter,
              explode: true,
            ),
          ),
          'ids.toLabel(explode: true, allowEmpty: false, )',
        );
      },
    );

    test('generates toLabel expression for optional path parameter', () {
      final parameter = PathParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Optional filter parameter',
        model: StringModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: true,
        isRequired: false,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'filter',
            parameter,
            explode: false,
          ),
        ),
        'filter.toLabel(explode: false, allowEmpty: true, )',
      );
    });

    test('generates toLabel expression for enum path parameter', () {
      final parameter = PathParameterObject(
        name: 'status',
        rawName: 'status',
        description: 'Status parameter',
        model: EnumModel(
          isDeprecated: false,
          context: context,
          name: 'Status',
          values: {
            const EnumEntry(value: 'active', nameOverride: null),
            const EnumEntry(value: 'inactive', nameOverride: null),
          },
          isNullable: false,
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          fallbackValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'status',
            parameter,
            explode: false,
          ),
        ),
        'status.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for integer path parameter', () {
      final parameter = PathParameterObject(
        name: 'id',
        rawName: 'id',
        description: 'ID parameter',
        model: IntegerModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression('id', parameter, explode: false),
        ),
        'id.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for double path parameter', () {
      final parameter = PathParameterObject(
        name: 'price',
        rawName: 'price',
        description: 'Price parameter',
        model: DoubleModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'price',
            parameter,
            explode: false,
          ),
        ),
        'price.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for boolean path parameter', () {
      final parameter = PathParameterObject(
        name: 'enabled',
        rawName: 'enabled',
        description: 'Enabled parameter',
        model: BooleanModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'enabled',
            parameter,
            explode: false,
          ),
        ),
        'enabled.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for DateTime path parameter', () {
      final parameter = PathParameterObject(
        name: 'timestamp',
        rawName: 'timestamp',
        description: 'Timestamp parameter',
        model: DateTimeModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'timestamp',
            parameter,
            explode: false,
          ),
        ),
        'timestamp.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for class path parameter', () {
      final parameter = PathParameterObject(
        name: 'filter',
        rawName: 'filter',
        description: 'Filter parameter',
        model: ClassModel(
          isDeprecated: false,
          context: context,
          name: 'Filter',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'filter',
            parameter,
            explode: false,
          ),
        ),
        'filter.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression with custom explode and allowEmpty '
        'parameters', () {
      final explodeTrueParameter = PathParameterObject(
        name: 'ids',
        rawName: 'ids',
        description: 'User IDs parameter',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: true,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'ids',
            explodeTrueParameter,
            explode: true,
          ),
        ),
        'ids.toLabel(explode: true, allowEmpty: false, )',
      );
    });

    test('generates toLabel expression for array of enums '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'statuses',
        rawName: 'statuses',
        description: 'Status values parameter',
        model: ListModel(
          context: context,
          content: EnumModel(
            isDeprecated: false,
            context: context,
            name: 'Status',
            values: {
              const EnumEntry(value: 'active', nameOverride: null),
              const EnumEntry(value: 'inactive', nameOverride: null),
              const EnumEntry(value: 'pending', nameOverride: null),
            },
            isNullable: false,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'statuses',
            parameter,
            explode: false,
          ),
        ),
        '''statuses.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('pre-encodes each element for array of nullable strings', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          context: context,
          content: StringModel(context: context),
          isContentNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'values',
            parameter,
            explode: false,
          ),
        ),
        '''values.map((e) => e == null ? '' : e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('encodes null as an empty item for array of nullable integers', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          context: context,
          content: IntegerModel(context: context),
          isContentNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test(
      'encodes null as an empty item for exploded array of nullable dates',
      () {
        final parameter = PathParameterObject(
          name: 'values',
          rawName: 'values',
          description: null,
          model: ListModel(
            context: context,
            content: DateModel(context: context),
            isContentNullable: true,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.label,
            explode: true,
          ),
          allowEmptyValue: false,
          isRequired: true,
          isDeprecated: false,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final result = methodBody(
          buildToLabelPathParameterExpression(
            'values',
            parameter,
            explode: true,
          ),
        );

        expect(
          collapseWhitespace(result),
          collapseWhitespace(
            format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: true,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
          ),
        );
      },
    );

    test('encodes null as an empty item for array of a nullable enum', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          context: context,
          content: EnumModel<String>(
            context: context,
            values: {
              const EnumEntry(value: 'active', nameOverride: null),
              const EnumEntry(value: 'inactive', nameOverride: null),
            },
            isNullable: true,
            name: 'Status',
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isReadOnly: false,
            isWriteOnly: false,
            examples: const [],
            defaultValue: null,
            fallbackValue: null,
          ),
          isContentNullable: false,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test('encodes null as an empty item for array of nullable maps', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          context: context,
          content: MapModel(
            valueModel: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: true,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isContentNullable: false,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : e.map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString()))).toLabel(explode: false, allowEmpty: false))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test('generates toLabel expression for array of integers '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'ids',
        rawName: 'ids',
        description: 'Integer IDs parameter',
        model: ListModel(
          context: context,
          content: IntegerModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression('ids', parameter, explode: false),
        ),
        '''ids.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for optional array of enums', () {
      final parameter = PathParameterObject(
        name: 'statuses',
        rawName: 'statuses',
        description: 'Optional status values parameter',
        model: ListModel(
          context: context,
          content: EnumModel(
            isDeprecated: false,
            context: context,
            name: 'Status',
            values: {
              const EnumEntry(value: 'active', nameOverride: null),
              const EnumEntry(value: 'inactive', nameOverride: null),
              const EnumEntry(value: 'pending', nameOverride: null),
            },
            isNullable: false,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: true,
        ),
        allowEmptyValue: true,
        isRequired: false,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'statuses',
            parameter,
            explode: true,
          ),
        ),
        '''statuses.map((e) => e.uriEncode(allowEmpty: true, textEncoding: utf8, )).toList().toLabel(explode: true, allowEmpty: true, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of doubles '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'prices',
        rawName: 'prices',
        description: 'Price values parameter',
        model: ListModel(
          context: context,
          content: DoubleModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'prices',
            parameter,
            explode: false,
          ),
        ),
        '''prices.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of booleans '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'flags',
        rawName: 'flags',
        description: 'Boolean flags parameter',
        model: ListModel(
          context: context,
          content: BooleanModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'flags',
            parameter,
            explode: false,
          ),
        ),
        '''flags.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of DateTimes '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'timestamps',
        rawName: 'timestamps',
        description: 'Timestamp values parameter',
        model: ListModel(
          context: context,
          content: DateTimeModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'timestamps',
            parameter,
            explode: false,
          ),
        ),
        '''timestamps.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('encodes null as an empty item for array of a nullable oneOf', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          content: OneOfModel(
            isDeprecated: false,
            context: context,
            name: 'Value',
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (discriminatorValue: null, model: IntegerModel(context: context)),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test('encodes null as an empty item for array of a nullable anyOf', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          content: AnyOfModel(
            isDeprecated: false,
            context: context,
            name: 'Value',
            models: [
              (discriminatorValue: null, model: StringModel(context: context)),
              (discriminatorValue: null, model: IntegerModel(context: context)),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test('encodes null as an empty item for array of a nullable allOf', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: null,
        model: ListModel(
          content: AllOfModel(
            isDeprecated: false,
            context: context,
            name: 'Value',
            models: [StringModel(context: context)],
            examples: const [],
            nameOverride: null,
            description: null,
            additionalPropertiesPolicy: null,
            isNullable: true,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final result = methodBody(
        buildToLabelPathParameterExpression(
          'values',
          parameter,
          explode: false,
        ),
      );

      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = values
                  .map((e) => e == null ? '' : encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test('generates toLabel expression for array of OneOf '
        '(maps to encodeAnyToUri)', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: 'OneOf values parameter',
        model: ListModel(
          context: context,
          content: OneOfModel(
            isDeprecated: false,
            context: context,
            name: 'StringOrInt',
            models: [
              (discriminatorValue: 's', model: StringModel(context: context)),
              (discriminatorValue: 'i', model: IntegerModel(context: context)),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'values',
            parameter,
            explode: false,
          ),
        ),
        '''values.map((e) => encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of AnyOf '
        '(maps to encodeAnyToUri)', () {
      final parameter = PathParameterObject(
        name: 'values',
        rawName: 'values',
        description: 'AnyOf values parameter',
        model: ListModel(
          context: context,
          content: AnyOfModel(
            isDeprecated: false,
            context: context,
            name: 'StringOrInt',
            models: [
              (discriminatorValue: 's', model: StringModel(context: context)),
              (discriminatorValue: 'i', model: IntegerModel(context: context)),
            ],
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'values',
            parameter,
            explode: false,
          ),
        ),
        '''values.map((e) => encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of numbers '
        '(maps to uriEncode first)', () {
      final parameter = PathParameterObject(
        name: 'amounts',
        rawName: 'amounts',
        description: 'Number values parameter',
        model: ListModel(
          context: context,
          content: NumberModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'amounts',
            parameter,
            explode: false,
          ),
        ),
        '''amounts.map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });

    test('generates toLabel expression for array of AnyModel '
        '(maps to encodeAnyToUri)', () {
      final parameter = PathParameterObject(
        name: 'anyValues',
        rawName: 'anyValues',
        description: 'Any values parameter',
        model: ListModel(
          context: context,
          content: AnyModel(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'anyValues',
            parameter,
            explode: false,
          ),
        ),
        '''anyValues.map((e) => encodeAnyToUri(e, allowEmpty: false, textEncoding: utf8, )).toList().toLabel(explode: false, allowEmpty: false, alreadyEncoded: true, )''',
      );
    });
  });

  group('MapModel direct support', () {
    test('generates label encoding for MapModel with StringModel values', () {
      final parameter = PathParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Tags parameter',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final built = buildToLabelPathParameterExpression(
        'tags',
        parameter,
        explode: false,
      );
      expect(
        collapseWhitespace(methodBody(built)),
        collapseWhitespace(
          format('''
          test() {
            final result = tags
                .map((k, v) => MapEntry(k, PropertyValue.scalar(v)))
                .toLabel(explode: false, allowEmpty: false);
          }
        '''),
        ),
      );
    });

    test('generates label encoding for MapModel with IntegerModel values', () {
      final parameter = PathParameterObject(
        name: 'counts',
        rawName: 'counts',
        description: 'Counts parameter',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final result = methodBody(
        buildToLabelPathParameterExpression(
          'counts',
          parameter,
          explode: false,
        ),
      );
      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = counts
                  .map(
                    (k, v) => MapEntry(k, PropertyValue.scalar(v.toString())),
                  )
                  .toLabel(explode: false, allowEmpty: false);
            }
          '''),
        ),
      );
    });

    test('throws for MapModel with ClassModel values', () {
      final parameter = PathParameterObject(
        name: 'data',
        rawName: 'data',
        description: 'Data parameter',
        model: MapModel(
          valueModel: ClassModel(
            isDeprecated: false,
            context: context,
            name: 'Obj',
            properties: [],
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        collapseWhitespace(
          emit(
            buildToLabelPathParameterExpression(
              'data',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          [
            'throw EncodingException(',
            "'Map with complex value types cannot be label-encoded.')",
          ].join(),
        ),
      );
    });
  });

  group('Base64Model direct support', () {
    test('generates toBase64String then toLabel for Base64Model', () {
      final parameter = PathParameterObject(
        name: 'fileData',
        rawName: 'fileData',
        description: 'Base64 file parameter',
        model: Base64Model(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final result = emit(
        buildToLabelPathParameterExpression(
          'fileData',
          parameter,
          explode: false,
        ),
      );
      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          [
            'fileData.toBase64String()',
            '.toLabel(explode: false, allowEmpty: false, )',
          ].join(),
        ),
      );
    });
  });

  group('unsupported types generate throw', () {
    test('List of ClassModel throws EncodingException', () {
      final parameter = PathParameterObject(
        name: 'itemList',
        rawName: 'itemList',
        description: 'List of objects parameter',
        model: ListModel(
          context: context,
          content: ClassModel(
            isDeprecated: false,
            context: context,
            name: 'Item',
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
          ),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        collapseWhitespace(
          emit(
            buildToLabelPathParameterExpression(
              'itemList',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          [
            'throw EncodingException(',
            "'Label encoding does not support ",
            "arrays of complex types')",
          ].join(),
        ),
      );
    });

    test('List of MapModel with IntegerModel values generates '
        'label encoding', () {
      final parameter = PathParameterObject(
        name: 'items',
        rawName: 'items',
        description: 'List of maps parameter',
        model: ListModel(
          context: context,
          content: MapModel(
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
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final result = methodBody(
        buildToLabelPathParameterExpression('items', parameter, explode: false),
      );
      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          format('''
            test() {
              final result = items
                  .map(
                    (e) => e
                        .map(
                          (k, v) =>
                              MapEntry(k, PropertyValue.scalar(v.toString())),
                        )
                        .toLabel(explode: false, allowEmpty: false),
                  )
                  .toList()
                  .toLabel(
                    explode: false,
                    allowEmpty: false,
                    alreadyEncoded: true,
                  );
            }
          '''),
        ),
      );
    });

    test(
      'List of MapModel with ClassModel values throws EncodingException',
      () {
        final parameter = PathParameterObject(
          name: 'items',
          rawName: 'items',
          description: 'List of maps parameter',
          model: ListModel(
            context: context,
            content: MapModel(
              valueModel: ClassModel(
                isDeprecated: false,
                context: context,
                name: 'Obj',
                properties: [],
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
            examples: const [],
            name: null,
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          serialization: const PathParameterStyle(
            encoding: PathParameterEncoding.label,
            explode: false,
          ),
          allowEmptyValue: false,
          isRequired: true,
          isDeprecated: false,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );
        expect(
          collapseWhitespace(
            emit(
              buildToLabelPathParameterExpression(
                'items',
                parameter,
                explode: false,
              ),
            ),
          ),
          collapseWhitespace(
            [
              'throw EncodingException(',
              "'Label encoding does not support ",
              "arrays of maps with complex values')",
            ].join(),
          ),
        );
      },
    );

    group('tuples', () {
      PathParameterObject labelParameter(Model model) => PathParameterObject(
        name: 'pair',
        rawName: 'pair',
        description: null,
        model: model,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      void expectTuple(TupleModel model, String expected) => expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'pair',
              labelParameter(model),
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(format(expected)),
        reason: '${model.elements.first.model}',
      );

      test('tuple converts each position with the encoder for its type', () {
        expectTuple(tupleFixture(context, textModels(context)), '''
              test() {
                final result = switch (pair) {
                  (
                    final e0, final e1, final e2, final e3, final e4,
                    final e5, final e6, final e7, final e8, final e9,
                    final e10, final e11, final e12, final e13,
                  ) => [
                    e0,
                    e1.toString(),
                    e2.toString(),
                    e3.toString(),
                    e4.toString(),
                    e5.toString(),
                    e6.toString(),
                    e7.toPlainString(),
                    e8.toTimeZonedIso8601String(),
                    e9.toJson(),
                    e10.toJson().toString(),
                    e11.toBase64String(),
                    encodeUnknownFlatScalar(e12, context: r'pair'),
                    e13.toTimeZonedIso8601String(),
                  ],
                }.toLabel(explode: false, allowEmpty: false);
              }
            ''');
      });

      test(
        'tuple leaves off missing positions at the end and appends rest items',
        () {
          expectTuple(
            tupleFixture(
              context,
              [
                IntegerModel(context: context),
                DecimalModel(context: context),
                StringModel(context: context),
              ],
              requiredCount: 1,
              rest: DateModel(context: context),
            ),
            '''
              test() {
                final result = switch (pair) {
                  (final e0, final e1, final e2, rest: final rest) => [
                    e0.toString(),
                    if (e1 != null || e2 != null || rest.isNotEmpty)
                      e1 == null ? '' : e1.toPlainString(),
                    if (e2 != null || rest.isNotEmpty) e2 ?? '',
                    for (final e in rest) e.toString(),
                  ],
                }.toLabel(explode: false, allowEmpty: false);
              }
            ''',
          );
        },
      );

      test('tuple throws for every position without a text form', () {
        for (final model in modelsWithoutText(context)) {
          expectTuple(tupleFixture(context, [model]), '''
              test() {
                final result = throw EncodingException(
                  'Tuples with complex positions cannot be label-encoded',
                );
              }
            ''');
        }
      });

      test('a list of tuples throws at runtime', () {
        expect(
          collapseWhitespace(
            methodBody(
              buildToLabelPathParameterExpression(
                'pairs',
                labelParameter(
                  ListModel(
                    content: tupleFixture(context, [
                      IntegerModel(context: context),
                    ]),
                    context: context,
                    examples: const [],
                    name: null,
                    nameOverride: null,
                    isNullable: false,
                    isContentNullable: false,
                    isReadOnly: false,
                    isWriteOnly: false,
                  ),
                ),
                explode: false,
              ),
            ),
          ),
          collapseWhitespace(
            format('''
              test() {
                final result = throw EncodingException(
                  'Label encoding does not support arrays of complex types',
                );
              }
            '''),
          ),
        );
      });
    });

    group('schemas that allow no value', () {
      PathParameterObject labelParameter(Model model) => PathParameterObject(
        name: 'filters',
        rawName: 'filters',
        description: null,
        model: model,
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      ListModel neverList({required bool isContentNullable}) => ListModel(
        content: NeverModel(context: context, isNullable: false),
        context: context,
        examples: const [],
        name: null,
        nameOverride: null,
        isNullable: false,
        isContentNullable: isContentNullable,
        isReadOnly: false,
        isWriteOnly: false,
      );

      test('a never value throws at runtime', () {
        final built = buildToLabelPathParameterExpression(
          'filters',
          labelParameter(NeverModel(context: context, isNullable: false)),
          explode: false,
        );

        const expected = '''
          test() {
            final result = throw EncodingException(
              'Cannot encode NeverModel - this type does not permit any value.',
            );
          }
        ''';
        expect(
          collapseWhitespace(methodBody(built)),
          collapseWhitespace(format(expected)),
        );
      });

      test('a list of never values throws at runtime', () {
        final built = buildToLabelPathParameterExpression(
          'filters',
          labelParameter(neverList(isContentNullable: false)),
          explode: false,
        );

        const expected = '''
          test() {
            final result = throw EncodingException(
              'Cannot encode List<NeverModel> - this type does not permit any value.',
            );
          }
        ''';
        expect(
          collapseWhitespace(methodBody(built)),
          collapseWhitespace(format(expected)),
        );
      });

      test('an immutable list of never values throws at runtime', () {
        final built = buildToLabelPathParameterExpression(
          'filters',
          labelParameter(neverList(isContentNullable: false)),
          explode: false,
          useImmutableCollections: true,
        );

        const expected = '''
          test() {
            final result = throw EncodingException(
              'Cannot encode List<NeverModel> - this type does not permit any value.',
            );
          }
        ''';
        expect(
          collapseWhitespace(methodBody(built)),
          collapseWhitespace(format(expected)),
        );
      });

      test('a list of nullable never values throws at runtime', () {
        final built = buildToLabelPathParameterExpression(
          'filters',
          labelParameter(neverList(isContentNullable: true)),
          explode: false,
        );

        const expected = '''
          test() {
            final result = throw EncodingException(
              'Cannot encode List<NeverModel> - this type does not permit any value.',
            );
          }
        ''';
        expect(
          collapseWhitespace(methodBody(built)),
          collapseWhitespace(format(expected)),
        );
      });
    });

    test('List of Base64Model generates label encoding', () {
      final parameter = PathParameterObject(
        name: 'files',
        rawName: 'files',
        description: 'List of base64 files',
        model: ListModel(
          context: context,
          content: Base64Model(context: context),
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final result = emit(
        buildToLabelPathParameterExpression('files', parameter, explode: false),
      );
      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          [
            'files.map((e) => e.toBase64String()).toList()',
            '.toLabel(explode: false, ',
            'allowEmpty: false, )',
          ].join(),
        ),
      );
    });

    test('null-guards each element for list of nullable Base64Model', () {
      final parameter = PathParameterObject(
        name: 'files',
        rawName: 'files',
        description: 'List of base64 files',
        model: ListModel(
          context: context,
          content: Base64Model(context: context),
          isContentNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      final result = emit(
        buildToLabelPathParameterExpression('files', parameter, explode: false),
      );
      expect(
        collapseWhitespace(result),
        collapseWhitespace(
          [
            "files.map((e) => e?.toBase64String() ?? '').toList()",
            '.toLabel(explode: false, ',
            'allowEmpty: false, )',
          ].join(),
        ),
      );
    });
  });

  group('nullable model support', () {
    test('uses null assertion for nullable AliasModel '
        'since path params are required', () {
      final parameter = PathParameterObject(
        name: 'loaDocumentId',
        rawName: 'loa_document_id',
        description: 'LOA document ID',
        model: AliasModel(
          name: 'LoaDocumentIdentifier',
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
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'loaDocumentId',
            parameter,
            explode: false,
          ),
        ),
        'loaDocumentId!.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('uses non-null toLabel for non-nullable model', () {
      final parameter = PathParameterObject(
        name: 'userId',
        rawName: 'userId',
        description: 'User ID',
        model: StringModel(context: context),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'userId',
            parameter,
            explode: false,
          ),
        ),
        'userId.toLabel(explode: false, allowEmpty: false, )',
      );
    });

    test('uses null assertion for nullable ListModel<String> '
        'since path params are required', () {
      final parameter = PathParameterObject(
        name: 'tags',
        rawName: 'tags',
        description: 'Tags parameter',
        model: ListModel(
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );
      expect(
        emit(
          buildToLabelPathParameterExpression(
            'tags',
            parameter,
            explode: false,
          ),
        ),
        'tags!.toLabel(explode: false, allowEmpty: false, )',
      );
    });
  });

  group('aliased models', () {
    test('alias to an integer array encodes each integer', () {
      final parameter = PathParameterObject(
        name: 'ids',
        rawName: 'ids',
        description: null,
        model: AliasModel(
          name: 'IntsAlias',
          model: ListModel(
            context: context,
            content: IntegerModel(context: context),
            examples: const [],
            name: 'Ints',
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'ids',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          format('''
            test() {
              final result = ids
                  .map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true);
            }
          '''),
        ),
      );
    });

    test('alias to an enum array encodes each enum value', () {
      final parameter = PathParameterObject(
        name: 'statuses',
        rawName: 'statuses',
        description: null,
        model: AliasModel(
          name: 'StatusesAlias',
          model: ListModel(
            context: context,
            content: EnumModel(
              isDeprecated: false,
              context: context,
              name: 'Status',
              values: {
                const EnumEntry(value: 'active', nameOverride: null),
                const EnumEntry(value: 'inactive', nameOverride: null),
              },
              isNullable: false,
              examples: const [],
              nameOverride: null,
              description: null,
              defaultValue: null,
              fallbackValue: null,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            examples: const [],
            name: 'Statuses',
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'statuses',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          format('''
            test() {
              final result = statuses
                  .map((e) => e.uriEncode(allowEmpty: false, textEncoding: utf8))
                  .toList()
                  .toLabel(explode: false, allowEmpty: false, alreadyEncoded: true);
            }
          '''),
        ),
      );
    });

    test('alias to a base64 string encodes its base64 text', () {
      final parameter = PathParameterObject(
        name: 'fileData',
        rawName: 'fileData',
        description: null,
        model: AliasModel(
          name: 'Base64Data',
          model: Base64Model(context: context),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'fileData',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          format('''
            test() {
              final result = fileData.toBase64String().toLabel(explode: false, allowEmpty: false);
            }
          '''),
        ),
      );
    });

    test('alias to a binary string throws an encoding exception', () {
      final parameter = PathParameterObject(
        name: 'fileData',
        rawName: 'fileData',
        description: null,
        model: AliasModel(
          name: 'BinaryData',
          model: BinaryModel(context: context),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'fileData',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          format('''
            test() {
              final result = throw EncodingException('Binary data cannot be label-encoded');
            }
          '''),
        ),
      );
    });

    test('alias to a map encodes each map value', () {
      final parameter = PathParameterObject(
        name: 'counts',
        rawName: 'counts',
        description: null,
        model: AliasModel(
          name: 'CountsAlias',
          model: MapModel(
            valueModel: IntegerModel(context: context),
            context: context,
            examples: const [],
            name: 'Counts',
            nameOverride: null,
            isNullable: false,
            isValueNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          context: context,
          isNullable: false,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        serialization: const PathParameterStyle(
          encoding: PathParameterEncoding.label,
          explode: false,
        ),
        allowEmptyValue: false,
        isRequired: true,
        isDeprecated: false,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      expect(
        collapseWhitespace(
          methodBody(
            buildToLabelPathParameterExpression(
              'counts',
              parameter,
              explode: false,
            ),
          ),
        ),
        collapseWhitespace(
          format('''
            test() {
              final result = counts
                  .map((k, v) => MapEntry(k, PropertyValue.scalar(v.toString())))
                  .toLabel(explode: false, allowEmpty: false);
            }
          '''),
        ),
      );
    });
  });
}
