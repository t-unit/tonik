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
    '/widgets/valid': '''{"kind":"widget","version":"v1"}''',
    '/widgets/defaulted': '''{"kind":"widget"}''',
    '/widgets/mismatched': '''{"kind":"gadget","version":"v1"}''',
    '/shapes/square': '''{"kind":"square","size":2}''',
    '/pets/dog': '''{"petType":"dog","name":"Rex"}''',
    '/sizes/auto': '''"auto"''',
    '/sizes/five': '''5''',
    '/sizes/manual': '''"manual"''',
]

def body = bodies.find { suffix, content -> path.endsWith(suffix) }?.value

if (method == 'GET' && body != null) {
    respond()
        .withStatusCode(200)
        .withHeader('Content-Type', 'application/json')
        .withContent(body)
    return
}

if (method == 'POST' && path.endsWith('/pets')) {
    respond()
        .withStatusCode(204)
        .withEmpty()
    return
}

respond().usingDefaultBehaviour()
