def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

def path = context.request.path
def method = context.request.method

def bodies = [
    '/pair': '''[1,"a"]''',
    '/optional-tail': '''[1]''',
    '/measurement': '''[1,"a",2.5,3]''',
    '/closed': '''[1,"a","extra"]''',
    '/value/tuple': '''[3,4]''',
    '/value/string': '''"plain"''',
]

def body = bodies.find { suffix, content -> path.endsWith(suffix) }?.value

if (method == 'GET' && body != null) {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent(body)
    return
}

if (method == 'POST' && path.endsWith('/echo')) {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent(context.request.body)
    return
}

respond().usingDefaultBehaviour()
