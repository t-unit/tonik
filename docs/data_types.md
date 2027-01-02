# Data Types

This document provides information about how Tonik is mapping data types in OpenAPI into Dart.


## Primitive Types

| OAS Type | OAS Format | Dart Type | Dart Package | Comment |
|----------|------------|-----------|--------------|---------|
| `string` | `date-time` | `DateTime` / `OffsetDateTime` | `dart:core` / `tonik_util` | See [Timezone-Aware DateTime Parsing](#timezone-aware-datetime-parsing) |
| `string` | `date` | `Date` | `tonik_util` | RFC3339 date format (YYYY-MM-DD) |
| `string` | `decimal`, `currency`, `money`, `number` | `BigDecimal` | `big_decimal` | High-precision decimal numbers |
| `string` | `uri`, `url` | `Uri` | `dart:core` | URI/URL parsing and validation |
| `string` | `binary` | `TonikFile` | `tonik_util` | See [Binary and Text Bodies](#binary-and-text-bodies) |
| `string` | `byte` | `TonikFile` | `tonik_util` | Bytes, sent as base64 text |
| `string` | (with `contentEncoding`) | `TonikFile` or `String` | `tonik_util` / `dart:core` | See [Content-Encoded Strings](#content-encoded-strings) |
| `string` | `enum` | `enum` | Generated | Custom enum type |
| `string` | (default) | `String` | `dart:core` | Standard string type |
| `number` | `float`, `double` | `double` | `dart:core` | 64-bit floating point |
| `number` | (default) | `num` | `dart:core` | Generic number type |
| `integer` | `enum` | `enum` | Generated | Custom enum type |
| `integer` | (default) | `int` | `dart:core` | 64-bit integer |
| `boolean` | (any) | `bool` | `dart:core` | Boolean type |
| `array` | (any) | `List<T>` | `dart:core` | List of specified type |
| `array` | (with `prefixItems`) | Record, such as `(int, String)` | `dart:core` | See [Tuples](#tuples-prefixitems) |

### Boolean Schemas (OAS 3.1)

OpenAPI 3.1 allows `schema: true` (accepts any value) and `schema: false` (accepts no value).

| Schema | Dart Type | Use Case |
|--------|-----------|----------|
| `true` | `Object?` | Flexible fields accepting any JSON |
| `false` | `Never` | Unreachable fields |

#### Encoding (sending requests)

Since `Object?` has no static type, Tonik checks the runtime type and encodes accordingly:

| Value Type | JSON Body | Path/Query/Header | Form-urlencoded Body |
|------------|-----------|-------------------|----------------------|
| Primitives (`String`, `int`, `double`, `bool`) | ✅ | ✅ | ✅ (via `toString()`) |
| `DateTime`, `Uri`, `BigDecimal` | ✅ | ✅ | ✅ (`BigDecimal` via `toPlainString()`) |
| `List`, `Map` | ✅ recursive | ❌ throws | ❌ throws |
| Generated models (`JsonEncodable` / `ParameterEncodable`) | ✅ | ✅ | ✅ |
| `List`, `Map` with `deepObject` style | — | ✅ recursive (query only) | — |

#### Decoding (parsing responses)

| Context | Behavior |
|---------|----------|
| JSON body | Returns parsed value as-is (`Object?`) |
| Parameters | Passes through raw value as `Object?` |

Parameter decoding works when a class contains only primitives and boolean schema fields. 
If a class also contains nested objects, `fromSimple`/`fromForm` throw because the nested structure cannot be reconstructed from a flat string.

> **Recommendation:** Avoid boolean schemas when possible. Without a concrete schema, Tonik cannot decode values into typed objects — responses arrive as raw `Object?`. Encoding is also limited since there's no schema to guide serialization. Prefer explicit schema types for reliable round-trip behavior.

### Tuples (`prefixItems`)

An array whose positions have their own schemas becomes a Dart record:

```yaml
Pair:
  type: array
  prefixItems:
    - type: integer
    - type: string
  minItems: 2
```

```dart
typedef Pair = (int, String);
```

Read the values by destructuring, and write a record literal to send one:

```dart
final (id, name) = pair;

await api.savePair(body: (1, 'one')); // sends [1,"one"]
```

`minItems` decides which positions can be `null`, and `items` describes everything after the last position:

| Schema for `[integer, string]` | Dart type | Extra items in a response |
|--------------------------------|-----------|---------------------------|
| `minItems: 2` | `(int, String)` | Ignored |
| `minItems: 1` | `(int, String?)` | Ignored |
| no `minItems` | `(int?, String?)` | Ignored |
| `minItems: 2`, `items: { type: number }` | `(int, String, {List<num> rest})` | Available in `rest` |
| `minItems: 2`, `items: false` | `(int, String)` | Decoding error |

A response that leaves out a required position is a decoding error. Beyond that, `minItems` and `maxItems` are not validated.

When you send a tuple, optional positions at the end are left off if they are `null`: `(1, null)` is sent as `[1]`.

Tuples also work in parameters, headers, and form bodies if every position is a single value, such as a number, string, or enum. They are sent like a list. For multipart bodies, see [Multipart](multipart.md#tuples).

### Timezone-Aware DateTime Parsing

Tonik provides timezone-aware parsing for `date-time` format strings using the `OffsetDateTime` class. The parsing behavior depends on the timezone information present in the input:

Regular date-time fields expose Dart `DateTime` objects. Internally Tonik uses `OffsetDateTime.parse()` to provide consistent timezone handling. The `OffsetDateTime` class extends Dart's `DateTime` interface while preserving timezone offset information:

| Input Format | Return Type | Example | Description |
|--------------|-------------|---------|-------------|
| UTC (with Z) | `OffsetDateTime` (UTC) | `2023-12-25T15:30:45Z` | OffsetDateTime with zero offset (UTC) |
| Local (no timezone) | `OffsetDateTime` (system timezone) | `2023-12-25T15:30:45` | OffsetDateTime with system timezone offset |
| Timezone offset | `OffsetDateTime` (specified offset) | `2023-12-25T15:30:45+05:00` | OffsetDateTime with the specified offset |

Offsets accept seconds in `±HH:MM:SS` or `±HHMMSS` form and emit `:SS` when nonzero, preserving the offset and local clock fields. Offset seconds extend beyond RFC 3339’s minute-only offsets. Fractional offset seconds are discarded without rounding; fractional clock seconds retain microsecond precision.

Date-time schemas with `enum` generate string-backed Dart enums. Each declared string is a distinct member and serializes exactly as written in the schema, even when two strings represent the same instant. For example, `2026-09-06T12:00:00.1000+02:00` remains distinct from `2026-09-06T12:00:00.100+02:00`.

Call `value.toDateTime()` when you need a `DateTime`. This uses the same offset-preserving parser as regular date-time fields, with Dart's normalization and microsecond precision; it leaves enum identity and serialization unchanged. Conversion throws `DecodingException` for literals the parser cannot handle, or `StateError` for a configured unknown fallback member. Unknown wire strings are rejected unless an enum fallback is configured.

### Binary and Text Bodies

Tonik supports binary and plain text content types for request/response bodies:

| Content Type | Dart Type | Description |
|--------------|-----------|-------------|
| `application/octet-stream`, `image/*` | `TonikFile` | Raw binary data (files, images) |
| `text/plain` | `String` | Plain text content |

Standard content types are handled automatically. Custom content types (e.g., `text/html`, `text/csv`) must be mapped in [configuration](configuration.md#content-type-mapping).

**Binary file download/upload**
```yaml
/files/{id}:
  get:
    responses:
      '200':
        content:
          application/octet-stream:
            schema:
              type: string
              format: binary
```

```dart
final result = await filesApi.getFile(id: 'my-file');
final file = (result as TonikSuccess).value; // TonikFile
final bytes = file.toBytes(); // List<int>
```

**Plain text bodies**
```yaml
/message:
  get:
    responses:
      '200':
        content:
          text/plain:
            schema:
              type: string
```

```dart
final result = await api.getMessage();
final text = (result as TonikSuccess).value; // String
```

**Binary fields in JSON objects**

Use `format: byte` for binary data such as images. You work with the raw bytes, and Tonik encodes and decodes the base64 text.

`format: binary` fields are sent as UTF-8 text in JSON. Bytes that are not valid UTF-8 are lost.

```yaml
FileMetadata:
  type: object
  properties:
    fileName:
      type: string
    thumbnail:
      type: string
      format: byte  # → TonikFile (base64 in JSON)
```

```dart
final metadata = FileMetadata(
  fileName: 'image.png',
  thumbnail: TonikFileBytes([0xFF, 0xD8, 0xFF]),  // raw bytes
);
// JSON wire format: {"fileName":"image.png","thumbnail":"/9j/"}
```

### Content-Encoded Strings

OpenAPI 3.1 supports `contentEncoding` and `contentMediaType` for string schemas that contain encoded binary data (e.g., base64-encoded images embedded in JSON).

```yaml
ProfileImage:
  type: string
  contentEncoding: base64
  contentMediaType: image/png
```

Tonik maps these schemas based on configuration:

| Config `contentMediaTypes` | Dart Type | Description |
|----------------------------|-----------|-------------|
| `"image/png": binary` | `TonikFile` | Decoded binary data |
| `"text/plain": text` | `String` | Keeps encoded string as-is |
| (no match) | `TonikFile` | Default fallback |

Configure via [contentMediaTypes](configuration.md#schema-content-media-type-mapping) in `tonik.yaml`.

> **Note:** For `contentEncoding: base64`, a `TonikFile` holds the decoded bytes, and Tonik encodes them again when sending. Tonik does not decode other encodings, such as `base64url`: the `TonikFile` holds the encoded text as UTF-8 bytes. When mapped to `String`, you always get the encoded text.

### Form URL-Encoded Bodies

Tonik supports `application/x-www-form-urlencoded` for flat object schemas and maps with simple values such as strings and numbers. Array properties use exploded syntax (repeated keys). Nested objects, maps and lists of objects are left out when `null`. Setting one gives an encoding error. Maps of lists also give an encoding error.

```dart
const form = SimpleForm(name: 'John Doe', age: 30);
final response = await api.postSimpleForm(body: form);
// Encoded as: name=John+Doe&age=30

const arrayForm = ArrayForm(colors: ['red', 'green']);
// Encoded as: colors=red&colors=green
```

Map custom content types to form encoding in [configuration](configuration.md#content-type-mapping).

### readOnly / writeOnly Properties

OpenAPI's `readOnly` and `writeOnly` keywords control which serialization direction a property participates in. Tonik enforces these at code-generation time.

```yaml
User:
  type: object
  required: [id, name, password]
  properties:
    id:
      type: integer
      readOnly: true      # server-generated, never sent in requests
    name:
      type: string
    password:
      type: string
      writeOnly: true     # sent in requests, never returned in responses
    createdAt:
      type: string
      readOnly: true
```

#### Generated behavior

| Method | readOnly properties | writeOnly properties |
|--------|--------------------|--------------------|
| Constructor | ✅ included (optional) | ✅ included (optional) |
| `toJson()` | ❌ excluded | ✅ included |
| `fromJson()` | ✅ included | ❌ excluded |
| `fromSimple()` / `fromForm()` | ✅ included | ❌ excluded |
| `parameterProperties()` | ❌ excluded | ✅ included |
| `toSimple()` / `toForm()` / `toLabel()` / `toMatrix()` | ❌ excluded | ✅ included |

Properties marked `readOnly` or `writeOnly` that are listed in the schema's `required` array are automatically made nullable in the generated constructor. This is necessary because these properties will be absent in at least one serialization direction.

Tonik generates a single shared model for both request and response payloads. As a result, required `readOnly`/`writeOnly` properties are also widened to nullable Dart types so the model can be constructed from either direction. This is a deliberate tradeoff and does not change the underlying JSON Schema validity rules.

```dart
// Constructor — id and password are optional despite being "required" in spec.
const user = User(name: 'Alice', password: 'secret');

// toJson excludes readOnly fields.
user.toJson();  // {'name': 'Alice', 'password': 'secret'}

// fromJson excludes writeOnly fields.
final parsed = User.fromJson({'id': 1, 'name': 'Alice', 'password': 'ignored'});
parsed.id;        // 1
parsed.password;  // null
```

### $ref with Siblings (OAS 3.1)

OpenAPI 3.1 adopts JSON Schema 2020-12 behavior where `$ref` can have sibling keywords applied alongside the referenced schema. This differs from OAS 3.0 where `$ref` consumed the entire schema object.

#### Annotation Siblings

| Sibling | Effect |
|---------|--------|
| `description` | Overrides referenced schema's description |
| `deprecated` | Adds `@Deprecated` annotation |

```yaml
LegacyPet:
  $ref: '#/components/schemas/Pet'
  deprecated: true
  description: 'Use NewPet instead'
```

Generates an alias with deprecation and custom docs.

#### Nullable References

Make a referenced type nullable using the OAS 3.1 type array syntax:

```yaml
OptionalPet:
  $ref: '#/components/schemas/Pet'
  type: ['object', 'null']
```

Generates `Pet?` (nullable alias).

#### Structural Siblings

Add properties or compose with other schemas:

```yaml
# $ref + properties → composition class
ExtendedPet:
  $ref: '#/components/schemas/Pet'
  properties:
    nickname:
      type: string

# $ref + allOf → combined allOf
EnhancedPet:
  $ref: '#/components/schemas/Pet'
  allOf:
    - $ref: '#/components/schemas/Trackable'
```

Both patterns generate `AllOfModel` compositions with a field per member schema. JSON encoding merges all fields into a single flat object.

#### Summary

| Pattern | Generated Type |
|---------|----------------|
| `$ref` only | Direct reference (existing behavior) |
| `$ref` + `description`/`deprecated` | `AliasModel` with metadata |
| `$ref` + `type: [T, null]` | Nullable alias |
| `$ref` + `properties`/`additionalProperties` | `AllOfModel` (ref + inline class) |
| `$ref` + `allOf`/`oneOf`/`anyOf` | `AllOfModel` with nested composition |

### `$defs` Local Definitions (OAS 3.1)

OpenAPI 3.1's alignment with JSON Schema 2020-12 allows `$defs` for local schema definitions within any schema. This enables grouping related types without polluting the global `components/schemas` namespace.

#### Basic Usage

```yaml
components:
  schemas:
    Order:
      type: object
      properties:
        id:
          type: string
        status:
          $ref: '#/components/schemas/Order/$defs/OrderStatus'
        items:
          type: array
          items:
            $ref: '#/components/schemas/Order/$defs/LineItem'
      $defs:
        OrderStatus:
          type: string
          enum: [pending, confirmed, shipped]
        LineItem:
          type: object
          properties:
            productId:
              type: string
            quantity:
              type: integer
```

Generates `Order`, `OrderStatus`, and `LineItem` as separate Dart types.

#### Namespace Schemas

Use `$defs` without a parent type to create logical groupings:

```yaml
components:
  schemas:
    UserTypes:
      description: User-related type definitions
      $defs:
        CreateUserRequest:
          type: object
          properties:
            email: { type: string }
            name: { type: string }
        UserResponse:
          type: object
          properties:
            id: { type: string }
            email: { type: string }
```

Reference via `$ref: '#/components/schemas/UserTypes/$defs/CreateUserRequest'`.

#### Cross-Schema References

`$defs` schemas can reference other component schemas and vice versa:

```yaml
Report:
  type: object
  properties:
    order:
      $ref: '#/components/schemas/Order'
    metadata:
      $ref: '#/components/schemas/Report/$defs/ReportMetadata'
  $defs:
    ReportMetadata:
      type: object
      properties:
        format:
          $ref: '#/components/schemas/Report/$defs/ReportFormat'
    ReportFormat:
      type: string
      enum: [pdf, csv, json]
```
