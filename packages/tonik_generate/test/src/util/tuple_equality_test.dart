import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';
import 'package:tonik_generate/src/model/all_of_generator.dart';
import 'package:tonik_generate/src/model/any_of_generator.dart';
import 'package:tonik_generate/src/model/class_generator.dart';
import 'package:tonik_generate/src/model/one_of_generator.dart';
import 'package:tonik_generate/src/naming/name_generator.dart';
import 'package:tonik_generate/src/naming/name_manager.dart';
import 'package:tonik_generate/src/request/request_body_generator.dart';
import 'package:tonik_generate/src/response/response_generator.dart';
import 'package:tonik_generate/src/response_wrapper/response_wrapper_generator.dart';

import 'tuple_test_fixtures.dart';

void main() {
  late StableModelSorter stableModelSorter;
  late NameManager nameManager;
  late Context context;
  final format = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  ).format;

  setUp(() {
    stableModelSorter = StableModelSorter();
    nameManager = NameManager(
      generator: NameGenerator(),
      stableModelSorter: stableModelSorter,
    );
    context = Context.initial();
  });

  ListModel listOf(Model content) => ListModel(
    content: content,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isContentNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  TupleModel rowWithRest() => tupleFixture(context, [
    StringModel(context: context),
  ], rest: IntegerModel(context: context));

  Property property(String name, Model model) => Property(
    name: name,
    model: model,
    isRequired: true,
    isNullable: false,
    isDeprecated: false,
    examples: const [],
    defaultValue: null,
    isReadOnly: false,
    isWriteOnly: false,
    nameOverride: null,
    description: null,
  );

  Class classWith(
    List<Property> properties, {
    bool useImmutableCollections = false,
    AdditionalPropertiesPolicy? additionalPropertiesPolicy,
    List<PatternProperty> patternProperties = const [],
  }) =>
      ClassGenerator(
        nameManager: nameManager,
        package: 'example',
        useImmutableCollections: useImmutableCollections,
      ).generateClass(
        ClassModel(
          name: 'Holder',
          properties: properties,
          context: context,
          isDeprecated: false,
          examples: const [],
          nameOverride: null,
          description: null,
          unionKeys: const {},
          patternProperties: patternProperties,
          additionalPropertiesPolicy: additionalPropertiesPolicy,
          isNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
        ),
      );

  /// A class that keeps only the equality members of [generated].
  String equalityMembers(Class generated) => collapseWhitespace(
    format(
      Library(
        (b) => b.body.add(
          Class(
            (b) => b
              ..name = generated.name
              ..methods.addAll(
                generated.methods.where(
                  (m) => m.name == 'operator ==' || m.name == 'hashCode',
                ),
              ),
          ),
        ),
      ).accept(DartEmitter(useNullSafetySyntax: true)).toString(),
    ),
  );

  test('a tuple of single values compares with ==', () {
    final generated = classWith([
      property(
        'pair',
        tupleFixture(context, [
          IntegerModel(context: context),
          StringModel(context: context),
        ]),
      ),
    ]);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format('''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              return other is Holder && other.pair == this.pair;
            }

            @override
            int get hashCode => this.pair.hashCode;
          }
        '''),
      ),
    );
  });

  test('a tuple with rest items compares them by value', () {
    final generated = classWith([property('row', rowWithRest())]);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is Holder && _$deepEquals.equals(other.row, this.row);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.row);
            }
          }
        '''),
      ),
    );
  });

  test('a nested tuple compares a list inside the inner tuple by value', () {
    final inner = tupleFixture(context, [
      listOf(StringModel(context: context)),
    ]);
    final generated = classWith([
      property('id', IntegerModel(context: context)),
      property(
        'outer',
        tupleFixture(context, [IntegerModel(context: context), inner]),
      ),
    ]);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, final e1) => [e0, e1],
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return other is Holder &&
                  other.id == this.id &&
                  _$deepEquals.equals(other.outer, this.outer);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, final e1) => [e0, e1],
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return Object.hashAll([this.id, deepEquals.hash(this.outer)]);
            }
          }
        '''),
      ),
    );
  });

  test('a recursive tuple compares every level by value', () {
    final tree = tupleFixture(context, [StringModel(context: context)]);
    tree.elements.add(
      TupleElement(model: listOf(tree), isNullable: false, isRequired: false),
    );
    final generated = classWith([property('tree', tree)]);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, final e1) => [e0, e1],
                    _ => null,
                  },
                ),
              );
              return other is Holder && _$deepEquals.equals(other.tree, this.tree);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, final e1) => [e0, e1],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.tree);
            }
          }
        '''),
      ),
    );
  });

  test('a list of tuples that contain a list compares by value', () {
    final generated = classWith([
      property(
        'rows',
        listOf(tupleFixture(context, [listOf(IntegerModel(context: context))])),
      ),
    ]);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return other is Holder && _$deepEquals.equals(other.rows, this.rows);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.rows);
            }
          }
        '''),
      ),
    );
  });

  test('additional properties that are tuples with a list compare by '
      'value', () {
    final generated = classWith(
      const [],
      additionalPropertiesPolicy: AllowedAdditionalProperties(
        valueModel: tupleFixture(context, [
          listOf(IntegerModel(context: context)),
        ]),
        origin: AdditionalPropertiesOrigin.explicit,
      ),
    );

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return other is Holder &&
                  _$deepEquals.equals(
                    other.additionalProperties,
                    this.additionalProperties,
                  );
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.additionalProperties);
            }
          }
        '''),
      ),
    );
  });

  test('pattern properties that are tuples with a list compare by value', () {
    final generated = classWith(
      const [],
      patternProperties: [
        PatternProperty(
          pattern: '^x-',
          isUnicode: true,
          model: tupleFixture(context, [
            listOf(IntegerModel(context: context)),
          ]),
          isValueNullable: false,
          isReadOnly: false,
          isWriteOnly: false,
          nameOverride: 'tagged',
        ),
      ],
    );

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return other is Holder &&
                  _$deepEquals.equals(
                    other.tagged,
                    this.tagged,
                  );
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.tagged);
            }
          }
        '''),
      ),
    );
  });

  test('an untyped position compares by value with immutable '
      'collections', () {
    final generated = classWith([
      property('pair', tupleFixture(context, [AnyModel(context: context)])),
    ], useImmutableCollections: true);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return other is Holder && _$deepEquals.equals(other.pair, this.pair);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0,) => [e0],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.pair);
            }
          }
        '''),
      ),
    );
  });

  test('a tuple with immutable rest items compares with ==', () {
    final generated = classWith([
      property('row', rowWithRest()),
    ], useImmutableCollections: true);

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format('''
          class Holder {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              return other is Holder && other.row == this.row;
            }

            @override
            int get hashCode => this.row.hashCode;
          }
        '''),
      ),
    );
  });

  test('a oneOf variant compares rest items by value', () {
    final generated =
        OneOfGenerator(
              nameManager: nameManager,
              package: 'example',
              stableModelSorter: stableModelSorter,
            )
            .generateClasses(
              OneOfModel(
                name: 'Shape',
                models: [
                  (discriminatorValue: null, model: rowWithRest()),
                  (
                    discriminatorValue: null,
                    model: StringModel(context: context),
                  ),
                ],
                discriminator: null,
                defaultValue: null,
                context: context,
                isDeprecated: false,
                examples: const [],
                nameOverride: null,
                description: null,
                isNullable: false,
                isReadOnly: false,
                isWriteOnly: false,
              ),
            )
            .singleWhere((c) => c.name == 'ShapePair');

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class ShapePair {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is ShapePair && _$deepEquals.equals(other.value, this.value);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.value);
            }
          }
        '''),
      ),
    );
  });

  test('an anyOf member compares rest items by value', () {
    final generated =
        AnyOfGenerator(
          nameManager: nameManager,
          package: 'example',
          stableModelSorter: stableModelSorter,
        ).generateClass(
          AnyOfModel(
            name: 'Shape',
            models: [
              (discriminatorValue: null, model: rowWithRest()),
              (discriminatorValue: null, model: StringModel(context: context)),
            ],
            discriminator: null,
            defaultValue: null,
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        );

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Shape {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is Shape && _$deepEquals.equals(other.pair, this.pair) && other.string == this.string;
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return Object.hashAll([deepEquals.hash(this.pair), this.string]);
            }
          }
        '''),
      ),
    );
  });

  test('an allOf member compares rest items by value', () {
    final generated =
        AllOfGenerator(
          nameManager: nameManager,
          package: 'example',
          stableModelSorter: stableModelSorter,
        ).generateClass(
          AllOfModel(
            name: 'Shape',
            models: [
              rowWithRest(),
              StringModel(context: context),
            ],
            additionalPropertiesPolicy: null,
            defaultValue: null,
            context: context,
            isDeprecated: false,
            examples: const [],
            nameOverride: null,
            description: null,
            isNullable: false,
            isReadOnly: false,
            isWriteOnly: false,
          ),
        );

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Shape {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is Shape && _$deepEquals.equals(other.pair, this.pair) && other.string == this.string;
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return Object.hashAll([deepEquals.hash(this.pair), this.string]);
            }
          }
        '''),
      ),
    );
  });

  test('a request body variant compares rest items by value', () {
    final generated =
        RequestBodyGenerator(
          nameManager: nameManager,
          package: 'example',
        ).generateClasses(
          RequestBodyObject(
            name: 'Body',
            context: context,
            description: null,
            isRequired: true,
            content: {
              ModelRequestContent(
                model: rowWithRest(),
                contentType: ContentType.json,
                rawContentType: 'application/json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
              ModelRequestContent(
                model: StringModel(context: context),
                contentType: ContentType.json,
                rawContentType: 'application/problem+json',
                examples: const [],
                wireContentType: null,
                textEncoding: TextEncoding.utf8,
                formEncoding: null,
              ),
            },
          ),
          'Body',
        )[1];

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class BodyJson {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is BodyJson && _$deepEquals.equals(other.value, this.value);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.value);
            }
          }
        '''),
      ),
    );
  });

  test('a response with headers compares rest items of its body by value', () {
    final generated =
        ResponseGenerator(
          nameManager: nameManager,
          package: 'example',
        ).generateResponseClass(
          ResponseObject(
            name: 'Rows',
            context: context,
            headers: {
              'X-Total': ResponseHeaderObject(
                name: 'X-Total',
                context: context,
                description: null,
                model: IntegerModel(context: context),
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
                model: rowWithRest(),
                rawContentType: 'application/json',
                contentType: ContentType.json,
                examples: const [],
                delivery: ResponseDelivery.complete,
              ),
            },
          ),
        );

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class Rows {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is Rows && other.xTotal == this.xTotal && _$deepEquals.equals(other.body, this.body);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return Object.hashAll([this.xTotal, deepEquals.hash(this.body)]);
            }
          }
        '''),
      ),
    );
  });

  test('a response wrapper compares rest items of its body by value', () {
    final generated =
        ResponseWrapperGenerator(
          nameManager: nameManager,
          package: 'example',
        ).generateClasses(
          Operation(
            operationId: 'getRow',
            context: context,
            tags: const {},
            isDeprecated: false,
            path: '/row',
            method: HttpMethod.get,
            headers: const {},
            queryParameters: const {},
            pathParameters: const {},
            cookieParameters: const {},
            securitySchemes: const {},
            servers: const [],
            responses: {
              const ExplicitResponseStatus(statusCode: 200): ResponseObject(
                name: 'Row',
                context: context,
                headers: const {},
                bodies: {
                  ResponseBody(
                    model: rowWithRest(),
                    rawContentType: 'application/json',
                    contentType: ContentType.json,
                    examples: const [],
                    delivery: ResponseDelivery.complete,
                  ),
                },
              ),
              const ExplicitResponseStatus(statusCode: 404): ResponseObject(
                name: 'Missing',
                context: context,
                headers: const {},
                bodies: const {},
              ),
            },
            nameOverride: null,
            summary: null,
            description: null,
            requestBody: null,
          ),
        )[1];

    expect(
      equalityMembers(generated),
      collapseWhitespace(
        format(r'''
          class GetRowResponse200 {
            @override
            bool operator ==(Object other) {
              if (identical(this, other)) return true;
              final _$deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return other is GetRowResponse200 && _$deepEquals.equals(other.body, this.body);
            }

            @override
            int get hashCode {
              final deepEquals = DeepCollectionEquality(
                TupleEquality(
                  (value) => switch (value) {
                    (final e0, rest: final rest) => [e0, rest],
                    _ => null,
                  },
                ),
              );
              return deepEquals.hash(this.body);
            }
          }
        '''),
      ),
    );
  });
}
