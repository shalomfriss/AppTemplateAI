import Foundation
@testable import TodoRepository

final class MockNetworkService: NetworkServiceProtocol {
    // Configuration
    var shouldFail = false
    var errorToThrow: NetworkError = .unknown
    var fetchDelay: TimeInterval = 0

    // Mock responses
    var mockFetchResponse: Any?
    var mockCreateResponse: Any?
    var mockUpdateResponse: Any?
    var deleteSucceeds = true

    // Call tracking
    var fetchCallCount = 0
    var createCallCount = 0
    var updateCallCount = 0
    var deleteCallCount = 0
    var lastFetchEndpoint: String?
    var lastCreateEndpoint: String?
    var lastUpdateEndpoint: String?
    var lastDeleteEndpoint: String?
    var lastCreateBody: Any?
    var lastUpdateBody: Any?

    func fetch<T: Decodable>(endpoint: String) async throws -> T {
        fetchCallCount += 1
        lastFetchEndpoint = endpoint

        if fetchDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(fetchDelay * 1_000_000_000))
        }

        if shouldFail {
            throw errorToThrow
        }

        guard let response = mockFetchResponse as? T else {
            throw NetworkError.decodingError(
                NSError(domain: "MockError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No mock response set"])
            )
        }

        return response
    }

    func create<T: Encodable, R: Decodable>(endpoint: String, body: T) async throws -> R {
        createCallCount += 1
        lastCreateEndpoint = endpoint
        lastCreateBody = body

        if fetchDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(fetchDelay * 1_000_000_000))
        }

        if shouldFail {
            throw errorToThrow
        }

        guard let response = mockCreateResponse as? R else {
            throw NetworkError.decodingError(
                NSError(domain: "MockError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No mock create response set"])
            )
        }

        return response
    }

    func update<T: Encodable, R: Decodable>(endpoint: String, body: T) async throws -> R {
        updateCallCount += 1
        lastUpdateEndpoint = endpoint
        lastUpdateBody = body

        if fetchDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(fetchDelay * 1_000_000_000))
        }

        if shouldFail {
            throw errorToThrow
        }

        guard let response = mockUpdateResponse as? R else {
            throw NetworkError.decodingError(
                NSError(domain: "MockError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No mock update response set"])
            )
        }

        return response
    }

    func delete(endpoint: String) async throws {
        deleteCallCount += 1
        lastDeleteEndpoint = endpoint

        if fetchDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(fetchDelay * 1_000_000_000))
        }

        if shouldFail {
            throw errorToThrow
        }

        if !deleteSucceeds {
            throw NetworkError.httpError(statusCode: 404)
        }
    }

    // Helper methods
    func reset() {
        shouldFail = false
        errorToThrow = .unknown
        fetchDelay = 0
        mockFetchResponse = nil
        mockCreateResponse = nil
        mockUpdateResponse = nil
        deleteSucceeds = true
        fetchCallCount = 0
        createCallCount = 0
        updateCallCount = 0
        deleteCallCount = 0
        lastFetchEndpoint = nil
        lastCreateEndpoint = nil
        lastUpdateEndpoint = nil
        lastDeleteEndpoint = nil
        lastCreateBody = nil
        lastUpdateBody = nil
    }
}
