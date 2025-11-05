import XCTest
import SwiftData
@testable import TodoRepository

@MainActor
final class TodoItemTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        modelContainer = try TestHelpers.createInMemoryModelContainer()
        modelContext = ModelContext(modelContainer)
    }

    override func tearDown() async throws {
        modelContainer = nil
        modelContext = nil
        try await super.tearDown()
    }

    // MARK: - Initialization Tests

    func testTodoItemInitialization() {
        let todo = TodoItem(id: 1, userId: 1, title: "Test Todo", isCompleted: false)

        XCTAssertEqual(todo.id, 1)
        XCTAssertEqual(todo.userId, 1)
        XCTAssertEqual(todo.title, "Test Todo")
        XCTAssertFalse(todo.isCompleted)
        XCTAssertNotNil(todo.createdAt)
        XCTAssertNotNil(todo.updatedAt)
    }

    func testTodoItemDefaultValues() {
        let todo = TodoItem(title: "Test")

        XCTAssertEqual(todo.id, 0)
        XCTAssertEqual(todo.userId, 1)
        XCTAssertFalse(todo.isCompleted)
    }

    // MARK: - DTO Conversion Tests

    func testToDTOConversion() {
        let todo = TodoItem(id: 42, userId: 1, title: "Test Todo", isCompleted: true)
        let dto = todo.toDTO()

        XCTAssertEqual(dto.id, 42)
        XCTAssertEqual(dto.userId, 1)
        XCTAssertEqual(dto.title, "Test Todo")
        XCTAssertTrue(dto.completed)
    }

    func testToDTOConversionWithZeroId() {
        let todo = TodoItem(id: 0, userId: 1, title: "Test Todo", isCompleted: false)
        let dto = todo.toDTO()

        XCTAssertNil(dto.id)
        XCTAssertEqual(dto.title, "Test Todo")
    }

    func testFromDTOConversion() {
        let dto = TodoItemDTO(id: 99, userId: 2, title: "DTO Todo", completed: true)
        let todo = dto.toModel()

        XCTAssertEqual(todo.id, 99)
        XCTAssertEqual(todo.userId, 2)
        XCTAssertEqual(todo.title, "DTO Todo")
        XCTAssertTrue(todo.isCompleted)
    }

    func testFromDTOConversionWithNilId() {
        let dto = TodoItemDTO(id: nil, userId: 1, title: "New Todo", completed: false)
        let todo = dto.toModel()

        XCTAssertEqual(todo.id, 0)
        XCTAssertEqual(todo.title, "New Todo")
        XCTAssertFalse(todo.isCompleted)
    }

    // MARK: - SwiftData Persistence Tests

    func testInsertTodoItem() throws {
        let todo = TodoItem(id: 1, title: "Persistent Todo")
        modelContext.insert(todo)
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>()
        let items = try modelContext.fetch(descriptor)

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.title, "Persistent Todo")
    }

    func testDeleteTodoItem() throws {
        let todo = TodoItem(id: 1, title: "To Be Deleted")
        modelContext.insert(todo)
        try modelContext.save()

        modelContext.delete(todo)
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>()
        let items = try modelContext.fetch(descriptor)

        XCTAssertEqual(items.count, 0)
    }

    func testUpdateTodoItem() throws {
        let todo = TodoItem(id: 1, title: "Original Title")
        modelContext.insert(todo)
        try modelContext.save()

        todo.title = "Updated Title"
        todo.isCompleted = true
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 1 })
        let items = try modelContext.fetch(descriptor)

        XCTAssertEqual(items.first?.title, "Updated Title")
        XCTAssertTrue(items.first?.isCompleted ?? false)
    }

    func testUniqueIdConstraint() throws {
        let todo1 = TodoItem(id: 1, title: "First")
        let todo2 = TodoItem(id: 1, title: "Second")

        modelContext.insert(todo1)
        modelContext.insert(todo2)
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == 1 })
        let items = try modelContext.fetch(descriptor)

        // SwiftData unique constraint should keep only one
        XCTAssertEqual(items.count, 1)
    }

    // MARK: - DTO Codable Tests

    func testDTOEncoding() throws {
        let dto = TodoItemDTO(id: 123, userId: 1, title: "Test", completed: true)
        let encoder = JSONEncoder()
        let data = try encoder.encode(dto)

        XCTAssertFalse(data.isEmpty)

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(json?["id"] as? Int, 123)
        XCTAssertEqual(json?["title"] as? String, "Test")
        XCTAssertEqual(json?["completed"] as? Bool, true)
    }

    func testDTODecoding() throws {
        let json = """
        {
            "id": 456,
            "userId": 2,
            "title": "Decoded Todo",
            "completed": false
        }
        """
        let data = json.data(using: .utf8)!
        let decoder = JSONDecoder()
        let dto = try decoder.decode(TodoItemDTO.self, from: data)

        XCTAssertEqual(dto.id, 456)
        XCTAssertEqual(dto.userId, 2)
        XCTAssertEqual(dto.title, "Decoded Todo")
        XCTAssertFalse(dto.completed)
    }

    func testDTODecodingWithNilId() throws {
        let json = """
        {
            "userId": 1,
            "title": "New Todo",
            "completed": false
        }
        """
        let data = json.data(using: .utf8)!
        let decoder = JSONDecoder()
        let dto = try decoder.decode(TodoItemDTO.self, from: data)

        XCTAssertNil(dto.id)
        XCTAssertEqual(dto.title, "New Todo")
    }

    // MARK: - Query Tests

    func testFetchByPredicate() throws {
        let todo1 = TodoItem(id: 1, title: "First", isCompleted: false)
        let todo2 = TodoItem(id: 2, title: "Second", isCompleted: true)
        let todo3 = TodoItem(id: 3, title: "Third", isCompleted: false)

        modelContext.insert(todo1)
        modelContext.insert(todo2)
        modelContext.insert(todo3)
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { $0.isCompleted == false }
        )
        let incompleteTodos = try modelContext.fetch(descriptor)

        XCTAssertEqual(incompleteTodos.count, 2)
    }

    func testFetchWithSorting() throws {
        let todo1 = TodoItem(id: 3, title: "Third")
        let todo2 = TodoItem(id: 1, title: "First")
        let todo3 = TodoItem(id: 2, title: "Second")

        modelContext.insert(todo1)
        modelContext.insert(todo2)
        modelContext.insert(todo3)
        try modelContext.save()

        let descriptor = FetchDescriptor<TodoItem>(
            sortBy: [SortDescriptor(\.id, order: .forward)]
        )
        let sortedTodos = try modelContext.fetch(descriptor)

        XCTAssertEqual(sortedTodos[0].id, 1)
        XCTAssertEqual(sortedTodos[1].id, 2)
        XCTAssertEqual(sortedTodos[2].id, 3)
    }
}
