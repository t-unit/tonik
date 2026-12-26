import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';

void main() {
  PatternProperty pattern(String pattern, {String? nameOverride}) =>
      PatternProperty(
        pattern: pattern,
        isUnicode: true,
        model: StringModel(context: Context.initial()),
        isValueNullable: false,
        nameOverride: nameOverride,
      );

  List<String> namesOf(
    List<PatternProperty> patternProperties, {
    Set<String> reservedNames = const {},
  }) => NameGenerator().generatePatternPropertiesFieldNames(
    patternProperties: patternProperties,
    reservedNames: reservedNames,
  );

  group('text of the regex', () {
    const cases = {
      '^x-': 'xProperties',
      'x-': 'xProperties',
      '^count_': 'countProperties',
      '^xCount': 'xCountProperties',
      r'_url$': 'urlProperties',
      r'^x\-': 'xProperties',
      r'^x\.team\.': 'xTeamProperties',
      '^/api/': 'apiProperties',
      '^x-.*': 'xProperties',
      r'^x-.*_url$': 'xProperties',
      r'^[a-z]+_url$': 'urlProperties',
      r'^\d+_id$': 'idProperties',
      r'\d_id$': 'idProperties',
      r'^foo$': 'fooProperties',
      '^x-(a|b)': 'xProperties',
      '^x-[a|b]': 'xProperties',
      '^label[0-9]+': 'labelProperties',
    };

    for (final MapEntry(key: regex, value: name) in cases.entries) {
      test('names the map for $regex', () {
        expect(namesOf([pattern(regex)]), [name]);
      });
    }

    test('leaves out a last character that is optional or repeated', () {
      expect(namesOf([pattern('^items?')]), ['itemProperties']);
      expect(namesOf([pattern('^items*')]), ['itemProperties']);
      expect(namesOf([pattern('^items{2}')]), ['itemProperties']);
    });

    test('keeps a last character that occurs at least once', () {
      expect(namesOf([pattern('^items+')]), ['itemsProperties']);
    });
  });

  group('regex without usable text', () {
    const regexes = [
      r'^[a-z]{2}$',
      '.*',
      '',
      '^/',
      r'^\d+$',
      r'^\w+$',
      '^x?',
      '^(x-|y-)',
      '^(?!x-)',
      r'^a|b$',
      '^x-|^y-',
    ];

    for (final regex in regexes) {
      test('uses patternProperties for "$regex"', () {
        expect(namesOf([pattern(regex)]), ['patternProperties']);
      });
    }
  });

  group('custom name', () {
    test('wins over the text of the regex', () {
      expect(namesOf([pattern('^x-', nameOverride: 'extensions')]), [
        'extensions',
      ]);
    });

    test('is normalized to a Dart name', () {
      expect(namesOf([pattern('^x-', nameOverride: 'my-extensions')]), [
        'myExtensions',
      ]);
    });
  });

  group('name clashes', () {
    test('number later patterns with the same text', () {
      expect(namesOf([pattern('^x-'), pattern('^x_'), pattern('^x/')]), [
        'xProperties',
        'xProperties2',
        'xProperties3',
      ]);
    });

    test('number later patterns without text', () {
      expect(namesOf([pattern(r'^\d+$'), pattern(r'^[a-z]{2}$')]), [
        'patternProperties',
        'patternProperties2',
      ]);
    });

    test('keep names that are already reserved', () {
      expect(namesOf([pattern('^x-')], reservedNames: {'xProperties'}), [
        'xProperties2',
      ]);
    });
  });

  test('names do not depend on the order of the patterns', () {
    expect(namesOf([pattern('^x-'), pattern('^count_')]), [
      'xProperties',
      'countProperties',
    ]);
    expect(namesOf([pattern('^count_'), pattern('^x-')]), [
      'countProperties',
      'xProperties',
    ]);
  });
}
