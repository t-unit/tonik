import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/util/example_doc_formatter.dart';

void main() {
  group('formatExamplesAsDocs', () {
    test('returns empty list when given no examples', () {
      expect(formatExamplesAsDocs(const []), isEmpty);
    });

    group('headings', () {
      test('renders bare Example heading when name/summary absent', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'hi',
          ),
        ]);

        expect(result, ['/// **Example**:', '/// ```', '/// hi', '/// ```']);
      });

      test('includes name in heading when set', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'admin',
            summary: null,
            description: null,
            serializedValue: null,
            value: 42,
          ),
        ]);

        expect(result, [
          '/// **Example** "admin":',
          '/// ```json',
          '/// 42',
          '/// ```',
        ]);
      });

      test('appends summary after em dash when set', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'admin',
            summary: 'an admin user',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result.first, '/// **Example** "admin" — an admin user:');
      });

      test('renders summary without name', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: 'happy path',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result.first, '/// **Example** — happy path:');
      });

      test('treats empty summary as absent', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'admin',
            summary: '',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result.first, '/// **Example** "admin":');
      });

      test('removes carriage returns from name and summary', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'ad\rmin',
            summary: 'an admin\ruser',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result.first, '/// **Example** "admin" — an adminuser:');
      });

      test('comments multiline names and trailing summary newlines', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'admin\nclass Injected {}',
            summary: 'first\nsecond\n',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example** "admin',
          '/// class Injected {}" — first',
          '/// second',
          '/// :',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
        final formatter = DartFormatter(
          languageVersion: DartFormatter.latestLanguageVersion,
        );
        expect(
          () => formatter.format('${result.join('\n')}\nclass Example {}'),
          returnsNormally,
        );
      });

      test('normalizes CRLF and trailing newlines in example names', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'admin\r\n',
            summary: 'first\r\nsecond',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example** "admin',
          '/// " — first',
          '/// second:',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('passes through markdown-special chars in name and summary', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'a "quoted" name',
            summary: 'has *stars* and `ticks`',
            description: null,
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(
          result.first,
          '/// **Example** "a "quoted" name" — has *stars* and `ticks`:',
        );
      });
    });

    group('description', () {
      test('renders description block between heading and code fence', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: 'A typical admin user.',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// A typical admin user.',
          '///',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('prefixes each description line', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: 'line one\nline two',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// line one',
          '/// line two',
          '///',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('removes lone carriage returns within a description line', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: 'line one\rstill line one\nline two',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// line onestill line one',
          '/// line two',
          '///',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('treats CRLF in description as a single line break', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: 'line one\r\nline two',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// line one',
          '/// line two',
          '///',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });

      test('treats empty description as absent', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: '',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, ['/// **Example**:', '/// ```json', '/// 1', '/// ```']);
      });

      test('escapes a description line that opens a markdown fence', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: 'See:\n```json\n{"x":1}\n```',
            serializedValue: null,
            value: 1,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// See:',
          r'/// \```json',
          '/// {"x":1}',
          r'/// \```',
          '///',
          '/// ```json',
          '/// 1',
          '/// ```',
        ]);
      });
    });

    group('value rendering', () {
      test('renders string value in an untagged fence', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'plain text',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```',
          '/// plain text',
          '/// ```',
        ]);
      });

      test('renders multi-line string value with each line prefixed', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'first\nsecond',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```',
          '/// first',
          '/// second',
          '/// ```',
        ]);
      });

      test('removes carriage returns from string values', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'first\rsecond',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```',
          '/// firstsecond',
          '/// ```',
        ]);
      });

      test('removes text direction characters from every part', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: '\u202Aphone\u202C',
            summary: '\u202Bsummary\u202C',
            description: '\u2066description\u2069',
            serializedValue: '\u202D555\u202C',
            value: {'number': '\u202A555\u202C'},
          ),
        ]);

        expect(result, [
          '/// **Example** "phone" — summary:',
          '/// description',
          '///',
          '/// ```json',
          '/// {',
          '///   "number": "555"',
          '/// }',
          '/// ```',
          '/// Serialized:',
          '/// ```',
          '/// 555',
          '/// ```',
        ]);
      });

      test('removes text direction characters from string values', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: '\u202A555\u202C',
          ),
        ]);

        expect(result, ['/// **Example**:', '/// ```', '/// 555', '/// ```']);
      });

      test('renders int value as JSON', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 42,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// 42',
          '/// ```',
        ]);
      });

      test('renders bool value as JSON', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: true,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// true',
          '/// ```',
        ]);
      });

      test('renders list value as pretty JSON', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: [1, 2, 3],
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// [',
          '///   1,',
          '///   2,',
          '///   3',
          '/// ]',
          '/// ```',
        ]);
      });

      test('renders map value as pretty JSON', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: {'id': 1, 'name': 'alice'},
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// {',
          '///   "id": 1,',
          '///   "name": "alice"',
          '/// }',
          '/// ```',
        ]);
      });

      test('renders infinity as a quoted JSON string', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: double.infinity,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// "Infinity"',
          '/// ```',
        ]);
      });

      test('renders negative infinity as a quoted JSON string', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: double.negativeInfinity,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// "-Infinity"',
          '/// ```',
        ]);
      });

      test('renders NaN as a quoted JSON string', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: double.nan,
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// "NaN"',
          '/// ```',
        ]);
      });

      test('renders non-finite numbers in a list next to finite ones', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: [1.5, double.infinity, double.nan],
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// [',
          '///   1.5,',
          '///   "Infinity",',
          '///   "NaN"',
          '/// ]',
          '/// ```',
        ]);
      });

      test('renders non-finite numbers in nested objects', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: {
              'id': 1,
              'limits': {
                'max': double.infinity,
                'history': [double.negativeInfinity],
              },
            },
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ```json',
          '/// {',
          '///   "id": 1,',
          '///   "limits": {',
          '///     "max": "Infinity",',
          '///     "history": [',
          '///       "-Infinity"',
          '///     ]',
          '///   }',
          '/// }',
          '/// ```',
        ]);
      });

      test(
        'renders explicit-null value as JSON null when heading is present',
        () {
          final result = formatExamplesAsDocs([
            const DataExample(
              name: 'absent',
              summary: null,
              description: null,
              serializedValue: null,
              value: null,
            ),
          ]);

          expect(result, [
            '/// **Example** "absent":',
            '/// ```json',
            '/// null',
            '/// ```',
          ]);
        },
      );

      test(
        'skips an example whose value is null and has no other metadata',
        () {
          final result = formatExamplesAsDocs([
            const DataExample(
              name: null,
              summary: null,
              description: null,
              serializedValue: null,
              value: null,
            ),
          ]);

          expect(result, isEmpty);
        },
      );
    });

    group('fence escaping', () {
      test('uses a longer fence when value contains a triple-backtick run', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'before ``` after',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// ````',
          '/// before ``` after',
          '/// ````',
        ]);
      });

      test('uses a fence one longer than the longest backtick run', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: 'a ```` b',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// `````',
          '/// a ```` b',
          '/// `````',
        ]);
      });
    });

    group('serialized value', () {
      test('renders a labeled serialized fence after the data fence', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'a',
            summary: null,
            description: null,
            value: {'k': 1},
            serializedValue: 'k=1',
          ),
        ]);

        expect(result, [
          '/// **Example** "a":',
          '/// ```json',
          '/// {',
          '///   "k": 1',
          '/// }',
          '/// ```',
          '/// Serialized:',
          '/// ```',
          '/// k=1',
          '/// ```',
        ]);
      });

      test('renders only the serialized fence without a data value', () {
        final result = formatExamplesAsDocs([
          const SerializedExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: '"hello"',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// Serialized:',
          '/// ```',
          '/// "hello"',
          '/// ```',
        ]);
      });

      test('renders the serialized fence after the description', () {
        final result = formatExamplesAsDocs([
          const SerializedExample(
            name: null,
            summary: null,
            description: 'Form body.',
            serializedValue: 'k=1',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// Form body.',
          '///',
          '/// Serialized:',
          '/// ```',
          '/// k=1',
          '/// ```',
        ]);
      });

      test('treats CRLF in serialized value as a single line break', () {
        final result = formatExamplesAsDocs([
          const SerializedExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: 'a=1\r\nb=2',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// Serialized:',
          '/// ```',
          '/// a=1',
          '/// b=2',
          '/// ```',
        ]);
      });

      test('uses a longer fence when serialized value contains backticks', () {
        final result = formatExamplesAsDocs([
          const SerializedExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: 'before ``` after',
          ),
        ]);

        expect(result, [
          '/// **Example**:',
          '/// Serialized:',
          '/// ````',
          '/// before ``` after',
          '/// ````',
        ]);
      });
    });

    group('multiple examples', () {
      test(
        'separates entries with a blank /// line and preserves source order',
        () {
          final result = formatExamplesAsDocs([
            const DataExample(
              name: 'a',
              summary: null,
              description: null,
              serializedValue: null,
              value: 1,
            ),
            const DataExample(
              name: 'b',
              summary: null,
              description: null,
              serializedValue: null,
              value: 2,
            ),
          ]);

          expect(result, [
            '/// **Example** "a":',
            '/// ```json',
            '/// 1',
            '/// ```',
            '///',
            '/// **Example** "b":',
            '/// ```json',
            '/// 2',
            '/// ```',
          ]);
        },
      );

      test('omits skipped null-only entries from the output', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: 'kept',
            summary: null,
            description: null,
            serializedValue: null,
            value: 1,
          ),
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: null,
          ),
          const DataExample(
            name: 'also-kept',
            summary: null,
            description: null,
            serializedValue: null,
            value: 2,
          ),
        ]);

        expect(result, [
          '/// **Example** "kept":',
          '/// ```json',
          '/// 1',
          '/// ```',
          '///',
          '/// **Example** "also-kept":',
          '/// ```json',
          '/// 2',
          '/// ```',
        ]);
      });

      test('returns empty list when every entry is skipped', () {
        final result = formatExamplesAsDocs([
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: null,
          ),
          const DataExample(
            name: null,
            summary: null,
            description: null,
            serializedValue: null,
            value: null,
          ),
        ]);

        expect(result, isEmpty);
      });
    });
  });
}
