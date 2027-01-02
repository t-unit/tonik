import 'dart:convert';

import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

class const _Composite(final ParameterValue? value)
    extends CompositeParameterEncodable {
  this : super('Pet');

  @override
  ParameterValue? toParameterValue({bool allowEmpty = true}) => value;

  @override
  Object? toJson() => null;
}

void main() {
  group('text', () {
    const composite = _Composite(PropertyValue.scalar('a/b'));

    test('is escaped in every style', () {
      expect(composite.toSimple(explode: false, allowEmpty: false), 'a%2Fb');
      expect(
        composite.toForm(
          'p',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        [(name: 'p', value: 'a%2Fb')],
      );
      expect(composite.toLabel(explode: false, allowEmpty: false), '.a%2Fb');
      expect(
        composite.toMatrix('p', explode: false, allowEmpty: false),
        ';p=a%2Fb',
      );
      expect(
        composite.uriEncode(allowEmpty: false, textEncoding: utf8),
        'a%2Fb',
      );
    });

    test('stays literal in headers', () {
      expect(
        composite.toSimple(explode: false, allowEmpty: false, literal: true),
        'a/b',
      );
    });

    test('keeps reserved characters in forms when allowed', () {
      expect(
        composite.toForm(
          'p',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
          allowReserved: true,
        ),
        [(name: 'p', value: 'a/b')],
      );
    });

    test('cannot be pipe-delimited', () {
      expect(
        () => composite.toPipeDelimited('p', allowEmpty: false),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'parameterProperties not supported for Pet',
          ),
        ),
      );
    });

    test('cannot be space-delimited', () {
      expect(
        () => composite.toSpaceDelimited('p', allowEmpty: false),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'parameterProperties not supported for Pet',
          ),
        ),
      );
    });

    test('has no properties', () {
      expect(
        composite.parameterProperties,
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'parameterProperties not supported for Pet',
          ),
        ),
      );
    });
  });

  group('list', () {
    const composite = _Composite(PropertyValue.array(['a,b', 'c']));

    test('escapes each element in every style', () {
      expect(composite.toSimple(explode: false, allowEmpty: false), 'a%2Cb,c');
      expect(
        composite.toForm(
          'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
        ),
        [(name: 'p', value: 'a%2Cb'), (name: 'p', value: 'c')],
      );
      expect(composite.toLabel(explode: true, allowEmpty: false), '.a%2Cb.c');
      expect(
        composite.toMatrix('p', explode: true, allowEmpty: false),
        ';p=a%2Cb;p=c',
      );
    });

    test('keeps reserved characters in forms when allowed', () {
      expect(
        const _Composite(PropertyValue.array(['a/b', 'c'])).toForm(
          'p',
          explode: false,
          allowEmpty: false,
          textEncoding: utf8,
          allowReserved: true,
        ),
        [(name: 'p', value: 'a/b,c')],
      );
    });

    test('joins escaped elements with pipes', () {
      expect(
        const _Composite(PropertyValue.array(['a|b', 'c d']))
            .toPipeDelimited('a&b', allowEmpty: false),
        [(name: 'a%26b', value: 'a%7Cb|c%20d')],
      );
    });

    test('joins escaped elements with encoded spaces', () {
      expect(
        const _Composite(PropertyValue.array(['a|b', 'c/d']))
            .toSpaceDelimited('a&b', allowEmpty: false),
        [(name: 'a%26b', value: 'a%7Cb%20c%2Fd')],
      );
    });

    test('keeps reserved characters in delimited styles when allowed', () {
      const composite = _Composite(PropertyValue.array(['a/b', 'c']));

      expect(
        composite.toPipeDelimited('p', allowEmpty: false, allowReserved: true),
        [(name: 'p', value: 'a/b|c')],
      );
      expect(
        composite.toSpaceDelimited('p', allowEmpty: false, allowReserved: true),
        [(name: 'p', value: 'a/b%20c')],
      );
    });

    test('is omitted from delimited styles when empty', () {
      const composite = _Composite(PropertyValue.array([]));

      expect(composite.toPipeDelimited('p', allowEmpty: false), isEmpty);
      expect(composite.toPipeDelimited('p', allowEmpty: true), isEmpty);
      expect(composite.toSpaceDelimited('p', allowEmpty: false), isEmpty);
      expect(composite.toSpaceDelimited('p', allowEmpty: true), isEmpty);
    });

    test('repeats the name for each element in exploded delimited styles', () {
      const composite = _Composite(PropertyValue.array(['a|b', 'c/d']));

      expect(
        composite.toPipeDelimited('a&b', allowEmpty: false, explode: true),
        [(name: 'a%26b', value: 'a%7Cb'), (name: 'a%26b', value: 'c%2Fd')],
      );
      expect(
        composite.toSpaceDelimited('a&b', allowEmpty: false, explode: true),
        [(name: 'a%26b', value: 'a%7Cb'), (name: 'a%26b', value: 'c%2Fd')],
      );
    });

    test('keeps reserved characters when exploded and allowed', () {
      const composite = _Composite(PropertyValue.array(['a/b', 'c']));

      expect(
        composite.toPipeDelimited(
          'p',
          allowEmpty: false,
          allowReserved: true,
          explode: true,
        ),
        [(name: 'p', value: 'a/b'), (name: 'p', value: 'c')],
      );
      expect(
        composite.toSpaceDelimited(
          'p',
          allowEmpty: false,
          allowReserved: true,
          explode: true,
        ),
        [(name: 'p', value: 'a/b'), (name: 'p', value: 'c')],
      );
    });

    test('is omitted from exploded delimited styles when empty', () {
      const composite = _Composite(PropertyValue.array([]));

      expect(
        composite.toPipeDelimited('p', allowEmpty: false, explode: true),
        isEmpty,
      );
      expect(
        composite.toSpaceDelimited('p', allowEmpty: false, explode: true),
        isEmpty,
      );
    });

    test('keeps empty elements in delimited styles', () {
      const composite = _Composite(PropertyValue.array(['a', '', 'b']));

      expect(composite.toPipeDelimited('p', allowEmpty: false), [
        (name: 'p', value: 'a||b'),
      ]);
      expect(composite.toPipeDelimited('p', allowEmpty: true), [
        (name: 'p', value: 'a||b'),
      ]);
      expect(composite.toSpaceDelimited('p', allowEmpty: false), [
        (name: 'p', value: 'a%20%20b'),
      ]);
      expect(composite.toSpaceDelimited('p', allowEmpty: true), [
        (name: 'p', value: 'a%20%20b'),
      ]);
    });

    test('cannot be URI encoded', () {
      expect(
        () => composite.uriEncode(allowEmpty: false, textEncoding: utf8),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Cannot uriEncode Pet: complex types cannot be URI-encoded',
          ),
        ),
      );
    });
  });

  group('object', () {
    const composite = _Composite(
      ObjectParameterValue({
        'name': PropertyValue.scalar('a/b'),
        'tags': PropertyValue.array(['x', 'y']),
      }),
    );

    test('sends its properties in every style', () {
      expect(
        composite.toSimple(explode: true, allowEmpty: false),
        'name=a%2Fb,tags=x,y',
      );
      expect(
        composite.toLabel(explode: true, allowEmpty: false),
        '.name=a%2Fb.tags=x,y',
      );
      expect(
        composite.toMatrix('p', explode: true, allowEmpty: false),
        ';name=a%2Fb;tags=x,y',
      );
    });

    test('alternates names and values in delimited styles', () {
      expect(composite.toPipeDelimited('p', allowEmpty: false), [
        (name: 'p', value: 'name|a%2Fb|tags|x|y'),
      ]);
      expect(composite.toSpaceDelimited('p', allowEmpty: false), [
        (name: 'p', value: 'name%20a%2Fb%20tags%20x%20y'),
      ]);
    });

    test('cannot be exploded in pipe-delimited style', () {
      expect(
        () => composite.toPipeDelimited('p', allowEmpty: false, explode: true),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Pet: pipeDelimited encoding of objects with explode: true is not '
                'defined by the specification',
          ),
        ),
      );
    });

    test('cannot be exploded in space-delimited style', () {
      expect(
        () => composite.toSpaceDelimited('p', allowEmpty: false, explode: true),
        throwsA(
          isA<EncodingException>().having(
            (e) => e.message,
            'message',
            'Pet: spaceDelimited encoding of objects with explode: true is not '
                'defined by the specification',
          ),
        ),
      );
    });

    test('applies field encodings in forms', () {
      expect(
        composite.toForm(
          'p',
          explode: true,
          allowEmpty: false,
          textEncoding: utf8,
          fieldEncodings: const {'tags': FormFieldEncoding(explode: true)},
        ),
        [
          (name: 'name', value: 'a%2Fb'),
          (name: 'tags', value: 'x'),
          (name: 'tags', value: 'y'),
        ],
      );
    });
  });

  test('null sends nothing in every style', () {
    const composite = _Composite(null);

    expect(composite.toSimple(explode: false, allowEmpty: false), '');
    expect(
      composite.toForm(
        'p',
        explode: false,
        allowEmpty: false,
        textEncoding: utf8,
      ),
      isEmpty,
    );
    expect(composite.toLabel(explode: false, allowEmpty: false), '');
    expect(composite.toMatrix('p', explode: false, allowEmpty: false), '');
    expect(composite.toPipeDelimited('p', allowEmpty: true), isEmpty);
    expect(composite.toSpaceDelimited('p', allowEmpty: true), isEmpty);
    expect(composite.uriEncode(allowEmpty: false, textEncoding: utf8), '');
    expect(composite.parameterProperties(), isEmpty);
  });
}
