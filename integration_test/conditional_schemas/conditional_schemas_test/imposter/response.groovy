def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

respond()
    .withStatusCode(200)
    .withHeader('Content-Type', 'application/json')
    .withContent(context.request.body)
