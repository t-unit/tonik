def tonikRecordedRequest = [
    uri: context.request.uri,
    method: context.request.method,
    normalisedHeaders: context.request.normalisedHeaders,
    body: context.request.body,
]
stores.open('tonik').save('last', tonikRecordedRequest)

// Imposter response script for form-urlencoded tests
def path = context.request.path

switch (path) {
    case '/form/latin1':
        respond {
            withStatusCode 204
        }
        break

    case '/form/simple':
        def formBody = 'name=John+Doe&age=30'
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent formBody
        }
        break
        
    case '/form/special-chars':
        def formBody = 'text=a%26b%3Dc%2Bd&url=50%25+off%21+Buy+now+%26+save+%24%24%24'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/echo-special-chars':
        // Echo the request body back exactly as received
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent requestBody
        }
        break
        
    case '/form/echo-types':
        // Echo the request body back exactly as received
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent requestBody
        }
        break
        
    case '/form/echo-nullable-items':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent requestBody
        }
        break

    case '/form/arrays':
        def formBody = 'colors=red&colors=green&colors=blue&numbers=1&numbers=2&numbers=3'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/types':
        def parts = [
            "stringValue=hello",
            "intValue=42",
            "doubleValue=3.14",
            "boolValue=true",
            "dateValue=2023-12-25T10%3A30%3A00Z"
        ]
        def formBody = parts.join('&')
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/response':
        def formBody = 'name=John+Doe&age=30'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/map-response':
        def formBody = 'key=value&other=data'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/untyped-extras-response':
        def formBody = 'id=1&user_name=caf%C3%A9&note=caf%C3%A9&city=New+York'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/empty-null':
        def formBody = 'emptyString=&nullableString=not+empty'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/nested':
        def formBody = 'topLevel=value&nested%5BinnerProp%5D=nested+value'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/multi-content-request':
        def formBody = 'name=John+Doe&age=30'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/multi-content-response':
        def formBody = 'name=John+Doe&age=30'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/multi-content-both':
        def parts = [
            "stringValue=hello",
            "intValue=42",
            "doubleValue=3.14",
            "boolValue=true",
            "dateValue=2023-12-25T10%3A30%3A00Z"
        ]
        def formBody = parts.join('&')
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break
        
    case '/form/allow-reserved':
        def formBody = 'reserved=ok&notReserved=ok'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/allow-reserved-mixed':
        def formBody = 'reserved=ok'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/allow-reserved-collision':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'user_name=ok'
        }
        break

    case '/form/allow-reserved-array':
        def formBody = 'reserved=ok&tags=a,b'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/allow-reserved-array-flagged':
        def formBody = 'tags=a,b'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/allow-reserved-enum':
        def formBody = 'choice=a%2Fb%3Ac'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withContent formBody
        }
        break

    case '/form/allow-reserved-additional':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'reserved=ok'
        }
        break

    case '/form/allow-reserved-composite':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'reserved=ok'
        }
        break

    case '/form/array-body':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'q=hello&tags=urgent&tags=open'
        }
        break

    case '/form/array-explode-false':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'tags=a,b'
        }
        break

    case '/form/array-space-delimited':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'tags=a,b'
        }
        break

    case '/form/array-explode-true':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'tags=a&tags=b'
        }
        break

    case '/form/array-comma-element':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'tags=a,b'
        }
        break

    case '/form/array-composite':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'label=hello&tags=x&tags=y'
        }
        break

    case '/form/optional-array':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'q=hello'
        }
        break

    case '/form/composite-list':
        def requestBody = context.request.body
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/x-www-form-urlencoded'
            withHeader 'x-raw-request-body', requestBody
            withContent 'tags=a%2Cb&tags=7'
        }
        break

    case '/custom/form':
        def formBody = 'field1=custom+value&field2=100'
        respond {
            withStatusCode 200
            withHeader 'Content-Type', 'application/vnd.custom-form'
            withContent formBody
        }
        break
        
    default:
        // Let Imposter handle all other endpoints with standard OpenAPI behavior
        break
}
