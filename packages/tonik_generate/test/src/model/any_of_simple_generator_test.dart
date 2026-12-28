import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late AnyOfGenerator generator;
  late NameManager nameManager;
  late NameGenerator nameGenerator;
  late Context context;
  late DartEmitter emitter;

  setUp(() {
    nameGenerator = NameGenerator();
    nameManager = NameManager(
      generator: nameGenerator,
      stableModelSorter: StableModelSorter(),
    );
    generator = AnyOfGenerator(
      nameManager: nameManager,
      package: 'example',
      stableModelSorter: StableModelSorter(),
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('fromSimple', () {
    test('generates fromSimple factory that wraps each property decode in try/catch and assigns null on failure', () {
      final complex = ClassModel(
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
        patternProperties: const [],
        additionalPropertiesPolicy: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
      );

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'Flexible',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: complex),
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

      final klass = generator.generateClass(model);

      final fromSimple = klass.constructors.firstWhere(
        (c) => c.name == 'fromSimple',
      );
      expect(fromSimple.factory, isTrue);
      expect(
        fromSimple.requiredParameters.first.type?.accept(emitter).toString(),
        'String?',
      );
      expect(fromSimple.optionalParameters, isNotEmpty);
      expect(fromSimple.optionalParameters.first.name, 'explode');
      expect(
        fromSimple.optionalParameters.first.type?.accept(emitter).toString(),
        'bool',
      );

      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(
        Class(
          (b) => b
            ..name = 'Flexible'
            ..constructors.add(fromSimple),
        ).accept(emitter).toString(),
      );

      const expectedMethod = r'''
          factory Flexible.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
            User? _$decodeduser;
            try {
              _$decodeduser = User.fromSimple( value, explode: explode, isHeader: isHeader, );
            } on Object catch (_) {
              _$decodeduser = null;
            }

            int? _$decodedint;
            try {
              _$decodedint = value.decodeSimpleInt(context: r'Flexible');
            } on Object catch (_) {
              _$decodedint = null;
            }

            String? _$decodedstring;
            try {
              _$decodedstring = value.decodeSimpleString(context: r'Flexible');
            } on Object catch (_) {
              _$decodedstring = null;
            }

            if (_$decodeduser == null && _$decodedint == null && _$decodedstring == null) {
              throw SimpleDecodingException(
                r'Invalid simple value for Flexible: all variants failed to decode',
              );
            }
            return Flexible(user: _$decodeduser, int: _$decodedint, string: _$decodedstring);
          }
        ''';

      expect(
        collapseWhitespace(generated),
        collapseWhitespace(format('class Flexible {$expectedMethod}')),
      );
    });

    test(
      'anyOf with complex lists and simple type tries decodable variants',
      () {
        final classA = ClassModel(
          isDeprecated: false,
          name: 'ClassA',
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

        final classB = ClassModel(
          isDeprecated: false,
          name: 'ClassB',
          properties: [
            Property(
              name: 'value',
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

        final listA = ListModel(
          content: classA,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final listB = ListModel(
          content: classB,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'MixedAnyOf',
          models: [
            (discriminatorValue: null, model: listA),
            (discriminatorValue: null, model: listB),
            (discriminatorValue: null, model: StringModel(context: context)),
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

        final klass = generator.generateClass(model);

        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(klass.accept(emitter).toString());

        const expectedMethod = r'''
      factory MixedAnyOf.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
        String? _$decodedstring;
        try {
          _$decodedstring = value.decodeSimpleString(context: r'MixedAnyOf');
        } on Object catch (_) {
          _$decodedstring = null;
        }

        if (_$decodedstring == null) {
          throw SimpleDecodingException(
            r'Invalid simple value for MixedAnyOf: all variants failed to decode',
          );
        }
        return MixedAnyOf(list: null, list2: null, string: _$decodedstring);
      }
    ''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(expectedMethod)),
        );
      },
    );
  });

  group('toSimple', () {
    test('generates toSimple method with merge-or-equal algorithm', () {
      final modelA = ClassModel(
        isDeprecated: false,
        name: 'A',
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

      final modelB = ClassModel(
        isDeprecated: false,
        name: 'B',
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

      final model = AnyOfModel(
        isDeprecated: false,
        name: 'PayloadSimple',
        models: [
          (discriminatorValue: 'a', model: modelA),
          (discriminatorValue: 'b', model: modelB),
        ],
        discriminator: 'disc',
        context: context,
        examples: const [],
        nameOverride: null,
        description: null,
        isNullable: false,
        isReadOnly: false,
        isWriteOnly: false,
        defaultValue: null,
      );

      final klass = generator.generateClass(model);

      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(klass.accept(emitter).toString());

      const expectedMethod = r'''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { final _$mapValues = <Map<String, PropertyValue>>[]; String? _$discriminatorValue; if (this.a != null) { final _$aSimple = this.a!.parameterProperties(allowEmpty: allowEmpty); _$mapValues.add(_$aSimple); _$discriminatorValue ??= r'a'; } if (this.b != null) { final _$bSimple = this.b!.parameterProperties(allowEmpty: allowEmpty); _$mapValues.add(_$bSimple); _$discriminatorValue ??= r'b'; } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } final _$discValue = _$discriminatorValue; if (_$discValue != null) { _$map.putIfAbsent(r'disc', () => PropertyValue.scalar(_$discValue)); } return _$map.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ); }
''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test(
      'generates toSimple method without discriminator when none configured',
      () {
        final modelA = ClassModel(
          isDeprecated: false,
          name: 'A',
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

        final modelB = ClassModel(
          isDeprecated: false,
          name: 'B',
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

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'PayloadSimpleNoDisc',
          models: [
            (discriminatorValue: null, model: modelA),
            (discriminatorValue: 'b', model: modelB),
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

        final klass = generator.generateClass(model);
        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(klass.accept(emitter).toString());

        const expectedMethod = r'''
String toSimple({ required bool explode, required bool allowEmpty, bool literal = false, }) { final _$mapValues = <Map<String, PropertyValue>>[]; if (this.a != null) { final _$aSimple = this.a!.parameterProperties(allowEmpty: allowEmpty); _$mapValues.add(_$aSimple); } if (this.b != null) { final _$bSimple = this.b!.parameterProperties(allowEmpty: allowEmpty); _$mapValues.add(_$bSimple); } final _$map = <String, PropertyValue>{}; for (final _$m in _$mapValues) { _$map.addAll(_$m); } return _$map.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, ); }
''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      },
    );

    test('generates toSimple method for primitive-only anyOf models', () {
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'OnlyPrimitivesSimple',
        models: [
          (discriminatorValue: null, model: StringModel(context: context)),
          (discriminatorValue: null, model: IntegerModel(context: context)),
          (discriminatorValue: null, model: BooleanModel(context: context)),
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

      final klass = generator.generateClass(model);
      final format = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final generated = format(klass.accept(emitter).toString());

      const expectedMethod = r'''
        String toSimple({
          required bool explode,
          required bool allowEmpty,
          bool literal = false,
        }) {
          final _$values = <String>{};
          if (this.bool != null) {
            final _$boolSimple = this.bool!.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, );
            _$values.add(_$boolSimple);
          }
          if (this.int != null) {
            final _$intSimple = this.int!.toSimple(
              explode: explode,
              allowEmpty: allowEmpty,
              literal: literal,
            );
            _$values.add(_$intSimple);
          }
          if (this.string != null) {
            final _$stringSimple = this.string!.toSimple( explode: explode, allowEmpty: allowEmpty, literal: literal, );
            _$values.add(_$stringSimple);
          }
          if (_$values.isEmpty) return '';
          return _$values.first;
        }
      ''';

      expect(
        collapseWhitespace(generated),
        contains(collapseWhitespace(format(expectedMethod))),
      );
    });

    test(
      'throws exception when mixed class and primitive anyOf are both set',
      () {
        final user = ClassModel(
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
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final model = AnyOfModel(
          isDeprecated: false,
          name: 'MixedSimple',
          models: [
            (discriminatorValue: 'user', model: user),
            (discriminatorValue: 'str', model: StringModel(context: context)),
          ],
          discriminator: 'disc',
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          defaultValue: null,
        );

        final klass = generator.generateClass(model);
        final format = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        ).format;
        final generated = format(
          klass.methods
              .firstWhere((m) => m.name == 'toSimple')
              .accept(emitter)
              .toString(),
        );

        const expectedMethod = r'''
          String toSimple({
            required bool explode,
            required bool allowEmpty,
            bool literal = false,
          }) {
            final _$values = <String>{};
            final _$mapValues = <Map<String, PropertyValue>>[];
            String? _$discriminatorValue;
            if (this.user != null) {
              final _$userSimple =
                  this.user!.parameterProperties(allowEmpty: allowEmpty);
              _$mapValues.add(_$userSimple);
              _$discriminatorValue ??= r'user';
            }
            if (this.string != null) {
              final _$stringSimple = this.string!.toSimple(
                explode: explode,
                allowEmpty: allowEmpty,
                literal: literal,
              );
              _$values.add(_$stringSimple);
            }
            if (_$values.isEmpty && _$mapValues.isEmpty) return '';
            if (_$mapValues.isNotEmpty && _$values.isNotEmpty) {
              throw EncodingException(
                r'Ambiguous anyOf simple encoding for MixedSimple: mixing simple and complex values',
              );
            }
            if (_$values.isNotEmpty) {
              return _$values.first;
            } else {
              final _$map = <String, PropertyValue>{};
              for (final _$m in _$mapValues) {
                _$map.addAll(_$m);
              }
              final _$discValue = _$discriminatorValue;
              if (_$discValue != null) {
                _$map.putIfAbsent(r'disc', () =>
                    PropertyValue.scalar(_$discValue));
              }
              return _$map.toSimple(
                explode: explode,
                allowEmpty: allowEmpty,
                literal: literal,
              );
            }
          }
        ''';

        expect(
          collapseWhitespace(generated),
          contains(collapseWhitespace(format(expectedMethod))),
        );
      },
    );
  });

  group('BinaryModel field encoding', () {
    test('throws EncodingException for BinaryModel field in toSimple', () {
      final fmt = DartFormatter(
        languageVersion: DartFormatter.latestLanguageVersion,
      ).format;
      final model = AnyOfModel(
        isDeprecated: false,
        name: 'WithBinary',
        models: [
          (discriminatorValue: null, model: BinaryModel(context: context)),
          (discriminatorValue: null, model: StringModel(context: context)),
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

      final klass = generator.generateClass(model);
      final generated = fmt(klass.accept(emitter).toString());

      expect(
        generated,
        contains(
          "throw EncodingException('Binary data cannot be simple-encoded')",
        ),
      );
    });
  });
}
