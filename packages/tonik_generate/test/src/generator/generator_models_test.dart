import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/generator.dart';

void main() {
  group('Generator model files', () {
    late Directory tempDir;
    late Context ctx;

    ApiDocument documentWithModels(Set<Model> models) => ApiDocument(
      title: 'Test',
      version: '0.0.1',
      description: 'Test',
      models: models,
      responseHeaders: const {},
      requestHeaders: const {},
      servers: const {},
      operations: const {},
      responses: const <Response>{},
      queryParameters: const {},
      pathParameters: const {},
      cookieParameters: const {},
      requestBodies: const {},
      summary: null,
      contact: null,
      license: null,
      termsOfService: null,
      externalDocs: null,
    );

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync();
      ctx = Context.initial();
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test(
      'generates files for class, enum, oneOf, anyOf, allOf, alias, list',
      () async {
        final models = <Model>{
          ClassModel(
            isDeprecated: false,
            name: 'User',
            properties: const [],
            context: ctx,
            examples: const [],
            nameOverride: null,
            description: null,
            unionKeys: const {},
            patternProperties: const [],
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          EnumModel<String>(
            isDeprecated: false,
            name: 'Status',
            values: {const EnumEntry(value: 'active', nameOverride: null)},
            isNullable: false,
            context: ctx,
            examples: const [],
            nameOverride: null,
            description: null,
            defaultValue: null,
            fallbackValue: null,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          OneOfModel(
            isDeprecated: false,
            name: 'Choice',
            models: [
              (discriminatorValue: null, model: StringModel(context: ctx)),
              (discriminatorValue: null, model: IntegerModel(context: ctx)),
            ],
            context: ctx,
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          AnyOfModel(
            isDeprecated: false,
            name: 'FlexibleModel',
            models: [
              (discriminatorValue: null, model: StringModel(context: ctx)),
              (discriminatorValue: null, model: IntegerModel(context: ctx)),
            ],
            context: ctx,
            examples: const [],
            nameOverride: null,
            description: null,
            discriminator: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          AllOfModel(
            isDeprecated: false,
            name: 'Many',
            models: [
              StringModel(context: ctx),
              IntegerModel(context: ctx),
            ],
            context: ctx,
            examples: const [],
            nameOverride: null,
            description: null,
            additionalPropertiesPolicy: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
            defaultValue: null,
          ),
          AliasModel(
            name: 'UserId',
            model: StringModel(context: ctx),
            context: ctx,
            examples: const [],
            defaultValue: null,
            nameOverride: null,
            description: null,
            isDeprecated: false,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
          ListModel(
            name: 'UserList',
            content: ClassModel(
              isDeprecated: false,
              name: 'User',
              properties: const [],
              context: ctx,
              examples: const [],
              nameOverride: null,
              description: null,
              unionKeys: const {},
              patternProperties: const [],
              additionalPropertiesPolicy: null,
              isNullable: false,
              isReadOnly: false,
              isWriteOnly: false,
            ),
            context: ctx,
            examples: const [],
            nameOverride: null,
            isNullable: false,
            isContentNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        };

        final apiDoc = documentWithModels(models);

        const packageName = 'test_package';
        await const Generator().generate(
          apiDocument: apiDoc,
          outputDirectory: tempDir.path,
          package: packageName,
        );

        final modelDir = path.join(
          tempDir.path,
          packageName,
          'lib',
          'src',
          'model',
        );
        expect(Directory(modelDir).existsSync(), isTrue);
        final expected = [
          'user.dart',
          'status.dart',
          'choice.dart',
          'flexible_model.dart',
          'many.dart',
          'user_id.dart',
          'user_list.dart',
        ];
        for (final f in expected) {
          expect(File(path.join(modelDir, f)).existsSync(), isTrue);
        }
      },
    );

    test('generates a valid file for an empty enum', () async {
      final apiDoc = documentWithModels({
        EnumModel<String>(
          isDeprecated: false,
          name: 'Color',
          values: {},
          isNullable: false,
          context: ctx.pushAll(['components', 'schemas', 'Color']),
          fallbackValue: const EnumEntry(
            value: 'unknown',
            nameOverride: 'unknown',
          ),
          examples: const [],
          nameOverride: null,
          description: null,
          defaultValue: null,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      });

      const packageName = 'test_package';
      await const Generator().generate(
        apiDocument: apiDoc,
        outputDirectory: tempDir.path,
        package: packageName,
      );

      final generatedFile = File(
        path.join(
          tempDir.path,
          packageName,
          'lib',
          'src',
          'model',
          'color.dart',
        ),
      );
      expect(generatedFile.existsSync(), isTrue);
    });
  });
}
