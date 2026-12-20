import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

import 'tuple_fixtures.dart';

void main() {
  late OneOfGenerator generator;
  late Context context;
  late DartEmitter emitter;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    final sorter = StableModelSorter();
    generator = OneOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: sorter,
      ),
      package: 'example',
      stableModelSorter: sorter,
    );
    context = Context.initial();
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  late List<Class> classes;

  setUp(() {
    final model = OneOfModel(
      isDeprecated: false,
      name: 'Value',
      models: [
        (discriminatorValue: null, model: StringModel(context: context)),
        (
          discriminatorValue: null,
          model: tupleModel([
            tupleElement(IntegerModel(context: context)),
            tupleElement(IntegerModel(context: context)),
          ], context: context),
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
    classes = generator.generateClasses(model);
  });

  String codeOf(String className) => collapseWhitespace(
    format(
      classes.firstWhere((c) => c.name == className).accept(emitter).toString(),
    ),
  );

  /// Formats [code] as members of a class so the line breaks match the
  /// generated class, then drops the wrapper.
  Matcher containsCode(String code) {
    final lines = format('class Value {\n$code\n}').trim().split('\n');
    return contains(
      collapseWhitespace(lines.sublist(1, lines.length - 1).join('\n')),
    );
  }

  Matcher containsTopLevel(String code) =>
      contains(collapseWhitespace(format(code)));

  test('tuple member gets a Tuple variant holding the record', () {
    expect(
      codeOf('ValueTuple'),
      containsTopLevel('''
        @immutable
        class ValueTuple extends Value {
          const ValueTuple(this.value);

          final (int, int) value;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is ValueTuple && other.value == this.value;
          }

          @override
          int get hashCode => this.value.hashCode;
        }
      '''),
    );
  });

  test('fromJson tries the tuple as an array member', () {
    expect(
      codeOf('Value'),
      containsCode('''
        factory Value.fromJson(Object? json) {
          try {
            return ValueString(json.decodeJsonString(context: r'Value'));
          } on DecodingException catch (_) {
          } on FormatException catch (_) {}
          try {
            return ValueTuple(
              switch (json) {
                final List<Object?> list when list.length >= 2 => (
                  list[0].decodeJsonInt(context: r'Value[0]'),
                  list[1].decodeJsonInt(context: r'Value[1]'),
                ),
                final invalid => throw InvalidTypeException(
                  value: invalid.toString(),
                  targetType: List<Object?>,
                  context: r'Value',
                ),
              },
            );
          } on Object catch (_) {}
          throw JsonDecodingException(r'Invalid JSON for Value');
        }
      '''),
    );
  });

  test('toJson encodes the tuple member as a list', () {
    expect(
      codeOf('Value'),
      containsCode(r'''
        Object? toJson() {
          final (dynamic _$json, String? _$discriminator) = switch (this) {
            ValueString(:final value) => (value, null),
            ValueTuple(:final value) => ([value.$1, value.$2], null),
          };
          return _$json;
        }
      '''),
    );
  });

  test('currentEncodingShape reports the tuple as complex', () {
    expect(
      codeOf('Value'),
      containsCode('''
        EncodingShape get currentEncodingShape {
          return switch (this) {
            ValueString() => EncodingShape.simple,
            ValueTuple() => EncodingShape.complex,
          };
        }
      '''),
    );
  });

  test('non-JSON encodings of the tuple member throw at runtime', () {
    expect(
      codeOf('Value'),
      contains('ValueTuple() => throw EncodingException('),
    );
  });
}
