# Tonik Features Overview

Tonik is a Dart code generator for OpenAPI 3 specifications. This document provides a comprehensive overview of supported features.

## At a Glance

| Capability | What Tonik Does |
|------------|-----------------|
| **Multiple response types** | Generates a sealed class with a variant per status code and content type — the compiler enforces exhaustive handling, unlike generators that pick one success/error type and discard the rest |
| **Streaming responses** | Typed NDJSON, JSONL, JSON-seq, and SSE response streams with explicit `itemSchema` |
| **Type composition** | `oneOf` → sealed class (switch on variants), `anyOf` → nullable fields, `allOf` → fields per member |
| **No name conflicts** | Schema names like `Error`, `Response`, `List` work without collisions |
| **Integer enums** | Full support, with optional unknown-value handling |
| **Parameter encoding styles** | `simple`, `label`, `matrix`, `form`, `deepObject`, `spaceDelimited`, `pipeDelimited` |
| **Text response charsets** | Decodes legacy response encodings declared by `Content-Type`, including ISO-8859, Windows code pages, and common East Asian encodings |
| **readOnly / writeOnly** | Properties excluded from the correct serialization direction automatically |
| **Server variables** | URL templating with enum constraints and runtime substitution |
| **HTTP backends** | Generates one package backed by Dio (default) or `package:http` |
| **Immutable collections** | Optional `IList`/`IMap` from [fast_immutable_collections](https://pub.dev/packages/fast_immutable_collections) with automatic serialization |
| **Pure Dart** | No Java, no Docker, no external tooling |

## Table of Contents

- [Tonik Features Overview](#tonik-features-overview)
  - [At a Glance](#at-a-glance)
  - [Table of Contents](#table-of-contents)
  - [How Generated Code Works](#how-generated-code-works)
    - [Architecture Overview](#architecture-overview)
    - [HTTP Backends](#http-backends)
    - [Custom Encoding \& Scoped Emission](#custom-encoding--scoped-emission)
    - [Naming Resolution](#naming-resolution)
    - [Response Handling](#response-handling)
    - [Request Cancellation](#request-cancellation)
  - [OpenAPI Version Support](#openapi-version-support)
  - [Schema Types](#schema-types)
  - [Schema Features](#schema-features)
    - [Composition](#composition)
    - [Supported Features](#supported-features)
    - [Not Supported](#not-supported)
    - [Examples](#examples)
  - [Parameters](#parameters)
    - [Locations](#locations)
    - [Encoding Styles](#encoding-styles)
    - [Content-Based Parameters and Headers](#content-based-parameters-and-headers)
  - [Request Bodies](#request-bodies)
    - [Content Types](#content-types)
  - [Responses](#responses)
  - [Operations](#operations)
  - [Servers](#servers)
    - [Server Variables](#server-variables)
    - [Path and Operation Servers](#path-and-operation-servers)
  - [Tonik-Specific Features](#tonik-specific-features)
    - [Vendor Extensions](#vendor-extensions)
    - [Configuration](#configuration)
    - [Runtime Utilities](#runtime-utilities)

---

## How Generated Code Works

### Architecture Overview

Generated code uses the selected HTTP backend. Each API operation is
encapsulated in its own class for request building and response parsing.

```
┌─────────────────┐     ┌─────────────────┐     ┌──────────────────┐
│   API Client    │────▶│   Operations    │────▶│ Selected backend │
│  (per tag)      │     │ (per endpoint)  │     │ Dio or http      │
└─────────────────┘     └─────────────────┘     └──────────────────┘
                               │
                               ▼
                  ┌───────────────────────┐
                  │    Model Classes      │
                  │  (with built-in       │
                  │   encode/decode)      │
                  └───────────────────────┘
```

### HTTP Backends

Dio is the default; `package:http` can be selected for the whole generated
package. Models, API-client methods, decoded values, cancellation, and error
categories are portable. Custom client setup and raw response access use the
selected backend's types. See [HTTP Backends](http_backends.md) for selection,
ownership, and migration guidance.

### Custom Encoding & Scoped Emission

Tonik generates its own encoding and decoding logic. This is key to two capabilities that packages like `freezed` cannot offer:

1. **Scoped code generation** - Using `DartEmitter.scoped()` from `code_builder`, Tonik properly qualifies type references. This means you can use `Error`, `List`, `Map` or `Response` as schema names without conflicts.

2. **Multi-context serialization** - Each model can serialize itself for JSON bodies, query parameters, path parameters, and headers—with full support for OpenAPI styles (`form`, `simple`, `label`, `matrix`, `deepObject`).

### Naming Resolution

Beyond scoped emission, Tonik also handles:

- **Unique identifiers** - Duplicate names get numeric suffixes
- **Dart-safe conversion** - Invalid characters stripped, proper casing applied
- **Naming based on position in document** - Inline schemas, parameters, etc. get naming to match their location in the api specification.

Override any generated name via `x-dart-name` or `tonik.yaml`. See [Configuration](configuration.md).

### Response Handling

Most OpenAPI code generators model responses as a single success type and a single error type — typically picking the 200 schema and the first error schema, discarding everything else. If your endpoint defines different bodies for 200, 201, 400, 404, and 500, those generators return something like `Result<Pet, ApiError>` and the caller has no typed access to the other response bodies.

Tonik takes a different approach: it generates a **sealed response class with a variant for every status code and content type** defined in the spec. The compiler enforces exhaustive handling, so you can't accidentally ignore a response case.

```dart
final response = await api.updatePet(body: pet);

switch (response) {
  // Network-level result
  case TonikSuccess(:final value):
    // Application-level response — every status code is a distinct type
    switch (value) {
      case UpdatePetResponse200(:final body):
        print('Updated: ${body.name}');
      case UpdatePetResponse400(:final body):
        print('Validation error: ${body.message}');
      case UpdatePetResponse404(:final body):
        print('Not found: ${body.detail}');
    }
  case TonikError(:final error, :final type):
    print('Failed: $type - $error');
}
```

This means:
- Every response body is deserialized into the correct type for its status code
- No casting, no runtime type checks, no untyped error strings
- Add or remove a response in your spec, regenerate, and the compiler flags every call site that needs updating
- Different content types on the same status code (e.g. JSON vs plain text) each get their own typed variant

Response content types may also use simple media-type ranges. Tonik supports
`type/*` and `*/*` response entries, matching them against the concrete
`Content-Type` header after stripping parameters such as `charset=utf-8`.
Exact content types take precedence over `type/*`, and `type/*` takes
precedence over `*/*`. For example, if a response declares both
`application/json` and `application/*`, an `application/json; charset=utf-8`
response uses the exact JSON variant, while `application/problem+json` can
match the `application/*` variant.

Across media types, response matching prefers an exact declared `charset`.
If the wire charset is missing or unmatched, the first declared alternative
is used. The selected declaration controls decoding; other media-type parameters
remain required. Streaming supports UTF-8 only.

Without a declared charset, text responses honor the runtime `charset`
parameter, defaulting to UTF-8 when absent. Supported
encodings include ASCII, ISO-8859-1 through ISO-8859-11 and ISO-8859-13 through
ISO-8859-16, Windows-874 and Windows-1250 through Windows-1258, Shift_JIS,
EUC-JP, GBK, and UTF-16/UTF-32. Charset names and aliases are resolved
by [`package:charset`](https://pub.dev/packages/charset). Unknown charsets fail
with a `ResponseDecodingException` instead of silently falling back to UTF-8.
GB18030 is not accepted because the dependency only provides a GBK codec for
that label. EUC-KR is also rejected because the dependency's decoder produces
incorrect Unicode. JSON and form responses default to UTF-8 when no charset
is declared.

Error types on `TonikError`: `encoding`, `decoding`, `network`, `cancelled`, `other`.

### Request Cancellation

Every generated API method accepts an optional backend-neutral
`TonikCancellation`, letting you cancel in-flight requests without exposing
the selected HTTP client. Create a fresh token for each operation; tokens must
not be reused or shared across operations. Tonik can cancel a token during
[response cleanup](http_backends.md#portable-api), even when the operation
succeeds.

```dart
final cancellation = TonikCancellation();

// Start the request
final future = api.getUsers(cancellation: cancellation);

// Cancel it (e.g. when the user navigates away)
cancellation.cancel();

final result = await future;
switch (result) {
  case TonikSuccess(:final value):
    print('Got users: $value');
  case TonikError(:final type) when type == TonikErrorType.cancelled:
    print('Request was cancelled');
  case TonikError(:final error):
    print('Failed: $error');
}
```

Cancelled requests return `TonikError` with
`type: TonikErrorType.cancelled`, distinct from network errors.

Generated servers own clients that they create themselves, either by default or
through a configured factory. Call `server.close()` when the server is no
longer needed; closing is safe to repeat and does not create a client that was
never used. Explicitly injected clients remain caller-owned and are not closed
by the generated server.

---

## OpenAPI Version Support

| Version | Status | Notes |
|---------|--------|-------|
| OpenAPI 3.0.x | ✅ Fully Supported | |
| OpenAPI 3.1.x | ✅ Supported | Supports the features listed below; not all JSON Schema keywords are implemented |
| OpenAPI 3.2.x | Partially supported | See supported features below |
| OpenAPI 2.0 (Swagger) | ❌ Not Supported | Use a converter like swagger2openapi |

Tonik does not validate whether an implemented feature is allowed by the declared OpenAPI version. For example, typed `itemSchema` response streams also work in 3.0 and 3.1 documents. Version reporting recognizes 3.0, 3.1, and 3.2; unknown versions log a warning and parsing continues permissively. Version switches select between conflicting OAS serialization rules, such as multipart style handling in 3.0 versus 3.1 and 3.2.

### Supported OAS 3.1 Features

- `$ref` with siblings — annotation siblings (`description`, `deprecated`) and structural siblings (`properties`, `additionalProperties`, `allOf`/`oneOf`/`anyOf`). See [Data Types](data_types.md#ref-with-siblings-oas-31).
- `prefixItems` tuples — arrays with a schema per position become Dart records, such as `(int, String)`. See [Data Types](data_types.md#tuples-prefixitems).
- `patternProperties` — keys that match a regex are collected in a typed map per pattern. See [Pattern Properties](additional_properties.md#pattern-properties).
- `if` / `then` / `else` — properties declared in a branch become optional fields. See [Conditional Properties](composite_data_types.md#if--then--else-conditional-properties).
- `$defs` local definitions — inline schema definitions aligned with JSON Schema 2020-12. See [Data Types](data_types.md#defs-local-definitions-oas-31).
- Boolean schemas — `schema: true` → `Object?`, `schema: false` → `Never`. See [Data Types](data_types.md#boolean-schemas-oas-31).
- Nullable type arrays — `type: [string, "null"]` as the 3.1 replacement for `nullable: true`.
- `const` — generates a single-value enum.
- `contentEncoding` / `contentMediaType` — content-encoded strings with configurable media type mapping.
- Multipart encoding — named `multipart/form-data` request parts. OAS 3.0 ignores multipart style fields and uses content-based encoding. Outside 3.0 documents, explicit `style`, `explode`, or `allowReserved` selects style-based encoding; absent style fields select content-based encoding. OAS 3.1 and 3.2 share this behavior. Content-based arrays produce one part per item; multipart styles send literal names and values without URI percent-encoding. See [Multipart](multipart.md).

### Supported OAS 3.2 Features

- Response Object `summary` and optional `description`, rendered by HTTP status in generated client method docs.
- Typed NDJSON, JSONL, JSON-seq, and SSE response streams with an explicit, usable `itemSchema`; see [Streaming Responses](streaming_responses.md) for framing and backend limitations.
- Media Type Objects referenced from `#/components/mediaTypes` or anywhere else in the same document. External targets are unsupported.
- Inline Example Object `dataValue` and `serializedValue` rendered in generated documentation.
- Security scheme metadata rendered in generated documentation: the OAuth2 `deviceAuthorization` flow with its `deviceAuthorizationUrl`, `oauth2MetadataUrl`, and `deprecated` schemes.
- Security requirements that name a scheme by URI, such as `#/components/securitySchemes/api_key`.
- Server Object `name`, used to name the generated server class (see [Servers](#servers)).
- `in: querystring` parameters, where one typed value is the entire query string (see [Content-Based Parameters and Headers](#content-based-parameters-and-headers)).
- `query` operations on Path Item Objects, sent as HTTP `QUERY` requests.
- `additionalOperations` on Path Item Objects, for methods such as `COPY` and `MOVE`. Method names are sent in uppercase, even if the document writes `copy`.
- Tag Object `summary`, rendered above the tag `description` in the generated API class docs.

---

## Schema Types

Tonik maps OpenAPI types to idiomatic Dart types. See [Data Types](data_types.md) for the complete mapping table and details.

**Highlights:**
- `date-time` → `OffsetDateTime` (preserves timezone offset)
- `date` → `Date` (RFC3339)
- `decimal`/`currency`/`money` → `BigDecimal`
- `uri`/`url` → `Uri`
- `binary` → `TonikFile`
- Enums → Generated Dart enums (string and integer)

---

## Schema Features

### Composition

| Feature | Status | Generated Pattern |
|---------|--------|-------------------|
| `allOf` | ✅ | Class with a field for each member schema |
| `oneOf` | ✅ | Sealed class with one subclass per variant |
| `anyOf` | ✅ | Class with nullable fields for each alternative |
| `discriminator` | ✅ | Used for JSON dispatch |
| Nested compositions | ✅ | Full support |

See [Composite Data Types](composite_data_types.md) for usage examples.

### Supported Features

| Feature | Status |
|---------|--------|
| `nullable` / `type: [T, null]` | ✅ |
| `required` array | ✅ |
| `description` | ✅ (preserved in docs) |
| `example` / `examples` | ✅ (rendered as dartdoc — see [Examples](#examples)) |
| `deprecated` | ✅ (configurable) |
| String & integer enums | ✅ |
| `x-dart-enum` | ✅ |
| Unknown enum case | ✅ (configurable) |
| `const` | ✅ (single-value enum, see [Supported OAS 3.1 Features](#supported-oas-31-features)) |
| Boolean schemas (`true`/`false`) | ✅ (OAS 3.1, see [Data Types](data_types.md#boolean-schemas-oas-31)) |
| `$ref` with siblings | ✅ (OAS 3.1, see [Data Types](data_types.md#ref-with-siblings-oas-31)) |
| `$defs` local definitions | ✅ (OAS 3.1) |
| `prefixItems` tuples | ✅ (OAS 3.1, see [Data Types](data_types.md#tuples-prefixitems)) |
| `additionalProperties` | ✅ (see [Additional Properties](additional_properties.md)) |
| `patternProperties` | ✅ (OAS 3.1, see [Pattern Properties](additional_properties.md#pattern-properties)) |
| `if` / `then` / `else` | ✅ (OAS 3.1, see [Conditional Properties](composite_data_types.md#if--then--else-conditional-properties)) |
| `readOnly` | ✅ (excluded from request serialization and parameter encoding) |
| `writeOnly` | ✅ (excluded from response deserialization) |
| `default` | ✅ (see [Default Values](defaults.md)) |

### Not Supported

Validation constraints such as `minimum`, `maximum`, `pattern`, and `minLength` are not enforced at runtime.

### Examples

Tonik renders OpenAPI examples into dartdoc so they surface in the IDE and in `dart doc` output. Coverage: schema-level `example` (3.0) and `examples` (3.1 array), the named `examples` map at MediaType / Parameter / Header level, `$ref` to examples anywhere in the same document with OAS 3.1+ Reference-sibling overrides, and OAS 3.2's `dataValue` and `serializedValue`.

Examples render on every class, enum, typedef, composite, and property, and on api_client method docs as `Parameter examples`, `Request body`, and `Response NNN` sections. A `serializedValue` shows under a `Serialized:` label, after the data value. `externalValue` URLs are not fetched.

---

## Parameters

### Locations

| Location | Status |
|----------|--------|
| `in: path` | ✅ |
| `in: query` | ✅ |
| `in: header` | ✅ |
| `in: cookie` | ✅ |

### Encoding Styles

**Path parameters:**

| Style | Example |
|-------|---------|
| `simple` (default) | `/users/john,doe` |
| `label` | `/users/.john.doe` |
| `matrix` | `/users/;id=john;id=doe` |

**Query parameters:**

| Style | Example |
|-------|---------|
| `form` (default) | `?color=blue&color=black` |
| `spaceDelimited` | `?color=blue%20black` |
| `pipeDelimited` | `?color=blue%7Cblack` |
| `deepObject` | `?filter%5Bcolor%5D=red` |

`deepObject` also supports [nested objects and arrays](uri_encoding.md#nested-deepobject-values).

**Cookie parameters:**

| Style | Example |
|-------|---------|
| `form` (default) | `'a b'` → `Cookie: greeting=a%20b` |
| `cookie` | `'a b'` → `Cookie: greeting=a b` |

With `style: cookie`, values are sent unchanged. Escape characters that cookies don't allow, such as `;`, before passing the value.

**Note:** `allowReserved: true` is supported for query parameters and form-body properties, subject to delimiter escaping. See [URI Encoding](uri_encoding.md).

### Content-Based Parameters and Headers

A parameter or header may declare `content` instead of `schema`. Tonik serializes the value like a request body of that media type, then escapes it for its location. JSON, text and `application/x-www-form-urlencoded` media types are supported. `style`, `explode` and `allowReserved` don't apply.

| Location | Wire form | Example |
|----------|-----------|---------|
| `in: query` | Percent-encoded as one value | `Coordinates(lat: 10, long: 60)` → `?coordinates=%7B%22lat%22%3A10%2C%22long%22%3A60%7D` |
| `in: querystring` | The entire query string, without the parameter name | `FormFilter(a: 'x y', b: 'p&q=é')` → `?a=x+y&b=p%26q%3D%C3%A9` |
| `in: path` | Percent-encoded as one path segment | `Coordinates(lat: 10, long: 60)` → `/v1/path/json-object/%7B%22lat%22%3A10%2C%22long%22%3A60%7D` |
| `in: header` | Literal; JSON escapes non-ASCII as `\uXXXX` | `Person(name: 'Zoë')` → `X-Person: {"name":"Zo\u00eb"}` |
| `in: cookie` | Percent-encoded, like query | `Filter(a: 'b,c; d')` → `Cookie: prefs=%7B%22a%22%3A%22b%2Cc%3B%20d%22%7D` |
| Response header | Decoded like a body; JSON and text are never percent-decoded | `X-Filter: {"a":"x,y%41"}` → `Filter(a: 'x,y%41')` |

- A required parameter with a nullable JSON schema sends `null` when passed `null`. Optional parameters passed `null` are omitted.
- A form value is form-encoded first, then escaped for its location. `FormFilter(a: 'x y', b: 'p&q=é')` is sent as `?filter=a%3Dx%2By%26b%3Dp%2526q%253D%25C3%25A9` in a query and as `X-Filter: a=x+y&b=p%26q%3D%C3%A9` in a header.

See [URI Encoding](uri_encoding.md#content-parameters) for the percent-encoding details.

---

## Request Bodies

### Content Types

| Content Type | Status | Notes |
|--------------|--------|-------|
| `application/json` | ✅ | Full model serialization |
| `application/x-www-form-urlencoded` | ✅ | Flat schemas only (format limitation) |
| `application/octet-stream` | ✅ | Binary data |
| `text/plain` | ✅ | String body |
| Custom types | ✅ | Via [config mapping](configuration.md#content-type-mapping) |
| `multipart/form-data` | ✅ | See [Multipart](multipart.md) |

See [Data Types](data_types.md#form-url-encoded-bodies) for examples.

---

## Responses

Each operation generates a sealed response class. Every status code and content type combination in the spec becomes a distinct subclass with its own typed body. This gives you compile-time exhaustiveness — the Dart analyzer will warn you if you don't handle a response case.

| Feature | Status |
|---------|--------|
| Distinct type per status code | ✅ |
| Distinct type per content type | ✅ |
| Response media-type ranges | ✅ (`type/*`, `*/*`) |
| Response charsets | ✅ (declared charset, or runtime `Content-Type` for text) |
| Exhaustive pattern matching | ✅ |
| Range codes (`2XX`, `4XX`) | ✅ |
| `default` response | ✅ |
| Response headers | ✅ |
| Streaming response bodies | ✅ NDJSON, JSONL, JSON-seq, and SSE with explicit usable `itemSchema` |

See [Streaming Responses](streaming_responses.md) for usage and limitations.

---

## Operations

| Feature | Status |
|---------|--------|
| HTTP methods | GET, POST, PUT, DELETE, PATCH, HEAD, OPTIONS, TRACE, QUERY |
| `operationId` | ✅ (used for method naming) |
| `tags` | ✅ (used for API class grouping) |
| `deprecated` | ✅ |
| `security` (top-level and operation-level) | ✅ (documented in comments) |
| `$ref` between security schemes | ✅ (same document) |

**Security:** Tonik documents security requirements but does not generate
authentication code. Configure the selected client with a Dio interceptor or a
wrapped `http.Client`. See [Authentication Guide](authentication.md).

---

## Servers

Tonik generates typed server classes from OpenAPI `servers` definitions, with full support for URL templating via server variables.

| Feature | Status |
|---------|--------|
| Multiple servers | ✅ |
| Server names | ✅ (`name: Production` → `ProductionServer`) |
| Relative server URLs | ✅ (caller-supplied origin) |
| Server descriptions | ✅ (preserved in docs) |
| Server variables | ✅ |
| Variable defaults | ✅ |
| Variable enum constraints | ✅ (generates Dart enums) |
| Unconstrained variables | ✅ (String parameters) |
| Path and operation servers | ✅ (used automatically, `serverUrl` per call) |

### Relative Server URLs

Built-in servers with relative URLs require a `Uri origin`. For a server URL
`/api/v1`, supply the HTTP origin when constructing the server:

```dart
final server = AnonymousServer(origin: Uri.parse('https://api.example.com'));
// server.baseUrl is https://api.example.com/api/v1
```

Tonik substitutes server variables, then resolves the URL with `Uri.resolve`.
For document-relative URLs such as `../api`, supply the full HTTP document URL
as `origin` to retain its directory context. Network-relative URLs such as
`//api.example.com/api` inherit its scheme. Tonik cannot infer an HTTP origin
from a local specification file. `CustomServer` accepts a complete URL.

### Server Variables

Variables with `enum` constraints generate typed Dart enums. Unconstrained variables become `String` parameters with defaults.

```dart
// Switch regions at runtime
final api = PetApi(
  server: RegionalServer(region: RegionalServerRegion.euCentral),
);

// Or use a custom URL
final api = PetApi(
  server: CustomServer(baseUrl: 'http://localhost:3000'),
);
```

### Path and Operation Servers

When a path or operation has its own `servers`, its requests go there instead of
to the server you pass to the API class. This also applies to `CustomServer`.
Operation servers win over path servers.

```yaml
/files:
  post:
    operationId: uploadFile
    servers:
      - url: https://upload.example.com
```

Pass `serverUrl` to send a single call somewhere else, for example in a test:

```dart
await api.uploadFile(); // https://upload.example.com/files
await api.uploadFile(serverUrl: 'http://localhost:3000');
```

- Several servers: `serverUrl` is required, because you have to pick one. The
  method docs list the choices.
- Server variables: the default values are used. Pass `serverUrl` for other
  values.
- Relative URLs: resolved against the URL of the server you pass to the API
  class.

These requests use the same HTTP client as the rest of the API class.

---

## Tonik-Specific Features

### Vendor Extensions

| Extension | Applies To |
|-----------|------------|
| `x-dart-name` | schemas, properties, operations, parameters, tags |
| `x-dart-enum` | enum value names |

### Configuration

Tonik supports an optional `tonik.yaml` for customizing code generation:

- **Name overrides** - Rename schemas, properties, operations, parameters, enums, tags
- **Filtering** - Include/exclude by tags, operations, or schemas
- **Deprecation handling** - `annotate`, `exclude`, or `ignore`
- **Content type mapping** - Map custom types to `json`, `form`, `text`, `bytes`
- **HTTP backend** - Generate with Dio or `package:http`
- **Enum unknown case** - Forward-compatible enum handling

See [Configuration](configuration.md) for full details and examples.

### Runtime Utilities

The `tonik_util` package provides runtime types:

- `Date` - RFC3339 date (YYYY-MM-DD)
- `OffsetDateTime` - Timezone-aware DateTime
- `TonikResult`, `TonikSuccess`, `TonikError` - Response handling
- `ServerConfig<Client>` - backend-neutral injected-client or client-factory
  configuration
- Various tooling for encoding and decoding

