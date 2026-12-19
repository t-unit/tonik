import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  group('ContentSerialization', () {
    final context = Context.initial();
    final property = Property(
      name: 'name',
      model: StringModel(context: context),
      isRequired: true,
      isNullable: false,
      isDeprecated: false,
      examples: const [],
      defaultValue: null,
      isReadOnly: false,
      isWriteOnly: false,
      nameOverride: null,
      description: null,
    );

    ContentSerialization formContent(Map<Property, FieldEncoding>? encoding) =>
        ContentSerialization(
          contentType: ContentType.form,
          textEncoding: TextEncoding.utf8,
          formEncoding: encoding,
        );

    test('equals another with a separate but equal form encoding map', () {
      final a = formContent({
        property: const FieldEncoding(
          allowReserved: true,
          style: null,
          explode: null,
        ),
      });
      final b = formContent({
        property: const FieldEncoding(
          allowReserved: true,
          style: null,
          explode: null,
        ),
      });

      expect(a == b, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('differs from another that only differs in form encoding', () {
      final withEncoding = formContent({
        property: const FieldEncoding(
          allowReserved: true,
          style: null,
          explode: null,
        ),
      });
      final withoutEncoding = formContent(null);

      expect(withEncoding == withoutEncoding, isFalse);
    });
  });
}
