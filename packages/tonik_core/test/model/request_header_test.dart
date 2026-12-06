import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  group('RequestHeader', () {
    test('resolve preserves original object with provided name', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final header = RequestHeaderObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: model,
        encoding: HeaderParameterEncoding.simple,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      final resolved = header.resolve(name: 'newName');

      expect(resolved.name, 'newName');
      expect(resolved.rawName, 'originalRawName');
      expect(resolved.description, 'description');
      expect(resolved.isRequired, isTrue);
      expect(resolved.isDeprecated, isFalse);
      expect(resolved.allowEmptyValue, isFalse);
      expect(resolved.explode, isFalse);
      expect(resolved.model, model);
      expect(resolved.encoding, HeaderParameterEncoding.simple);
      expect(resolved.context, context);
    });

    test('resolve preserves original name when no new name provided', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final header = RequestHeaderObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: model,
        encoding: HeaderParameterEncoding.simple,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      final resolved = header.resolve();

      expect(resolved.name, 'originalName');
    });

    test('RequestHeaderAlias.resolve resolves with alias name', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final originalHeader = RequestHeaderObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: model,
        encoding: HeaderParameterEncoding.simple,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      final alias = RequestHeaderAlias(
        name: 'aliasName',
        header: originalHeader,
        context: context,
        description: null,
      );

      final resolved = alias.resolve();

      expect(resolved.name, 'aliasName');
      expect(resolved.rawName, 'originalRawName');
    });

    test(
      'RequestHeaderAlias.resolve with provided name overrides alias name',
      () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalHeader = RequestHeaderObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          explode: false,
          model: model,
          encoding: HeaderParameterEncoding.simple,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: null,
        );

        final alias = RequestHeaderAlias(
          name: 'aliasName',
          header: originalHeader,
          context: context,
          description: null,
        );

        final resolved = alias.resolve(name: 'overrideName');

        expect(resolved.name, 'overrideName');
      },
    );

    test('Nested aliases resolve correctly', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final originalHeader = RequestHeaderObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: model,
        encoding: HeaderParameterEncoding.simple,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: null,
      );

      final firstAlias = RequestHeaderAlias(
        name: 'firstAliasName',
        header: originalHeader,
        context: context,
        description: null,
      );

      final secondAlias = RequestHeaderAlias(
        name: 'secondAliasName',
        header: firstAlias,
        context: context,
        description: null,
      );

      final resolved = secondAlias.resolve();

      expect(resolved.name, 'secondAliasName');
      expect(resolved.rawName, 'originalRawName');
    });

    group('description override', () {
      test('RequestHeaderAlias stores description override', () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalHeader = RequestHeaderObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'Original description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          explode: false,
          model: model,
          encoding: HeaderParameterEncoding.simple,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: null,
        );

        final alias = RequestHeaderAlias(
          name: 'aliasName',
          header: originalHeader,
          context: context,
          description: 'Overridden description',
        );

        expect(alias.description, 'Overridden description');
        expect(alias.resolve().description, 'Overridden description');
        final outer = RequestHeaderAlias(
          name: 'outer',
          header: alias,
          context: context,
          description: null,
        );
        expect(outer.resolve().description, 'Overridden description');
        final outerOverride = RequestHeaderAlias(
          name: 'outer',
          header: alias,
          context: context,
          description: 'Outermost description',
        );
        expect(outerOverride.resolve().description, 'Outermost description');
      });

      test('RequestHeaderAlias description is null when not overridden', () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalHeader = RequestHeaderObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'Original description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          explode: false,
          model: model,
          encoding: HeaderParameterEncoding.simple,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
          content: null,
        );

        final alias = RequestHeaderAlias(
          name: 'aliasName',
          header: originalHeader,
          context: context,
          description: null,
        );

        expect(alias.description, isNull);
        expect(alias.resolve().description, 'Original description');
      });
    });

    test('resolve preserves content directly and through nested aliases', () {
      final context = Context.initial();
      const content = (
        contentType: ContentType.json,
        rawContentType: 'application/json',
        textEncoding: TextEncoding.utf8,
      );
      final header = RequestHeaderObject(
        name: 'filter',
        rawName: 'X-Filter',
        description: null,
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        explode: false,
        model: AnyModel(context: context),
        encoding: HeaderParameterEncoding.simple,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
        content: content,
      );
      final alias = RequestHeaderAlias(
        name: 'outer',
        header: RequestHeaderAlias(
          name: 'inner',
          header: header,
          context: context,
          description: null,
        ),
        context: context,
        description: null,
      );

      expect(header.resolve().content, content);
      expect(alias.resolve().content, content);
    });
  });
}
