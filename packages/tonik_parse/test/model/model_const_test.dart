import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

void main() {
  const fileContent = {
    'openapi': '3.1.0',
    'info': {'title': 'Test API', 'version': '1.0.0'},
    'paths': <String, dynamic>{},
    'components': {
      'schemas': {
        'Active': {'type': 'string', 'const': 'active'},
        'Three': {'type': 'integer', 'const': 3},
        'TypelessActive': {'const': 'active'},
        'ConstOverEnum': {
          'type': 'string',
          'enum': ['active', 'inactive'],
          'const': 'inactive',
        },
        'Event': {
          'type': 'object',
          'properties': {
            'kind': {
              'type': 'string',
              'const': 'created',
              'default': 'created',
            },
            'published': {'type': 'boolean', 'const': true},
          },
        },
      },
    },
  };

  Model namedModel(ApiDocument api, String name) =>
      api.models.firstWhere((m) => m is NamedModel && m.name == name);

  test('imports string const as single-value string enum', () {
    final api = Importer().import(fileContent);
    final model = namedModel(api, 'Active');

    expect(model, isA<EnumModel<String>>());
    expect((model as EnumModel<String>).values, {
      const EnumEntry(value: 'active', nameOverride: null),
    });
  });

  test('imports integer const as single-value integer enum', () {
    final api = Importer().import(fileContent);
    final model = namedModel(api, 'Three');

    expect(model, isA<EnumModel<int>>());
    expect((model as EnumModel<int>).values, {
      const EnumEntry(value: 3, nameOverride: null),
    });
  });

  test('infers string type for typeless string const', () {
    final api = Importer().import(fileContent);
    final model = namedModel(api, 'TypelessActive');

    expect(model, isA<EnumModel<String>>());
    expect((model as EnumModel<String>).values, {
      const EnumEntry(value: 'active', nameOverride: null),
    });
  });

  test('const replaces sibling enum values', () {
    final api = Importer().import(fileContent);
    final model = namedModel(api, 'ConstOverEnum');

    expect(model, isA<EnumModel<String>>());
    expect((model as EnumModel<String>).values, {
      const EnumEntry(value: 'inactive', nameOverride: null),
    });
  });

  test('imports boolean const as boolean like boolean enums', () {
    final api = Importer().import(fileContent);
    final event = namedModel(api, 'Event') as ClassModel;
    final published = event.properties.firstWhere((p) => p.name == 'published');

    expect(published.model, isA<BooleanModel>());
  });

  test('imports inline const property with default as single-value enum', () {
    final api = Importer().import(fileContent);
    final event = namedModel(api, 'Event') as ClassModel;
    final kind = event.properties.firstWhere((p) => p.name == 'kind');

    expect(kind.model, isA<EnumModel<String>>());
    expect((kind.model as EnumModel<String>).values, {
      const EnumEntry(value: 'created', nameOverride: null),
    });
    expect(kind.effectiveDefaultValue, 'created');
  });
}
