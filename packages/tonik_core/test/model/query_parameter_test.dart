import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  group('QueryParameter', () {
    test('resolve preserves original object with provided name', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final param = QueryParameterObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final resolved = param.resolve(name: 'newName');

      expect(resolved.name, 'newName');
      expect(resolved.rawName, 'originalRawName');
      expect(resolved.description, 'description');
      expect(resolved.isRequired, isTrue);
      expect(resolved.isDeprecated, isFalse);
      expect(resolved.allowEmptyValue, isFalse);
      expect(
        resolved.serialization,
        const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
      );
      expect(resolved.model, model);
      expect(resolved.context, context);
    });

    test('resolve preserves original name when no new name provided', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final param = QueryParameterObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final resolved = param.resolve();

      expect(resolved.name, 'originalName');
    });

    test('QueryParameterAlias.resolve resolves with alias name', () {
      final context = Context.initial();
      final model = StringModel(context: context);

      final originalParam = QueryParameterObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final alias = QueryParameterAlias(
        name: 'aliasName',
        parameter: originalParam,
        context: context,
        description: null,
      );

      final resolved = alias.resolve();

      expect(resolved.name, 'aliasName');
      expect(resolved.rawName, 'originalRawName');
    });

    test(
      'QueryParameterAlias.resolve with provided name overrides alias name',
      () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalParam = QueryParameterObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: model,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final alias = QueryParameterAlias(
          name: 'aliasName',
          parameter: originalParam,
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

      final originalParam = QueryParameterObject(
        name: 'originalName',
        rawName: 'originalRawName',
        description: 'description',
        isRequired: true,
        isDeprecated: false,
        allowEmptyValue: false,
        serialization: const QueryParameterStyle(
          encoding: QueryParameterEncoding.form,
          explode: false,
          allowReserved: false,
        ),
        model: model,
        context: context,
        examples: const [],
        defaultValue: null,
        nameOverride: null,
      );

      final firstAlias = QueryParameterAlias(
        name: 'firstAliasName',
        parameter: originalParam,
        context: context,
        description: null,
      );

      final secondAlias = QueryParameterAlias(
        name: 'secondAliasName',
        parameter: firstAlias,
        context: context,
        description: null,
      );

      final resolved = secondAlias.resolve();

      expect(resolved.name, 'secondAliasName');
      expect(resolved.rawName, 'originalRawName');
    });

    group('description override', () {
      test('QueryParameterAlias stores description override', () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalParam = QueryParameterObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'Original description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: model,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final alias = QueryParameterAlias(
          name: 'aliasName',
          parameter: originalParam,
          context: context,
          description: 'Overridden description',
        );

        expect(alias.description, 'Overridden description');
        expect(alias.resolve().description, 'Overridden description');
        final outer = QueryParameterAlias(
          name: 'outer',
          parameter: alias,
          context: context,
          description: null,
        );
        expect(outer.resolve().description, 'Overridden description');
        final outerOverride = QueryParameterAlias(
          name: 'outer',
          parameter: alias,
          context: context,
          description: 'Outermost description',
        );
        expect(outerOverride.resolve().description, 'Outermost description');
      });

      test('QueryParameterAlias description is null when not overridden', () {
        final context = Context.initial();
        final model = StringModel(context: context);

        final originalParam = QueryParameterObject(
          name: 'originalName',
          rawName: 'originalRawName',
          description: 'Original description',
          isRequired: true,
          isDeprecated: false,
          allowEmptyValue: false,
          serialization: const QueryParameterStyle(
            encoding: QueryParameterEncoding.form,
            explode: false,
            allowReserved: false,
          ),
          model: model,
          context: context,
          examples: const [],
          defaultValue: null,
          nameOverride: null,
        );

        final alias = QueryParameterAlias(
          name: 'aliasName',
          parameter: originalParam,
          context: context,
          description: null,
        );

        expect(alias.description, isNull);
        expect(alias.resolve().description, 'Original description');
      });
    });
  });
}
