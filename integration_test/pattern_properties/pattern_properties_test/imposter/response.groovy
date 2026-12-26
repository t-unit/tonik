def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

def path = context.request.path

if (path.endsWith('/headers')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Labels', 'id=1,x-team=backend,count_open=3')
        .withEmpty()
} else if (context.request.method == 'POST') {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', context.request.normalisedHeaders['content-type'])
        .withContent(context.request.body)
} else {
    respond()
        .withStatusCode(204)
        .withEmpty()
}
