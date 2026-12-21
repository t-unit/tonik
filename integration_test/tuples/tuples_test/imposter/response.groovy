def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

def json(String content) {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent(content)
}

def path = context.request.path

if (path.endsWith('/form')) {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/x-www-form-urlencoded')
        .withContent(context.request.body)
} else if (context.request.method == 'POST') {
    json(context.request.body)
} else if (path.endsWith('/pair')) {
    json('[1,"one"]')
} else if (path.endsWith('/partial')) {
    json('[1]')
} else if (path.endsWith('/strict')) {
    json('[1,"one",true]')
} else if (path.endsWith('/headers')) {
    respond()
        .withStatusCode(204)
        .withHeader('X-Pair', '1, one')
        .withHeader('X-Partial', '2')
        .withHeader('X-Row', '2026-01-02,,1,2.5')
        .withEmpty()
} else {
    respond()
        .withStatusCode(204)
        .withEmpty()
}
