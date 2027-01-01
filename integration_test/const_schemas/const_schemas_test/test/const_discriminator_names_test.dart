import 'package:const_schemas_api/const_schemas_api.dart';
import 'package:test/test.dart';

void main() {
  test('decodes a discriminator value with an apostrophe', () {
    const json = {'type': "driver's license", 'number': 'B072'};

    final document = IdentityDocument.fromJson(json);

    expect(document, isA<IdentityDocumentDriversLicense>());
    expect(document.toJson(), json);
  });
}
