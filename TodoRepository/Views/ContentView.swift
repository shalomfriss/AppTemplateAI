import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var repository: Repository?
    @State private var todoItems: [TodoItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingAddSheet = false
    @State private var newTodoTitle = ""

    var body: some View {
        NavigationStack {
            VStack {
                if isLoading {
                    ProgressView("Loading...")
                        .padding()
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 50))
                            .foregroundColor(.orange)
                        Text("Error")
                            .font(.headline)
                        Text(error)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                        Button("Retry") {
                            Task {
                                await loadTodos()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else if todoItems.isEmpty {
                    ContentUnavailableView(
                        "No Todos",
                        systemImage: "checkmark.circle",
                        description: Text("Add your first todo to get started")
                    )
                } else {
                    List {
                        ForEach(todoItems) { todo in
                            TodoItemRow(todo: todo, repository: repository, onDelete: {
                                Task {
                                    await deleteTodo(todo)
                                }
                            })
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Todos")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddSheet = true }) {
                        Label("Add Todo", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        Task {
                            await loadTodos()
                        }
                    }) {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(isLoading)
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddTodoSheet(
                    isPresented: $showingAddSheet,
                    newTodoTitle: $newTodoTitle,
                    onAdd: {
                        Task {
                            await addTodo()
                        }
                    }
                )
            }
            .task {
                // Initialize repository with JSONPlaceholder
                repository = Repository(
                    modelContext: modelContext,
                    baseURL: "https://jsonplaceholder.typicode.com"
                )
                await loadTodos()
            }
        }
    }

    private func loadTodos() async {
        guard let repository = repository else { return }

        isLoading = true
        errorMessage = nil

        do {
            let items = try await repository.todoItems.fetchAll()
            // Update on main thread
            await MainActor.run {
                todoItems = items
            }
        } catch let error as RepositoryError {
            await MainActor.run {
                errorMessage = error.localizedDescription
            }
        } catch {
            await MainActor.run {
                errorMessage = "An unexpected error occurred: \(error.localizedDescription)"
            }
        }

        await MainActor.run {
            isLoading = false
        }
    }

    private func addTodo() async {
        guard let repository = repository, !newTodoTitle.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        let newTodo = TodoItem(title: newTodoTitle)

        do {
            let addedTodo = try await repository.todoItems.add(newTodo)
            await MainActor.run {
                todoItems.insert(addedTodo, at: 0)
                newTodoTitle = ""
                showingAddSheet = false
            }
        } catch let error as RepositoryError {
            await MainActor.run {
                errorMessage = error.localizedDescription
                showingAddSheet = false
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to add todo: \(error.localizedDescription)"
                showingAddSheet = false
            }
        }

        await MainActor.run {
            isLoading = false
        }
    }

    private func deleteTodo(_ todo: TodoItem) async {
        guard let repository = repository else { return }

        // Optimistically remove from UI
        if let index = todoItems.firstIndex(where: { $0.id == todo.id }) {
            todoItems.remove(at: index)
        }

        do {
            try await repository.todoItems.delete(id: todo.id)
        } catch {
            // Revert on error
            await loadTodos()
            await MainActor.run {
                errorMessage = "Failed to delete todo: \(error.localizedDescription)"
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: TodoItem.self, inMemory: true)
}
