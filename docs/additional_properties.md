# Additional Properties

Tonik supports `additionalProperties` on object schemas. When set, generated classes include an extra `Map` field that captures any JSON keys not defined as named properties.

---

## Basic Usage

Define `additionalProperties` on an object schema:

```yaml
UserMetadata:
  type: object
  required: [name]
  properties:
    name:
      type: string
  additionalProperties:
    type: string
```

The generated class has a typed map field alongside the named properties:

```dart
final user = UserMetadata(
  name: 'Jane',
  additionalProperties: {'role': 'admin', 'team': 'backend'},
);

print(user.additionalProperties['role']); // admin
```

The field defaults to an empty map and is included in `==`, `hashCode`, `copyWith`, and `toString`.

---

## Variants

### Typed Values

When `additionalProperties` points to a schema, the map values are typed accordingly:

```yaml
additionalProperties:
  type: integer
```

Generates `Map<String, int>` — values are decoded and encoded with full type safety.

### Untyped Values

`additionalProperties: true` or `additionalProperties: {}` generates `Map<String, Object?>`, accepting any JSON value.

### Disabled

`additionalProperties: false` is a no-op — no map field is generated, matching the behavior of schemas without `additionalProperties`.

---

## Pure Maps (No Named Properties)

When an object schema has `additionalProperties` but no named `properties`, Tonik generates a type alias instead of a class:

```yaml
StringMap:
  type: object
  additionalProperties:
    type: string
```

```dart
// Generated as a typedef:
typedef StringMap = Map<String, String>;
```

This applies to all value types — primitives, enums, nested objects, arrays, and maps.

---

## Pattern Properties

`patternProperties` gives a type to every key that matches a regex. The generated class has one typed map per pattern:

```yaml
Resource:
  type: object
  required: [id]
  properties:
    id:
      type: string
  patternProperties:
    '^x-':
      type: string
    '^count_':
      type: integer
```

```dart
final resource = Resource(
  id: '1',
  xProperties: {'x-team': 'backend'},
  countProperties: {'count_open': 3},
);
```

Map names come from the regex. You can also [choose them yourself](configuration.md#property-names).

---

## allOf with Additional Properties

Everything you write next to `allOf` gets a class of its own, including `additionalProperties`:

```yaml
Pet:
  type: object
  properties:
    name:
      type: string

ExtendedPet:
  type: object
  allOf:
    - $ref: '#/components/schemas/Pet'
  properties:
    vaccinated:
      type: boolean
  additionalProperties:
    type: string
```

```dart
final extended = ExtendedPet.fromJson({
  'name': 'Rex',
  'vaccinated': true,
  'color': 'brown',
});

extended.pet.name; // Rex
extended.extendedPetModel.vaccinated; // true
extended.extendedPetModel.additionalProperties; // {name: Rex, color: brown}
```

The map also contains `name`, because it is not defined next to `additionalProperties`. To change or clear it, use `pet`. The value in `pet` is the one that is sent.

If `Pet` has a list, read `ExtendedPet` from JSON or from an exploded header or form value. A value that is not exploded does not work when the list has more than one item.

---

## Field Name Collisions

If a schema has a property literally named `additionalProperties`, Tonik renames the generated map field to `additionalProperties2` (incrementing as needed) to avoid conflicts.

---

## Encoding Behavior

### JSON

Additional properties are spread into the JSON output alongside named properties. Round-tripping through `toJson` / `fromJson` preserves all entries.

### Parameters (query, path, header)

Additional properties with **primitive value types** (string, int, number, bool, DateTime, Date, Uri, BigDecimal) are captured from parameter strings and encoded back. Complex value types (objects, maps, arrays) throw an `EncodingException` at runtime when encoding non-empty additional properties via parameter styles.

---

## Limitations

| | |
|---|---|
| Default when omitted | Schemas without `additionalProperties` do not generate a map field, even though the spec defaults to `true`. This matches the behavior of most code generators. |
| `oneOf` / `anyOf` | `additionalProperties` alongside `oneOf` or `anyOf` is not supported — the field is ignored. |
| Complex parameter encoding | Objects, maps, and arrays as additional property values cannot be encoded in query/path/header parameters. JSON encoding always works. |
