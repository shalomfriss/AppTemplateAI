import Foundation

actor MockURLProtocolState {
    var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data?))?
    var error: Error?

    func setRequestHandler(_ handler: ((URLRequest) throws -> (HTTPURLResponse, Data?))?) {
        requestHandler = handler
    }

    func setError(_ error: Error?) {
        self.error = error
    }

    func getRequestHandler() -> ((URLRequest) throws -> (HTTPURLResponse, Data?))? {
        return requestHandler
    }

    func getError() -> Error? {
        return error
    }

    func reset() {
        requestHandler = nil
        error = nil
    }
}

class MockURLProtocol: URLProtocol {
    static let state = MockURLProtocolState()

    override class func canInit(with request: URLRequest) -> Bool {
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        Task {
            let error = await MockURLProtocol.state.getError()
            if let error = error {
                client?.urlProtocol(self, didFailWithError: error)
                return
            }

            let handler = await MockURLProtocol.state.getRequestHandler()
            guard let handler = handler else {
                client?.urlProtocol(self, didFailWithError: NSError(
                    domain: "MockURLProtocol",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "No request handler set"]
                ))
                return
            }

            do {
                let (response, data) = try handler(request)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                if let data = data {
                    client?.urlProtocol(self, didLoad: data)
                }
                client?.urlProtocolDidFinishLoading(self)
            } catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
        }
    }

    override func stopLoading() {
        // Required override
    }

    static func reset() async {
        await state.reset()
    }

    static func setRequestHandler(_ handler: ((URLRequest) throws -> (HTTPURLResponse, Data?))?) async {
        await state.setRequestHandler(handler)
    }

    static func setError(_ error: Error?) async {
        await state.setError(error)
    }
}
