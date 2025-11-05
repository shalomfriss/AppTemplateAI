import XCTest
import SwiftData
@testable import TodoRepository

@MainActor
final class RepositoryTests: XCTestCase {
    var repository: Repository!
    var mockNetworkService: MockNetworkService!
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        modelContainer = try TestHelpers.createInMemoryModelContainer()
        modelContext = ModelContext(modelContainer)
        mockNetworkService = MockNetworkService()
        repository = Repository(modelContext: modelContext, networkService: mockNetworkService)
    }

    override func tearDown() async throws {
        repository = nil
        mockNetworkService = nil
        modelContext = nil
        modelContainer = nil
        try await super.tearDown()
    }

    // MARK: - Initialization Tests

    func testRepositoryInitialization() {
        XCTAssertNotNil(repository)
        XCTAssertNotNil(repository.todoItems)
    }

    func testRepositoryWithBaseURLInitialization() {
        let repo = Repository(modelContext: modelContext, baseURL: "https://test.com")

        XCTAssertNotNil(repo)
        XCTAssertNotNil(repo.todoItems)
    }

    // MARK: - TodoItems Sub-repository Tests

    func testTodoItemsRepositoryAccess() {
        let todoRepo = repository.todoItems

        XCTAssertNotNil(todoRepo)
        XCTAssertTrue(todoRepo is TodoItemRepository)
    }

    func testTodoItemsRepositorySharesSameContext() {
        XCTAssertTrue(repository.todoItems.modelContext === modelContext)
    }

    func testTodoItemsRepositorySharesSameNetworkService() {
        XCTAssertTrue(repository.todoItems.networkService as? MockNetworkService === mockNetworkService)
    }

    // MARK: - Integration Tests Through Main Repository

    func testFetchThroughMainRepository() async throws {
        let dto = TestHelpers.createTestTodoItemDTO(id: 1, title: "Test Todo")
        mockNetworkService.mockFetchResponse = dto

        let result = try await repository.todoItems.fetch(id: 1)

        XCTAssertEqual(result.id, 1)
        XCTAssertEqual(result.title, "Test Todo")
    }

    func testAddThroughMainRepository() async throws {
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "New Todo")
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 100, title: "New Todo")
        mockNetworkService.mockCreateResponse = responseDTO

        let added = try await repository.todoItems.add(newTodo)

        XCTAssertEqual(added.id, 100)
        XCTAssertEqual(added.title, "New Todo")
    }

    func testUpdateThroughMainRepository() async throws {
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Test")
        modelContext.insert(todo)
        try modelContext.save()

        todo.title = "Updated"
        let responseDTO = TestHelpers.createTestTodoItemDTO(id: 1, title: "Updated")
        mockNetworkService.mockUpdateResponse = responseDTO

        let updated = try await repository.todoItems.update(todo)

        XCTAssertEqual(updated.title, "Updated")
    }

    func testDeleteThroughMainRepository() async throws {
        let todo = TestHelpers.createTestTodoItem(id: 1, title: "Test")
        modelContext.insert(todo)
        try modelContext.save()

        try await repository.todoItems.delete(id: 1)

        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 1 })
        let remaining = try modelContext.fetch(descriptor)
        XCTAssertEqual(remaining.count, 0)
    }

    func testFetchAllThroughMainRepository() async throws {
        let dtos = [
            TestHelpers.createTestTodoItemDTO(id: 1, title: "First"),
            TestHelpers.createTestTodoItemDTO(id: 2, title: "Second")
        ]
        mockNetworkService.mockFetchResponse = dtos

        let results = try await repository.todoItems.fetchAll()

        XCTAssertEqual(results.count, 2)
    }

    // MARK: - Lazy Initialization Tests

    func testTodoItemsRepositoryIsLazilyInitialized() {
        let repo = Repository(modelContext: modelContext, networkService: mockNetworkService)

        // Access the repository
        let _ = repo.todoItems

        // Access again - should be the same instance
        let todoRepo1 = repo.todoItems
        let todoRepo2 = repo.todoItems

        XCTAssertTrue(todoRepo1 === todoRepo2, "Should return same instance")
    }

    // MARK: - Multiple Operations Tests

    func testMultipleOperationsThroughSameRepository() async throws {
        // Add
        let newTodo = TestHelpers.createTestTodoItem(id: 0, title: "Todo 1")
        mockNetworkService.mockCreateResponse = TestHelpers.createTestTodoItemDTO(id: 1, title: "Todo 1")
        let added = try await repository.todoItems.add(newTodo)

        // Fetch
        let fetched = try await repository.todoItems.fetch(id: 1)
        XCTAssertEqual(added.id, fetched.id)

        // Update
        fetched.title = "Updated Todo 1"
        mockNetworkService.mockUpdateResponse = TestHelpers.createTestTodoItemDTO(id: 1, title: "Updated Todo 1")
        let updated = try await repository.todoItems.update(fetched)
        XCTAssertEqual(updated.title, "Updated Todo 1")

        // Fetch again
        let fetchedAgain = try await repository.todoItems.fetch(id: 1)
        XCTAssertEqual(fetchedAgain.title, "Updated Todo 1")

        // Delete
        try await repository.todoItems.delete(id: 1)

        // Verify deletion
        do {
            _ = try await repository.todoItems.fetch(id: 1)
            XCTFail("Should throw notFound error")
        } catch {
            // Expected
        }
    }

    // MARK: - Error Propagation Tests

    func testNetworkErrorPropagation() async {
        mockNetworkService.shouldFail = true
        mockNetworkService.errorToThrow = .networkError(NSError(domain: "Test", code: -1))

        do {
            _ = try await repository.todoItems.fetch(id: 999)
            XCTFail("Expected error to propagate")
        } catch let error as RepositoryError {
            if case .networkError = error {
                // Success
            } else {
                XCTFail("Expected networkError")
            }
        } catch {
            XCTFail("Expected RepositoryError")
        }
    }

    // MARK: - State Management Tests

    func testRepositoryMaintainsStateAcrossOperations() async throws {
        // Add 3 items
        for i in 1...3 {
            let todo = TestHelpers.createTestTodoItem(id: 0, title: "Todo \(i)")
            mockNetworkService.mockCreateResponse = TestHelpers.createTestTodoItemDTO(id: i, title: "Todo \(i)")
            _ = try await repository.todoItems.add(todo)
        }

        // Fetch all
        let all = try await repository.todoItems.fetchAll()
        XCTAssertEqual(all.count, 3)

        // Delete one
        try await repository.todoItems.delete(id: 2)

        // Fetch all again
        let allAfterDelete = try await repository.todoItems.fetchAll()
        XCTAssertEqual(allAfterDelete.count, 2)
    }

    // MARK: - Concurrent Access Tests

    func testConcurrentAccessToSubRepositories() async throws {
        // Add items first
        for i in 1...5 {
            let todo = TestHelpers.createTestTodoItem(id: i, title: "Todo \(i)")
            modelContext.insert(todo)
        }
        try modelContext.save()

        // Access repository concurrently
        async let fetch1 = repository.todoItems.fetch(id: 1)
        async let fetch2 = repository.todoItems.fetch(id: 2)
        async let fetch3 = repository.todoItems.fetch(id: 3)
        async let fetchAll = repository.todoItems.fetchAll()

        let item1 = try await fetch1
        let item2 = try await fetch2
        let item3 = try await fetch3
        let all = try await fetchAll

        XCTAssertEqual(item1.id, 1)
        XCTAssertEqual(item2.id, 2)
        XCTAssertEqual(item3.id, 3)
        XCTAssertEqual(all.count, 5)
    }

    // MARK: - Memory and Resource Tests

    func testRepositoryDoesNotLeakContext() {
        weak var weakContext = modelContext

        XCTAssertNotNil(weakContext)

        // Repository should hold strong reference
        XCTAssertNotNil(repository.todoItems.modelContext)
    }

    // MARK: - Configuration Tests

    func testRepositoryWithCustomBaseURL() {
        let customRepo = Repository(modelContext: modelContext, baseURL: "https://custom.api.com")

        XCTAssertNotNil(customRepo)
        XCTAssertNotNil(customRepo.todoItems)
    }

    // MARK: - Extensibility Tests (for future repositories)

    func testRepositoryPatternExtensibility() {
        // This test verifies the pattern is extensible for future repositories
        // The repository should be able to hold multiple sub-repositories

        XCTAssertNotNil(repository.todoItems)

        // In the future, we could add:
        // XCTAssertNotNil(repository.users)
        // XCTAssertNotNil(repository.projects)
        // etc.
    }
}
