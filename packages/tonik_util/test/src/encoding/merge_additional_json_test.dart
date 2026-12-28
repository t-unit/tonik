import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('adds keys that are not shared', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(target, {'size': 3}, isShared: {'details'}.contains);

    expect(target, {'id': '1', 'size': 3});
  });

  test('adds the missing fields of a shared object', () {
    final target = <String, Object?>{
      'details': {'name': 'Ada'},
    };

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isShared: {'details'}.contains);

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
    }, isShared: {'details'}.contains);

    expect(target, {
      'details': {
        'note': 'new',
        'owner': {'name': 'Bob', 'age': 36},
      },
    });
  });

  test('leaves out a shared key that the target does not have', () {
    final target = <String, Object?>{'id': '1'};

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isShared: {'details'}.contains);

    expect(target, {'id': '1'});
  });

  test('keeps a shared null of the target', () {
    final target = <String, Object?>{'details': null};

    mergeAdditionalJson(target, {
      'details': {'level': 3},
    }, isShared: {'details'}.contains);

    expect(target, {'details': null});
  });

  test('does not change the objects it merges', () {
    final details = <String, Object?>{'name': 'Ada'};
    final additional = <String, Object?>{'level': 3};

    mergeAdditionalJson(
      {'details': details},
      {'details': additional},
      isShared: {'details'}.contains,
    );

    expect(details, {'name': 'Ada'});
    expect(additional, {'level': 3});
  });
}
