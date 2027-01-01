import 'package:adversarial_strings_api/adversarial_strings_api.dart';
import 'package:test/test.dart';

void main() {
  test('a default value keeps its text direction characters', () {
    expect(const Ticket().supportNumber, '\u202A+1 555 010 0199\u202C');
  });

  test('a JSON key keeps its text direction characters', () {
    final ticket = Ticket.fromJson(const {'\u202Akey\u202C': 'value'});

    expect(ticket.key, 'value');
    expect(ticket.toJson(), {
      'supportNumber': '\u202A+1 555 010 0199\u202C',
      '\u202Akey\u202C': 'value',
    });
  });
}
