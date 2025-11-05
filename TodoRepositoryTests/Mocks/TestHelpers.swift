import Foundation
import SwiftData
@testable import TodoRepository

@MainActor
class TestHelpers {
    static func createInMemoryModelContainer() throws -> ModelContainer {
        let schema = Schema([TodoItem.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static func createTestTodoItem(id: Int = 1, title: String = "Test Todo", isCompleted: Bool = false) -> TodoItem {
        TodoItem(id: id, userId: 1, title: title, isCompleted: isCompleted)
    }

    static func createTestTodoItemDTO(id: Int? = 1, title: String = "Test Todo", completed: Bool = false) -> TodoItemDTO {
        TodoItemDTO(id: id, userId: 1, title: title, completed: completed)
    }
}
