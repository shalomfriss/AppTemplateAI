# SwiftUI + SwiftData Repository Pattern

A robust network and local caching layer using SwiftData as a single source of truth.

## Architecture Overview

This implementation follows the Repository pattern with SwiftData for local persistence and network synchronization:

```
┌─────────────┐
│  SwiftUI    │
│   Views     │
└──────┬──────┘
       │
       ▼
┌─────────────────────┐
│   Repository        │  ◄── Single Source of Truth
│   Coordinator       │
└──────┬──────────────┘
       │
       ├───────────────┬───────────────┐
       ▼               ▼               ▼
┌─────────────┐ ┌─────────────┐ ┌─────────────┐
│ TodoItem    │ │   User      │ │   Other     │
│ Repository  │ │ Repository  │ │ Repository  │
└──┬──────┬───┘ └─────────────┘ └─────────────┘
   │      │
   ▼      ▼
┌──────┐ ┌──────┐
│SwiftData│ │Network│
└──────┘ ┘└──────┘
```

## Features

- **Local-First Architecture**: SwiftData is checked first for all read operations
- **Automatic Network Sync**: If data isn't local, it's fetched from the network and cached
- **Optimistic Updates**: Write operations update local storage first, then sync to network
- **Automatic Rollback**: If network sync fails, local changes are rolled back
- **Type-Safe**: Strongly typed repositories with protocols
- **Error Handling**: Comprehensive error types for all failure scenarios

## File Structure

```
Models/
  └── TodoItem.swift          # SwiftData model + DTO

Services/
  └── NetworkService.swift    # Network layer with error handling

Repositories/
  ├── RepositoryError.swift   # Error types
  ├── RepositoryProtocol.swift # Base protocol
  ├── TodoItemRepository.swift # TodoItem implementation
  └── Repository.swift        # Main coordinator

ExampleApp.swift             # SwiftUI example usage
```

## How It Works

### Fetch Operation Flow

1. **Check Local First**: Query SwiftData for the item
2. **Return if Found**: If item exists locally, return it immediately
3. **Network Fallback**: If not found, fetch from network
4. **Cache Result**: Store network response in SwiftData for future use

```swift
// User calls
let todo = try await repository.todoItems.fetch(id: someId)

// Flow:
// 1. Check SwiftData
// 2. If not found → fetch from network
// 3. Store in SwiftData
// 4. Return item
```

### Add Operation Flow

1. **Insert Locally First**: Add item to SwiftData immediately
2. **Sync to Network**: Send create request to backend
3. **On Success**: Keep the item (already in SwiftData)
4. **On Failure**: Remove from SwiftData and throw error

```swift
// User calls
let newTodo = TodoItem(title: "Buy milk")
let added = try await repository.todoItems.add(newTodo)

// Flow:
// 1. Insert into SwiftData
// 2. Call network API
// 3a. Success → keep in SwiftData
// 3b. Failure → remove from SwiftData, throw error
```

## Usage

### 1. Setup in Your App

```swift
@main
struct YourApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([TodoItem.self])
        let modelConfiguration = ModelConfiguration(schema: schema)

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
```

### 2. Initialize Repository

```swift
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var repository: Repository?

    var body: some View {
        // ... your UI
        .task {
            repository = Repository(
                modelContext: modelContext,
                baseURL: "https://api.yourapp.com"
            )
        }
    }
}
```

### 3. Fetch Items

```swift
// Fetch all items (checks local first, then network if empty)
let todos = try await repository.todoItems.fetchAll()

// Fetch specific item by ID
let todo = try await repository.todoItems.fetch(id: todoId)
```

### 4. Add Items

```swift
let newTodo = TodoItem(title: "Complete project")

do {
    let addedTodo = try await repository.todoItems.add(newTodo)
    // Success: item is in SwiftData and synced to network
} catch let error as RepositoryError {
    // Failed: item was rolled back from SwiftData
    print("Error: \(error.localizedDescription)")
}
```

### 5. Update Items

```swift
todo.isCompleted = true

do {
    let updated = try await repository.todoItems.update(todo)
    // Success: changes saved locally and synced
} catch {
    // Failed: revert your UI changes
    todo.isCompleted = false
}
```

### 6. Delete Items

```swift
try await repository.todoItems.delete(id: todoId)
```

## Error Handling

The system provides specific error types:

```swift
enum RepositoryError: Error {
    case networkError(NetworkError)      // Network issues
    case persistenceError(Error)         // SwiftData issues
    case notFound                        // Item doesn't exist
    case syncFailed(underlying: Error)   // Sync to network failed
    case unknown(Error)                  // Unexpected errors
}
```

Example error handling:

```swift
do {
    let todo = try await repository.todoItems.add(newTodo)
} catch let error as RepositoryError {
    switch error {
    case .networkError(let netError):
        // Handle network-specific errors
        showAlert("Network error: \(netError.localizedDescription)")
    case .syncFailed(let underlying):
        // Handle sync failures (item was rolled back)
        showAlert("Couldn't sync: \(underlying.localizedDescription)")
    default:
        showAlert(error.localizedDescription)
    }
}
```

## Adding New Repositories

To add a new entity type:

1. **Create the SwiftData Model**:

```swift
@Model
final class User {
    @Attribute(.unique) var id: UUID
    var name: String
    // ... other properties
}

struct UserDTO: Codable {
    let id: UUID
    let name: String

    func toModel() -> User { /* ... */ }
}
```

2. **Create the Repository**:

```swift
@MainActor
final class UserRepository: RepositoryProtocol {
    typealias Model = User
    typealias DTO = UserDTO

    let modelContext: ModelContext
    let networkService: NetworkServiceProtocol

    // Implement fetch, add, update, delete methods
}
```

3. **Add to Main Repository**:

```swift
@MainActor
final class Repository {
    // ... existing code

    private(set) lazy var users: UserRepository = {
        UserRepository(modelContext: modelContext, networkService: networkService)
    }()
}
```

## Configuration

Update the base URL in your app:

```swift
repository = Repository(
    modelContext: modelContext,
    baseURL: "https://your-api.com"  // Your API endpoint
)
```

Network endpoints follow REST conventions:
- Fetch all: `GET /todos`
- Fetch one: `GET /todos/{id}`
- Create: `POST /todos`
- Update: `PUT /todos/{id}`
- Delete: `DELETE /todos/{id}`

## Best Practices

1. **Always handle errors**: Network calls can fail, handle `RepositoryError`
2. **Use Task for async operations**: Wrap repository calls in `Task { }`
3. **Update UI optimistically**: Update local state, then sync to network
4. **Revert on failure**: If network sync fails, revert UI changes
5. **Use @MainActor**: Keep UI updates on the main thread

## Testing

You can inject a mock `NetworkServiceProtocol` for testing:

```swift
class MockNetworkService: NetworkServiceProtocol {
    // Implement mock responses
}

let repository = Repository(
    modelContext: testContext,
    networkService: MockNetworkService()
)
```

## License

Feel free to use this in your projects!
