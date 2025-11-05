import Foundation
import SwiftData

@Model
final class TodoItem {
    @Attribute(.unique) var id: Int
    var userId: Int
    var title: String
    var isCompleted: Bool
    var createdAt: Date
    var updatedAt: Date

    init(id: Int = 0, userId: Int = 1, title: String, isCompleted: Bool = false, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.userId = userId
        self.title = title
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

// DTO for network communication with JSONPlaceholder
struct TodoItemDTO: Codable {
    let id: Int?
    let userId: Int
    let title: String
    let completed: Bool

    func toModel() -> TodoItem {
        TodoItem(
            id: id ?? 0,
            userId: userId,
            title: title,
            isCompleted: completed
        )
    }
}

extension TodoItem {
    func toDTO() -> TodoItemDTO {
        TodoItemDTO(
            id: id > 0 ? id : nil,
            userId: userId,
            title: title,
            completed: isCompleted
        )
    }
}
