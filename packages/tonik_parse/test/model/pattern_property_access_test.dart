import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  Model importItem(Map<String, Object?> schemas) => Importer()
      .import({
        'openapi': '3.1.0',
        'info': {'title': 'Test', 'version': '1.0.0'},
        'paths': <String, dynamic>{},
        'components': {'schemas': schemas},
      })
      .models
      .singleWhere((model) => model is NamedModel && model.name == 'Item');

  test('a pattern is neither read-only nor write-only by default', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      },
    }) as ClassModel;

    expect(model.patternProperties.single.isReadOnly, isFalse);
    expect(model.patternProperties.single.isWriteOnly, isFalse);
  });

  test('a pattern can be read-only', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string', 'readOnly': true},
        },
      },
    }) as ClassModel;

    expect(model.patternProperties.single.isReadOnly, isTrue);
    expect(model.patternProperties.single.isWriteOnly, isFalse);
  });

  test('a pattern can be write-only', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string', 'writeOnly': true},
        },
      },
    }) as ClassModel;

    expect(model.patternProperties.single.isReadOnly, isFalse);
    expect(model.patternProperties.single.isWriteOnly, isTrue);
  });

  test(r'a pattern is read-only when its $ref target is', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {r'$ref': '#/components/schemas/Stamp'},
        },
      },
      'Stamp': {'type': 'string', 'readOnly': true},
    }) as ClassModel;

    expect(model.patternProperties.single.isReadOnly, isTrue);
  });

  test('a single read-only pattern is a class, not a typed map', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string', 'readOnly': true},
        },
        'additionalProperties': false,
      },
    });

    expect(model, isA<ClassModel>());
  });

  test('a single write-only pattern is a class, not a typed map', () {
    final model = importItem({
      'Item': {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string', 'writeOnly': true},
        },
        'additionalProperties': false,
      },
    });

    expect(model, isA<ClassModel>());
  });
}
