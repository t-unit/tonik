import 'package:conditional_schemas_api/conditional_schemas_api.dart';
import 'package:test/test.dart';

void main() {
  group('a field with a different type in then and else', () {
    test('keeps a value of the then type', () {
      const json = {'method': 'card', 'reference': 'abc'};

      expect(Refund.fromJson(json).toJson(), json);
    });

    test('keeps a value of the else type', () {
      const json = {'method': 'bank', 'reference': 7};

      expect(Refund.fromJson(json).toJson(), json);
    });
  });

  group('a field with a different type in two allOf conditions', () {
    test('keeps a value of the first type', () {
      const json = {'method': 'card', 'reference': 'abc'};

      expect(Checkout.fromJson(json).toJson(), json);
    });

    test('keeps a value of the second type', () {
      const json = {'method': 'bank', 'reference': 7};

      expect(Checkout.fromJson(json).toJson(), json);
    });
  });

  group('a condition next to a referenced schema in allOf', () {
    test('keeps the fields of both', () {
      const json = {'id': 'draft', 'note': 'abc'};

      expect(Invoice.fromJson(json).toJson(), json);
    });

    test('can be left without its field', () {
      const json = {'id': '1'};

      expect(Invoice.fromJson(json).toJson(), json);
    });
  });

  group('a branch field with a default', () {
    test('keeps its value', () {
      const json = {'country': 'DE', 'speed': 'slow', 'carrier': 'courier'};

      expect(Shipping.fromJson(json).toJson(), json);
    });

    test('is not filled in when it is missing', () {
      const json = {'country': 'FR'};

      expect(Shipping.fromJson(json).toJson(), json);
    });
  });
}
