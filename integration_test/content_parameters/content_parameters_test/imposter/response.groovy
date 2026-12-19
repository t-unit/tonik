def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

if (context.request.path.endsWith('/response-headers')) {
    respond()
        .withStatusCode(200)
        .withHeader('X-Filter', '{"a":"x,y%41"}')
        .withHeader('X-Note', 'plain, text;%41=b')
        .skipDefaultBehaviour()
} else if (context.request.path.endsWith('/response-headers/optional-present')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Person', '{"name":"Zo\\u00eb"}')
        .skipDefaultBehaviour()
} else if (context.request.path.endsWith('/response-headers/nullable')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Filter', 'null')
        .skipDefaultBehaviour()
} else if (context.request.path.endsWith('/response-headers/form')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Filter', 'a=x+y&b=p%26q%3D%C3%A9')
        .skipDefaultBehaviour()
} else if (context.request.path.endsWith('/response-headers/form-latin1')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Filter', 'a=x+y&b=%E9')
        .skipDefaultBehaviour()
} else if (context.request.path.endsWith('/response-headers/malformed')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Filter', '{"a":')
        .skipDefaultBehaviour()
} else if (context.request.path.contains('/recursive/')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Tree', '{"x":{"y,z":{}}}')
        .skipDefaultBehaviour()
} else {
    respond()
        .withStatusCode(204)
        .skipDefaultBehaviour()
}
