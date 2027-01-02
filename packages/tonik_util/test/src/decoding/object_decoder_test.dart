import 'package:test/test.dart';
import 'package:tonik_util/src/decoding/decoding_exception.dart';
import 'package:tonik_util/src/decoding/object_decoder.dart';
import 'package:tonik_util/src/encoding/simple_encoder_extensions.dart';

void main() {
  test('preserves literal percent keys in exploded headers', () {
    expect(
      '%41=encoded,A=letter,a%=raw'.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'%41', 'A', 'a%'},
        listKeys: {},
        isHeader: true,
      ),
      {'%41': 'encoded', 'A': 'letter', 'a%': 'raw'},
    );
  });

  test('supports explicit literal keys without header tokenization', () {
    expect(
      '%41,encoded,A,letter,a%,raw'.decodeObject(
        explode: false,
        explodeSeparator: ',',
        expectedKeys: {'%41', 'A', 'a%'},
        listKeys: {},
        percentDecodeKeys: false,
      ),
      {'%41': 'encoded', 'A': 'letter', 'a%': 'raw'},
    );
  });

  test('keeps header list lookahead and additional keys literal', () {
    expect(
      'a%,extra,%41,other,tags,100%,%6Eame,name,Alice'.decodeObject(
        explode: false,
        explodeSeparator: ',',
        expectedKeys: {'tags', 'name'},
        listKeys: {'tags'},
        captureAdditionalKeys: true,
        isHeader: true,
      ),
      {'a%': 'extra', '%41': 'other', 'tags': '100%,%6Eame', 'name': 'Alice'},
    );
  });

  test('keeps plus signs literal in simple keys', () {
    expect(
      'first+name=Ada,x+y=1'.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'first+name'},
        listKeys: {},
        captureAdditionalKeys: true,
        percentDecodeKeys: false,
      ),
      {'first+name': 'Ada', 'x+y': '1'},
    );
  });

  test('keeps plus signs literal in header keys', () {
    expect(
      'first+name=Ada,x+y=1'.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'first+name'},
        listKeys: {},
        captureAdditionalKeys: true,
        isHeader: true,
      ),
      {'first+name': 'Ada', 'x+y': '1'},
    );
  });

  test('matches literal percent discriminator names in headers', () {
    expect(
      'kind%=person'.findHeaderDiscriminator('kind%', {'person'}),
      'person',
    );
    expect(
      '%41=person,A=other'.findHeaderDiscriminator('%41', {'person'}),
      'person',
    );
    expect('%41=person'.findHeaderDiscriminator('A', {'person'}), isNull);
  });

  test('wraps malformed exploded object keys with decoding context', () {
    expect(
      () => '%=a=b'.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {},
        listKeys: {},
        context: 'Example.fromSimple',
      ),
      throwsA(
        isA<InvalidFormatException>()
            .having((e) => e.value, 'value', '%')
            .having((e) => e.format, 'format', contains('Example.fromSimple')),
      ),
    );
    expect(
      () => '%FF=a=b'.decodeObject(
        explode: true,
        explodeSeparator: '&',
        expectedKeys: {},
        listKeys: {},
      ),
      throwsA(isA<InvalidFormatException>()),
    );
  });

  test('finds a header discriminator containing equals signs', () {
    expect(
      'kind=person=special, name=Alice'.findHeaderDiscriminator('kind', {
        'person=special',
      }),
      'person=special',
    );
  });

  test('round-trips literal simple object values containing equals', () {
    final encoded = {
      'data': 'YQ==',
      'url': 'https://example.test/?a=b',
    }.toSimple(explode: true, allowEmpty: true, literal: true);

    expect(encoded, 'data=YQ==,url=https://example.test/?a=b');
    expect(
      encoded.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'data', 'url'},
        listKeys: {},
      ),
      {'data': 'YQ==', 'url': 'https://example.test/?a=b'},
    );
  });

  test('keeps quoted header list continuation before an equals value', () {
    expect(
      'tags=red, "a=b", data=YQ=='.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'tags', 'data'},
        listKeys: {'tags'},
        isHeader: true,
      ),
      {'tags': 'red,"a=b"', 'data': 'YQ=='},
    );
  });

  test('uses the first unquoted equals after a quoted header key', () {
    expect(
      '"key=part"=YQ==,extra=a=b'.decodeObject(
        explode: true,
        explodeSeparator: ',',
        expectedKeys: {'"key=part"'},
        listKeys: {},
        captureAdditionalKeys: true,
        isHeader: true,
      ),
      {'"key=part"': 'YQ==', 'extra': 'a=b'},
    );
  });

  test('ignores malformed scalar pairs when looking for a header tag', () {
    expect('a=b=c'.findHeaderDiscriminator('kind', {'person'}), isNull);
    expect('hello, "world'.findHeaderDiscriminator('kind', {'person'}), isNull);
  });

  test('finds a recognized header tag after unrelated malformed pairs', () {
    expect(
      'a=b=c, %=bad, kind=unknown, kind=person'.findHeaderDiscriminator(
        'kind',
        {'person'},
      ),
      'person',
    );
  });

  test('does not mistake a quoted header value for a discriminator', () {
    expect(
      'name="Alice, kind=person", kind=person'.findHeaderDiscriminator('kind', {
        'person',
      }),
      'person',
    );
    expect(
      'name="Alice, kind=person"'.findHeaderDiscriminator('kind', {'person'}),
      isNull,
    );
  });

  test('retains a recognized header tag before a malformed quoted tail', () {
    expect(
      'kind=person, name="Alice'.findHeaderDiscriminator('kind', {'person'}),
      'person',
    );
  });

  test('decodes header object pairs with optional whitespace', () {
    final result = 'name,Alice, age,30'.decodeObject(
      explode: false,
      explodeSeparator: ',',
      expectedKeys: {'name', 'age'},
      listKeys: {},
      isHeader: true,
    );

    expect(result, {'name': 'Alice', 'age': '30'});
  });

  test('keeps quoted equals and commas inside exploded header list values', () {
    final result = 'name="Alice=Bob, Jr.", tags=red, "blue=green,yellow"'
        .decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'name', 'tags'},
          listKeys: {'tags'},
          isHeader: true,
        );

    expect(result, {
      'name': '"Alice=Bob, Jr."',
      'tags': 'red,"blue=green,yellow"',
    });
  });

  test('captures additional header keys before a list property', () {
    final result = 'note,"a=b,c", name,Alice, tags,red, "blue,green"'
        .decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'name', 'tags'},
          listKeys: {'tags'},
          captureAdditionalKeys: true,
          isHeader: true,
        );

    expect(result, {
      'note': '"a=b,c"',
      'name': 'Alice',
      'tags': 'red,"blue,green"',
    });
  });

  test('keeps ordinary simple object whitespace behavior unchanged', () {
    final result = 'name,Alice, age,30'.decodeObject(
      explode: false,
      explodeSeparator: ',',
      expectedKeys: {'name', 'age'},
      listKeys: {},
    );

    expect(result, {'name': 'Alice'});
  });

  group('ObjectDecoder', () {
    group('decodeObject with explode=true and ampersand separator', () {
      test('decodes simple key-value pairs', () {
        final result = 'name=John&age=30&city=NYC'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age', 'city'},
          listKeys: {},
        );

        expect(result, {'name': 'John', 'age': '30', 'city': 'NYC'});
      });

      test('decodes single key-value pair', () {
        final result = 'name=John'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('decodes with URI-encoded keys', () {
        final result = 'first%20name=John&last%20name=Doe'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'first name', 'last name'},
          listKeys: {},
        );

        expect(result, {'first name': 'John', 'last name': 'Doe'});
      });

      test('decodes plus as a space in keys', () {
        final result = 'first+name=Ada'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'first name'},
          listKeys: {},
        );

        expect(result, {'first name': 'Ada'});
      });

      test('keeps plus and encoded plus keys apart', () {
        final result = 'x-team+name=v&x-team%2Bname=w'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result, {'x-team name': 'v', 'x-team+name': 'w'});
      });

      test('does not decode URI-encoded values with form style', () {
        final result = 'name=John%20Doe&email=test%40example.com'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'email'},
          listKeys: {},
        );

        expect(result, {'name': 'John%20Doe', 'email': 'test%40example.com'});
      });

      test('does not decode values with simple style', () {
        final result = 'name=John%20Doe&email=test%40example.com'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'email'},
          listKeys: {},
        );

        expect(result, {'name': 'John%20Doe', 'email': 'test%40example.com'});
      });

      test('handles empty values', () {
        final result = 'name=&age=30'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age'},
          listKeys: {},
        );

        expect(result, {'name': '', 'age': '30'});
      });

      test('ignores unexpected keys', () {
        final result = 'name=John&unknown=value&age=30'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age'},
          listKeys: {},
        );

        expect(result, {'name': 'John', 'age': '30'});
      });

      test('ignores unexpected list properties and their items', () {
        final result = 'ids=1,2,3&tags=tag1,tag2,tag3'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'ids'},
          listKeys: {'ids'},
        );

        expect(result, {'ids': '1,2,3'});
      });

      test('skips tokens without equals for forward compatibility', () {
        final result = 'name=John&invalidpair'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('preserves equals signs after the first form separator', () {
        expect(
          'name=John=Doe&data=YQ=='.decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'name', 'data'},
            listKeys: {},
          ),
          {'name': 'John=Doe', 'data': 'YQ=='},
        );
      });

      test('passes context in exceptions', () {
        try {
          'name=John&missing'.decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'name'},
            listKeys: {},
            captureAdditionalKeys: true,
            context: 'TestModel.fromForm',
          );
          fail('Should have thrown InvalidFormatException');
        } on InvalidFormatException catch (e) {
          expect(e, isA<InvalidFormatException>());
          expect(e.toString(), contains('TestModel.fromForm'));
        }
      });
    });

    group('decodeObject with explode=true and list values', () {
      test('decodes list values with semicolon separator', () {
        final result = 'numbers=1,2,3,4,5;strings=a,b,c,d,e,f;blub=asdf'
            .decodeObject(
              explode: true,
              explodeSeparator: ';',
              expectedKeys: {'numbers', 'strings', 'blub'},
              listKeys: {'numbers', 'strings'},
            );

        expect(result, {
          'numbers': '1,2,3,4,5',
          'strings': 'a,b,c,d,e,f',
          'blub': 'asdf',
        });
      });

      test('decodes list values with ampersand separator', () {
        final result = 'ids=1,2,3&names=john,jane,joe&count=42'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'ids', 'names', 'count'},
          listKeys: {'ids', 'names'},
        );

        expect(result, {
          'ids': '1,2,3',
          'names': 'john,jane,joe',
          'count': '42',
        });
      });

      test('decodes single list value', () {
        final result = 'numbers=1,2,3'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'numbers'},
          listKeys: {'numbers'},
        );

        expect(result, {'numbers': '1,2,3'});
      });

      test('decodes empty list value', () {
        final result = 'numbers=&name=John'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'numbers', 'name'},
          listKeys: {'numbers'},
        );

        expect(result, {'numbers': '', 'name': 'John'});
      });

      test('decodes mix of list and non-list properties', () {
        final result = 'id=123&tags=foo,bar,baz&name=Test&codes=A,B,C'
            .decodeObject(
              explode: true,
              explodeSeparator: '&',
              expectedKeys: {'id', 'tags', 'name', 'codes'},
              listKeys: {'tags', 'codes'},
            );

        expect(result, {
          'id': '123',
          'tags': 'foo,bar,baz',
          'name': 'Test',
          'codes': 'A,B,C',
        });
      });
    });

    group('decodeObject with explode=false and no lists', () {
      test('decodes alternating key-value pairs', () {
        final result = 'name,John,age,30,city,NYC'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age', 'city'},
          listKeys: {},
        );

        expect(result, {'name': 'John', 'age': '30', 'city': 'NYC'});
      });

      test('decodes single key-value pair', () {
        final result = 'name,John'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('decodes with URI-encoded keys', () {
        final result = 'first%20name,John,last%20name,Doe'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'first name', 'last name'},
          listKeys: {},
        );

        expect(result, {'first name': 'John', 'last name': 'Doe'});
      });

      test('decodes plus as a space in keys', () {
        final result = 'first+name,Ada'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'first name'},
          listKeys: {},
        );

        expect(result, {'first name': 'Ada'});
      });

      test('keeps plus and encoded plus keys apart', () {
        final result = 'x-team+name,v,x-team%2Bname,w'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result, {'x-team name': 'v', 'x-team+name': 'w'});
      });

      test('does not decode URI-encoded values with form style', () {
        final result = 'name,John%20Doe,email,test%40example.com'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name', 'email'},
          listKeys: {},
        );

        expect(result, {'name': 'John%20Doe', 'email': 'test%40example.com'});
      });

      test('does not decode values with simple style', () {
        final result = 'name,John%20Doe,email,test%40example.com'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name', 'email'},
          listKeys: {},
        );

        expect(result, {'name': 'John%20Doe', 'email': 'test%40example.com'});
      });

      test('handles empty values', () {
        final result = 'name,,age,30'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age'},
          listKeys: {},
        );

        expect(result, {'name': '', 'age': '30'});
      });

      test('ignores unexpected keys', () {
        final result = 'name,John,unknown,value,age,30'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age'},
          listKeys: {},
        );

        expect(result, {'name': 'John', 'age': '30'});
      });

      test(
        'throws InvalidFormatException for odd number of parts without lists',
        () {
          expect(
            () => 'name,John,age'.decodeObject(
              explode: false,
              explodeSeparator: '&',
              expectedKeys: {'name', 'age'},
              listKeys: {},
            ),
            throwsA(isA<InvalidFormatException>()),
          );
        },
      );
    });

    group('decodeObject with explode=false and list values', () {
      test('decodes list at end of properties', () {
        final result = 'blub,asdf,numbers,1,2,3,4,5'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'blub', 'numbers'},
          listKeys: {'numbers'},
        );

        expect(result, {'blub': 'asdf', 'numbers': '1,2,3,4,5'});
      });

      test('decodes list in middle of properties', () {
        final result = 'numbers,1,2,3,4,5,strings,a,b,c,d,e,f,blub,asdf'
            .decodeObject(
              explode: false,
              explodeSeparator: ',',
              expectedKeys: {'numbers', 'strings', 'blub'},
              listKeys: {'numbers', 'strings'},
            );

        expect(result, {
          'numbers': '1,2,3,4,5',
          'strings': 'a,b,c,d,e,f',
          'blub': 'asdf',
        });
      });

      test('decodes single list property', () {
        final result = 'numbers,1,2,3,4,5'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'numbers'},
          listKeys: {'numbers'},
        );

        expect(result, {'numbers': '1,2,3,4,5'});
      });

      test('decodes mix of list and non-list properties', () {
        final result = 'id,123,tags,foo,bar,baz,name,Test'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'id', 'tags', 'name'},
          listKeys: {'tags'},
        );

        expect(result, {'id': '123', 'tags': 'foo,bar,baz', 'name': 'Test'});
      });

      test('decodes multiple consecutive lists', () {
        final result = 'nums,1,2,3,letters,a,b,c,value,end'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'nums', 'letters', 'value'},
          listKeys: {'nums', 'letters'},
        );

        expect(result, {'nums': '1,2,3', 'letters': 'a,b,c', 'value': 'end'});
      });

      test('decodes list with single item', () {
        final result = 'name,John,numbers,42,age,30'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'name', 'numbers', 'age'},
          listKeys: {'numbers'},
        );

        expect(result, {'name': 'John', 'numbers': '42', 'age': '30'});
      });

      test('decodes empty list value', () {
        final result = 'numbers,,name,John'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'numbers', 'name'},
          listKeys: {'numbers'},
        );

        expect(result, {'numbers': '', 'name': 'John'});
      });

      test('does not decode list with URI-encoded values', () {
        final result = 'tags,foo%20bar,baz%20qux,quux,id,123'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags', 'id'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'foo%20bar,baz%20qux,quux', 'id': '123'});
      });

      test('ends a list at a key containing a plus-encoded space', () {
        final result = 'tags,red,blue,first+name,Ada'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'tags', 'first name'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'red,blue', 'first name': 'Ada'});
      });

      test('treats non-key values in list as list items', () {
        final result = 'numbers,1,2,unknown,4,5'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'numbers'},
          listKeys: {'numbers'},
        );

        expect(result, {'numbers': '1,2,unknown,4,5'});
      });

      test('decodes a list whose only item is its own property name', () {
        final result = 'tags,tags'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'tags'});
      });

      test('decodes a list whose only item is another property name', () {
        final result = 'tags,name'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags', 'name'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'name'});
      });

      test('decodes a list whose first item is its own property name', () {
        final result = 'tags,tags,blue'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'tags,blue'});
      });

      test('decodes a list whose last item is its own property name', () {
        final result = 'tags,blue,tags'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'blue,tags'});
      });

      test('decodes a list containing the name of an earlier property', () {
        final result = 'name,Ada,tags,blue,name,red'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags', 'name'},
          listKeys: {'tags'},
        );

        expect(result, {'name': 'Ada', 'tags': 'blue,name,red'});
      });

      test(
        'ends a list at the next property after an item with the same name',
        () {
          final result = 'tags,name,name,Ada'.decodeObject(
            explode: false,
            explodeSeparator: ',',
            expectedKeys: {'tags', 'name'},
            listKeys: {'tags'},
          );

          expect(result, {'tags': 'name', 'name': 'Ada'});
        },
      );

      test(
        'decodes a list whose only item is its own percent-encoded name',
        () {
          final result = 'my%20tags,my%20tags'.decodeObject(
            explode: false,
            explodeSeparator: ',',
            expectedKeys: {'my tags'},
            listKeys: {'my tags'},
          );

          expect(result, {'my tags': 'my%20tags'});
        },
      );

      test('reads the token after a list key as an item', () {
        final result = 'tags,name,Ada'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'tags', 'name'},
          listKeys: {'tags'},
        );

        expect(result, {'tags': 'name,Ada'});
      });

      test('throws when a property name after a list item has no value', () {
        expect(
          () => 'tags,blue,name'.decodeObject(
            explode: false,
            explodeSeparator: ',',
            expectedKeys: {'tags', 'name'},
            listKeys: {'tags'},
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });
    });

    group('decodeObject with null or empty input', () {
      test('throws InvalidFormatException for null input', () {
        expect(
          () => (null as String?).decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'name'},
            listKeys: {},
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });

      test('throws InvalidFormatException for empty string', () {
        expect(
          () => ''.decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'name'},
            listKeys: {},
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });

      test('includes context in null/empty exceptions', () {
        try {
          (null as String?).decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'name'},
            listKeys: {},
            context: 'TestModel.fromForm',
          );
          fail('Should have thrown InvalidFormatException');
        } on InvalidFormatException catch (e) {
          expect(e.toString(), contains('TestModel.fromForm'));
        }
      });
    });

    group('decodeObject with special characters', () {
      test('does not decode values with encoded separators', () {
        final result = 'url=http%3A%2F%2Fexample.com&port=8080'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'url', 'port'},
          listKeys: {},
        );

        expect(result, {'url': 'http%3A%2F%2Fexample.com', 'port': '8080'});
      });

      test(
        'does not decode values with equals signs when properly encoded',
        () {
          final result = 'formula=a%3Db%2Bc&result=42'.decodeObject(
            explode: true,
            explodeSeparator: '&',
            expectedKeys: {'formula', 'result'},
            listKeys: {},
          );

          expect(result, {'formula': 'a%3Db%2Bc', 'result': '42'});
        },
      );

      test('does not decode unicode characters', () {
        final result = 'name=M%C3%BCller&city=Z%C3%BCrich'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'city'},
          listKeys: {},
        );

        expect(result, {'name': 'M%C3%BCller', 'city': 'Z%C3%BCrich'});
      });

      test('does not decode emoji in values', () {
        final result = 'emoji=%F0%9F%98%80&name=John'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'emoji', 'name'},
          listKeys: {},
        );

        expect(result, {'emoji': '%F0%9F%98%80', 'name': 'John'});
      });

      test(
        'does not decode complex special characters with percent encoding',
        () {
          final result =
              'text=a%26b%3Dc%2Bd&url=50%25+off%21+Buy+now+%26+save+%24%24%24'
                  .decodeObject(
                    explode: true,
                    explodeSeparator: '&',
                    expectedKeys: {'text', 'url'},
                    listKeys: {},
                  );

          expect(result, {
            'text': 'a%26b%3Dc%2Bd',
            'url': '50%25+off%21+Buy+now+%26+save+%24%24%24',
          });
        },
      );
    });

    group('decodeObject complete scenarios', () {
      test('form style exploded with lists', () {
        final result = 'ids=1,2,3&names=john,jane,joe&count=42'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'ids', 'names', 'count'},
          listKeys: {'ids', 'names'},
        );

        expect(result, {
          'ids': '1,2,3',
          'names': 'john,jane,joe',
          'count': '42',
        });
      });

      test('simple style exploded with lists', () {
        final result = 'ids=1,2,3,names=a,b,c,count=5'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'ids', 'names', 'count'},
          listKeys: {'ids', 'names'},
        );

        expect(result, {'ids': '1,2,3', 'names': 'a,b,c', 'count': '5'});
      });

      test('simple style exploded skips unexpected list items for forward '
          'compatibility', () {
        final result = 'ids=1,2,3,tags=tag1,tag2,tag3'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'ids'},
          listKeys: {'ids'},
        );

        expect(result, {'ids': '1,2,3'});
      });

      test('form style non-exploded with lists', () {
        final result = 'id,123,tags,foo,bar,baz,name,Test'.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'id', 'tags', 'name'},
          listKeys: {'tags'},
        );

        expect(result, {'id': '123', 'tags': 'foo,bar,baz', 'name': 'Test'});
      });

      test('simple style non-exploded with lists', () {
        final result = 'numbers,1,2,3,4,5,strings,a,b,c,d,e,f,blub,asdf'
            .decodeObject(
              explode: false,
              explodeSeparator: ',',
              expectedKeys: {'numbers', 'strings', 'blub'},
              listKeys: {'numbers', 'strings'},
            );

        expect(result, {
          'numbers': '1,2,3,4,5',
          'strings': 'a,b,c,d,e,f',
          'blub': 'asdf',
        });
      });

      test('complex scenario does not decode values with form style', () {
        final result =
            'first%20name,John%20Doe,tags,work,home,email,test%40example.com'
                .decodeObject(
                  explode: false,
                  explodeSeparator: ',',
                  expectedKeys: {'first name', 'tags', 'email'},
                  listKeys: {'tags'},
                );

        expect(result, {
          'first name': 'John%20Doe',
          'tags': 'work,home',
          'email': 'test%40example.com',
        });
      });
    });

    group('Binary', () {
      test('does not decode binary string values in exploded objects', () {
        const input = 'name=test&data=Hello+World';
        final result = input.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'data'},
          listKeys: {},
        );

        expect(result['name'], 'test');
        expect(result['data'], 'Hello+World');
      });

      test('decodes binary string values in non-exploded objects', () {
        const input = 'name,test,data,Hello World';
        final result = input.decodeObject(
          explode: false,
          explodeSeparator: ',',
          expectedKeys: {'name', 'data'},
          listKeys: {},
        );

        expect(result['name'], 'test');
        expect(result['data'], 'Hello World');
      });
    });

    group('Repeated keys for lists (form-urlencoded style)', () {
      test('decodes repeated keys as list values', () {
        final result = 'colors=red&colors=green&colors=blue'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'colors'},
          listKeys: {'colors'},
        );

        expect(result, {'colors': 'red,green,blue'});
      });

      test('decodes repeated keys with single value', () {
        final result = 'colors=red'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'colors'},
          listKeys: {'colors'},
        );

        expect(result, {'colors': 'red'});
      });

      test('decodes multiple repeated key groups', () {
        final result =
            'colors=red&colors=green&colors=blue&numbers=1&numbers=2&numbers=3'
                .decodeObject(
                  explode: true,
                  explodeSeparator: '&',
                  expectedKeys: {'colors', 'numbers'},
                  listKeys: {'colors', 'numbers'},
                );

        expect(result, {'colors': 'red,green,blue', 'numbers': '1,2,3'});
      });

      test('decodes repeated keys mixed with non-list properties', () {
        final result = 'name=John&colors=red&colors=green&age=30&colors=blue'
            .decodeObject(
              explode: true,
              explodeSeparator: '&',
              expectedKeys: {'name', 'colors', 'age'},
              listKeys: {'colors'},
            );

        expect(result, {
          'name': 'John',
          'colors': 'red,green,blue',
          'age': '30',
        });
      });

      test('does not decode repeated keys with encoded values', () {
        final result = 'tags=foo%20bar&tags=baz%20qux&tags=hello+world'
            .decodeObject(
              explode: true,
              explodeSeparator: '&',
              expectedKeys: {'tags'},
              listKeys: {'tags'},
            );

        expect(result, {'tags': 'foo%20bar,baz%20qux,hello+world'});
      });

      test('decodes repeated keys with empty values', () {
        final result = 'items=a&items=&items=c'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'items'},
          listKeys: {'items'},
        );

        expect(result, {'items': 'a,,c'});
      });

      test('does not decode repeated keys with special characters', () {
        final result = 'values=a%26b&values=c%3Dd&values=e%2Bf'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'values'},
          listKeys: {'values'},
        );

        expect(result, {'values': 'a%26b,c%3Dd,e%2Bf'});
      });

      test('handles non-repeated keys that are marked as list keys', () {
        final result = 'colors=red,green,blue&name=John'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'colors', 'name'},
          listKeys: {'colors'},
        );

        expect(result, {'colors': 'red,green,blue', 'name': 'John'});
      });

      test('decodes repeated keys in non-contiguous positions', () {
        final result = 'a=1&b=2&a=3&c=4&a=5'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'a', 'b', 'c'},
          listKeys: {'a'},
        );

        expect(result, {'a': '1,3,5', 'b': '2', 'c': '4'});
      });
    });

    group('decodeObject with captureAdditionalKeys', () {
      test('captures additional keys with explode=true', () {
        final result = 'name=John&age=30&extra=value'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name', 'age'},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result, {'name': 'John', 'age': '30', 'extra': 'value'});
      });

      test('ignores additional keys when captureAdditionalKeys is false', () {
        final result = 'name=John&extra=value'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
        expect(result.containsKey('extra'), isFalse);
      });

      test('captures additional keys with explode=false (non-exploded)', () {
        final result = 'name,John,extra,value'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result['name'], 'John');
        expect(result['extra'], 'value');
      });

      test('ignores additional keys in non-exploded when '
          'captureAdditionalKeys is false', () {
        final result = 'name,John,extra,value'.decodeObject(
          explode: false,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
        expect(result.containsKey('extra'), isFalse);
      });

      test('decodes a bare expected key as an empty value', () {
        final result = 'tag,size=large'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'tag'},
          listKeys: {},
          captureAdditionalKeys: true,
          isHeader: true,
        );

        expect(result, {'tag': '', 'size': 'large'});
      });

      test('decodes a bare expected key as an empty value when '
          'captureAdditionalKeys is false', () {
        final result = 'tag,size=large'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'tag', 'size'},
          listKeys: {},
        );

        expect(result, {'tag': '', 'size': 'large'});
      });

      test('decodes a bare list key as an empty value', () {
        final result = 'tags,name=John'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'tags', 'name'},
          listKeys: {'tags'},
          captureAdditionalKeys: true,
        );

        expect(result, {'tags': '', 'name': 'John'});
      });

      test('keeps a decoded value when its key follows as a bare token', () {
        final result = 'name=John,extra=a,name'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('skips a malformed bare token when captureAdditionalKeys '
          'is false', () {
        final result = 'name=John&100%'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('adds a token without = to the additional key before it', () {
        final result = 'name=John,extra=1,2'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'name'},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result, {'name': 'John', 'extra': '1,2'});
      });

      test('adds a header token without = to the additional key before '
          'it', () {
        final result = 'name=John, extra=1, 2'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'name'},
          listKeys: {},
          captureAdditionalKeys: true,
          isHeader: true,
        );

        expect(result, {'name': 'John', 'extra': '1,2'});
      });

      test('throws for a token without = after an expected key', () {
        expect(
          () => 'extra=1,name=John,2'.decodeObject(
            explode: true,
            explodeSeparator: ',',
            expectedKeys: {'name'},
            listKeys: {},
            captureAdditionalKeys: true,
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });

      test('throws for a token without = at the start', () {
        expect(
          () => '2,extra=1'.decodeObject(
            explode: true,
            explodeSeparator: ',',
            expectedKeys: {'name'},
            listKeys: {},
            captureAdditionalKeys: true,
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });

      test('skips an orphaned token without = when captureAdditionalKeys '
          'is false', () {
        final result = 'name=John,orphan'.decodeObject(
          explode: true,
          explodeSeparator: ',',
          expectedKeys: {'name'},
          listKeys: {},
        );

        expect(result, {'name': 'John'});
      });

      test('joins the values of a repeated additional key', () {
        final result = 'name=John&extra=1&extra=2'.decodeObject(
          explode: true,
          explodeSeparator: '&',
          expectedKeys: {'name'},
          listKeys: {},
          captureAdditionalKeys: true,
        );

        expect(result, {'name': 'John', 'extra': '1,2'});
      });

      test('throws for a dangling additional key in non-exploded input', () {
        expect(
          () => 'name,John,extra'.decodeObject(
            explode: false,
            explodeSeparator: '&',
            expectedKeys: {'name'},
            listKeys: {},
            captureAdditionalKeys: true,
          ),
          throwsA(isA<InvalidFormatException>()),
        );
      });
    });
  });
}
