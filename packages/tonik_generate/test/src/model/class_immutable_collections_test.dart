import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';

String _formatClass(Class cls) {
  final emitter = DartEmitter(useNullSafetySyntax: true);
  return DartFormatter(languageVersion: DartFormatter.latestLanguageVersion)
      .format(cls.accept(emitter).toString());
}

void main() {
  group('ClassGenerator with useImmutableCollections', () {
    late ClassGenerator generator;
    late NameManager nameManager;
    late Context context;
    late DartEmitter emitter;

    setUp(() {
      final nameGenerator = NameGenerator();
      nameManager = NameManager(
        generator: nameGenerator,
        stableModelSorter: StableModelSorter(),
      );
      generator = ClassGenerator(
        nameManager: nameManager,
        package: 'example',
        useImmutableCollections: true,
      );
      context = Context.initial();
      emitter = DartEmitter(useNullSafetySyntax: true);
    });

    group('simple list property', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('generates IList field type', () {
        final result = generator.generateClass(model);
        expect(result.extend?.symbol, 'ObjectParameterEncodable');
        final field = result.fields.firstWhere((f) => f.name == 'tags');
        final typeRef = field.type! as TypeReference;
        expect(typeRef.symbol, 'IList');
        expect(
          typeRef.url,
          'package:fast_immutable_collections/fast_immutable_collections.dart',
        );
        expect(typeRef.types.length, 1);
        expect((typeRef.types.first as TypeReference).symbol, 'String');
      });

      test('fromJson wraps decoded list in IList constructor', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory User.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'User');
  return User(
    tags: IList(_$map[r'tags'].decodeJsonList<String>(context: r'User.tags')),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('toJson uses .unlock to convert IList to List', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
Object? toJson() => {r'tags': this.tags.unlock};
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test(
        'equality uses native IList equality without DeepCollectionEquality',
        () {
          final generatedClass = generator.generateClass(model);
          final code = _formatClass(generatedClass);
          const expectedBody = '''
bool operator ==(Object other) {
  if (identical(this, other)) return true;
  return other is User && other.tags == this.tags;
}
''';
          expect(
            collapseWhitespace(code),
            contains(collapseWhitespace(expectedBody)),
          );
        },
      );

      test('hashCode uses native IList hashCode', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
int get hashCode => this.tags.hashCode;
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('simple map property', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Config',
          properties: [
            Property(
              name: 'settings',
              model: MapModel(
                valueModel: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isValueNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('generates IMap field type', () {
        final result = generator.generateClass(model);
        final field = result.fields.firstWhere((f) => f.name == 'settings');
        final typeRef = field.type! as TypeReference;
        expect(typeRef.symbol, 'IMap');
        expect(
          typeRef.url,
          'package:fast_immutable_collections/fast_immutable_collections.dart',
        );
        expect(typeRef.types.length, 2);
        expect(typeRef.types.first.symbol, 'String');
        expect((typeRef.types.last as TypeReference).symbol, 'String');
      });

      test('fromJson wraps decoded map in IMap constructor', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Config.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'Config');
  return Config(
    settings: IMap(
      _$map[r'settings'].decodeJsonMap(
        (v) => v.decodeJsonString(context: r'Config.settings'),
        context: r'Config.settings',
      ),
    ),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('toJson uses .unlock to convert IMap to Map', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
Object? toJson() => {r'settings': this.settings.unlock};
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('nested list (IList<IList<String>>)', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Matrix',
          properties: [
            Property(
              name: 'rows',
              model: ListModel(
                content: ListModel(
                  content: StringModel(context: context),
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('fromJson wraps in IList at every nesting level', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Matrix.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'Matrix');
  return Matrix(
    rows: IList(
      _$map[r'rows']
          .decodeJsonList<Object?>(context: r'Matrix.rows')
          .map(
            (e) => IList(e.decodeJsonList<String>(context: r'Matrix.rows')),
          )
          .toList(),
    ),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('toJson unlocks at every nesting level', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
Object? toJson() => {r'rows': this.rows.unlock.map((e) => e.unlock).toList()};
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('generates correct nested IList type', () {
        final result = generator.generateClass(model);
        final field = result.fields.firstWhere((f) => f.name == 'rows');
        final typeRef = field.type! as TypeReference;
        expect(typeRef.symbol, 'IList');
        expect(
          typeRef.url,
          'package:fast_immutable_collections/fast_immutable_collections.dart',
        );
        expect(typeRef.types.length, 1);
        final innerRef = typeRef.types.first as TypeReference;
        expect(innerRef.symbol, 'IList');
        expect(innerRef.types.length, 1);
        expect((innerRef.types.first as TypeReference).symbol, 'String');
      });
    });

    group('map with list values (IMap<String, IList<String>>)', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Lookup',
          properties: [
            Property(
              name: 'data',
              model: MapModel(
                valueModel: ListModel(
                  content: StringModel(context: context),
                  context: context,
                  examples: const [],
                  name: null,
                  nameOverride: null,
                  isNullable: false,
                  isContentNullable: false,
                  isReadOnly: false,
                  isWriteOnly: false,
                ),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isValueNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('fromJson wraps in IMap and IList at every nesting level', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Lookup.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'Lookup');
  return Lookup(
    data: IMap(
      _$map[r'data'].decodeJsonMap(
        (v) =>
            IList(v.decodeJsonList<String>(context: r'Lookup.data')),
        context: r'Lookup.data',
      ),
    ),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('toJson unlocks at every nesting level', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
Object? toJson() => {
  r'data': this.data.unlock.map((k, v) => MapEntry(k, v.unlock)),
};
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('backward compatibility', () {
      test('disabled generates regular List and Map fields', () {
        final disabledGenerator = ClassGenerator(
          nameManager: nameManager,
          package: 'example',
        );

        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final result = disabledGenerator.generateClass(model);
        final field = result.fields.firstWhere((f) => f.name == 'tags');
        final typeRef = field.type! as TypeReference;
        expect(typeRef.symbol, 'List');
        expect(typeRef.url, 'dart:core');
        expect(typeRef.types.length, 1);
        expect((typeRef.types.first as TypeReference).symbol, 'String');
      });

      test('disabled fromJson does not use .lock', () {
        final disabledGenerator = ClassGenerator(
          nameManager: nameManager,
          package: 'example',
        );

        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = disabledGenerator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory User.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'User');
  return User(
    tags: _$map[r'tags'].decodeJsonList<String>(context: r'User.tags'),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('disabled toJson returns list directly', () {
        final disabledGenerator = ClassGenerator(
          nameManager: nameManager,
          package: 'example',
        );

        final model = ClassModel(
          isDeprecated: false,
          name: 'User',
          properties: [
            Property(
              name: 'tags',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = disabledGenerator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = '''
Object? toJson() => {r'tags': this.tags};
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('additional properties', () {
      late ClassModel model;

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Flexible',
          properties: [
            Property(
              name: 'name',
              model: StringModel(context: context),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          unionKeys: const {},
          patternProperties: const [],
          additionalPropertiesPolicy: AllowedAdditionalProperties(
            valueModel: AnyModel(context: context),
            origin: AdditionalPropertiesOrigin.explicit,
          ),
          context: context,
          examples: const [],
          nameOverride: null,
          description: null,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        );

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('AP field type is IMap', () {
        final result = generator.generateClass(model);
        final apField = result.fields.firstWhere(
          (f) => f.name == 'additionalProperties',
        );
        final typeRef = apField.type! as TypeReference;
        expect(typeRef.symbol, 'IMap');
        expect(
          typeRef.url,
          'package:fast_immutable_collections/fast_immutable_collections.dart',
        );
        expect(typeRef.types.length, 2);
        expect(typeRef.types.first.symbol, 'String');
      });

      test('constructor default uses IMapConst', () {
        final generatedClass = generator.generateClass(model);
        final ctor = generatedClass.constructors.firstWhere(
          (c) => c.name == null,
        );
        final apParam = ctor.optionalParameters.firstWhere(
          (p) => p.name == 'additionalProperties',
        );
        expect(
          apParam.defaultTo?.accept(emitter).toString(),
          'const IMapConst({})',
        );
      });

      test('fromJson wraps additional properties in IMap constructor', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Flexible.fromJson(Object? json) {
  final _$map = json.decodeMap(context: r'Flexible');
  const _$knownKeys = {r'name'};
  final _$additional = <String, Object?>{};
  for (final _$entry in _$map.entries) {
    if (!_$knownKeys.contains(_$entry.key)) {
      _$additional[_$entry.key] = _$entry.value;
    }
  }
  return Flexible(
    name: _$map[r'name'].decodeJsonString(context: r'Flexible.name'),
    additionalProperties: IMap(_$additional),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('toJson uses .unlock on additional properties', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
Object? toJson() {
  final _$map = <String, Object?>{r'name': this.name};
  const _$knownKeys = {r'name'};
  for (final _$k in this.additionalProperties.keys) {
    if (_$knownKeys.contains(_$k)) {
      throw EncodingException(
        r'Additional property keys must not collide with declared wire keys of Flexible',
      );
    }
  }
  _$map.addAll(
    this.additionalProperties.unlock.map(
      (k, v) => MapEntry(
        k,
        encodeUnknownJson(v, context: r'Flexible.additionalProperties'),
      ),
    ),
  );
  return _$map;
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('fromSimple with collection', () {
      test('fromSimple adds .lock for list property', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Tags',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Tags.fromSimple(
          String? value, {
          required bool explode,
          bool isHeader = false,
        }) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: ',',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'Tags',
            isHeader: isHeader,
            percentDecodeKeys: false,
  );
  return Tags(
    items: _$values[r'items']
        .decodeSimpleStringList(context: r'Tags.items', isHeader: isHeader)
        .lock,
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('fromSimple locks an optional string list with a default', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Article',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: false,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: const ['news'],
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Article.fromSimple(
  String? value, {
  required bool explode,
  bool isHeader = false,
}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: ',',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'Article',
    isHeader: isHeader,
    percentDecodeKeys: false,
  );
  return Article(
    items: _$values.containsKey(r'items')
        ? _$values[r'items']
              .decodeSimpleStringList(
                context: r'Article.items',
                isHeader: isHeader,
              )
              .lock
        : itemsDefault,
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('fromSimple locks an optional integer list with a default', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Article',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
                content: IntegerModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: false,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: const [1],
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Article.fromSimple(
  String? value, {
  required bool explode,
  bool isHeader = false,
}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: ',',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'Article',
    isHeader: isHeader,
    percentDecodeKeys: false,
  );
  return Article(
    items: _$values.containsKey(r'items')
        ? _$values[r'items']
              .decodeSimpleStringList(
                context: r'Article.items',
                isHeader: isHeader,
              )
              .map((e) => e.decodeSimpleInt(context: r'Article.items'))
              .toList()
              .lock
        : itemsDefault,
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('fromSimple keeps null for a nullable list with a default', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Article',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: false,
              isNullable: true,
              isDeprecated: false,
              examples: const [],
              defaultValue: const ['news'],
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Article.fromSimple(
  String? value, {
  required bool explode,
  bool isHeader = false,
}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: ',',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'Article',
    isHeader: isHeader,
    percentDecodeKeys: false,
  );
  return Article(
    items: _$values.containsKey(r'items')
        ? _$values[r'items']
              .decodeSimpleNullableStringList(
                context: r'Article.items',
                isHeader: isHeader,
              )
              ?.lock
        : itemsDefault,
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('fromForm with collection', () {
      test('fromForm wraps a list property in IList', () {
        final model = ClassModel(
          isDeprecated: false,
          name: 'Tags',
          properties: [
            Property(
              name: 'items',
              model: ListModel(
                content: StringModel(context: context),
                context: context,
                examples: const [],
                name: null,
                nameOverride: null,
                isNullable: false,
                isContentNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
              isRequired: true,
              isNullable: false,
              isDeprecated: false,
              examples: const [],
              defaultValue: null,
              isReadOnly: false,
              isWriteOnly: false,
              nameOverride: null,
              description: null,
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );

        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Tags.fromForm(String? value, {required bool explode}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: '&',
    expectedKeys: {r'items'},
    listKeys: {r'items'},
    context: r'Tags',
  );
  return Tags(
    items: IList(
      _$values[r'items'].decodeFormStringList(context: r'Tags.items'),
    ),
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });

    group('optional list properties', () {
      late ClassModel model;

      Property optionalList(String name, Model content) => Property(
        name: name,
        model: ListModel(
          content: content,
          context: context,
          examples: const [],
          name: null,
          nameOverride: null,
          isNullable: false,
          isContentNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
        isRequired: false,
        isNullable: false,
        isDeprecated: false,
        examples: const [],
        defaultValue: null,
        isReadOnly: false,
        isWriteOnly: false,
        nameOverride: null,
        description: null,
      );

      setUp(() {
        model = ClassModel(
          isDeprecated: false,
          name: 'Playlist',
          properties: [
            optionalList('tags', StringModel(context: context)),
            optionalList('trackIds', IntegerModel(context: context)),
            optionalList('ratings', NumberModel(context: context)),
            optionalList('flags', BooleanModel(context: context)),
            optionalList('releaseDates', DateModel(context: context)),
            optionalList(
              'moods',
              EnumModel<String>(
                name: 'Mood',
                values: {const EnumEntry(value: 'calm', nameOverride: null)},
                isNullable: false,
                isDeprecated: false,
                context: context,
                examples: const [],
                nameOverride: null,
                description: null,
                defaultValue: null,
                fallbackValue: null,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            ),
          ],
          context: context,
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

        nameManager.prime(
          models: {model},
          responses: const {},
          requestBodies: const {},
          operations: const {},
          tags: const [],
          servers: const {},
        );
      });

      test('fromSimple locks optional lists of every item type', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Playlist.fromSimple(
  String? value, {
  required bool explode,
  bool isHeader = false,
}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: ',',
    expectedKeys: {
      r'tags',
      r'trackIds',
      r'ratings',
      r'flags',
      r'releaseDates',
      r'moods',
    },
    listKeys: {
      r'tags',
      r'trackIds',
      r'ratings',
      r'flags',
      r'releaseDates',
      r'moods',
    },
    context: r'Playlist',
    isHeader: isHeader,
    percentDecodeKeys: false,
  );
  return Playlist(
    tags: _$values[r'tags']
        .decodeSimpleNullableStringList(
          context: r'Playlist.tags',
          isHeader: isHeader,
        )
        ?.lock,
    trackIds: _$values[r'trackIds']
        .decodeSimpleNullableStringList(
          context: r'Playlist.trackIds',
          isHeader: isHeader,
        )
        ?.map((e) => e.decodeSimpleInt(context: r'Playlist.trackIds'))
        .toList()
        .lock,
    ratings: _$values[r'ratings']
        .decodeSimpleNullableStringList(
          context: r'Playlist.ratings',
          isHeader: isHeader,
        )
        ?.map((e) => e.decodeSimpleDouble(context: r'Playlist.ratings'))
        .toList()
        .lock,
    flags: _$values[r'flags']
        .decodeSimpleNullableStringList(
          context: r'Playlist.flags',
          isHeader: isHeader,
        )
        ?.map((e) => e.decodeSimpleBool(context: r'Playlist.flags'))
        .toList()
        .lock,
    releaseDates: _$values[r'releaseDates']
        .decodeSimpleNullableStringList(
          context: r'Playlist.releaseDates',
          isHeader: isHeader,
        )
        ?.map((e) => e.decodeSimpleDate(context: r'Playlist.releaseDates'))
        .toList()
        .lock,
    moods: _$values[r'moods']
        .decodeSimpleNullableStringList(
          context: r'Playlist.moods',
          isHeader: isHeader,
        )
        ?.map((e) => Mood.fromSimple(e, explode: explode))
        .toList()
        .lock,
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });

      test('fromForm wraps optional lists of every item type in IList', () {
        final generatedClass = generator.generateClass(model);
        final code = _formatClass(generatedClass);
        const expectedBody = r'''
factory Playlist.fromForm(String? value, {required bool explode}) {
  final _$values = value.decodeObject(
    explode: explode,
    explodeSeparator: '&',
    expectedKeys: {
      r'tags',
      r'trackIds',
      r'ratings',
      r'flags',
      r'releaseDates',
      r'moods',
    },
    listKeys: {
      r'tags',
      r'trackIds',
      r'ratings',
      r'flags',
      r'releaseDates',
      r'moods',
    },
    context: r'Playlist',
  );
  return Playlist(
    tags: switch (_$values[r'tags'].decodeFormNullableStringList(
      context: r'Playlist.tags',
    )) {
      null => null,
      final list => IList(list),
    },
    trackIds: switch (_$values[r'trackIds']
        .decodeSimpleNullableStringList(context: r'Playlist.trackIds')
        ?.map((e) => e.decodeFormInt(context: r'Playlist.trackIds'))
        .toList()) {
      null => null,
      final list => IList(list),
    },
    ratings: switch (_$values[r'ratings']
        .decodeSimpleNullableStringList(context: r'Playlist.ratings')
        ?.map((e) => e.decodeFormDouble(context: r'Playlist.ratings'))
        .toList()) {
      null => null,
      final list => IList(list),
    },
    flags: switch (_$values[r'flags']
        .decodeSimpleNullableStringList(context: r'Playlist.flags')
        ?.map((e) => e.decodeFormBool(context: r'Playlist.flags'))
        .toList()) {
      null => null,
      final list => IList(list),
    },
    releaseDates: switch (_$values[r'releaseDates']
        .decodeSimpleNullableStringList(context: r'Playlist.releaseDates')
        ?.map((e) => e.decodeFormDate(context: r'Playlist.releaseDates'))
        .toList()) {
      null => null,
      final list => IList(list),
    },
    moods: switch (_$values[r'moods']
        .decodeSimpleNullableStringList(context: r'Playlist.moods')
        ?.map((e) => Mood.fromForm(e, explode: explode))
        .toList()) {
      null => null,
      final list => IList(list),
    },
  );
}
''';
        expect(
          collapseWhitespace(code),
          contains(collapseWhitespace(expectedBody)),
        );
      });
    });
  });
}
