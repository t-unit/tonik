import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/request/request_body_generator.dart';

import '../transport/multipart_test_support.dart';

void main() {
  late RequestBodyGenerator generator;
  late NameManager nameManager;
  late Context testContext;
  late DartEmitter emitter;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    generator = RequestBodyGenerator(
      nameManager: nameManager,
      package: 'test_package',
    );
    testContext = Context.initial().push('test');
    emitter = DartEmitter(useNullSafetySyntax: true);
  });

  group('RequestBodyGenerator', () {
    test('throws when request body has no content', () {
      final requestBody = RequestBodyObject(
        name: 'EmptyBody',
        context: testContext,
        description: null,
        isRequired: true,
        content: const {},
      );

      expect(() => generator.generate(requestBody), throwsArgumentError);
    });

    test('throws when request body has only one content', () {
      final requestBody = RequestBodyObject(
        name: 'SingleBody',
        context: testContext,
        description: null,
        isRequired: true,
        content: {
          ModelRequestContent(
            model: StringModel(context: testContext),
            contentType: ContentType.json,
            rawContentType: 'application/json',
            examples: const [],
            wireContentType: null,
            textEncoding: TextEncoding.utf8,
            formEncoding: null,
          ),
        },
      );

      expect(() => generator.generate(requestBody), throwsArgumentError);
    });

    group('typedef generation', () {
      test('generates typedef with correct name and definition', () {
        final aliasBody = RequestBodyAlias(
          name: 'AliasBody',
          context: testContext,
          requestBody: RequestBodyObject(
            name: 'OriginalBody',
            context: testContext,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          ),
          description: null,
        );

        final (name, _) = nameManager.requestBodyNames(aliasBody);
        final typedef = generator.generateTypedef(aliasBody, name);
        expect(typedef.name, name);
        expect(typedef.definition.accept(emitter).toString(), 'OriginalBody');
      });
    });

    group('sealed class generation', () {
      test('generates base class with correct name and annotations', () {
        final requestBody = RequestBodyObject(
          name: 'MultiBody',
          context: testContext,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: StringModel(context: testContext),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            ModelRequestContent(
              model: StringModel(context: testContext),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final (name, _) = nameManager.requestBodyNames(requestBody);
        final classes = generator.generateClasses(requestBody, name);
        final baseClass = classes.first;

        expect(baseClass.name, 'MultiBody');
        expect(baseClass.sealed, isTrue);
        expect(baseClass.annotations.length, 1);
        expect(
          baseClass.annotations.first.accept(emitter).toString(),
          'immutable',
        );
      });

      test('generates subclass with correct name, fields, and methods', () {
        final requestBody = RequestBodyObject(
          name: 'MultiBody',
          context: testContext,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: StringModel(context: testContext),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            ModelRequestContent(
              model: StringModel(context: testContext),
              contentType: ContentType.json,
              rawContentType: 'application/json+problem',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        final (name, _) = nameManager.requestBodyNames(requestBody);
        final classes = generator.generateClasses(requestBody, name);
        final subClass = classes[1];

        expect(subClass.name, 'MultiBodyJson');
        expect(subClass.extend?.accept(emitter).toString(), 'MultiBody');

        final field = subClass.fields.first;
        expect(field.name, 'value');
        expect(field.modifier, FieldModifier.final$);
        expect(field.type?.accept(emitter).toString(), 'String');

        final constructor = subClass.constructors.first;
        expect(constructor.constant, isTrue);
        expect(constructor.requiredParameters.length, 1);
        expect(constructor.requiredParameters.first.name, 'this.value');
      });

      test('reuses the schema name for JSON and multipart variants', () {
        final model = ClassModel(
          name: 'SharedInput',
          context: testContext,
          isDeprecated: false,
          properties: const [],
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );
        final requestBody = RequestBodyObject(
          name: 'Upload',
          context: testContext,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: model,
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            multipartRequestContentFixture(
              model: model,
              encoding: const {},
              rawContentType: 'multipart/form-data',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
            ),
          },
        );

        final (name, _) = nameManager.requestBodyNames(requestBody);
        final classes = generator.generateClasses(requestBody, name);

        expect(classes.map((c) => c.name), [
          'Upload',
          'UploadJson',
          'UploadFormData',
        ]);
        for (final subClass in classes.skip(1)) {
          final field = subClass.fields.single;
          expect(field.name, 'value');
          expect(field.type?.symbol, 'SharedInput');
          expect(
            field.type?.url,
            'package:test_package/src/model/shared_input.dart',
          );

          final constructor = subClass.constructors.single;
          expect(constructor.constant, isTrue);
          expect(constructor.requiredParameters.single.name, 'this.value');
          expect(constructor.optionalParameters, isEmpty);
        }
      });

      test('subclass equality does not read a value that cannot exist', () {
        final requestBody = RequestBodyObject(
          name: 'MultiBody',
          context: testContext,
          description: null,
          isRequired: true,
          content: {
            ModelRequestContent(
              model: NeverModel(context: testContext, isNullable: false),
              contentType: ContentType.json,
              rawContentType: 'application/json',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
            ModelRequestContent(
              model: StringModel(context: testContext),
              contentType: ContentType.text,
              rawContentType: 'text/plain',
              examples: const [],
              wireContentType: null,
              textEncoding: TextEncoding.utf8,
              formEncoding: null,
            ),
          },
        );

        const expected = '''
          @immutable
          class MultiBodyJson extends MultiBody {
            const MultiBodyJson(this.value);

            final Never value;

            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              return other is MultiBodyJson;
            }

            @override
            int get hashCode => this.runtimeType.hashCode;
          }
        ''';

        final (name, _) = nameManager.requestBodyNames(requestBody);
        final subClass = generator.generateClasses(requestBody, name)[1];
        expect(
          collapseWhitespace(format(subClass.accept(emitter).toString())),
          collapseWhitespace(format(expected)),
        );
      });

      group('equals method generation', () {
        test('generates equals method with simple value', () {
          final requestBody = RequestBodyObject(
            name: 'MultiBody',
            context: testContext,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json+problem',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          const expectedMethod = '''
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              return other is MultiBodyJson && other.value == this.value;
            }
          ''';

          final (name, _) = nameManager.requestBodyNames(requestBody);
          final classes = generator.generateClasses(requestBody, name);
          final subClass = classes[1];
          expect(
            collapseWhitespace(format(subClass.accept(emitter).toString())),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('generates equals method with list value', () {
          final requestBody = RequestBodyObject(
            name: 'MultiBody',
            context: testContext,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: ListModel(
                  content: StringModel(context: testContext),
                  context: testContext,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json+problem',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          const expectedMethod = r'''
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              const _$deepEquals = DeepCollectionEquality();
              return other is MultiBodyJson && _$deepEquals.equals(other.value, this.value);
            }
          ''';

          final (name, _) = nameManager.requestBodyNames(requestBody);
          final classes = generator.generateClasses(requestBody, name);
          final subClass = classes[1];
          expect(
            collapseWhitespace(format(subClass.accept(emitter).toString())),
            contains(collapseWhitespace(expectedMethod)),
          );
        });
      });

      group('hashCode method generation', () {
        test('generates hashCode method with simple value', () {
          final requestBody = RequestBodyObject(
            name: 'MultiBody',
            context: testContext,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json+problem',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          const expectedMethod = '''
            @override
            int get hashCode => this.value.hashCode;
          ''';

          final (name, _) = nameManager.requestBodyNames(requestBody);
          final classes = generator.generateClasses(requestBody, name);
          final subClass = classes[1];
          expect(
            collapseWhitespace(format(subClass.accept(emitter).toString())),
            contains(collapseWhitespace(expectedMethod)),
          );
        });

        test('generates hashCode method with list value', () {
          final requestBody = RequestBodyObject(
            name: 'MultiBody',
            context: testContext,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: ListModel(
                  content: StringModel(context: testContext),
                  context: testContext,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: testContext),
                contentType: ContentType.json,
                rawContentType: 'application/json+problem',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          );

          const expectedMethod = '''
            @override
            int get hashCode {
              const deepEquals = DeepCollectionEquality();
              return deepEquals.hash(this.value);
            }
          ''';

          final (name, _) = nameManager.requestBodyNames(requestBody);
          final classes = generator.generateClasses(requestBody, name);
          final subClass = classes[1];
          expect(
            collapseWhitespace(format(subClass.accept(emitter).toString())),
            contains(collapseWhitespace(expectedMethod)),
          );
        });
      });
    });
  });
}
