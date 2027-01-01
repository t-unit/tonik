import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('decodes the repeated member', () {
    final choice = RepeatedMemberChoice.fromJson(const {'code': 'G1'});

    expect(choice, const RepeatedMemberChoiceGiftCard(GiftCard(code: 'G1')));
    expect(choice.toJson(), {'code': 'G1'});
  });

  test('decodes the member next to the repeated one', () {
    final choice = RepeatedMemberChoice.fromJson(const {'iban': 'DE1'});

    expect(choice, const RepeatedMemberChoiceBankDebit(BankDebit(iban: 'DE1')));
    expect(choice.toJson(), {'iban': 'DE1'});
  });

  test('selects the repeated member by its discriminator value from JSON', () {
    final choice = RepeatedMemberChoiceWithDiscriminator.fromJson(const {
      'kind': 'GiftCard',
      'code': 'G1',
      'iban': 'DE1',
    });

    expect(choice, isA<RepeatedMemberChoiceWithDiscriminatorGiftCard>());
  });

  test('selects the repeated member by its discriminator value from simple '
      'encoding', () {
    final choice = RepeatedMemberChoiceWithDiscriminator.fromSimple(
      'kind=GiftCard,code=G1,iban=DE1',
      explode: true,
    );

    expect(choice, isA<RepeatedMemberChoiceWithDiscriminatorGiftCard>());
  });

  test(
    'selects the repeated member by its discriminator value from form encoding',
    () {
      final choice = RepeatedMemberChoiceWithDiscriminator.fromForm(
        'kind=GiftCard&code=G1&iban=DE1',
        explode: true,
      );

      expect(choice, isA<RepeatedMemberChoiceWithDiscriminatorGiftCard>());
    },
  );

  test('encodes the discriminator value of the repeated member', () {
    const choice = RepeatedMemberChoiceWithDiscriminatorGiftCard(
      GiftCard(code: 'G1'),
    );

    expect(choice.toJson(), {'code': 'G1', 'kind': 'GiftCard'});
  });
}
