import SwiftUI
import SwiftData

@main
struct TodoApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            TodoItem.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}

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
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text("Error")
                            .font(.headline)
                        Text(error)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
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
                            TodoItemRow(todo: todo, repository: repository)
                        }
                    }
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
                // Initialize repository
                repository = Repository(
                    modelContext: modelContext,
                    baseURL: "https://api.example.com"  // Replace with your API base URL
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
            todoItems = try await repository.todoItems.fetchAll()
        } catch let error as RepositoryError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "An unexpected error occurred: \(error.localizedDescription)"
        }

        isLoading = false
    }

    private func addTodo() async {
        guard let repository = repository, !newTodoTitle.isEmpty else { return }

        isLoading = true
        errorMessage = nil

        let newTodo = TodoItem(title: newTodoTitle)

        do {
            let addedTodo = try await repository.todoItems.add(newTodo)
            todoItems.insert(addedTodo, at: 0)
            newTodoTitle = ""
            showingAddSheet = false
        } catch let error as RepositoryError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Failed to add todo: \(error.localizedDescription)"
        }

        isLoading = false
    }
}

struct TodoItemRow: View {
    let todo: TodoItem
    let repository: Repository?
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
            }
            .disabled(isUpdating)

            VStack(alignment: .leading) {
                Text(todo.title)
                    .strikethrough(todo.isCompleted)
                Text(todo.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isUpdating {
                ProgressView()
                    .scaleEffect(0.8)
            }
        }
    }

    private func toggleCompletion() async {
        guard let repository = repository else { return }

        isUpdating = true
        todo.isCompleted.toggle()

        do {
            _ = try await repository.todoItems.update(todo)
        } catch {
            // Revert on error
            todo.isCompleted.toggle()
            print("Failed to update todo: \(error.localizedDescription)")
        }

        isUpdating = false
    }
}

struct AddTodoSheet: View {
    @Binding var isPresented: Bool
    @Binding var newTodoTitle: String
    let onAdd: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Todo title", text: $newTodoTitle)
                }
            }
            .navigationTitle("New Todo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                        newTodoTitle = ""
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        onAdd()
                    }
                    .disabled(newTodoTitle.isEmpty)
                }
            }
        }
    }
}
