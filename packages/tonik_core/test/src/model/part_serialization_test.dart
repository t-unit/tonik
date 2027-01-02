import 'package:test/test.dart';
import 'package:tonik_core/tonik_core.dart';

void main() {
  final context = Context.initial();
  final string = StringModel(context: context);
  final integer = IntegerModel(context: context);
  final binary = BinaryModel(context: context);
  final base64 = Base64Model(context: context);
  final untyped = AnyModel(context: context);
  final never = NeverModel(context: context, isNullable: false);

  Property field(String name, Model model) => Property(
    name: name,
    nameOverride: null,
    description: null,
    model: model,
    isRequired: true,
    isNullable: false,
    isDeprecated: false,
    isReadOnly: false,
    isWriteOnly: false,
    examples: const [],
    defaultValue: null,
  );

  ClassModel object(String name, List<Property> properties) => ClassModel(
    name: name,
    properties: properties,
    context: context.push(name),
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    patternProperties: const [],
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  final address = object('Address', [field('city', string)]);

  AllOfModel allOf(String name, List<Model> models) => AllOfModel(
    name: name,
    models: models,
    context: context,
    description: null,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    additionalPropertiesPolicy: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
    defaultValue: null,
  );

  OneOfModel oneOf(List<Model> models) => OneOfModel(
    name: 'Choice',
    models: [
      for (final model in models) (discriminatorValue: null, model: model),
    ],
    context: context,
    description: null,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    discriminator: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
    defaultValue: null,
  );

  ListModel list(Model content) => ListModel(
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

  MapModel map(Model value) => MapModel(
    valueModel: value,
    context: context,
    examples: const [],
    name: null,
    nameOverride: null,
    isNullable: false,
    isValueNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  TupleModel tuple(List<Model> positions, {Model? rest}) => TupleModel(
    name: null,
    elements: [
      for (final model in positions)
        TupleElement(model: model, isNullable: false, isRequired: true),
    ],
    rest: rest,
    isRestNullable: false,
    rejectsExtraItems: false,
    context: context,
    examples: const [],
    nameOverride: null,
    isNullable: false,
    isReadOnly: false,
    isWriteOnly: false,
  );

  EnumModel<String> stringEnum() => EnumModel<String>(
    name: 'Status',
    values: {const EnumEntry(value: 'active', nameOverride: null)},
    isNullable: false,
    context: context,
    isDeprecated: false,
    examples: const [],
    nameOverride: null,
    description: null,
    defaultValue: null,
    fallbackValue: null,
    isReadOnly: false,
    isWriteOnly: false,
  );

  AliasModel cyclicAlias() {
    final alias = AliasModel(
      name: 'Cyclic',
      model: string,
      context: context,
      examples: const [],
      defaultValue: null,
      nameOverride: null,
      description: null,
      isDeprecated: false,
      isNullable: false,
      isReadOnly: false,
      isWriteOnly: false,
    );
    return alias..model = alias;
  }

  PartEncoding content(ContentType contentType, String rawContentType) =>
      PartEncoding(
        contentType: contentType,
        rawContentType: rawContentType,
        wireContentType: rawContentType,
        textEncoding: TextEncoding.utf8,
        headers: null,
        style: null,
        explode: null,
        allowReserved: null,
      );

  PartEncoding styled(EncodingStyle style, {required bool explode}) =>
      PartEncoding(
        contentType: null,
        rawContentType: null,
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
        headers: null,
        style: style,
        explode: explode,
        allowReserved: false,
      );

  final json = content(ContentType.json, 'application/json');
  final text = content(ContentType.text, 'text/plain');
  final bytes = content(ContentType.bytes, 'application/octet-stream');
  final form = content(ContentType.form, 'application/x-www-form-urlencoded');
  final explodedForm = styled(EncodingStyle.form, explode: true);
  final joinedForm = styled(EncodingStyle.form, explode: false);
  final explodedPipes = styled(EncodingStyle.pipeDelimited, explode: true);
  final joinedPipes = styled(EncodingStyle.pipeDelimited, explode: false);
  final explodedSpaces = styled(EncodingStyle.spaceDelimited, explode: true);
  final joinedSpaces = styled(EncodingStyle.spaceDelimited, explode: false);
  final deepObject = styled(EncodingStyle.deepObject, explode: true);

  NamedMultipartLayout layout(Model body, {PartEncoding? encoding}) =>
      MultipartRequestContent(
        model: body,
        encoding: {'value': ?encoding},
        rawContentType: 'multipart/form-data',
        examples: const [],
        wireContentType: null,
        textEncoding: TextEncoding.utf8,
      ).layout;

  PartSerialization property(Model model, {PartEncoding? encoding}) => layout(
    object('Upload', [field('value', model)]),
    encoding: encoding,
  ).fields.single.serialization;

  NamedMultipartPart shared(Model model, {PartEncoding? encoding}) => layout(
    allOf('Upload', [
      object('Left', [field('value', model)]),
      object('Right', [field('value', model)]),
    ]),
    encoding: encoding,
  ).fields.single;

  PartSerialization mapValue(Model model) =>
      layout(map(model)).dynamicFields.single.serialization;

  group('scalars', () {
    test('a string is text', () {
      expect(property(string), const TextPart(contentType: 'text/plain'));
    });

    test('a string enum is text', () {
      expect(property(stringEnum()), const TextPart(contentType: 'text/plain'));
    });

    test('a text content type keeps its charset', () {
      expect(
        property(
          string,
          encoding: content(ContentType.text, 'text/plain; charset=latin1'),
        ),
        const TextPart(contentType: 'text/plain; charset=latin1'),
      );
    });

    test('a string with a JSON content type is JSON', () {
      expect(
        property(string, encoding: json),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('a string enum with a JSON content type is JSON', () {
      expect(
        property(stringEnum(), encoding: json),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('a date-time with a JSON content type is JSON', () {
      expect(
        property(DateTimeModel(context: context), encoding: json),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('a custom JSON content type is kept', () {
      expect(
        property(
          integer,
          encoding: content(ContentType.json, 'application/vnd.api+json'),
        ),
        const JsonPart(contentType: 'application/vnd.api+json'),
      );
    });

    test('an integer with a binary content type is text', () {
      expect(
        property(integer, encoding: bytes),
        const TextPart(contentType: 'application/octet-stream'),
      );
    });

    test('an integer with a form content type is text', () {
      expect(
        property(integer, encoding: form),
        const TextPart(contentType: 'application/x-www-form-urlencoded'),
      );
    });

    test('a form style does not change an integer', () {
      expect(
        property(integer, encoding: joinedForm),
        const TextPart(contentType: 'text/plain'),
      );
    });

    test('a deepObject style does not change a string', () {
      expect(
        property(string, encoding: deepObject),
        const TextPart(contentType: 'text/plain'),
      );
    });

    test('a value of a type that permits nothing is unsupported', () {
      expect(
        property(never),
        const UnsupportedPart(
          reason:
              "Cannot encode NeverModel property 'value' - this type does not "
              'permit any value.',
        ),
      );
    });

    test('a cyclic alias is unsupported', () {
      expect(
        property(cyclicAlias()),
        const UnsupportedPart(
          reason: "Cannot encode cyclic AliasModel property 'value'.",
        ),
      );
    });
  });

  group('untyped values', () {
    test('are JSON by default', () {
      expect(
        property(untyped),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('are text with a text content type', () {
      expect(
        property(untyped, encoding: text),
        const TextPart(contentType: 'text/plain'),
      );
    });

    test('are JSON with a form style', () {
      expect(
        property(untyped, encoding: explodedForm),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('are JSON with a deepObject style', () {
      expect(
        property(untyped, encoding: deepObject),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('are JSON with a binary content type', () {
      expect(
        property(untyped, encoding: bytes),
        const JsonPart(contentType: 'application/octet-stream'),
      );
    });
  });

  group('files', () {
    test('a binary file has a default content type', () {
      expect(
        property(binary),
        const FilePart(contentType: 'application/octet-stream'),
      );
    });

    test('a base64 file has a default content type', () {
      expect(
        property(base64),
        const FilePart(contentType: 'application/octet-stream'),
      );
    });

    test('text in an unknown content encoding is a file', () {
      expect(
        property(EncodedTextModel(context: context)),
        const FilePart(contentType: 'application/octet-stream'),
      );
    });

    test('a declared content type is kept', () {
      expect(
        property(binary, encoding: content(ContentType.bytes, 'image/png')),
        const FilePart(contentType: 'image/png'),
      );
    });

    test('a JSON content type does not change a file', () {
      expect(
        property(binary, encoding: json),
        const FilePart(contentType: 'application/json'),
      );
    });

    test('a form style does not change a file', () {
      expect(
        property(binary, encoding: joinedForm),
        const FilePart(contentType: 'application/octet-stream'),
      );
    });

    test('a deepObject style does not change a file', () {
      expect(
        property(base64, encoding: deepObject),
        const FilePart(contentType: 'application/octet-stream'),
      );
    });
  });

  group('objects', () {
    test('are JSON by default', () {
      expect(
        property(address),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('are JSON with a text content type', () {
      expect(
        property(address, encoding: text),
        const JsonPart(contentType: 'text/plain'),
      );
    });

    test('are form-encoded with a form content type', () {
      expect(
        property(address, encoding: form),
        const UrlEncodedPart(contentType: 'application/x-www-form-urlencoded'),
      );
    });

    test('use the exploded form style', () {
      expect(
        property(address, encoding: explodedForm),
        const StyledPart(explode: true, delimiter: ','),
      );
    });

    test('use the non-exploded form style', () {
      expect(
        property(address, encoding: joinedForm),
        const StyledPart(explode: false, delimiter: ','),
      );
    });

    test('use the non-exploded pipeDelimited style', () {
      expect(
        property(address, encoding: joinedPipes),
        const StyledPart(explode: false, delimiter: '|'),
      );
    });

    test('use the non-exploded spaceDelimited style', () {
      expect(
        property(address, encoding: joinedSpaces),
        const StyledPart(explode: false, delimiter: ' '),
      );
    });

    test('do not support the exploded pipeDelimited style', () {
      expect(
        property(address, encoding: explodedPipes),
        const UnsupportedPart(
          reason:
              'pipeDelimited encoding of objects with explode: true is not '
              'defined by the specification (property: value).',
        ),
      );
    });

    test('do not support the exploded spaceDelimited style', () {
      expect(
        property(address, encoding: explodedSpaces),
        const UnsupportedPart(
          reason:
              'spaceDelimited encoding of objects with explode: true is not '
              'defined by the specification (property: value).',
        ),
      );
    });

    test('use the deepObject style', () {
      expect(property(address, encoding: deepObject), const DeepObjectPart());
    });
  });

  group('allOf objects', () {
    final model = allOf('Place', [address, object('Zip', const [])]);

    test('are JSON with a text content type', () {
      expect(
        property(model, encoding: text),
        const JsonPart(contentType: 'text/plain'),
      );
    });

    test('use the exploded form style', () {
      expect(
        property(model, encoding: explodedForm),
        const StyledPart(explode: true, delimiter: ','),
      );
    });

    test('do not support the exploded pipeDelimited style', () {
      expect(
        property(model, encoding: explodedPipes),
        const UnsupportedPart(
          reason:
              'pipeDelimited encoding of objects with explode: true is not '
              'defined by the specification (property: value).',
        ),
      );
    });
  });

  group('maps', () {
    test('are JSON by default', () {
      expect(
        property(map(string)),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('are JSON with a text content type', () {
      expect(
        property(map(string), encoding: text),
        const JsonPart(contentType: 'text/plain'),
      );
    });

    test('are form-encoded with a form content type', () {
      expect(
        property(map(string), encoding: form),
        const UrlEncodedPart(contentType: 'application/x-www-form-urlencoded'),
      );
    });

    test('use the non-exploded pipeDelimited style', () {
      expect(
        property(map(string), encoding: joinedPipes),
        const StyledPart(explode: false, delimiter: '|'),
      );
    });

    test('do not support the exploded pipeDelimited style', () {
      expect(
        property(map(string), encoding: explodedPipes),
        const UnsupportedPart(
          reason:
              'pipeDelimited encoding of objects with explode: true is not '
              'defined by the specification (property: value).',
        ),
      );
    });

    test('of objects leave the exploded pipeDelimited error to their '
        'values', () {
      expect(
        property(map(address), encoding: explodedPipes),
        const StyledPart(explode: true, delimiter: '|'),
      );
    });

    test('use the deepObject style', () {
      expect(
        property(map(string), encoding: deepObject),
        const DeepObjectPart(),
      );
    });
  });

  group('oneOf values', () {
    final model = oneOf([string, address]);

    test('are JSON by default', () {
      expect(property(model), const JsonPart(contentType: 'application/json'));
    });

    test('are text with a text content type', () {
      expect(
        property(model, encoding: text),
        const TextPart(contentType: 'text/plain'),
      );
    });

    test('are form-encoded with a form content type', () {
      expect(
        property(model, encoding: form),
        const UrlEncodedPart(contentType: 'application/x-www-form-urlencoded'),
      );
    });

    test('are JSON with a binary content type', () {
      expect(
        property(model, encoding: bytes),
        const JsonPart(contentType: 'application/octet-stream'),
      );
    });

    test('use the non-exploded form style', () {
      expect(
        property(model, encoding: joinedForm),
        const StyledPart(explode: false, delimiter: ','),
      );
    });

    test('use the exploded pipeDelimited style', () {
      expect(
        property(model, encoding: explodedPipes),
        const StyledPart(explode: true, delimiter: '|'),
      );
    });

    test('use the deepObject style', () {
      expect(property(model, encoding: deepObject), const DeepObjectPart());
    });
  });

  group('allOf strings', () {
    final model = allOf('Code', [string, string]);

    test('are JSON by default', () {
      expect(property(model), const JsonPart(contentType: 'application/json'));
    });

    test('are text with a text content type', () {
      expect(
        property(model, encoding: text),
        const TextPart(contentType: 'text/plain'),
      );
    });

    test('use the exploded form style', () {
      expect(
        property(model, encoding: explodedForm),
        const StyledPart(explode: true, delimiter: ','),
      );
    });
  });

  group('arrays', () {
    test('of strings have one text part per item', () {
      expect(
        property(list(string)),
        const RepeatedPart(item: TextPart(contentType: 'text/plain')),
      );
    });

    test('of strings have one JSON part per item with a JSON content type', () {
      expect(
        property(list(string), encoding: json),
        const RepeatedPart(item: JsonPart(contentType: 'application/json')),
      );
    });

    test('of strings have one JSON part per item with a binary content '
        'type', () {
      expect(
        property(list(string), encoding: bytes),
        const RepeatedPart(
          item: JsonPart(contentType: 'application/octet-stream'),
        ),
      );
    });

    test('of strings have no item content type with an exploded style', () {
      expect(
        property(list(string), encoding: explodedForm),
        const RepeatedPart(item: TextPart(contentType: null)),
      );
    });

    test('of integers are joined with commas', () {
      expect(
        property(list(integer), encoding: joinedForm),
        const JoinedPart(delimiter: ','),
      );
    });

    test('of integers are joined with pipes', () {
      expect(
        property(list(integer), encoding: joinedPipes),
        const JoinedPart(delimiter: '|'),
      );
    });

    test('of integers are joined with spaces', () {
      expect(
        property(list(integer), encoding: joinedSpaces),
        const JoinedPart(delimiter: ' '),
      );
    });

    test('of files have one file part per item', () {
      expect(
        property(list(binary)),
        const RepeatedPart(
          item: FilePart(contentType: 'application/octet-stream'),
        ),
      );
    });

    test('of files are not joined', () {
      expect(
        property(list(base64), encoding: joinedForm),
        const RepeatedPart(
          item: FilePart(contentType: 'application/octet-stream'),
        ),
      );
    });

    test('of objects have one JSON part per item', () {
      expect(
        property(list(address)),
        const RepeatedPart(item: JsonPart(contentType: 'application/json')),
      );
    });

    test('of objects are JSON with a text content type', () {
      expect(
        property(list(address), encoding: text),
        const RepeatedPart(item: JsonPart(contentType: 'text/plain')),
      );
    });

    test('of objects are not joined', () {
      expect(
        property(list(address), encoding: joinedForm),
        const RepeatedPart(item: JsonPart(contentType: 'application/json')),
      );
    });

    test('of maps are not joined', () {
      expect(
        property(list(map(string)), encoding: joinedPipes),
        const RepeatedPart(item: JsonPart(contentType: 'application/json')),
      );
    });

    test('of untyped values have one JSON part per item', () {
      expect(
        property(list(untyped)),
        const RepeatedPart(item: JsonPart(contentType: 'application/json')),
      );
    });

    test('of untyped values are text with a text content type', () {
      expect(
        property(list(untyped), encoding: text),
        const RepeatedPart(item: TextPart(contentType: 'text/plain')),
      );
    });

    test('of untyped values are text with an exploded form style', () {
      expect(
        property(list(untyped), encoding: explodedForm),
        const RepeatedPart(item: TextPart(contentType: null)),
      );
    });

    test('of untyped values are joined', () {
      expect(
        property(list(untyped), encoding: joinedForm),
        const JoinedPart(delimiter: ','),
      );
    });

    test('of oneOf values are text with a text content type', () {
      expect(
        property(list(oneOf([string, address])), encoding: text),
        const RepeatedPart(item: TextPart(contentType: 'text/plain')),
      );
    });

    test('of oneOf values are joined', () {
      expect(
        property(list(oneOf([string, address])), encoding: joinedForm),
        const JoinedPart(delimiter: ','),
      );
    });

    test('use the deepObject style', () {
      expect(
        property(list(string), encoding: deepObject),
        const DeepObjectPart(),
      );
    });

    test('of arrays use the deepObject style', () {
      expect(
        property(list(list(string)), encoding: deepObject),
        const DeepObjectPart(),
      );
    });

    test('of arrays are unsupported', () {
      expect(
        property(list(list(string))),
        const UnsupportedPart(
          reason:
              'Arrays of arrays are not supported for multipart encoding '
              '(property: value).',
        ),
      );
    });

    test('of tuples are unsupported', () {
      expect(
        property(list(tuple([string]))),
        const UnsupportedPart(
          reason:
              'Arrays of tuples are not supported for multipart encoding '
              '(property: value).',
        ),
      );
    });

    test('of cyclic aliases are unsupported', () {
      expect(
        property(list(cyclicAlias())),
        const UnsupportedPart(
          reason:
              'Cannot encode cyclic AliasModel list items for multipart '
              "property 'value'.",
        ),
      );
    });

    test('do not support a form content type', () {
      expect(
        property(list(address), encoding: form),
        const UnsupportedPart(
          reason:
              'Unsupported contentType "application/x-www-form-urlencoded" for '
              'array multipart property "value". Only application/json is '
              'supported for content-based array serialization.',
        ),
      );
    });
  });

  group('tuples', () {
    test('have a default content type per position', () {
      expect(
        property(tuple([string, binary, address])),
        const TuplePart(
          elements: [
            TextPart(contentType: 'text/plain'),
            FilePart(contentType: 'application/octet-stream'),
            JsonPart(contentType: 'application/json'),
          ],
          rest: null,
        ),
      );
    });

    test('have a default content type for rest items', () {
      expect(
        property(tuple([string], rest: address)),
        const TuplePart(
          elements: [TextPart(contentType: 'text/plain')],
          rest: JsonPart(contentType: 'application/json'),
        ),
      );
    });

    test('are JSON in every position with a JSON content type', () {
      expect(
        property(tuple([string, integer], rest: integer), encoding: json),
        const TuplePart(
          elements: [
            JsonPart(contentType: 'application/json'),
            JsonPart(contentType: 'application/json'),
          ],
          rest: JsonPart(contentType: 'application/json'),
        ),
      );
    });

    test('are text except for objects with a text content type', () {
      expect(
        property(
          tuple([
            string,
            untyped,
            oneOf([string, address]),
            address,
          ]),
          encoding: text,
        ),
        const TuplePart(
          elements: [
            TextPart(contentType: 'text/plain'),
            TextPart(contentType: 'text/plain'),
            TextPart(contentType: 'text/plain'),
            JsonPart(contentType: 'text/plain'),
          ],
          rest: null,
        ),
      );
    });

    test('are JSON except for files with a binary content type', () {
      expect(
        property(tuple([string, binary]), encoding: bytes),
        const TuplePart(
          elements: [
            JsonPart(contentType: 'application/octet-stream'),
            FilePart(contentType: 'application/octet-stream'),
          ],
          rest: null,
        ),
      );
    });

    test('have one JSON part for a nested array', () {
      expect(
        property(tuple([list(string)])),
        const TuplePart(
          elements: [JsonPart(contentType: 'application/json')],
          rest: null,
        ),
      );
    });

    test('of scalars have one text part per item with an exploded style', () {
      expect(
        property(tuple([string, base64, untyped]), encoding: explodedForm),
        const RepeatedPart(item: TextPart(contentType: null)),
      );
    });

    test('of scalars are joined with commas', () {
      expect(
        property(tuple([string], rest: integer), encoding: joinedForm),
        const JoinedPart(delimiter: ','),
      );
    });

    test('of scalars are joined with pipes', () {
      expect(
        property(tuple([string, integer]), encoding: joinedPipes),
        const JoinedPart(delimiter: '|'),
      );
    });

    test('with an object keep one decision per position with an exploded '
        'style', () {
      expect(
        property(
          tuple([string, untyped, binary, address]),
          encoding: explodedForm,
        ),
        const TuplePart(
          elements: [
            TextPart(contentType: null),
            JsonPart(contentType: 'application/json'),
            FilePart(contentType: 'application/octet-stream'),
            JsonPart(contentType: 'application/json'),
          ],
          rest: null,
        ),
      );
    });

    test('with an object cannot be joined', () {
      expect(
        property(tuple([string, address]), encoding: joinedForm),
        const UnsupportedPart(
          reason:
              'Tuples with complex positions cannot be encoded as text in '
              'multipart property "value".',
        ),
      );
    });

    test('use the deepObject style', () {
      expect(
        property(tuple([string]), encoding: deepObject),
        const DeepObjectPart(),
      );
    });

    test('do not support a form content type', () {
      expect(
        property(tuple([string]), encoding: form),
        const UnsupportedPart(
          reason:
              'Unsupported contentType "application/x-www-form-urlencoded" for '
              'tuple multipart property "value".',
        ),
      );
    });

    test('with a rest item that permits no value are unsupported', () {
      expect(
        property(tuple([string], rest: never)),
        const UnsupportedPart(
          reason:
              "Cannot encode NeverModel property 'value' - this type does not "
              'permit any value.',
        ),
      );
    });
  });

  group('properties that two allOf members share', () {
    test('merge the properties of a styled object', () {
      final part = shared(address, encoding: explodedForm);

      expect(
        part.serialization,
        const StyledPart(explode: true, delimiter: ','),
      );
      expect(part.mergePolicy, MultipartMergePolicy.objectProperties);
    });

    test('merge the properties of a form-encoded object', () {
      final part = shared(address, encoding: form);

      expect(
        part.serialization,
        const UrlEncodedPart(contentType: 'application/x-www-form-urlencoded'),
      );
      expect(part.mergePolicy, MultipartMergePolicy.objectProperties);
    });

    test('merge the properties of an object with an unsupported style', () {
      final part = shared(address, encoding: explodedPipes);

      expect(part.serialization, isA<UnsupportedPart>());
      expect(part.mergePolicy, MultipartMergePolicy.objectProperties);
    });

    test('merge the JSON of a text/plain object', () {
      final part = shared(address, encoding: text);

      expect(part.serialization, const JsonPart(contentType: 'text/plain'));
      expect(part.mergePolicy, MultipartMergePolicy.objects);
    });

    test('merge the JSON of a deepObject object', () {
      final part = shared(address, encoding: deepObject);

      expect(part.serialization, const DeepObjectPart());
      expect(part.mergePolicy, MultipartMergePolicy.objects);
    });

    test('merge the JSON of an allOf string that is sent as text', () {
      final part = shared(allOf('Code', [string, string]), encoding: text);

      expect(part.serialization, const TextPart(contentType: 'text/plain'));
      expect(part.mergePolicy, MultipartMergePolicy.dynamicValues);
    });
  });

  group('map values', () {
    test('of strings are text', () {
      expect(mapValue(string), const TextPart(contentType: 'text/plain'));
    });

    test('of objects are JSON', () {
      expect(
        mapValue(address),
        const JsonPart(contentType: 'application/json'),
      );
    });

    test('of files have one file part per item', () {
      expect(
        mapValue(list(binary)),
        const RepeatedPart(
          item: FilePart(contentType: 'application/octet-stream'),
        ),
      );
    });

    test('of tuples have a default content type per position', () {
      expect(
        mapValue(tuple([string, address])),
        const TuplePart(
          elements: [
            TextPart(contentType: 'text/plain'),
            JsonPart(contentType: 'application/json'),
          ],
          rest: null,
        ),
      );
    });
  });

  group('a decision', () {
    TuplePart everyKind({required String contentType}) => TuplePart(
      elements: [
        JsonPart(contentType: contentType),
        TextPart(contentType: contentType),
        UrlEncodedPart(contentType: contentType),
        FilePart(contentType: contentType),
        const StyledPart(explode: false, delimiter: '|'),
        const DeepObjectPart(),
        const JoinedPart(delimiter: ','),
        const UnsupportedPart(reason: 'No value is allowed.'),
      ],
      rest: RepeatedPart(item: TextPart(contentType: contentType)),
    );

    test('has the same hash code as a separate but equal one', () {
      final a = everyKind(contentType: 'text/plain');
      final b = everyKind(contentType: 'text/plain');

      expect(a == b, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('differs from one with another content type', () {
      final a = everyKind(contentType: 'text/plain');
      final b = everyKind(contentType: 'text/csv');

      expect(a == b, isFalse);
    });

    test('prints its kind and values', () {
      expect(
        everyKind(contentType: 'text/plain').toString(),
        'TuplePart(elements: [JsonPart(contentType: text/plain), '
        'TextPart(contentType: text/plain), '
        'UrlEncodedPart(contentType: text/plain), '
        'FilePart(contentType: text/plain), '
        'StyledPart(explode: false, delimiter: |), '
        'DeepObjectPart(), '
        'JoinedPart(delimiter: ,), '
        'UnsupportedPart(reason: No value is allowed.)], '
        'rest: RepeatedPart(item: TextPart(contentType: text/plain)))',
      );
    });
  });
}
