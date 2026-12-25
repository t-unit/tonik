# Roadmap

- Proper OpenAPI 3.2 support
  - Sequential media beyond [typed NDJSON, JSONL, JSON-seq, and SSE responses](streaming_responses.md): non-streaming array decoding without `itemSchema` using normal `schema` handling, and streamed requests and multipart streams
  - `additionalOperations` map for non-standard HTTP methods (e.g., `COPY`, `MOVE`)
  - `style: "cookie"` serialization with semicolon separators and no automatic percent-encoding
  - `allowReserved` for applicable parameter styles beyond query parameters, preserving path restrictions
  - Same-document Media Type Object reference targets outside `components.mediaTypes`
  - Nested Encoding Objects using named `encoding`
  - `defaultMapping` on Discriminator for missing or unknown discriminator values
  - `$self` document identity for same-document reference resolution
- Advanced OpenAPI 3.1 features (core 3.1 support is shipped — see [Features](features.md#supported-oas-31-features)):
  - Support for `if/then/else` schemas (via custom encoding/decoding checks)
  - `dependentRequired` / `dependentSchemas`
  - `patternProperties` for regex-matched property schemas
- Supporting the `not` keyword
- `server` overrides in operations and paths

- Support for comma-separated media type alternatives in multipart `encoding.contentType`, selecting a supported media type for each part
- Telling unset from `null` for optional nullable properties
- `deepObject` with arrays and nested objects
- `format: binary` in JSON without losing non-UTF-8 bytes
- `$ref` into `#/paths/...` for parameters, request bodies, responses, and headers
- `$ref` between security schemes
- Generating despite unsupported or slightly invalid parts:
  - External and `$anchor` references
  - `style: cookie`
  - Unquoted `version` and `openapi` numbers
  - `required: true` on a property
  - `examples` as a map in a schema
  - Parameters and headers without a schema
- Parsing errors that name the actual cause

## Non-goals

**Validation**:
- `minimum`, `maximum`, `exclusiveMinimum`, `exclusiveMaximum`, `multipleOf`
- `minLength`, `maxLength`, `pattern`
- `minItems`, `maxItems`, `uniqueItems`
- `minProperties`, `maxProperties`
- `contains`, `minContains`, `maxContains`

**Encoding & Content:**
- XML de- and encoding
- `prefixEncoding` / `itemEncoding` on Media Type and Encoding Objects, including positional multipart encoding
- `application/octet-stream` and `multipart/form-data` `content` for parameters and headers

**References:**
- External/remote `$ref` references (to other files or URLs)
- `$id`, `$anchor` for schema identification (not needed without external refs)
- `$dynamicRef`, `$dynamicAnchor` (advanced JSON Schema feature)

**Advanced JSON Schema:**
- `unevaluatedProperties`, `unevaluatedItems`
- `propertyNames`

**Examples:**
- Example Object `externalValue` URL fetching - external example resolution requires network access at build time; inline `value` and `dataValue` examples are supported

**Other:**
- `discriminator` on a parent schema without `oneOf` - use `oneOf` to list the subtypes
- Direct security/authentication code generation - authentication is configured on the selected HTTP client (see [Authentication Guide](authentication.md))
- Code generation for [webhooks](https://spec.openapis.org/oas/v3.1.0.html#oasWebhooks) - server→client callbacks, not relevant for client libs
- Callback Objects - server→client callbacks, same as webhooks
- Link Objects - HATEOAS navigation metadata, rarely used in practice
- Tag Object `parent` and `kind` - navigation metadata for documentation tools; tags only group operations into API classes
