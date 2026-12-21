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

if (context.request.method == 'POST') {
    json(context.request.body)
} else if (path.endsWith('/pair')) {
    json('[1,"one"]')
} else if (path.endsWith('/partial')) {
    json('[1]')
} else if (path.endsWith('/strict')) {
    json('[1,"one",true]')
} else {
    respond().usingDefaultBehaviour()
}
