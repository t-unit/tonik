import 'package:defs_api/defs_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('a property with required: true stays optional', () {
    final value = MisplacedKeywords.fromJson(const {'code': 'A1'});

    expect(value.code, 'A1');
    expect(value.label, isNull);
    expect(value.toJson(), {'code': 'A1'});
  });

  test('a property listed as required by its parent stays required', () {
    expect(
      () => MisplacedKeywords.fromJson(const {'label': 'first'}),
      throwsA(isA<DecodingException>()),
    );
  });
}
