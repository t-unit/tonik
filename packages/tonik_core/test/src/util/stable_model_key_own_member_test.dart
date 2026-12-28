import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  test('allOf models differing only in the own member get distinct keys', () {
    final context = Context.initial();
    final member = ClassModel(
      name: null,
      properties: const [],
      patternProperties: const [],
      context: context,
      additionalPropertiesPolicy: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      description: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    AllOfModel allOf({required ClassModel? ownMember}) => AllOfModel(
      name: null,
      models: [member],
      ownMember: ownMember,
      context: context,
      additionalPropertiesPolicy: null,
      isDeprecated: false,
      examples: const [],
      nameOverride: null,
      description: null,
      defaultValue: null,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    final sorter = StableModelSorter();

    expect(
      sorter.stableKeyOf(allOf(ownMember: member)),
      isNot(sorter.stableKeyOf(allOf(ownMember: null))),
    );
  });
}
