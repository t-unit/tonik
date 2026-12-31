def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

// Imposter response script for type arrays tests
def path = context.request.path

// For POST endpoints, echo back the request body as JSON
if (path == '/simple-types' || 
    path == '/nullable-types' || 
    path == '/composition' || 
    path == '/edge-cases' ||
    path == '/nullable-value-echo' ||
    path == '/seating-plan-echo') {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent(context.request.body ?: '{}')
} else if (path == '/health') {
    // Health endpoint returns specific response
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent('{"status":"ok"}')
} else if (path.startsWith('/top-level/')) {
    // Top-level type array returns a string variant
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent('"test-value"')
} else if (path == '/seating-rows') {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent('[["A1","A2"],null,[]]')
} else if (path == '/nullable-object-response' ||
    path == '/nullable-array-response' ||
    path == '/inline-nullable-array-response' ||
    path == '/inline-nullable-value-response') {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent('null')
} else {
    // For other methods, use default OpenAPI behavior
    respond().usingDefaultBehaviour()
}
