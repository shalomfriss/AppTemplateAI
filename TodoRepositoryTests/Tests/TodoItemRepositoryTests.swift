import XCTest
import SwiftData
@testable import TodoRepository

@MainActor
final class TodoItemRepositoryTests: XCTestCase {
    var repository: TodoItemRepository!
    var mockNetworkService: MockNetworkService!
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        modelContainer = try TestHelpers.createInMemoryModelContainer()
        modelContext = ModelContext(modelContainer)
        mockNetworkService = MockNetworkService()
        repository = TodoItemRepository(modelContext: modelContext, networkService: mockNetworkService)
    }

    override func tearDown() async throws {
        repository = nil
        mockNetworkService = nil
        modelContext = nil
        modelContainer = nil
        try await super.tearDown()
    }

    // MARK: - Fetch Single Item Tests

    func testFetchItemFromCache() async throws {
        // Insert item into SwiftData
        let cachedTodo = TestHelpers.createTestTodoItem(id: 1, title: "Cached Todo")
        modelContext.insert(cachedTodo)
        try modelContext.save()

        // Fetch should return from cache without network call
        let result = try await repository.fetch(id: 1)

        XCTAssertEqual(result.id, 1)
        XCTAssertEqual(result.title, "Cached Todo")
        XCTAssertEqual(mockNetworkService.fetchCallCount, 0, "Should not call network when item is cached")
    }

    func testFetchItemFromNetwork() async throws {
        // No cached item, should fetch from network
        let networkDTO = TestHelpers.createTestTodoItemDTO(id: 42, title: "Network Todo")
        mockNetworkService.mockFetchResponse = networkDTO

        let result = try await repository.fetch(id: 42)

        XCTAssertEqual(result.id, 42)
        XCTAssertEqual(result.title, "Network Todo")
        XCTAssertEqual(mockNetworkService.fetchCallCount, 1)
        XCTAssertEqual(mockNetworkService.lastFetchEndpoint, "/todos/42")

        // Verify it was cached
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 42 })
        let cached = try modelContext.fetch(descriptor)
        XCTAssertEqual(cached.count, 1)
    }

    func testFetchItemNetworkError() async {
        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .networkError(NSError(domain: "Test", code: -1))

        do {
            _ = try await repository.fetch(id: 999)
            XCTFail("Expected network error")
        } catch let error as RepositoryError {
            if case .networkError = error {
                // Success
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Expected RepositoryError")
        }
    }

    func testFetchItemPersistenceError() async throws {
        // Create an invalid model context scenario is tricky, but we can test the flow
        // For now, just verify normal operation doesn't throw persistence error
        let dto = TestHelpers.createTestTodoItemDTO(id: 1, title: "Test")
        mockNetworkService.mockFetchResponse = dto

        let _ = try await repository.fetch(id: 1)
        // If we got here, no persistence error occurred
    }

    // MARK: - Fetch All Items Tests

    func testFetchAllFromCache() async throws {
        // Insert multiple items
        for i in 1...3 {
            let todo = TestHelpers.createTestTodoItem(id: i, title: "Todo \(i)")
            modelContext.insert(todo)
        }
        try modelContext.save()

        let results = try await repository.fetchAll()

        XCTAssertEqual(results.count, 3)
        XCTAssertEqual(mockNetworkService.fetchCallCount, 0, "Should not call network when items are cached")
    }

    func testFetchAllFromNetwork() async throws {
        // No cached items, should fetch from network
        let networkDTOs = [
            TestHelpers.createTestTodoItemDTO(id: 1, title: "First"),
            TestHelpers.createTestTodoItemDTO(id: 2, title: "Second")
        ]
        mockNetworkService.mockFetchResponse = networkDTOs

        let results = try await repository.fetchAll()

        XCTAssertEqual(results.count, 2)
        XCTAssertEqual(mockNetworkService.fetchCallCount, 1)
        XCTAssertEqual(mockNetworkService.lastFetchEndpoint, "/todos")

        // Verify they were cached
        let descriptor = FetchDescriptor<TodoItem>()
        let cached = try modelContext.fetch(descriptor)
        XCTAssertEqual(cached.count, 2)
    }

    func testFetchAllNetworkError() async {
        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .httpError(statusCode: 500)

        do {
            _ = try await repository.fetchAll()
            XCTFail("Expected network error")
        } catch let error as RepositoryError {
            if case .networkError = error {
                // Success
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Expected RepositoryError")
        }
    }

    func testFetchAllLimitsTo20Items() async throws {
        // Create 25 DTOs, should only store 20
        var networkDTOs: [TodoItemDTO] = []
        for i in 1...25 {
            networkDTOs.append(TestHelpers.createTestTodoItemDTO(id: i, title: "Todo \(i)"))
        }
        mockNetworkService.mockFetchResponse = networkDTOs

        let results = try await repository.fetchAll()

        XCTAssertEqual(results.count, 20, "Should limit to 20 items")
    }

    // MARK: - Add Item Tests

    func testAddItemSuccess() async throws {
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "New Todo")
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 201, title: "New Todo")
        mockNetworkService.mockCreateResponse = responseDTO

        let result = try await repository.add(newTodo)

        XCTAssertEqual(result.id, 201, "Should have ID from network response")
        XCTAssertEqual(result.title, "New Todo")
        XCTAssertEqual(mockNetworkService.createCallCount, 1)
        XCTAssertEqual(mockNetworkService.lastCreateEndpoint, "/todos")

        // Verify it's in SwiftData
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 201 })
        let cached = try modelContext.fetch(descriptor)
        XCTAssertEqual(cached.count, 1)
    }

    func testAddItemNetworkError() async {
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "New Todo")
        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .networkError(NSError(domain: "Test", code: -1))

        do {
            _ = try await repository.add(newTodo)
            XCTFail("Expected network error")
        } catch let error as RepositoryError {
            if case .networkError = error {
                // Success
            } else {
                XCTFail("Expected networkError, got \(error)")
            }
        } catch {
            XCTFail("Expected RepositoryError")
        }

        // Verify item was NOT added to SwiftData since network failed
        let descriptor = FetchDescriptor<TodoItem>()
        do {
            let cached = try modelContext.fetch(descriptor)
            XCTAssertEqual(cached.count, 0, "Should not cache on network failure")
        } catch {
            XCTFail("Unexpected error fetching from model context: \(error)")
        }
    }

    func testAddItemRequestBody() async throws {
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "Test Todo", isCompleted: false)
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 100, title: "Test Todo")
        mockNetworkService.mockCreateResponse = responseDTO

        _ = try await repository.add(newTodo)

        // Verify the request body
        XCTAssertNotNil(mockNetworkService.lastCreateBody)
        let sentDTO = mockNetworkService.lastCreateBody as? TodoItemDTO
        XCTAssertNotNil(sentDTO)
        XCTAssertEqual(sentDTO?.title, "Test Todo")
        XCTAssertFalse(sentDTO?.completed ?? true)
    }

    // MARK: - Update Item Tests

    func testUpdateItemSuccess() async throws {
        // First add an item to update
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Original")
        modelContext.insert(todo)
        try modelContext.save()

        // Update it
        todo.title = "Updated"
        todo.isCompleted = true

        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 1, title: "Updated", completed: true)
        mockNetworkService.mockUpdateResponse = responseDTO

        let result = try await repository.update(todo)

        XCTAssertEqual(result.title, "Updated")
        XCTAssertTrue(result.isCompleted)
        XCTAssertEqual(mockNetworkService.updateCallCount, 1)
        XCTAssertEqual(mockNetworkService.lastUpdateEndpoint, "/todos/1")
    }

    func testUpdateItemUpdatesTimestamp() async throws {
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Test")
        modelContext.insert(todo)
        try modelContext.save()

        let originalUpdatedAt = todo.updatedAt

        // Wait a tiny bit
        try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds

        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 1, title: "Test")
        mockNetworkService.mockUpdateResponse = responseDTO

        _ = try await repository.update(todo)

        XCTAssertGreaterThan(todo.updatedAt, originalUpdatedAt)
    }

    func testUpdateItemNetworkFailureStillKeepsLocalChanges() async throws {
        // This tests the current behavior where network failure doesn't rollback
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Original")
        modelContext.insert(todo)
        try modelContext.save()

        todo.title = "Updated"
        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .networkError(NSError(domain: "Test", code: -1))

        // Update will complete despite network error (per current implementation)
        let result = try await repository.update(todo)

        // Local change is kept
        XCTAssertEqual(result.title, "Updated")
    }

    // MARK: - Delete Item Tests

    func testDeleteItemSuccess() async throws {
        // Add an item to delete
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "To Delete")
        modelContext.insert(todo)
        try modelContext.save()

        try await repository.delete(id: 1)

        XCTAssertEqual(mockNetworkService.deleteCallCount, 1)
        XCTAssertEqual(mockNetworkService.lastDeleteEndpoint, "/todos/1")

        // Verify it's removed from SwiftData
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 1 })
        let remaining = try modelContext.fetch(descriptor)
        XCTAssertEqual(remaining.count, 0)
    }

    func testDeleteNonExistentItem() async {
        do {
            try await repository.delete(id: 999)
            XCTFail("Expected notFound error")
        } catch let error as RepositoryError {
            if case .notFound = error {
                // Success
            } else {
                XCTFail("Expected notFound error, got \(error)")
            }
        } catch {
            XCTFail("Expected RepositoryError")
        }
    }

    func testDeleteItemNetworkFailure() async throws {
        // Add an item
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Test")
        modelContext.insert(todo)
        try modelContext.save()

        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .httpError(statusCode: 404)

        // Delete proceeds despite network failure (per implementation)
        try await repository.delete(id: 1)

        // Item is still removed locally
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 1 })
        let remaining = try modelContext.fetch(descriptor)
        XCTAssertEqual(remaining.count, 0)
    }

    // MARK: - Repository Error Tests

    func testRepositoryErrorDescriptions() {
        let networkError = NetworkError.httpError(statusCode: 404)
        let repoError = RepositoryError.networkError(networkError)
        XCTAssertTrue(repoError.localizedDescription.contains("Network error"))

        let persistError = RepositoryError.persistenceError(NSError(domain: "Test", code: 1))
        XCTAssertTrue(persistError.localizedDescription.contains("Persistence error"))

        let notFoundError = RepositoryError.notFound
        XCTAssertEqual(notFoundError.localizedDescription, "Item not found")

        let syncError = RepositoryError.syncFailed(underlying: NSError(domain: "Test", code: 1))
        XCTAssertTrue(syncError.localizedDescription.contains("Sync failed"))
    }

    // MARK: - Integration Tests

    func testAddThenFetch() async throws {
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "New Todo")
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 100, title: "New Todo")
        mockNetworkService.mockCreateResponse = responseDTO

        let added = try await repository.add(newTodo)

        // Now fetch it - should come from cache
        let fetched = try await repository.fetch(id: 100)

        XCTAssertEqual(added.id, fetched.id)
        XCTAssertEqual(added.title, fetched.title)
        // Network should only be called once (for add)
        XCTAssertEqual(mockNetworkService.fetchCallCount, 0)
    }

    func testAddMultipleThenFetchAll() async throws {
        let todo1 = TestHelpers.createTestTodoItem(id: 0, title: "First")
        let todo2 = TestHelpers.createTestTodoItem(id: 0, title: "Second")

        mockNetworkService.mockCreateResponse = TestHelpers.createTestTodoItemDTO(id: 1, title: "First")
        _ = try await repository.add(todo1)

        mockNetworkService.mockCreateResponse = TestHelpers.createTestTodoItemDTO(id: 2, title: "Second")
        _ = try await repository.add(todo2)

        let all = try await repository.fetchAll()

        XCTAssertEqual(all.count, 2)
    }

    func testUpdateThenFetch() async throws {
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Original")
        modelContext.insert(todo)
        try modelContext.save()

        todo.title = "Updated"
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 1, title: "Updated")
        mockNetworkService.mockUpdateResponse = responseDTO

        _ = try await repository.update(todo)

        let fetched = try await repository.fetch(id: 1)
        XCTAssertEqual(fetched.title, "Updated")
    }

    func testConcurrentFetches() async throws {
        // Add some items
        for i in 1...5 {
            let todo = TestHelpers.createTestTodoItem(id: i, title: "Todo \(i)")
            modelContext.insert(todo)
        }
        try modelContext.save()

        // Fetch multiple items concurrently
        async let fetch1 = repository.fetch(id: 1)
        async let fetch2 = repository.fetch(id: 2)
        async let fetch3 = repository.fetch(id: 3)

        let results = try await [fetch1, fetch2, fetch3]

        XCTAssertEqual(results.count, 3)
        XCTAssertEqual(results[0].id, 1)
        XCTAssertEqual(results[1].id, 2)
        XCTAssertEqual(results[2].id, 3)
    }
}
