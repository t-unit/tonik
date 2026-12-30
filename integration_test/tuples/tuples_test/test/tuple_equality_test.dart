import 'package:test/test.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  test('rest items compare by value', () {
    final first = Collected.fromJson(const {
      'row': ['2026-01-02', 'note', 1, 2.5],
    });
    final second = Collected.fromJson(const {
      'row': ['2026-01-02', 'note', 1, 2.5],
    });
    final different = Collected.fromJson(const {
      'row': ['2026-01-02', 'note', 1, 3],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('a list in a position compares by value', () {
    final first = Collected.fromJson(const {
      'tagged': [
        'a',
        ['x', 'y'],
      ],
    });
    final second = Collected.fromJson(const {
      'tagged': [
        'a',
        ['x', 'y'],
      ],
    });
    final different = Collected.fromJson(const {
      'tagged': [
        'a',
        ['x', 'z'],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('a list in a nested tuple compares by value', () {
    final first = Collected.fromJson(const {
      'nested': [
        1,
        [
          'a',
          ['x'],
        ],
      ],
    });
    final second = Collected.fromJson(const {
      'nested': [
        1,
        [
          'a',
          ['x'],
        ],
      ],
    });
    final different = Collected.fromJson(const {
      'nested': [
        1,
        [
          'a',
          ['y'],
        ],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('tuples in a list compare by value', () {
    final first = Collected.fromJson(const {
      'list': [
        [
          'a',
          ['x'],
        ],
      ],
    });
    final second = Collected.fromJson(const {
      'list': [
        [
          'a',
          ['x'],
        ],
      ],
    });
    final different = Collected.fromJson(const {
      'list': [
        [
          'a',
          ['y'],
        ],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('tuples in additional properties compare by value', () {
    final first = Collected.fromJson(const {
      'extra': [
        'a',
        ['x'],
      ],
    });
    final second = Collected.fromJson(const {
      'extra': [
        'a',
        ['x'],
      ],
    });
    final different = Collected.fromJson(const {
      'extra': [
        'a',
        ['y'],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('tuples in pattern properties compare by value', () {
    final first = Collected.fromJson(const {
      'x-tagged': [
        'a',
        ['x'],
      ],
    });
    final second = Collected.fromJson(const {
      'x-tagged': [
        'a',
        ['x'],
      ],
    });
    final different = Collected.fromJson(const {
      'x-tagged': [
        'a',
        ['y'],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('a recursive tuple compares every level by value', () {
    final first = Collected.fromJson(const {
      'tree': [
        'root',
        [
          [
            'branch',
            [
              ['leaf'],
            ],
          ],
        ],
      ],
    });
    final second = Collected.fromJson(const {
      'tree': [
        'root',
        [
          [
            'branch',
            [
              ['leaf'],
            ],
          ],
        ],
      ],
    });
    final different = Collected.fromJson(const {
      'tree': [
        'root',
        [
          [
            'branch',
            [
              ['other'],
            ],
          ],
        ],
      ],
    });

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('a oneOf variant compares rest items by value', () {
    final first = RowOrPet.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final second = RowOrPet.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final different = RowOrPet.fromJson(const ['2026-01-02', 'note', 1, 3]);

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('an anyOf member compares rest items by value', () {
    final first = RowAnyPet.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final second = RowAnyPet.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final different = RowAnyPet.fromJson(const ['2026-01-02', 'note', 1, 3]);

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });

  test('an allOf member compares rest items by value', () {
    final first = RowAndLabel.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final second = RowAndLabel.fromJson(const ['2026-01-02', 'note', 1, 2.5]);
    final different = RowAndLabel.fromJson(const ['2026-01-02', 'note', 1, 3]);

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first, isNot(different));
  });
}
