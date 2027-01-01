import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';
import 'package:tuples_api/tuples_api.dart';

void main() {
  test('an object without its impossible tuples round-trips', () {
    const json = {
      'id': 'S1',
      'labels': ['fragile'],
    };

    expect(Shipment.fromJson(json).toJson(), json);
  });

  test('rejects a tuple with a false position', () {
    expect(
      () => Shipment.fromJson(const {
        'legacyRoute': ['north', 'retired', 7],
      }),
      throwsA(isA<JsonDecodingException>()),
    );
  });

  test('rejects a tuple with an alias to a false schema', () {
    expect(
      () => Shipment.fromJson(const {
        'legacyStops': ['retired'],
      }),
      throwsA(isA<JsonDecodingException>()),
    );
  });

  test('rejects extra items with a false schema', () {
    expect(
      () => Shipment.fromJson(const {
        'labels': ['fragile', 'heavy'],
      }),
      throwsA(isA<JsonDecodingException>()),
    );
  });
}
