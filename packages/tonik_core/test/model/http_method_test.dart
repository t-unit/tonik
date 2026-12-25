import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  group('HttpMethod', () {
    test('methods created at runtime with the same name are equal', () {
      final methods = ['GET', 'COPY', 'COPY', 'copy'].map(HttpMethod.new);

      expect(methods.toSet(), {
        HttpMethod.get,
        const HttpMethod('COPY'),
        const HttpMethod('copy'),
      });
    });
  });
}
