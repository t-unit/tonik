import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/response/response_generator.dart';

void main() {
  late DartEmitter emitter;
  late NameManager nameManager;
  late ResponseGenerator generator;
  late Context testContext;

  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    emitter = DartEmitter(orderDirectives: true, useNullSafetySyntax: true);
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: StableModelSorter(),
    );
    generator = ResponseGenerator(
      nameManager: nameManager,
      package: 'test_package',
    );
    testContext = Context.initial();
  });

  group('ResponseGenerator - Class Generation', () {
    test('generates class with headers and single body', () {
      final response = ResponseObject(
        name: 'HeaderResponse',
        context: testContext,
        description: 'Response with headers and single body',
        headers: {
          'X-Test': ResponseHeaderObject(
            name: 'X-Test',
            context: testContext,
            description: 'Test header',
            model: StringModel(context: testContext),
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
          'X-Optional': ResponseHeaderObject(
            name: 'X-Optional',
            context: testContext,
            description: 'Optional header',
            model: IntegerModel(context: testContext),
            isRequired: false,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        },
        bodies: {
          ResponseBody(
            model: StringModel(context: testContext),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final generatedClass = generator.generateResponseClass(response);
      expect(generatedClass.name, 'HeaderResponse');
      expect(
        generatedClass.annotations.first.accept(emitter).toString(),
        'immutable',
      );
      final fields = generatedClass.fields.toList();
      expect(fields.length, 3);

      // Required header field
      final xTestField = fields[0];
      expect(xTestField.name, 'xTest');
      expect(xTestField.modifier, FieldModifier.final$);
      expect(xTestField.type?.accept(emitter).toString(), 'String');
      expect(xTestField.annotations.isEmpty, isTrue);

      // Optional header field
      final xOptionalField = fields[2];
      expect(xOptionalField.name, 'xOptional');
      expect(xOptionalField.modifier, FieldModifier.final$);
      expect(xOptionalField.type?.accept(emitter).toString(), 'int?');
      expect(xOptionalField.annotations.isEmpty, isTrue);

      // Body field
      final bodyField = fields[1];
      expect(bodyField.name, 'body');
      expect(bodyField.modifier, FieldModifier.final$);
      expect(bodyField.type?.accept(emitter).toString(), 'String');
      expect(bodyField.annotations.isEmpty, isTrue);
      final constructor = generatedClass.constructors.first;
      expect(constructor.constant, isTrue);

      final params = constructor.optionalParameters.toList();
      expect(params.length, 3);

      final xTestParam = params[0];
      expect(xTestParam.name, 'xTest');
      expect(xTestParam.named, isTrue);
      expect(xTestParam.required, isTrue);
      expect(xTestParam.toThis, isTrue);

      final xOptionalParam = params[2];
      expect(xOptionalParam.name, 'xOptional');
      expect(xOptionalParam.named, isTrue);
      expect(xOptionalParam.required, isFalse);
      expect(xOptionalParam.toThis, isTrue);

      final bodyParam = params[1];
      expect(bodyParam.name, 'body');
      expect(bodyParam.named, isTrue);
      expect(bodyParam.required, isTrue);
      expect(bodyParam.toThis, isTrue);
    });

    test('handles normalized name conflict between header and body field', () {
      final response = ResponseObject(
        name: 'ConflictResponse',
        context: testContext,
        description: 'Response with header that normalizes to body',
        headers: {
          'body_': ResponseHeaderObject(
            name: 'body_',
            context: testContext,
            description: 'Header that conflicts with body field',
            model: StringModel(context: testContext),
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        },
        bodies: {
          ResponseBody(
            model: IntegerModel(context: testContext),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      final generatedClass = generator.generateResponseClass(response);
      final fields = generatedClass.fields.toList();
      expect(fields.length, 2);

      // Header claims the first normalized name.
      final headerField = fields[0];
      expect(headerField.name, 'body');
      expect(headerField.type?.accept(emitter).toString(), 'String');
      expect(headerField.modifier, FieldModifier.final$);
      expect(headerField.annotations.isEmpty, isTrue);

      // The synthetic body uses the resolved unique name.
      final bodyField = fields[1];
      expect(bodyField.name, 'body2');
      expect(bodyField.type?.accept(emitter).toString(), 'int');
      expect(bodyField.modifier, FieldModifier.final$);
      expect(bodyField.annotations.isEmpty, isTrue);
      final constructor = generatedClass.constructors.first;
      final params = constructor.optionalParameters.toList();
      expect(params.length, 2);

      final headerParam = params[0];
      expect(headerParam.name, 'body');
      expect(headerParam.named, isTrue);
      expect(headerParam.required, isTrue);
      expect(headerParam.toThis, isTrue);

      final bodyParam = params[1];
      expect(bodyParam.name, 'body2');
      expect(bodyParam.named, isTrue);
      expect(bodyParam.required, isTrue);
      expect(bodyParam.toThis, isTrue);
    });

    test(
      'compares only the type when a NeverModel header is the only property',
      () {
        final response = ResponseObject(
          name: 'NeverHeaderResponse',
          context: testContext,
          description: '',
          headers: {
            'X-Never-Header': ResponseHeaderObject(
              name: 'X-Never-Header',
              context: testContext,
              description: '',
              model: NeverModel(context: testContext, isNullable: false),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: const {},
        );

        const expectedClass = '''
        @immutable
        class NeverHeaderResponse {
          const NeverHeaderResponse({required this.xNeverHeader});

          final Never xNeverHeader;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is NeverHeaderResponse;
          }

          @override
          int get hashCode => this.runtimeType.hashCode;

          NeverHeaderResponse Function({Never? xNeverHeader}) get copyWith {
            return ({Never? xNeverHeader}) => NeverHeaderResponse(
              xNeverHeader: xNeverHeader ?? this.xNeverHeader,
            );
          }
        }
      ''';

        final generatedClass = generator.generateResponseClass(response);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          collapseWhitespace(format(expectedClass)),
        );
      },
    );

    test('leaves a NeverModel header out of equality next to a body', () {
      final response = ResponseObject(
        name: 'NeverHeaderBodyResponse',
        context: testContext,
        description: '',
        headers: {
          'X-Never-Header': ResponseHeaderObject(
            name: 'X-Never-Header',
            context: testContext,
            description: '',
            model: NeverModel(context: testContext, isNullable: false),
            isRequired: true,
            isDeprecated: false,
            serialization: const ResponseHeaderStyle(
              encoding: ResponseHeaderEncoding.simple,
              explode: false,
            ),
            examples: const [],
          ),
        },
        bodies: {
          ResponseBody(
            model: StringModel(context: testContext),
            rawContentType: 'application/json',
            contentType: ContentType.json,
            examples: const [],
            delivery: ResponseDelivery.complete,
          ),
        },
      );

      const expectedClass = '''
        @immutable
        class NeverHeaderBodyResponse {
          const NeverHeaderBodyResponse({
            required this.xNeverHeader,
            required this.body,
          });

          final Never xNeverHeader;

          final String body;

          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is NeverHeaderBodyResponse && other.body == this.body;
          }

          @override
          int get hashCode => this.body.hashCode;

          NeverHeaderBodyResponse Function({Never? xNeverHeader, String? body})
          get copyWith {
            return ({Never? xNeverHeader, String? body}) =>
                NeverHeaderBodyResponse(
                  xNeverHeader: xNeverHeader ?? this.xNeverHeader,
                  body: body ?? this.body,
                );
          }
        }
      ''';

      final generatedClass = generator.generateResponseClass(response);
      expect(
        collapseWhitespace(format(generatedClass.accept(emitter).toString())),
        collapseWhitespace(format(expectedClass)),
      );
    });

    group('equals method generation', () {
      test('generates equals method with simple properties', () {
        final response = ResponseObject(
          name: 'SimpleResponse',
          context: testContext,
          description: 'Response with simple properties',
          headers: {
            'X-Test': ResponseHeaderObject(
              name: 'X-Test',
              context: testContext,
              description: 'Test header',
              model: StringModel(context: testContext),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: IntegerModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        const expectedMethod = '''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            return other is SimpleResponse &&
              other.xTest == this.xTest &&
              other.body == this.body;
          }
        ''';

        final generatedClass = generator.generateResponseClass(response);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test(
        'generates equals method with list header using DeepCollectionEquality',
        () {
          final response = ResponseObject(
            name: 'ListHeaderResponse',
            context: testContext,
            description: 'Response with list header',
            headers: {
              'X-List': ResponseHeaderObject(
                name: 'X-List',
                context: testContext,
                description: 'List header',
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
                isRequired: true,
                isDeprecated: false,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                examples: const [],
              ),
            },
            bodies: {
              ResponseBody(
                model: StringModel(context: testContext),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          );

          const expectedMethod = r'''
          @override
          bool operator ==(Object other) {
            if (identical(this, other)) return true;
            const _$deepEquals = DeepCollectionEquality();
            return other is ListHeaderResponse && _$deepEquals.equals(other.xList, this.xList) && other.body == this.body;
          }
        ''';

          final generatedClass = generator.generateResponseClass(response);
          expect(
            collapseWhitespace(
              format(generatedClass.accept(emitter).toString()),
            ),
            contains(collapseWhitespace(expectedMethod)),
          );
        },
      );
    });

    group('hashCode method generation', () {
      test('generates hashCode method with single property', () {
        final response = ResponseObject(
          name: 'SinglePropertyResponse',
          context: testContext,
          description: 'Response with single header',
          headers: {
            'X-Test': ResponseHeaderObject(
              name: 'X-Test',
              context: testContext,
              description: 'Test header',
              model: StringModel(context: testContext),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        const expectedMethod = '''
          @override
          int get hashCode { 
            return Object.hashAll([this.xTest, this.body]);
          }
        ''';

        final generatedClass = generator.generateResponseClass(response);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates hashCode method with multiple properties', () {
        final response = ResponseObject(
          name: 'MultiPropertyResponse',
          context: testContext,
          description: 'Response with multiple headers',
          headers: {
            'X-Test': ResponseHeaderObject(
              name: 'X-Test',
              context: testContext,
              description: 'Test header',
              model: StringModel(context: testContext),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
            'X-Other': ResponseHeaderObject(
              name: 'X-Other',
              context: testContext,
              description: 'Other header',
              model: IntegerModel(context: testContext),
              isRequired: false,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        const expectedMethod = '''
          @override
          int get hashCode { 
             return Object.hashAll([this.xTest, this.body, this.xOther]);
          }
        ''';

        final generatedClass = generator.generateResponseClass(response);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });

      test('generates hashCode method with list header '
          'using DeepCollectionEquality', () {
        final response = ResponseObject(
          name: 'ListHeaderResponse',
          context: testContext,
          description: 'Response with list header',
          headers: {
            'X-List': ResponseHeaderObject(
              name: 'X-List',
              context: testContext,
              description: 'List header',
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
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        const expectedMethod = '''
          @override
          int get hashCode {
            const deepEquals = DeepCollectionEquality(); 
            return Object.hashAll([deepEquals.hash(this.xList), this.body]);
          }
        ''';

        final generatedClass = generator.generateResponseClass(response);
        expect(
          collapseWhitespace(format(generatedClass.accept(emitter).toString())),
          contains(collapseWhitespace(expectedMethod)),
        );
      });
    });

    group('copyWith method generation', () {
      test('generates copyWith getter returning a typed function', () {
        final response = ResponseObject(
          name: 'CopyWithResponse',
          context: testContext,
          description: 'Response with multiple properties',
          headers: {
            'X-Required': ResponseHeaderObject(
              name: 'X-Required',
              context: testContext,
              description: 'Required header',
              model: StringModel(context: testContext),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
            'X-Optional': ResponseHeaderObject(
              name: 'X-Optional',
              context: testContext,
              description: 'Optional header',
              model: IntegerModel(context: testContext),
              isRequired: false,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final generatedClass = generator.generateResponseClass(response);
        final copyWith = generatedClass.methods.firstWhere(
          (m) => m.name == 'copyWith',
        );
        expect(copyWith.type, MethodType.getter);
        final functionType = copyWith.returns! as FunctionType;
        expect(functionType.returnType?.symbol, 'CopyWithResponse');
        expect(functionType.namedParameters.keys, [
          'xRequired',
          'body',
          'xOptional',
        ]);
        expect(
          functionType.namedParameters.values.map(
            (type) => type.accept(emitter).toString(),
          ),
          ['String?', 'String?', 'int?'],
        );
      });

      test('generates copyWith getter for simple response', () {
        final response = ResponseObject(
          name: 'SimpleCopyWithResponse',
          context: testContext,
          description: 'Response with single header',
          headers: {
            'X-Test': ResponseHeaderObject(
              name: 'X-Test',
              context: testContext,
              description: 'Test header',
              model: StringModel(context: testContext),
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              examples: const [],
            ),
          },
          bodies: {
            ResponseBody(
              model: StringModel(context: testContext),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final generatedClass = generator.generateResponseClass(response);
        final copyWith = generatedClass.methods.firstWhere(
          (m) => m.name == 'copyWith',
        );
        expect(copyWith.type, MethodType.getter);
        final functionType = copyWith.returns! as FunctionType;
        expect(functionType.returnType?.symbol, 'SimpleCopyWithResponse');
        expect(functionType.namedParameters.keys, ['xTest', 'body']);
        expect(
          functionType.namedParameters.values.map(
            (type) => type.accept(emitter).toString(),
          ),
          ['String?', 'String?'],
        );
      });
    });
  });
}
