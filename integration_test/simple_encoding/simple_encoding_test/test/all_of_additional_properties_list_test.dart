import 'package:simple_encoding_api/simple_encoding_api.dart';
import 'package:test/test.dart';

void main() {
  test('allOf with additionalProperties reads a list of two items '
      'from an exploded simple value', () {
    final decoded = HeaderPersonWithExtras.fromSimple(
      'name=Alice,age=30,tags=red,blue',
      explode: true,
    );

    expect(decoded.headerPerson.tags, ['red', 'blue']);
    expect(decoded.headerPersonWithExtrasModel.additionalProperties, {
      'name': 'Alice',
      'age': '30',
      'tags': 'red,blue',
    });
  });

  test('allOf with additionalProperties reads a list of two items '
      'from an exploded header value', () {
    final decoded = HeaderPersonWithExtras.fromSimple(
      'name=Alice, age=30, tags=red, blue',
      explode: true,
      isHeader: true,
    );

    expect(decoded.headerPerson.tags, ['red', 'blue']);
    expect(decoded.headerPersonWithExtrasModel.additionalProperties, {
      'name': 'Alice',
      'age': '30',
      'tags': 'red,blue',
    });
  });

  test('allOf with additionalProperties reads a list of two items '
      'from an exploded form value', () {
    final decoded = HeaderPersonWithExtras.fromForm(
      'name=Alice&age=30&tags=red&tags=blue',
      explode: true,
    );

    expect(decoded.headerPerson.tags, ['red', 'blue']);
    expect(decoded.headerPersonWithExtrasModel.additionalProperties, {
      'name': 'Alice',
      'age': '30',
      'tags': 'red,blue',
    });
  });
}
