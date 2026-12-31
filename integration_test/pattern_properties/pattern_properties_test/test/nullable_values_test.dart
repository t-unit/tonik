import 'package:pattern_properties_api/pattern_properties_api.dart';
import 'package:test/test.dart';
import 'package:tonik_util/tonik_util.dart';

void main() {
  test('fromSimple decodes nullable enum, binary and base64 values', () {
    final value = Toggles.fromSimple(
      'toggle_a=enabled,file_a=hi,data_a=aGk=',
      explode: true,
    );

    expect(value.toggleProperties['toggle_a']?.toJson(), 'enabled');
    expect(value.fileProperties, {
      'file_a': const TonikFileBytes([104, 105]),
    });
    expect(value.dataProperties, {
      'data_a': const TonikFileBytes([104, 105]),
    });
  });

  test('fromForm decodes nullable enum, binary and base64 values', () {
    final value = Toggles.fromForm(
      'toggle_a=disabled&file_a=h+i&data_a=aGk%3D',
      explode: true,
    );

    expect(value.toggleProperties['toggle_a']?.toJson(), 'disabled');
    expect(value.fileProperties, {
      'file_a': const TonikFileBytes([104, 32, 105]),
    });
    expect(value.dataProperties, {
      'data_a': const TonikFileBytes([104, 105]),
    });
  });

  test('fromJson keeps null enum, binary and base64 values', () {
    final value = Toggles.fromJson(const {
      'toggle_a': null,
      'file_a': null,
      'data_a': null,
    });

    expect(value.toggleProperties, {'toggle_a': null});
    expect(value.fileProperties, {'file_a': null});
    expect(value.dataProperties, {'data_a': null});
  });
}
