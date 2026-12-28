import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('adds keys that no member defines', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(target, {'size': 3}, isMemberKey: {'details'}.contains);

    expect(target, {'id': '1', 'size': 3});
  });

  test('adds the missing fields to an object of a member', () {
    final target = <String, Object?>{
      'details': {'name': 'Ada'},
    };

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isMemberKey: {'details'}.contains);

    expect(target, {
      'details': {'name': 'Ada', 'level': 3},
    });
  });

  test('keeps the target value when both objects have the field', () {
    final target = <String, Object?>{
      'details': {
        'note': 'new',
        'owner': {'name': 'Bob'},
      },
    };

    mergeAdditionalJson(target, {
      'details': {
        'note': 'old',
        'owner': {'name': 'Ada', 'age': 36},
      },
    }, isMemberKey: {'details'}.contains);

    expect(target, {
      'details': {
        'note': 'new',
        'owner': {'name': 'Bob', 'age': 36},
      },
    });
  });

  test('leaves out a member key that was cleared', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isMemberKey: {'details'}.contains);

    expect(target, {'id': '1'});
  });

  test('keeps a null that a member sends', () {
    final target = <String, Object?>{'details': null};

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isMemberKey: {'details'}.contains);

    expect(target, {'details': null});
  });

  test('keeps the value of a member that defines the key in one variant', () {
    final target = <String, Object?>{'id': '2'};

    mergeAdditionalJson(target, {'id': '1'}, isMemberKey: (_) => false);

    expect(target, {'id': '2'});
  });

  test('does not change the objects it merges', () {
    final details = <String, Object?>{'name': 'Ada'};
    final additional = <String, Object?>{'level': 3};

    mergeAdditionalJson(
      {'details': details},
      {'details': additional},
      isMemberKey: {'details'}.contains,
    );

    expect(details, {'name': 'Ada'});
    expect(additional, {'level': 3});
  });
}
