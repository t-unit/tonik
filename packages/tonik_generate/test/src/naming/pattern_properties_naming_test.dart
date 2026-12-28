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
        isReadOnly: false,
        isWriteOnly: false,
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
    test('^x- becomes xProperties', () {
      expect(namesOf([pattern('^x-')]), ['xProperties']);
    });

    test('x- becomes xProperties', () {
      expect(namesOf([pattern('x-')]), ['xProperties']);
    });

    test('^count_ becomes countProperties', () {
      expect(namesOf([pattern('^count_')]), ['countProperties']);
    });

    test('^xCount becomes xCountProperties', () {
      expect(namesOf([pattern('^xCount')]), ['xCountProperties']);
    });

    test(r'_url$ becomes urlProperties', () {
      expect(namesOf([pattern(r'_url$')]), ['urlProperties']);
    });

    test(r'^x\- becomes xProperties', () {
      expect(namesOf([pattern(r'^x\-')]), ['xProperties']);
    });

    test(r'^x\.team\. becomes xTeamProperties', () {
      expect(namesOf([pattern(r'^x\.team\.')]), ['xTeamProperties']);
    });

    test('^/api/ becomes apiProperties', () {
      expect(namesOf([pattern('^/api/')]), ['apiProperties']);
    });

    test('^x-.* becomes xProperties', () {
      expect(namesOf([pattern('^x-.*')]), ['xProperties']);
    });

    test(r'^x-.*_url$ becomes xProperties', () {
      expect(namesOf([pattern(r'^x-.*_url$')]), ['xProperties']);
    });

    test(r'^[a-z]+_url$ becomes urlProperties', () {
      expect(namesOf([pattern(r'^[a-z]+_url$')]), ['urlProperties']);
    });

    test(r'^\d+_id$ becomes idProperties', () {
      expect(namesOf([pattern(r'^\d+_id$')]), ['idProperties']);
    });

    test(r'\d_id$ becomes idProperties', () {
      expect(namesOf([pattern(r'\d_id$')]), ['idProperties']);
    });

    test(r'^foo$ becomes fooProperties', () {
      expect(namesOf([pattern(r'^foo$')]), ['fooProperties']);
    });

    test('^x-(a|b) becomes xProperties', () {
      expect(namesOf([pattern('^x-(a|b)')]), ['xProperties']);
    });

    test('^x-[a|b] becomes xProperties', () {
      expect(namesOf([pattern('^x-[a|b]')]), ['xProperties']);
    });

    test('^label[0-9]+ becomes labelProperties', () {
      expect(namesOf([pattern('^label[0-9]+')]), ['labelProperties']);
    });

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
    test(r'^[a-z]{2}$ becomes patternProperties', () {
      expect(namesOf([pattern(r'^[a-z]{2}$')]), ['patternProperties']);
    });

    test('.* becomes patternProperties', () {
      expect(namesOf([pattern('.*')]), ['patternProperties']);
    });

    test('an empty regex becomes patternProperties', () {
      expect(namesOf([pattern('')]), ['patternProperties']);
    });

    test('^/ becomes patternProperties', () {
      expect(namesOf([pattern('^/')]), ['patternProperties']);
    });

    test(r'^\d+$ becomes patternProperties', () {
      expect(namesOf([pattern(r'^\d+$')]), ['patternProperties']);
    });

    test(r'^\w+$ becomes patternProperties', () {
      expect(namesOf([pattern(r'^\w+$')]), ['patternProperties']);
    });

    test('^x? becomes patternProperties', () {
      expect(namesOf([pattern('^x?')]), ['patternProperties']);
    });

    test('^(x-|y-) becomes patternProperties', () {
      expect(namesOf([pattern('^(x-|y-)')]), ['patternProperties']);
    });

    test('^(?!x-) becomes patternProperties', () {
      expect(namesOf([pattern('^(?!x-)')]), ['patternProperties']);
    });

    test(r'^a|b$ becomes patternProperties', () {
      expect(namesOf([pattern(r'^a|b$')]), ['patternProperties']);
    });

    test('^x-|^y- becomes patternProperties', () {
      expect(namesOf([pattern('^x-|^y-')]), ['patternProperties']);
    });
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
