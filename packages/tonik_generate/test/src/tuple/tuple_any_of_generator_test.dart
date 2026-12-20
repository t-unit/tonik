import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

import 'tuple_fixtures.dart';

void main() {
  late Class klass;
  late DartEmitter emitter;

  setUp(() {
    final context = Context.initial();
    final sorter = StableModelSorter();
    final generator = AnyOfGenerator(
      nameManager: NameManager(
        generator: NameGenerator(),
        stableModelSorter: sorter,
      ),
      package: 'example',
      stableModelSorter: sorter,
    );
    emitter = DartEmitter(useNullSafetySyntax: true);

    final model = AnyOfModel(
      isDeprecated: false,
      name: 'Choice',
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
    klass = generator.generateClass(model);
  });

  String methodCode(String name) => collapseWhitespace(
    klass.methods.firstWhere((m) => m.name == name).accept(emitter).toString(),
  );

  test('tuple field reports a complex encoding shape', () {
    final code = methodCode('currentEncodingShape');
    expect(code, isNot(contains('tuple!.currentEncodingShape')));
    expect(
      code,
      contains(
        r'if (this.tuple != null) { _$shapes.add( EncodingShape.complex );',
      ),
    );
  });

  test('tuple field throws instead of parameter encoding the record', () {
    for (final name in [
      'parameterProperties',
      'toSimple',
      'toForm',
      'toLabel',
      'toMatrix',
    ]) {
      final code = methodCode(name);
      expect(code, isNot(contains('this.tuple!.')), reason: name);
      expect(
        code,
        contains("'Tuple values are not supported for encoding'"),
        reason: name,
      );
    }
  });

  test('tuple field is JSON encoded as a list literal', () {
    expect(
      methodCode('toJson'),
      contains(r'[this.tuple!.$1, this.tuple!.$2, ]'),
    );
  });
}
