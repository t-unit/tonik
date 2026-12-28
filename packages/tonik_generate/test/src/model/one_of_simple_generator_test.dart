import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late OneOfGenerator generator;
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
    generator = OneOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('toSimple', () {
    test('toSimple delegates to active variant value', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (discriminatorValue: 'success', model: StringModel(context: context)),
          (discriminatorValue: 'error', model: IntegerModel(context: context)),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Result');

      const expectedMethod = '''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          return switch (this) {
            ResultSuccess(:final value) => value.toSimple(
              explode: explode,
              allowEmpty: allowEmpty,
              literal: literal,
            ),
            ResultError(:final value) => value.toSimple(
              explode: explode,
              allowEmpty: allowEmpty,
              literal: literal,
            ),
          };
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toSimple includes discriminator for complex variant, delegates for '
        'primitive', () {
      final userModel = ClassModel(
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Response',
        models: [
          (discriminatorValue: 'user', model: userModel),
          (discriminatorValue: 'message', model: StringModel(context: context)),
        ],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Response');

      const expectedMethod = '''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { return switch (this) { ResponseUser(:final value) => { ...value.parameterProperties(allowEmpty: allowEmpty), r'type': PropertyValue.scalar(r'user'), }.toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal), ResponseMessage(:final value) => value.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ), }; }
''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toSimple includes discriminator for all complex variants when '
        'discriminator is present', () {
      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
        properties: [
          Property(
            name: 'first_name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final company = ClassModel(
        isDeprecated: false,
        name: 'Company',
        properties: [
          Property(
            name: 'company_name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Entity',
        models: [
          (discriminatorValue: 'person', model: person),
          (discriminatorValue: 'company', model: company),
        ],
        discriminator: 'entity_type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Entity');

      const expectedMethod = '''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { return switch (this) { EntityPerson(:final value) => { ...value.parameterProperties(allowEmpty: allowEmpty), r'entity_type': PropertyValue.scalar(r'person'), }.toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal), EntityCompany(:final value) => { ...value.parameterProperties(allowEmpty: allowEmpty), r'entity_type': PropertyValue.scalar(r'company'), }.toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal), }; }
''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('toSimple mixes map+discriminator for complex and delegates for '
        'primitive (mixed)', () {
      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        name: 'MixedEntity',
        models: [
          (discriminatorValue: 'person', model: person),
          (discriminatorValue: 'id', model: StringModel(context: context)),
        ],
        discriminator: 'type',
        context: context,
        isDeprecated: false,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'MixedEntity');

      const expectedMethod = '''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { return switch (this) { MixedEntityPerson(:final value) => { ...value.parameterProperties(allowEmpty: allowEmpty), r'type': PropertyValue.scalar(r'person'), }.toSimple(explode: explode, allowEmpty: allowEmpty, literal: literal), MixedEntityId(:final value) => value.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ), }; }
''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group('fromSimple', () {
    test('fromSimple tries complex variants using fromSimple with explode', () {
      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
        properties: [
          Property(
            name: 'first_name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final company = ClassModel(
        isDeprecated: false,
        name: 'Company',
        properties: [
          Property(
            name: 'company_name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Entity',
        models: [
          (discriminatorValue: 'person', model: person),
          (discriminatorValue: 'company', model: company),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Entity');

      const expectedMethod = '''
        factory Entity.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          try {
            return EntityCompany( Company.fromSimple(value, explode: explode, isHeader: isHeader), );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return EntityPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Entity');
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple tries primitive variants in semantic order', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (discriminatorValue: 'error', model: IntegerModel(context: context)),
          (discriminatorValue: 'success', model: StringModel(context: context)),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Result');

      const expectedMethod = '''
        factory Result.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          try {
            return ResultError(value.decodeSimpleInt(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          try {
            return ResultSuccess(value.decodeSimpleString(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Result');
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple keeps date-time ahead of a declared plain string', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Value',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: DateTimeModel(context: context)),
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

      final baseClass = generator
          .generateClasses(model)
          .firstWhere((c) => c.name == 'Value');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
          factory Value.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            try {
              return ValueDateTime(value.decodeSimpleDateTime(context: r'Value'));
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            try {
              return ValueString(value.decodeSimpleString(context: r'Value'));
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for Value');
          }
        ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'fromSimple with discriminator checks discriminator when explode is true',
      () {
        final person = ClassModel(
          isDeprecated: false,
          name: 'Person',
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
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final company = ClassModel(
          isDeprecated: false,
          name: 'Company',
          properties: [
            Property(
              name: 'company_name',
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
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = OneOfModel(
          isDeprecated: false,
          name: 'Entity',
          models: [
            (discriminatorValue: 'person', model: person),
            (discriminatorValue: 'company', model: company),
          ],
          discriminator: 'entity_type',
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'Entity');

        const expectedMethod = r'''
          factory Entity.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            if (explode && value != null && value.isNotEmpty) {
              String? _$discriminator;
          if (isHeader) {
            _$discriminator = value.findHeaderDiscriminator(r'entity_type', {
              r'person', r'company',
            });
          } else {
            final _$pairs = value.split(',');
            for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'entity_type') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
          }

              if (_$discriminator == r'person') {
                return EntityPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
              }
              if (_$discriminator == r'company') {
                return EntityCompany( Company.fromSimple(value, explode: explode, isHeader: isHeader), );
              }
            }
            try {
              return EntityCompany( Company.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            try {
              return EntityPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for Entity');
          }
        ''';

        expect(
          collapseWhitespace(format(baseClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test(
      'fromSimple with discriminator but mixed primitive and complex variants',
      () {
        final person = ClassModel(
          isDeprecated: false,
          name: 'Person',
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
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = OneOfModel(
          isDeprecated: false,
          name: 'MixedEntity',
          models: [
            (discriminatorValue: 'person', model: person),
            (discriminatorValue: 'id', model: StringModel(context: context)),
          ],
          discriminator: 'type',
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'MixedEntity');

        const expectedMethod = r'''
          factory MixedEntity.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            if (explode && value != null && value.isNotEmpty) {
              String? _$discriminator;
          if (isHeader) {
            _$discriminator = value.findHeaderDiscriminator(r'type', {r'person'});
          } else {
            final _$pairs = value.split(',');
            for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'type') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
          }

              if (_$discriminator == r'person') {
                return MixedEntityPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
              }
            }
            try {
              return MixedEntityId(value.decodeSimpleString(context: r'MixedEntity'));
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            try {
              return MixedEntityPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for MixedEntity');
          }
        ''';

        expect(
          collapseWhitespace(format(baseClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );

    test('fromSimple without discriminator uses only try-catch approach', () {
      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final company = ClassModel(
        isDeprecated: false,
        name: 'Company',
        properties: [
          Property(
            name: 'company_name',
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'EntityNoDisc',
        models: [
          (discriminatorValue: null, model: person),
          (discriminatorValue: null, model: company),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'EntityNoDisc');

      const expectedMethod = '''
          factory EntityNoDisc.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            try {
              return EntityNoDiscCompany( Company.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            try {
              return EntityNoDiscPerson( Person.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) {
            } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for EntityNoDisc');
          }
        ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });

  group(r'nullable oneOf with $Raw-prefixed class name', () {
    late OneOfModel model;

    setUp(() {
      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );
      final company = ClassModel(
        isDeprecated: false,
        name: 'Company',
        properties: const [],
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      model = OneOfModel(
        isDeprecated: false,
        name: 'Entity',
        models: [
          (discriminatorValue: null, model: person),
          (discriminatorValue: null, model: company),
        ],
        context: context,
        isNullable: true,
        examples: const [],
        nameOverride: null,
        description: null,
        discriminator: null,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      nameManager.prime(
        models: {model},
        requestBodies: const [],
        responses: const [],
        operations: const [],
        tags: const [],
        servers: const [],
      );
    });

    test(
      r'fromSimple throws raw string literal for $Raw-prefixed class name',
      () {
        final classes = generator.generateClasses(model, r'$RawEntity');
        final baseClass = classes.firstWhere((c) => c.name == r'$RawEntity');
        final generatedCode = format(baseClass.accept(emitter).toString());

        expect(
          generatedCode,
          contains(r"r'Invalid simple value for $RawEntity'"),
        );
      },
    );

    test('throws EncodingException for BinaryModel variant in toSimple', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'WithBinary',
        models: [
          (discriminatorValue: 'binary', model: BinaryModel(context: context)),
          (discriminatorValue: 'text', model: StringModel(context: context)),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'WithBinary');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace(
            'throw EncodingException(\n'
            "'Binary data cannot be simple-encoded',\n"
            ')',
          ),
        ),
      );
    });
  });

  group('fromSimple with List/Map variants', () {
    test('fromSimple tries variants declared after a map variant', () {
      final mapVariant = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        name: 'Tags',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        context: context.push('inline'),
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: mapVariant),
          (discriminatorValue: null, model: person),
          (
            discriminatorValue: null,
            model: StringModel(context: context.push('inline')),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
          try {
            return PayloadPerson(
              Person.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PayloadString(value.decodeSimpleString(context: r'Payload'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(
            r'Map types cannot be decoded from simple encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple tries variants declared after a complex list variant', () {
      final item = ClassModel(
        isDeprecated: false,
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
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final listVariant = ListModel(
        content: item,
        context: context,
        name: 'Items',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final person = ClassModel(
        isDeprecated: false,
        name: 'Person',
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
        context: context.push('inline'),
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: listVariant),
          (discriminatorValue: null, model: person),
          (
            discriminatorValue: null,
            model: StringModel(context: context.push('inline')),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
          try {
            return PayloadPerson(
              Person.fromSimple(value, explode: explode, isHeader: isHeader),
            );
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return PayloadString(value.decodeSimpleString(context: r'Payload'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          throw SimpleDecodingException(
            r'List types with complex content cannot be decoded from simple encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple reports the first of several undecodable variants', () {
      final item = ClassModel(
        isDeprecated: false,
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
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final listVariant = ListModel(
        content: item,
        context: context,
        name: 'Items',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final mapVariant = MapModel(
        valueModel: StringModel(context: context),
        context: context,
        name: 'Tags',
        examples: const [],
        nameOverride: null,
        isNullable: false,
        isValueNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: listVariant),
          (discriminatorValue: null, model: mapVariant),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');

      const expectedMethod = '''
        factory Payload.fromSimple(
            String? value, {
            required bool explode,
            bool isHeader = false,
          }) {
          throw SimpleDecodingException(
            r'List types with complex content cannot be decoded from simple encoding in Payload',
          );
        }
      ''';

      expect(
        collapseWhitespace(format(baseClass.accept(emitter).toString())),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test('fromSimple passes header context to a simple list variant', () {
      final listVariant = ListModel(
        content: StringModel(context: context),
        context: context,
        name: 'Tags',
        isNullable: true,
        examples: const [],
        nameOverride: null,
        isContentNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Payload',
        models: [
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: listVariant),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Payload');
      final generated = format(baseClass.accept(emitter).toString());

      expect(
        collapseWhitespace(generated),
        contains(
          collapseWhitespace('''
            return PayloadTags(
              value.decodeSimpleStringList(context: r'Payload', isHeader: isHeader),
            );
            '''),
        ),
      );
    });
  });

  group('special characters in discriminator', () {
    test('fromSimple escapes discriminator value containing single quote', () {
      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (
            discriminatorValue: "it's-success",
            model: ClassModel(
              isDeprecated: false,
              name: 'Success',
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
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
          ),
        ],
        discriminator: 'type',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Result');
      final generated = format(baseClass.accept(emitter).toString());

      const expectedMethod = r'''
          factory Result.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            if (explode && value != null && value.isNotEmpty) {
              String? _$discriminator;
          if (isHeader) {
            _$discriminator = value.findHeaderDiscriminator(r'type', {
              r"it's-success",
            });
          } else {
            final _$pairs = value.split(',');
            for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r'type') {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
          }

              if (_$discriminator == r"it's-success") {
                return ResultSuccess( Success.fromSimple(value, explode: explode, isHeader: isHeader), );
              }
            }
            try {
              return ResultSuccess( Success.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for Result');
          }''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(expectedMethod)),
      );
    });

    test(
      'fromSimple escapes discriminator field name containing single quote',
      () {
        final model = OneOfModel(
          isDeprecated: false,
          name: 'Result',
          models: [
            (
              discriminatorValue: 'success',
              model: ClassModel(
                isDeprecated: false,
                name: 'Success',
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
                patternProperties: const [],
                additionalPropertiesPolicy: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
          discriminator: "it's-type",
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final classes = generator.generateClasses(model);
        final baseClass = classes.firstWhere((c) => c.name == 'Result');
        final generated = format(baseClass.accept(emitter).toString());

        const expectedMethod = r'''
          factory Result.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            if (explode && value != null && value.isNotEmpty) {
              String? _$discriminator;
          if (isHeader) {
            _$discriminator = value.findHeaderDiscriminator(r"it's-type", {
              r'success',
            });
          } else {
            final _$pairs = value.split(',');
            for (final pair in _$pairs) {
                final _$separator = pair.indexOf('=');
                if (_$separator >= 0) {
                  final _$key = pair.substring(0, _$separator);
                  if (_$key == r"it's-type") {
                    _$discriminator = pair.substring(_$separator + 1);
                    break;
                  }
                }
              }
          }

              if (_$discriminator == r'success') {
                return ResultSuccess( Success.fromSimple(value, explode: explode, isHeader: isHeader), );
              }
            }
            try {
              return ResultSuccess( Success.fromSimple(value, explode: explode, isHeader: isHeader), );
            } on DecodingException catch (_) { } on FormatException catch (_) {}
            throw SimpleDecodingException(r'Invalid simple value for Result');
          }''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );
  });

  group('with alias-to-primitive types', () {
    test('fromSimple uses decode extension for alias-to-primitive', () {
      final aliasModel = AliasModel(
        name: 'ErrorCode',
        model: StringModel(context: context),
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

      final model = OneOfModel(
        isDeprecated: false,
        name: 'Result',
        models: [
          (discriminatorValue: null, model: aliasModel),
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

      final classes = generator.generateClasses(model);
      final baseClass = classes.firstWhere((c) => c.name == 'Result');
      final generatedCode = format(baseClass.accept(emitter).toString());

      const expectedMethod = '''
        factory Result.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
          try {
            return ResultErrorCode(value.decodeSimpleString(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          try {
            return ResultInt(value.decodeSimpleInt(context: r'Result'));
          } on DecodingException catch (_) { } on FormatException catch (_) {}
          throw SimpleDecodingException(r'Invalid simple value for Result');
        }
      ''';

      expect(
        collapseWhitespace(generatedCode),
        contains(collapseWhitespace(expectedMethod)),
      );
    });
  });
}
