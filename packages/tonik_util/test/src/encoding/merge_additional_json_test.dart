import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('adds keys that no member defines', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(target, {'size': 3}, memberKeys: {'details'});

    expect(target, {'id': '1', 'size': 3});
  });

  test('adds the missing fields to an object of a member', () {
    final target = <String, Object?>{
      'details': {'name': 'Ada'},
    };

    mergeAdditionalJson(
      target,
      {
        'details': {'level': 3},
      },
      memberKeys: {'details'},
    );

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

    mergeAdditionalJson(
      target,
      {
        'details': {
          'note': 'old',
          'owner': {'name': 'Ada', 'age': 36},
        },
      },
      memberKeys: {'details'},
    );

    expect(target, {
      'details': {
        'note': 'new',
        'owner': {'name': 'Bob', 'age': 36},
      },
    });
  });

  test('leaves out a member key that was cleared', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(
      target,
      {
        'details': {'level': 3},
      },
      memberKeys: {'details'},
    );

    expect(target, {'id': '1'});
  });

  test('keeps a null that a member sends', () {
    final target = <String, Object?>{'details': null};

    mergeAdditionalJson(
      target,
      {
        'details': {'level': 3},
      },
      memberKeys: {'details'},
    );

    expect(target, {'details': null});
  });

  test('keeps a null inside an object that a member sends', () {
    final target = <String, Object?>{
      'details': {'note': null},
    };

    mergeAdditionalJson(
      target,
      {
        'details': {'note': 'old', 'level': 3},
      },
      memberKeys: {'details'},
    );

    expect(target, {
      'details': {'note': null, 'level': 3},
    });
  });

  test('keeps the value of a member that defines the key in one variant', () {
    final target = <String, Object?>{'id': '2'};

    mergeAdditionalJson(target, {'id': '1'}, memberKeys: {});

    expect(target, {'id': '2'});
  });

  test('does not change the objects it merges', () {
    final details = <String, Object?>{'name': 'Ada'};
    final additional = <String, Object?>{'level': 3};

    mergeAdditionalJson(
      {'details': details},
      {'details': additional},
      memberKeys: {'details'},
    );

    expect(details, {'name': 'Ada'});
    expect(additional, {'level': 3});
  });
}
