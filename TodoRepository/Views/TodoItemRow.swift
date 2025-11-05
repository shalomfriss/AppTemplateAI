import SwiftUI

struct TodoItemRow: View {
    let todo: TodoItem
    let repository: Repository?
    let onDelete: () -> Void
    @State private var isUpdating = false

    var body: some View {
        HStack {
            Button(action: {
                Task {
                    await toggleCompletion()
                }
            }) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(todo.isCompleted ? .green : .gray)
                    .font(.title3)
            }
            .disabled(isUpdating)
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(todo.title)
                    .strikethrough(todo.isCompleted)
                    .foregroundColor(todo.isCompleted ? .secondary : .primary)

                HStack {
                    Text("ID: \(todo.id)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text("•")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(todo.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            if isUpdating {
                ProgressView()
                    .scaleEffect(0.8)
            }
        }
        .padding(.vertical, 4)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private func toggleCompletion() async {
        guard let repository = repository else { return }

        isUpdating = true
        let previousState = todo.isCompleted
        todo.isCompleted.toggle()

        do {
            _ = try await repository.todoItems.update(todo)
        } catch {
            // Revert on error
            todo.isCompleted = previousState
            print("Failed to update todo: \(error.localizedDescription)")
        }

        isUpdating = false
    }
}
