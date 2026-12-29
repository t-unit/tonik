import 'package:simple_encoding_api/simple_encoding_api.dart';
import 'package:test/test.dart';

void main() {
  test('decodes a simple list containing only its own property name', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,tags',
      explode: false,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['tags']);
  });

  test('decodes a simple list ending with its own property name', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,blue,tags',
      explode: false,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['blue', 'tags']);
  });

  test('decodes a simple list containing the name of an earlier property', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,blue,name,red',
      explode: false,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['blue', 'name', 'red']);
  });

  test('decodes a header list containing only its own property name', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,tags',
      explode: false,
      isHeader: true,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['tags']);
  });

  test('decodes a header list ending with its own property name', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,blue,tags',
      explode: false,
      isHeader: true,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['blue', 'tags']);
  });

  test('decodes a header list containing the name of an earlier property', () {
    final decoded = HeaderPerson.fromSimple(
      'name,Alice,age,30,tags,blue,name,red',
      explode: false,
      isHeader: true,
    );

    expect(decoded.name, 'Alice');
    expect(decoded.age, 30);
    expect(decoded.tags, ['blue', 'name', 'red']);
  });

  test('round-trips a header list containing only its own property name', () {
    const person = HeaderPerson(name: 'Alice', age: 30, tags: ['tags']);

    final encoded = person.toSimple(
      explode: false,
      allowEmpty: true,
      literal: true,
    );
    final decoded = HeaderPerson.fromSimple(
      encoded,
      explode: false,
      isHeader: true,
    );

    expect(decoded, person);
  });
}
