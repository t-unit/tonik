import 'package:code_builder/code_builder.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/util/type_reference_generator.dart';

import '../transport/multipart_test_support.dart';

void main() {
  group('TypeReference Generator', () {
    group('requestContentTypeReference', () {
      late NameManager manager;
      late Context context;

      setUp(() {
        manager = NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        );
        context = Context.initial().pushAll(['components', 'schemas']);
      });

      test('keeps a named nullable alias as the multipart value type', () {
        final model = AliasModel(
          name: 'UploadAlias',
          context: context,
          model: ClassModel(
            name: 'Upload',
            context: context,
            properties: const [],
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          defaultValue: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final content = multipartRequestContentFixture(
          model: model,
          encoding: const {},
          rawContentType: 'multipart/form-data',
          examples: const [],
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        );

        final type = requestContentTypeReference(content, manager, 'example');

        expect(type.symbol, 'UploadAlias');
        expect(type.url, 'package:example/src/model/upload_alias.dart');
        expect(type.isNullable, isFalse);
      });

      test('keeps nullability owned by an annotated alias typedef', () {
        final model = AliasModel(
          name: 'UploadAlias',
          context: context,
          model: ClassModel(
            name: 'Upload',
            context: context,
            properties: const [],
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          isNullable: true,
          defaultValue: null,
          examples: const [],
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final content = multipartRequestContentFixture(
          model: model,
          encoding: const {},
          rawContentType: 'multipart/form-data',
          examples: const [],
          wireContentType: null,
          textEncoding: TextEncoding.utf8,
        );

        final type = requestContentTypeReference(content, manager, 'example');

        expect(type.symbol, 'UploadAlias');
        expect(type.url, 'package:example/src/model/upload_alias.dart');
        expect(type.isNullable, isFalse);
      });

      test(
        'does not add a nullable suffix already owned by an object typedef',
        () {
          final model = ClassModel(
            name: 'Upload',
            context: context,
            properties: const [],
            isNullable: true,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isReadOnly: false,
            isWriteOnly: false,
          );
          final content = multipartRequestContentFixture(
            model: model,
            encoding: const {},
            rawContentType: 'multipart/form-data',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
          );

          final type = requestContentTypeReference(content, manager, 'example');
          final optionalType = requestContentTypeReference(
            content,
            manager,
            'example',
            isNullableOverride: true,
          );

          expect(type.symbol, 'Upload');
          expect(type.isNullable, isFalse);
          expect(optionalType.symbol, 'Upload');
          expect(optionalType.isNullable, isTrue);
        },
      );
    });

    group('buildBoolParameter', () {
      test('returns correct Parameter for bool with default value', () {
        final result = buildBoolParameter('explode');

        expect(result.name, 'explode');
        expect(result.type?.symbol, 'bool');
        expect(result.type?.url, 'dart:core');
        expect(result.named, isTrue);
        expect(result.required, isFalse);
        expect(result.defaultTo, isNotNull);
      });

      test('returns correct Parameter for bool with required true', () {
        final result = buildBoolParameter('explode', required: true);

        expect(result.name, 'explode');
        expect(result.type?.symbol, 'bool');
        expect(result.type?.url, 'dart:core');
        expect(result.named, isTrue);
        expect(result.required, isTrue);
        expect(result.defaultTo, isNull);
      });
    });

    group('buildStringParameter', () {
      test('returns correct Parameter for String with default value', () {
        final result = buildStringParameter('name', defaultValue: 'default');

        expect(result.name, 'name');
        expect(result.type?.symbol, 'String');
        expect(result.type?.url, 'dart:core');
        expect(result.named, isTrue);
        expect(result.required, isFalse);
        expect(result.defaultTo, isNotNull);
      });

      test('returns correct Parameter for String with required true', () {
        final result = buildStringParameter('name', required: true);

        expect(result.name, 'name');
        expect(result.type?.symbol, 'String');
        expect(result.type?.url, 'dart:core');
        expect(result.named, isTrue);
        expect(result.required, isTrue);
        expect(result.defaultTo, isNull);
      });

      test('returns correct Parameter for String without default value', () {
        final result = buildStringParameter('name');

        expect(result.name, 'name');
        expect(result.type?.symbol, 'String');
        expect(result.type?.url, 'dart:core');
        expect(result.named, isTrue);
        expect(result.required, isFalse);
        expect(result.defaultTo, isNull);
      });
    });

    group('buildMapStringObjectType', () {
      test('returns correct TypeReference for Map<String, Object?>', () {
        final result = buildMapStringObjectType();

        expect(result.symbol, 'Map');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isNull);
        expect(result.types, hasLength(2));
        expect(result.types[0].symbol, 'String');
        expect(result.types[0].url, 'dart:core');
        expect(result.types[1].symbol, 'Object?');
        expect(result.types[1].url, 'dart:core');
      });
    });

    group('buildEncodingParameters', () {
      test('returns correct list of encoding parameters', () {
        final result = buildEncodingParameters();

        expect(result, hasLength(2));

        final explodeParam = result[0];
        expect(explodeParam.name, 'explode');
        expect(explodeParam.type?.symbol, 'bool');
        expect(explodeParam.type?.url, 'dart:core');
        expect(explodeParam.named, isTrue);
        expect(explodeParam.required, isTrue);

        final allowEmptyParam = result[1];
        expect(allowEmptyParam.name, 'allowEmpty');
        expect(allowEmptyParam.type?.symbol, 'bool');
        expect(allowEmptyParam.type?.url, 'dart:core');
        expect(allowEmptyParam.named, isTrue);
        expect(allowEmptyParam.required, isTrue);
      });
    });

    group('typeReference', () {
      late Context context;
      late NameManager nameManager;
      const package = 'package:test/test.dart';

      setUp(() {
        context = Context.initial();
        nameManager = NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        );
      });

      test('returns TonikFile TypeReference for BinaryModel', () {
        final model = BinaryModel(context: context);

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'TonikFile');
        expect(result.url, 'package:tonik_util/tonik_util.dart');
        expect(result.isNullable, isFalse);
      });

      test('returns nullable TonikFile TypeReference for BinaryModel '
          'with isNullableOverride', () {
        final model = BinaryModel(context: context);

        final result = typeReference(
          model,
          nameManager,
          package,
          isNullableOverride: true,
        );

        expect(result.symbol, 'TonikFile');
        expect(result.url, 'package:tonik_util/tonik_util.dart');
        expect(result.isNullable, isTrue);
      });

      test('returns List<TonikFile> TypeReference for ListModel '
          'with BinaryModel content', () {
        final binaryModel = BinaryModel(context: context);
        final model = ListModel(
          content: binaryModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(1));

        final innerType = result.types[0] as TypeReference;
        expect(innerType.symbol, 'TonikFile');
        expect(innerType.url, 'package:tonik_util/tonik_util.dart');
      });

      test('refers to an unnamed TupleModel by its generated typedef '
          'name', () {
        final model = TupleModel(
          name: null,
          elements: [
            TupleElement(
              model: IntegerModel(context: context),
              isNullable: false,
              isRequired: true,
            ),
          ],
          rest: null,
          isRestNullable: false,
          rejectsExtraItems: false,
          context: context,
          examples: const [],
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          'api',
          isNullableOverride: true,
        );

        expect(result.symbol, 'AnonymousModel');
        expect(result.url, 'package:api/src/model/anonymous_model.dart');
        expect(result.isNullable, isTrue);
      });

      test('returns List<String?> for ListModel with isContentNullable', () {
        final model = ListModel(
          content: StringModel(context: context),
          isContentNullable: true,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(1));

        final innerType = result.types[0] as TypeReference;
        expect(innerType.symbol, 'String');
        expect(innerType.url, 'dart:core');
        expect(innerType.isNullable, isTrue);
      });

      test('returns Never TypeReference for NeverModel', () {
        final model = NeverModel(context: context, isNullable: false);

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'Never');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
      });

      test('returns Never? TypeReference for nullable NeverModel', () {
        final model = NeverModel(context: context, isNullable: true);

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'Never');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isTrue);
      });

      test('returns TonikFile TypeReference for Base64Model', () {
        final model = Base64Model(context: context);

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'TonikFile');
        expect(result.url, 'package:tonik_util/tonik_util.dart');
        expect(result.isNullable, isFalse);
      });

      test('returns nullable TonikFile TypeReference for Base64Model '
          'with isNullableOverride', () {
        final model = Base64Model(context: context);

        final result = typeReference(
          model,
          nameManager,
          package,
          isNullableOverride: true,
        );

        expect(result.symbol, 'TonikFile');
        expect(result.url, 'package:tonik_util/tonik_util.dart');
        expect(result.isNullable, isTrue);
      });

      test('returns List<TonikFile> TypeReference for ListModel '
          'with Base64Model content', () {
        final base64Model = Base64Model(context: context);
        final model = ListModel(
          content: base64Model,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(1));

        final innerType = result.types[0] as TypeReference;
        expect(innerType.symbol, 'TonikFile');
        expect(innerType.url, 'package:tonik_util/tonik_util.dart');
      });

      test('returns nullable List TypeReference when ListModel has '
          'isNullable true', () {
        final model = ListModel(
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isTrue);
      });

      test('returns Map with nullable List value type when MapModel '
          'valueModel is a nullable ListModel', () {
        final listModel = ListModel(
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final model = MapModel(
          valueModel: listModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'Map');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(2));

        final valueType = result.types[1] as TypeReference;
        expect(valueType.symbol, 'List');
        expect(valueType.isNullable, isTrue);
      });

      test('returns nullable Map TypeReference when MapModel has '
          'isNullable true', () {
        final model = MapModel(
          valueModel: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'Map');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isTrue);
      });
    });

    group('typeReference with useImmutableCollections', () {
      late Context context;
      late NameManager nameManager;
      const package = 'package:test/test.dart';
      const ficUrl =
          'package:fast_immutable_collections/'
          'fast_immutable_collections.dart';

      setUp(() {
        context = Context.initial();
        nameManager = NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        );
      });

      test('returns IList for ListModel when enabled', () {
        final model = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IList');
        expect(result.url, ficUrl);
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(1));
        expect(result.types[0].symbol, 'String');
      });

      test('returns nullable IList for nullable ListModel when enabled', () {
        final model = ListModel(
          content: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IList');
        expect(result.url, ficUrl);
        expect(result.isNullable, isTrue);
      });

      test('returns IMap for MapModel when enabled', () {
        final model = MapModel(
          valueModel: IntegerModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IMap');
        expect(result.url, ficUrl);
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(2));
        expect(result.types[0].symbol, 'String');
        expect(result.types[1].symbol, 'int');
      });

      test('returns nullable IMap for nullable MapModel when enabled', () {
        final model = MapModel(
          valueModel: StringModel(context: context),
          context: context,
          isNullable: true,
          examples: const [],
          name: null,
          nameOverride: null,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IMap');
        expect(result.url, ficUrl);
        expect(result.isNullable, isTrue);
      });

      test('returns IList with nested IList when enabled', () {
        final nestedList = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final model = ListModel(
          content: nestedList,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IList');
        expect(result.url, ficUrl);
        final innerType = result.types[0] as TypeReference;
        expect(innerType.symbol, 'IList');
        expect(innerType.url, ficUrl);
      });

      test('returns IMap with IList value type when enabled', () {
        final listModel = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final model = MapModel(
          valueModel: listModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          model,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IMap');
        expect(result.url, ficUrl);
        final valueType = result.types[1] as TypeReference;
        expect(valueType.symbol, 'IList');
        expect(valueType.url, ficUrl);
      });

      test('returns regular List when disabled', () {
        final model = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
      });

      test('passes through alias to IList when enabled', () {
        final listModel = ListModel(
          content: StringModel(context: context),
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final alias = AliasModel(
          model: listModel,
          context: context,
          examples: const [],
          defaultValue: null,
          name: null,
          nameOverride: null,
          description: null,
          isDeprecated: false,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(
          alias,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'IList');
        expect(result.url, ficUrl);
      });

      test('does not affect non-collection types when enabled', () {
        final stringModel = StringModel(context: context);

        final result = typeReference(
          stringModel,
          nameManager,
          package,
          useImmutableCollections: true,
        );

        expect(result.symbol, 'String');
        expect(result.url, 'dart:core');
      });
    });

    group('AnyModel nullability', () {
      late Context context;
      late NameManager nameManager;
      const package = 'package:test/test.dart';

      setUp(() {
        context = Context.initial();
        nameManager = NameManager(
          generator: NameGenerator(),
          stableModelSorter: StableModelSorter(),
        );
      });

      test('returns nullable Object for AnyModel by default', () {
        final model = AnyModel(context: context);

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'Object');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isTrue);
      });

      test(
        'returns nullable Object for AnyModel with isNullableOverride true',
        () {
          final model = AnyModel(context: context);

          final result = typeReference(
            model,
            nameManager,
            package,
            isNullableOverride: true,
          );

          expect(result.symbol, 'Object');
          expect(result.url, 'dart:core');
          expect(result.isNullable, isTrue);
        },
      );

      test('returns nullable Object for AnyModel in ListModel content', () {
        final anyModel = AnyModel(context: context);
        final model = ListModel(
          content: anyModel,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        final result = typeReference(model, nameManager, package);

        expect(result.symbol, 'List');
        expect(result.url, 'dart:core');
        expect(result.isNullable, isFalse);
        expect(result.types, hasLength(1));

        final innerType = result.types[0] as TypeReference;
        expect(innerType.symbol, 'Object');
        expect(innerType.url, 'dart:core');
        expect(innerType.isNullable, isTrue);
      });
    });
  });
}
