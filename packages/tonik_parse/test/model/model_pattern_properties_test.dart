import 'package:logging/logging.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_parse/tonik_parse.dart';

ApiDocument import(Map<String, Object?> schemas, {String version = '3.1.0'}) =>
    Importer().import({
      'openapi': version,
      'info': {'title': 'Test', 'version': '1.0.0'},
      'paths': <String, dynamic>{},
      'components': {'schemas': schemas},
    });

Model importNamed(Map<String, Object?> schema) =>
    import({'Item': schema}).models
        .singleWhere((model) => model is NamedModel && model.name == 'Item');

Model importInline(Map<String, Object?> schema) {
  final api = import({
    'Holder': {
      'type': 'object',
      'properties': {'item': schema},
    },
  });
  final holder = api.models.whereType<ClassModel>().singleWhere(
    (model) => model.name == 'Holder',
  );
  return holder.properties.single.model;
}

void main() {
  group('a named schema', () {
    test('keeps its patterns next to its properties, in document order', () {
      final model = importNamed({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '^x-': {'type': 'string'},
          '^count_': {
            'type': ['integer', 'null'],
          },
        },
        'additionalProperties': {'type': 'boolean'},
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['id']);
      expect(model.patternProperties.map((p) => p.pattern), ['^x-', '^count_']);
      expect(model.patternProperties.first.model, isA<StringModel>());
      expect(model.patternProperties.first.isValueNullable, isFalse);
      expect(model.patternProperties.last.model, isA<IntegerModel>());
      expect(model.patternProperties.last.isValueNullable, isTrue);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<BooleanModel>());
    });

    test('keeps unknown keys when it has only patterns', () {
      final model = importNamed({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as ClassModel;

      expect(model.patternProperties.single.pattern, '^x-');
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<AnyModel>());
      expect(policy.origin, AdditionalPropertiesOrigin.explicit);
    });

    test('drops unknown keys when it has properties and patterns', () {
      final model = importNamed({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as ClassModel;

      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('is a typed map when one pattern allows all of its keys', () {
      final model = importNamed({
        'type': 'object',
        'patternProperties': {
          '^x-': {
            'type': ['integer', 'null'],
          },
        },
        'additionalProperties': false,
      }) as MapModel;

      expect(model.valueModel, isA<IntegerModel>());
      expect(model.isValueNullable, isTrue);
    });

    test('is a typed map when its properties are empty', () {
      final model = importNamed({
        'type': 'object',
        'properties': <String, Object?>{},
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': false,
      }) as MapModel;

      expect(model.valueModel, isA<StringModel>());
    });

    test('is a class when two patterns allow all of its keys', () {
      final model = importNamed({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
          '^count_': {'type': 'integer'},
        },
        'additionalProperties': false,
      }) as ClassModel;

      expect(model.patternProperties, hasLength(2));
      expect(
        model.additionalPropertiesPolicy,
        const ForbiddenAdditionalProperties(),
      );
    });

    test('is a class when a pattern stands next to additional properties', () {
      final model = importNamed({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
      }) as ClassModel;

      expect(model.patternProperties.single.model, isA<StringModel>());
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<IntegerModel>());
    });

    test('is a list or an object when it has items but no type', () {
      final model = importNamed({
        'items': {'type': 'integer'},
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as OneOfModel;

      expect(model.models, hasLength(2));
      final list = model.models.first.model as ListModel;
      expect(list.content, isA<IntegerModel>());
      final object = model.models.last.model as ClassModel;
      expect(object.patternProperties.single.pattern, '^x-');
    });

    test('keeps its patterns when it is one of several types', () {
      final model = importNamed({
        'type': ['string', 'object'],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as OneOfModel;

      final object = model.models.last.model as ClassModel;
      expect(object.patternProperties.single.pattern, '^x-');
    });
  });

  group('an inline schema', () {
    test('keeps its patterns next to its properties, in document order', () {
      final model = importInline({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '^x-': {'type': 'string'},
          '^count_': {
            'type': ['integer', 'null'],
          },
        },
        'additionalProperties': {'type': 'boolean'},
      }) as ClassModel;

      expect(model.properties.map((p) => p.name), ['id']);
      expect(model.patternProperties.map((p) => p.pattern), ['^x-', '^count_']);
      expect(model.patternProperties.first.model, isA<StringModel>());
      expect(model.patternProperties.first.isValueNullable, isFalse);
      expect(model.patternProperties.last.model, isA<IntegerModel>());
      expect(model.patternProperties.last.isValueNullable, isTrue);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<BooleanModel>());
    });

    test('keeps unknown keys when it has only patterns', () {
      final model = importInline({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as ClassModel;

      expect(model.patternProperties.single.pattern, '^x-');
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<AnyModel>());
      expect(policy.origin, AdditionalPropertiesOrigin.explicit);
    });

    test('drops unknown keys when it has properties and patterns', () {
      final model = importInline({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as ClassModel;

      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('is a typed map when one pattern allows all of its keys', () {
      final model = importInline({
        'type': 'object',
        'patternProperties': {
          '^x-': {
            'type': ['integer', 'null'],
          },
        },
        'additionalProperties': false,
      }) as MapModel;

      expect(model.valueModel, isA<IntegerModel>());
      expect(model.isValueNullable, isTrue);
    });

    test('is a typed map when its properties are empty', () {
      final model = importInline({
        'type': 'object',
        'properties': <String, Object?>{},
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': false,
      }) as MapModel;

      expect(model.valueModel, isA<StringModel>());
    });

    test('is a class when two patterns allow all of its keys', () {
      final model = importInline({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
          '^count_': {'type': 'integer'},
        },
        'additionalProperties': false,
      }) as ClassModel;

      expect(model.patternProperties, hasLength(2));
      expect(
        model.additionalPropertiesPolicy,
        const ForbiddenAdditionalProperties(),
      );
    });

    test('is a class when a pattern stands next to additional properties', () {
      final model = importInline({
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
      }) as ClassModel;

      expect(model.patternProperties.single.model, isA<StringModel>());
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<IntegerModel>());
    });

    test('is a list or an object when it has items but no type', () {
      final model = importInline({
        'items': {'type': 'integer'},
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as OneOfModel;

      expect(model.models, hasLength(2));
      final list = model.models.first.model as ListModel;
      expect(list.content, isA<IntegerModel>());
      final object = model.models.last.model as ClassModel;
      expect(object.patternProperties.single.pattern, '^x-');
    });

    test('keeps its patterns when it is one of several types', () {
      final model = importInline({
        'type': ['string', 'object'],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as OneOfModel;

      final object = model.models.last.model as ClassModel;
      expect(object.patternProperties.single.pattern, '^x-');
    });
  });

  group('a pattern', () {
    PatternProperty importPattern(String pattern, Object? schema) =>
        (importNamed({
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
          'patternProperties': {pattern: schema},
        }) as ClassModel).patternProperties.single;

    test('takes a custom name from x-dart-name', () {
      final property = importPattern('^x-', {
        'type': 'string',
        'x-dart-name': 'extensions',
      });

      expect(property.nameOverride, 'extensions');
    });

    test('accepts any value when its schema is true', () {
      expect(importPattern('^x-', true).model, isA<AnyModel>());
    });

    test('accepts no value when its schema is false', () {
      expect(importPattern('^x-', false).model, isA<NeverModel>());
    });

    test('compiles in unicode mode', () {
      expect(importPattern(r'^\p{L}+$', true).isUnicode, isTrue);
    });

    test('compiles without unicode mode when it has to', () {
      expect(importPattern(r'^x\-', true).isUnicode, isFalse);
    });

    test('accepts nullable values in OpenAPI 3.0', () {
      final api = import({
        'Item': {
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
          'patternProperties': {
            '^x-': {'type': 'string', 'nullable': true},
          },
        },
      }, version: '3.0.4');

      final model = api.models.whereType<ClassModel>().single;
      expect(model.patternProperties.single.isValueNullable, isTrue);
    });

    test('registers an inline object as a model', () {
      final api = import({
        'Item': {
          'type': 'object',
          'patternProperties': {
            '^x-': {
              'type': 'object',
              'properties': {
                'id': {'type': 'string'},
              },
            },
          },
        },
      });

      final item = api.models.whereType<ClassModel>().singleWhere(
        (model) => model.name == 'Item',
      );
      expect(api.models, contains(item.patternProperties.single.model));
    });

    test('can refer to the schema that contains it', () {
      final model = importNamed({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '^child_': {r'$ref': '#/components/schemas/Item'},
        },
      }) as ClassModel;

      expect(model.patternProperties.single.model, same(model));
    });

    test(r'can be the target of a $ref', () {
      final api = import({
        'Item': {
          'type': 'object',
          'patternProperties': {
            '^x-': {
              'type': 'object',
              'properties': {
                'id': {'type': 'string'},
              },
            },
          },
        },
        'Holder': {
          'type': 'object',
          'properties': {
            'value': {
              r'$ref': '#/components/schemas/Item/patternProperties/%5Ex-',
            },
          },
        },
      });

      ClassModel named(String name) => api.models
          .whereType<ClassModel>()
          .singleWhere((model) => model.name == name);
      expect(
        named('Holder').properties.single.model,
        same(named('Item').patternProperties.single.model),
      );
    });
  });

  test('patternProperties that are not a map are ignored', () {
    final model = importNamed({
      'type': 'object',
      'properties': {
        'id': {'type': 'string'},
      },
      'patternProperties': <Object?>[],
    }) as ClassModel;

    expect(model.properties.single.name, 'id');
    expect(model.patternProperties, isEmpty);
  });

  group('an invalid regex', () {
    test('leaves its keys in untyped additional properties', () {
      final model = importNamed({
        'type': 'object',
        'properties': {
          'id': {'type': 'string'},
        },
        'patternProperties': {
          '[': {'type': 'string'},
          '^x-': {'type': 'string'},
        },
        'additionalProperties': false,
      }) as ClassModel;

      expect(model.patternProperties.map((p) => p.pattern), ['^x-']);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.valueModel, isA<AnyModel>());
      expect(policy.origin, AdditionalPropertiesOrigin.explicit);
    });

    test('still reports a missing additionalProperties reference', () {
      expect(
        () => importNamed({
          'type': 'object',
          'properties': {
            'id': {'type': 'string'},
          },
          'patternProperties': {
            '[': {'type': 'string'},
          },
          'additionalProperties': {r'$ref': '#/components/schemas/Missing'},
        }),
        throwsArgumentError,
      );
    });

    test(r'still reports a missing reference next to a $ref', () {
      expect(
        () => import({
          'Base': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Item': {
            r'$ref': '#/components/schemas/Base',
            'patternProperties': {
              '[': {'type': 'string'},
            },
            'additionalProperties': {r'$ref': '#/components/schemas/Missing'},
          },
        }),
        throwsArgumentError,
      );
    });

    test('logs one warning with the regex and its schema', () {
      final records = <LogRecord>[];
      final subscription = Logger.root.onRecord
          .where((record) => record.level == Level.WARNING)
          .listen(records.add);
      addTearDown(subscription.cancel);

      importNamed({
        'type': 'object',
        'patternProperties': {
          '[': {'type': 'string'},
        },
      });

      expect(
        records.single.message,
        'The patternProperties regex "[" in components/schemas/Item is not '
        'supported. Its keys are kept in additionalProperties.',
      );
    });
  });

  group('patterns next to a composition', () {
    Model importNextToBase(Map<String, Object?> schema) =>
        import({
          'Base': {
            'type': 'object',
            'properties': {
              'id': {'type': 'string'},
            },
          },
          'Item': schema,
        }).models.singleWhere(
          (model) => model is NamedModel && model.name == 'Item',
        );

    test(r'become a member next to $ref', () {
      final model = importNextToBase({
        r'$ref': '#/components/schemas/Base',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.last as ClassModel;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('become a member next to allOf', () {
      final model = importNextToBase({
        'type': 'object',
        'allOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.last as ClassModel;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.valueModel, isA<IntegerModel>());
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.explicit);
    });

    test('become a member next to an allOf without a type', () {
      final model = importNextToBase({
        'allOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.last as ClassModel;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('become a member next to oneOf', () {
      final model = importNextToBase({
        'type': 'object',
        'oneOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.whereType<ClassModel>().single;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('become a member next to anyOf', () {
      final model = importNextToBase({
        'type': 'object',
        'anyOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.whereType<ClassModel>().single;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test(r'keep the keys of an invalid regex next to $ref', () {
      final model = importNextToBase({
        'type': 'object',
        r'$ref': '#/components/schemas/Base',
        'patternProperties': {
          '^x-': {'type': 'string'},
          '[': true,
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.last as ClassModel;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.valueModel, isA<AnyModel>());
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.explicit);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('keep the keys of an invalid regex next to allOf', () {
      final model = importNextToBase({
        'type': 'object',
        'allOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
          '[': true,
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.last as ClassModel;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.valueModel, isA<AnyModel>());
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.explicit);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('keep the keys of an invalid regex next to oneOf', () {
      final model = importNextToBase({
        'type': 'object',
        'oneOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
          '[': true,
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.whereType<ClassModel>().single;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.valueModel, isA<AnyModel>());
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.explicit);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });

    test('keep the keys of an invalid regex next to anyOf', () {
      final model = importNextToBase({
        'type': 'object',
        'anyOf': [
          {r'$ref': '#/components/schemas/Base'},
        ],
        'patternProperties': {
          '^x-': {'type': 'string'},
          '[': true,
        },
      }) as AllOfModel;

      expect(model.models, hasLength(2));
      final member = model.models.whereType<ClassModel>().single;
      expect(member.properties, isEmpty);
      expect(member.patternProperties.single.pattern, '^x-');
      final memberPolicy =
          member.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(memberPolicy.valueModel, isA<AnyModel>());
      expect(memberPolicy.origin, AdditionalPropertiesOrigin.explicit);
      final policy =
          model.additionalPropertiesPolicy as AllowedAdditionalProperties;
      expect(policy.origin, AdditionalPropertiesOrigin.implicitDefault);
    });
  });
}
