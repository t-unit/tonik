import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

void main() {
  late Context context;
  late ClassGenerator generator;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    context = Context.initial();
    generator = ClassGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: StableModelSorter(),
      ),
      package: 'example',
    );
  });

  Property field(
    String name,
    Model model, {
    bool isRequired = false,
    bool isNullable = false,
  }) => Property(
    name: name,
    nameOverride: null,
    description: null,
    model: model,
    isRequired: isRequired,
    isNullable: isNullable,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
    examples: const [],
    defaultValue: null,
  );

  ClassModel object(
    String name,
    List<Property> properties, {
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
  }) => ClassModel(
    name: name,
    properties: properties,
    patternProperties: const [],
    context: context,
    additionalPropertiesPolicy: additionalPropertiesPolicy,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  Property status() =>
      field('status', StringModel(context: context), isRequired: true);

  ClassModel range() =>
      object('Range', [field('from', IntegerModel(context: context))]);

  void expectParameterProperties(Class generated, String expected) {
    final actual = Class(
      (b) => b
        ..name = generated.name
        ..methods.addAll(
          generated.methods.where((m) => m.name == 'parameterProperties'),
        ),
    );

    expect(
      collapseWhitespace(
        format(
          Library((b) => b.body.add(actual))
              .accept(DartEmitter(useNullSafetySyntax: true))
              .toString(),
        ),
      ),
      collapseWhitespace(format('class ${generated.name} { $expected }')),
    );
  }

  test('skips an unset nested object and rejects a set one', () {
    final model = object('Filter', [status(), field('range', range())]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.range != null) {
          throw EncodingException(
            r'Cannot encode Filter.range: nested values are not supported in this format.',
          );
        }
        return _$result;
      }
    ''');
  });

  test('skips an unset map and rejects a set one', () {
    final model = object('Filter', [
      status(),
      field(
        'labels',
        MapModel(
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
      ),
    ]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.labels != null) {
          throw EncodingException(
            r'Cannot encode Filter.labels: nested values are not supported in this format.',
          );
        }
        return _$result;
      }
    ''');
  });

  test('skips an unset list of objects and rejects a set one', () {
    final model = object('Filter', [
      status(),
      field(
        'ranges',
        ListModel(
          content: range(),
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
    ]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.ranges != null) {
          throw EncodingException(
            r'Cannot encode Filter.ranges: nested values are not supported in this format.',
          );
        }
        return _$result;
      }
    ''');
  });

  test('skips an unset tuple of objects and rejects a set one', () {
    final model = object('Filter', [
      status(),
      field(
        'pair',
        TupleModel(
          elements: [
            TupleElement(model: range(), isNullable: false, isRequired: true),
          ],
          rest: null,
          isRestNullable: false,
          rejectsExtraItems: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      ),
    ]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.pair != null) {
          throw EncodingException(
            r'Cannot encode Filter.pair: nested values are not supported in this format.',
          );
        }
        return _$result;
      }
    ''');
  });

  test('skips a required nullable nested object that is null', () {
    final model = object('Filter', [
      status(),
      field('range', range(), isRequired: true, isNullable: true),
    ]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.range != null) {
          throw EncodingException(
            r'Cannot encode Filter.range: nested values are not supported in this format.',
          );
        }
        return _$result;
      }
    ''');
  });

  test('always rejects a required nested object', () {
    final model = object('Filter', [
      status(),
      field('range', range(), isRequired: true),
    ]);

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        throw EncodingException(
          r'Cannot encode Filter.range: nested values are not supported in this format.',
        );
        return _$result;
      }
    ''');
  });

  test('keeps additional properties next to an unset nested object', () {
    final model = object(
      'Filter',
      [status(), field('range', range())],
      additionalPropertiesPolicy: AllowedAdditionalProperties(
        valueModel: StringModel(context: context),
        origin: AdditionalPropertiesOrigin.explicit,
      ),
    );

    expectParameterProperties(generator.generateClass(model), r'''
      @override
      Map<String, PropertyValue> parameterProperties({bool allowEmpty = true}) {
        final _$result = <String, PropertyValue>{};
        _$result[r'status'] = PropertyValue.scalar(this.status);
        if (this.range != null) {
          throw EncodingException(
            r'Cannot encode Filter.range: nested values are not supported in this format.',
          );
        }
        const _$knownKeys = {r'status', r'range'};
        for (final _$e in this.additionalProperties.entries) {
          if (_$knownKeys.contains(_$e.key)) {
            throw EncodingException(
              r'Additional property keys must not collide with declared wire keys of Filter',
            );
          }
          _$result[_$e.key] = PropertyValue.scalar(_$e.value);
        }
        return _$result;
      }
    ''');
  });
}
