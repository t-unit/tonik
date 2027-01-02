import 'package:ref_siblings_api/ref_siblings_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('additional properties set on the model are encoded', () {
    const entity = LabeledEntity(
      namedEntity: NamedEntity(name: 'db'),
      labeledEntityModel: LabeledEntityModel(
        additionalProperties: {'env': 'prod'},
      ),
    );

    expect(entity.toJson(), {'name': 'db', 'env': 'prod'});
  });

  test('additional properties are readable on the decoded model', () {
    final entity = LabeledEntity.fromJson(const {'name': 'db', 'env': 'prod'});

    expect(entity.namedEntity.name, 'db');
    expect(entity.labeledEntityModel.additionalProperties['env'], 'prod');
  });

  test('additional property of the wrong type is rejected', () {
    expect(
      () => LabeledEntity.fromJson(const {'name': 'db', 'replicas': 3}),
      throwsA(isA<InvalidTypeException>()),
    );
  });
}
