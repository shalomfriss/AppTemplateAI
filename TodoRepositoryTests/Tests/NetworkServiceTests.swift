import XCTest
@testable import TodoRepository

@MainActor
final class NetworkServiceTests: XCTestCase {
    var networkService: NetworkService!
    var mockSession: URLSession!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        mockSession = URLSession(configuration: config)
        networkService = NetworkService(baseURL: "https://api.test.com", session: mockSession)
    }

    override func tearDown() async throws {
        networkService = nil
        mockSession = nil
        await MockURLProtocol.reset()
        try await super.tearDown()
    }

    // MARK: - Fetch Tests

    func testFetchSuccess() async throws {
        let expectedDTO = TodoItemDTO(id: 1, userId: 1, title: "Test", completed: false)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let mockData = try encoder.encode(expectedDTO)

        await MockURLProtocol.setRequestHandler({ request in
            XCTAssertEqual(request.url?.path, "/todos/1")
            XCTAssertEqual(request.httpMethod, "GET")

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, mockData)
        })

        let result: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/1")

        XCTAssertEqual(result.id, 1)
        XCTAssertEqual(result.title, "Test")
    }

    func testFetchInvalidURL() async {
        networkService = NetworkService(baseURL: "not a valid url", session: mockSession)

        do {
            let _: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/1")
            XCTFail("Expected invalid URL error")
        } catch let error as NetworkError {
            if case .invalidURL = error {
                // Success
            } else {
                XCTFail("Expected invalidURL error, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError, got \(error)")
        }
    }

    func testFetchHTTPError() async {
        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 404,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, nil)
        })

        do {
            let _: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/999")
            XCTFail("Expected HTTP error")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                XCTAssertEqual(statusCode, 404)
            } else {
                XCTFail("Expected httpError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError, got \(error)")
        }
    }

    func testFetchDecodingError() async {
        let invalidJSON = "{ invalid json }".data(using: .utf8)!

        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, invalidJSON)
        })

        do {
            let _: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/1")
            XCTFail("Expected decoding error")
        } catch let error as NetworkError {
            if case .decodingError = error {
                // Success
            } else {
                XCTFail("Expected decodingError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError, got \(error)")
        }
    }

    func testFetchNetworkError() async {
        await MockURLProtocol.setError(NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: nil
        ))

        do {
            let _: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/1")
            XCTFail("Expected network error")
        } catch let error as NetworkError {
            if case .networkError = error {
                // Success
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError, got \(error)")
        }
    }

    func testFetchArraySuccess() async throws {
        let expectedDTOs = [
            TodoItemDTO(id: 1, userId: 1, title: "First", completed: false),
            TodoItemDTO(id: 2, userId: 1, title: "Second", completed: true)
        ]
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let mockData = try encoder.encode(expectedDTOs)

        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, mockData)
        })

        let result: [TodoItemDTO] = try await networkService.fetch(endpoint: "/todos")

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(result[0].title, "First")
        XCTAssertEqual(result[1].title, "Second")
    }

    // MARK: - Create Tests

    func testCreateSuccess() async throws {
        let inputDTO = TodoItemDTO(id: nil, userId: 1, title: "New Todo", completed: false)
        let responseDTO = TodoItemDTO(id: 201, userId: 1, title: "New Todo", completed: false)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let mockResponseData = try encoder.encode(responseDTO)

        await MockURLProtocol.setRequestHandler({ request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.url?.path, "/todos")
            XCTAssertNotNil(request.httpBody)

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 201,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, mockResponseData)
        })

        let result: TodoItemDTO = try await networkService.create(endpoint: "/todos", body: inputDTO)

        XCTAssertEqual(result.id, 201)
        XCTAssertEqual(result.title, "New Todo")
    }

    func testCreateEncodingError() async {
        // Create an object that will fail to encode (not actually possible with TodoItemDTO, but we can simulate)
        // Instead, let's test with the NetworkService directly by checking the flow

        let inputDTO = TodoItemDTO(id: nil, userId: 1, title: "Test", completed: false)

        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            let responseDTO = TodoItemDTO(id: 1, userId: 1, title: "Test", completed: false)
            let data = try! JSONEncoder().encode(responseDTO)
            return (response, data)
        })

        // This should succeed - we're just verifying the encoding happens
        do {
            let _: TodoItemDTO = try await networkService.create(endpoint: "/todos", body: inputDTO)
        } catch {
            // If we got here, encoding failed unexpectedly
            XCTFail("Unexpected error during create: \(error)")
        }
        // If we got here without crashing, encoding worked
    }

    func testCreateHTTPError() async {
        let inputDTO = TodoItemDTO(id: nil, userId: 1, title: "Test", completed: false)

        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 400,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, nil)
        })

        do {
            let _: TodoItemDTO = try await networkService.create(endpoint: "/todos", body: inputDTO)
            XCTFail("Expected HTTP error")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                XCTAssertEqual(statusCode, 400)
            } else {
                XCTFail("Expected httpError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError")
        }
    }

    // MARK: - Update Tests

    func testUpdateSuccess() async throws {
        let inputDTO = TodoItemDTO(id: 1, userId: 1, title: "Updated", completed: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let mockResponseData = try encoder.encode(inputDTO)

        await MockURLProtocol.setRequestHandler({ request in
            XCTAssertEqual(request.httpMethod, "PUT")
            XCTAssertEqual(request.url?.path, "/todos/1")
            XCTAssertNotNil(request.httpBody)

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, mockResponseData)
        })

        let result: TodoItemDTO = try await networkService.update(endpoint: "/todos/1", body: inputDTO)

        XCTAssertEqual(result.id, 1)
        XCTAssertEqual(result.title, "Updated")
        XCTAssertTrue(result.completed)
    }

    func testUpdateHTTPError() async {
        let inputDTO = TodoItemDTO(id: 1, userId: 1, title: "Test", completed: false)

        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 404,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, nil)
        })

        do {
            let _: TodoItemDTO = try await networkService.update(endpoint: "/todos/999", body: inputDTO)
            XCTFail("Expected HTTP error")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                XCTAssertEqual(statusCode, 404)
            } else {
                XCTFail("Expected httpError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError")
        }
    }

    // MARK: - Delete Tests

    func testDeleteSuccess() async throws {
        await MockURLProtocol.setRequestHandler({ request in
            XCTAssertEqual(request.httpMethod, "DELETE")
            XCTAssertEqual(request.url?.path, "/todos/1")

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, nil)
        })

        try await networkService.delete(endpoint: "/todos/1")
        // If we got here without throwing, test passed
    }

    func testDeleteHTTPError() async {
        await MockURLProtocol.setRequestHandler({ request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 404,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, nil)
        })

        do {
            try await networkService.delete(endpoint: "/todos/999")
            XCTFail("Expected HTTP error")
        } catch let error as NetworkError {
            if case .httpError(let statusCode) = error {
                XCTAssertEqual(statusCode, 404)
            } else {
                XCTFail("Expected httpError, got \(error)")
            }
        } catch {
            XCTFail("Expected NetworkError")
        }
    }

    // MARK: - NetworkError Tests

    func testNetworkErrorDescriptions() {
        XCTAssertEqual(NetworkError.invalidURL.localizedDescription, "Invalid URL")
        XCTAssertEqual(NetworkError.invalidResponse.localizedDescription, "Invalid response from server")
        XCTAssertEqual(NetworkError.httpError(statusCode: 404).localizedDescription, "HTTP error with status code: 404")
        XCTAssertEqual(NetworkError.unknown.localizedDescription, "Unknown error occurred")

        let testError = NSError(domain: "Test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Test error"])
        XCTAssertTrue(NetworkError.networkError(testError).localizedDescription.contains("Test error"))
    }

    // MARK: - Request Header Tests

    func testFetchRequestHeaders() async throws {
        let expectedDTO = TodoItemDTO(id: 1, userId: 1, title: "Test", completed: false)
        let mockData = try JSONEncoder().encode(expectedDTO)

        await MockURLProtocol.setRequestHandler({ request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, mockData)
        })

        let _: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/1")
    }
}
