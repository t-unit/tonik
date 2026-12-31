import 'package:composition_api/composition_api.dart';
import 'package:test/test.dart';

void main() {
  test('oneOf decodes the first of two members sharing a const', () {
    final transfer = Transfer.fromJson(const {
      'object': 'transfer',
      'routingNumber': '1',
    });

    expect(transfer, isA<TransferDomesticTransfer>());
    expect(transfer.toJson(), {'object': 'transfer', 'routingNumber': '1'});
  });

  test('oneOf decodes the second of two members sharing a const', () {
    final transfer = Transfer.fromJson(const {
      'object': 'transfer',
      'iban': 'DE1',
    });

    expect(transfer, isA<TransferInternationalTransfer>());
    expect(transfer.toJson(), {'object': 'transfer', 'iban': 'DE1'});
  });

  test('oneOf decodes the second member from simple encoding', () {
    final transfer = Transfer.fromSimple(
      'object=transfer,iban=DE1',
      explode: true,
    );

    expect(transfer, isA<TransferInternationalTransfer>());
    expect(transfer.toJson(), {'object': 'transfer', 'iban': 'DE1'});
  });

  test('oneOf decodes the second member from a header', () {
    final transfer = Transfer.fromSimple(
      'object=transfer,iban=DE1',
      explode: true,
      isHeader: true,
    );

    expect(transfer, isA<TransferInternationalTransfer>());
    expect(transfer.toJson(), {'object': 'transfer', 'iban': 'DE1'});
  });

  test('oneOf decodes the second member from form encoding', () {
    final transfer = Transfer.fromForm(
      'object=transfer&iban=DE1',
      explode: true,
    );

    expect(transfer, isA<TransferInternationalTransfer>());
    expect(transfer.toJson(), {'object': 'transfer', 'iban': 'DE1'});
  });

  test('anyOf decodes the second of two members sharing a const', () {
    final transfer = TransferAnyOf.fromJson(const {
      'object': 'transfer',
      'iban': 'DE1',
    });

    expect(transfer.domesticTransfer, isNull);
    expect(transfer.internationalTransfer, isNotNull);
    expect(transfer.toJson(), {'object': 'transfer', 'iban': 'DE1'});
  });

  test('oneOf decodes a member sharing a const next to a unique member', () {
    final movement = AccountMovement.fromJson(const {
      'object': 'deposit',
      'chequeNumber': '7',
    });

    expect(movement, isA<AccountMovementChequeDeposit>());
    expect(movement.toJson(), {'object': 'deposit', 'chequeNumber': '7'});
  });

  test('oneOf decodes a unique member next to members sharing a const', () {
    final movement = AccountMovement.fromJson(const {'object': 'withdrawal'});

    expect(movement, isA<AccountMovementWithdrawal>());
    expect(movement.toJson(), {'object': 'withdrawal'});
  });

  test(
    'oneOf encodes the shared const when the optional property is unset',
    () {
      const movement = AccountMovementChequeDeposit(
        ChequeDeposit(chequeNumber: '7'),
      );

      expect(movement.toJson(), {'chequeNumber': '7', 'object': 'deposit'});
    },
  );
}
