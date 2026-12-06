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
} else {
    respond()
        .withStatusCode(204)
        .skipDefaultBehaviour()
}
