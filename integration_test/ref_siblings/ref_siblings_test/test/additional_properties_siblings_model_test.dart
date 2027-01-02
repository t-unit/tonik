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

  test('field cleared on a nullable target is not sent from the map', () {
    final decoded = EntityCatalog.fromJson(const {
      'openMaybe': {'name': 'db', 'owner': 'kim', 'env': 'prod'},
    }).openMaybe!;
    final cleared = decoded.copyWith(
      maybeEntity: const MaybeEntity(name: 'db'),
    );

    expect(cleared.toJson(), {'name': 'db', 'env': 'prod'});
  });

  test('field cleared on a nullable target is not sent in a parameter', () {
    final decoded = EntityCatalog.fromJson(const {
      'openMaybe': {'name': 'db', 'owner': 'kim', 'env': 'prod'},
    }).openMaybe!;
    final cleared = decoded.copyWith(
      maybeEntity: const MaybeEntity(name: 'db'),
    );

    expect(
      cleared.toSimple(explode: true, allowEmpty: true),
      'env=prod,name=db',
    );
  });

  test('map is sent completely when the nullable target is null', () {
    const entity = OpenMaybeEntity(
      maybeEntity: null,
      openMaybeEntityModel: OpenMaybeEntityModel(
        additionalProperties: {'name': 'db', 'env': 'prod'},
      ),
    );

    expect(entity.toJson(), {'name': 'db', 'env': 'prod'});
  });
}
