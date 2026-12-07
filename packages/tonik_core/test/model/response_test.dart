import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  group('Response', () {
    late Context context;

    setUp(() {
      context = Context.initial();
    });

    group('isEmpty', () {
      test(
        'ResponseObject - returns true when body is null and headers are empty',
        () {
          final response = ResponseObject(
            name: 'test',
            context: context,
            headers: const {},
            description: '',
            bodies: const {},
          );

          expect(response.isEmpty, isTrue);
        },
      );

      test('ResponseObject - returns false when body is not null', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: const {},
          description: '',
          bodies: {
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        expect(response.isEmpty, isFalse);
      });

      test('ResponseObject - returns false when headers are not empty', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: {
            'Content-Type': ResponseHeaderObject(
              name: 'Content-Type',
              description: '',
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: context),
              context: context,
              examples: const [],
            ),
          },
          description: '',
          bodies: const {},
        );

        expect(response.isEmpty, isFalse);
      });

      test(
        'ResponseAlias - returns true when referenced response is empty',
        () {
          final emptyResponse = ResponseObject(
            name: 'empty',
            context: context,
            headers: const {},
            description: '',
            bodies: const {},
          );

          final alias = ResponseAlias(
            name: 'test',
            context: context,
            response: emptyResponse,
            description: null,
          );

          expect(alias.isEmpty, isTrue);
        },
      );

      test(
        'ResponseAlias - returns false when referenced response is not empty',
        () {
          final nonEmptyResponse = ResponseObject(
            name: 'nonEmpty',
            context: context,
            headers: {
              'Content-Type': ResponseHeaderObject(
                name: 'Content-Type',
                description: '',
                isRequired: true,
                isDeprecated: false,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                context: context,
                examples: const [],
              ),
            },
            description: '',
            bodies: const {},
          );

          final alias = ResponseAlias(
            name: 'test',
            context: context,
            response: nonEmptyResponse,
            description: null,
          );

          expect(alias.isEmpty, isFalse);
        },
      );
    });

    group('hasHeaders', () {
      test('ResponseObject - returns true when headers are not empty', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: {
            'X-Test': ResponseHeaderObject(
              name: 'X-Test',
              description: '',
              isRequired: true,
              isDeprecated: false,
              serialization: const ResponseHeaderStyle(
                encoding: ResponseHeaderEncoding.simple,
                explode: false,
              ),
              model: StringModel(context: context),
              context: context,
              examples: const [],
            ),
          },
          description: '',
          bodies: const {},
        );

        expect(response.hasHeaders, isTrue);
      });

      test('ResponseObject - returns false when headers are empty', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: const {},
          description: '',
          bodies: const {},
        );

        expect(response.hasHeaders, isFalse);
      });

      test(
        'ResponseAlias - returns true when referenced response has headers',
        () {
          final responseWithHeaders = ResponseObject(
            name: 'test',
            context: context,
            headers: {
              'X-Test': ResponseHeaderObject(
                name: 'X-Test',
                description: '',
                isRequired: true,
                isDeprecated: false,
                serialization: const ResponseHeaderStyle(
                  encoding: ResponseHeaderEncoding.simple,
                  explode: false,
                ),
                model: StringModel(context: context),
                context: context,
                examples: const [],
              ),
            },
            description: '',
            bodies: const {},
          );

          final alias = ResponseAlias(
            name: 'test',
            context: context,
            response: responseWithHeaders,
            description: null,
          );

          expect(alias.hasHeaders, isTrue);
        },
      );

      test(
        'ResponseAlias - returns false when referenced response has no headers',
        () {
          final responseWithoutHeaders = ResponseObject(
            name: 'test',
            context: context,
            headers: const {},
            description: '',
            bodies: const {},
          );

          final alias = ResponseAlias(
            name: 'test',
            context: context,
            response: responseWithoutHeaders,
            description: null,
          );

          expect(alias.hasHeaders, isFalse);
        },
      );
    });

    group('bodyCount', () {
      test('ResponseObject - returns number of bodies', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: const {},
          description: '',
          bodies: {
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/xml',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        expect(response.bodyCount, 2);
      });

      test('ResponseObject - returns 0 for empty bodies', () {
        final response = ResponseObject(
          name: 'test',
          context: context,
          headers: const {},
          description: '',
          bodies: const {},
        );

        expect(response.bodyCount, 0);
      });

      test('ResponseAlias - returns body count of referenced response', () {
        final referencedResponse = ResponseObject(
          name: 'test',
          context: context,
          headers: const {},
          description: '',
          bodies: {
            ResponseBody(
              model: StringModel(context: context),
              rawContentType: 'application/json',
              contentType: ContentType.json,
              examples: const [],
              delivery: ResponseDelivery.complete,
            ),
          },
        );

        final alias = ResponseAlias(
          name: 'test',
          context: context,
          response: referencedResponse,
          description: null,
        );

        expect(alias.bodyCount, 1);
      });
    });

    group('description override', () {
      test('ResponseAlias stores description override', () {
        final referencedResponse = ResponseObject(
          name: 'original',
          context: context,
          headers: const {},
          description: 'Original description',
          bodies: const {},
        );

        final alias = ResponseAlias(
          name: 'aliased',
          context: context,
          response: referencedResponse,
          description: 'Overridden description',
        );

        expect(alias.description, 'Overridden description');
        expect(alias.resolved.description, 'Original description');
      });

      test('ResponseAlias description is null when not overridden', () {
        final referencedResponse = ResponseObject(
          name: 'original',
          context: context,
          headers: const {},
          description: 'Original description',
          bodies: const {},
        );

        final alias = ResponseAlias(
          name: 'aliased',
          context: context,
          response: referencedResponse,
          description: null,
        );

        expect(alias.description, isNull);
        expect(alias.resolved.description, 'Original description');
      });
    });
  });
}
