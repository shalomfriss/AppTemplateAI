# TodoRepository - SwiftUI + SwiftData Network Caching Layer

A production-ready iOS app demonstrating a repository pattern with SwiftData for local caching and network synchronization using JSONPlaceholder API.

## 🚀 Quick Start

### Open and Run

1. Open the project:
   ```bash
   open TodoRepository.xcodeproj
   ```

2. Select a simulator or device in Xcode

3. Press `Cmd + R` to build and run

That's it! The app will start fetching todos from JSONPlaceholder.

## 🎯 Features

- **Local-First Architecture**: SwiftData checked first, network as fallback
- **Free Test API**: Uses JSONPlaceholder (https://jsonplaceholder.typicode.com)
- **Automatic Sync**: Background sync keeps data fresh
- **Offline Support**: Works with cached data when offline
- **Error Handling**: Comprehensive error handling with user feedback
- **Modern SwiftUI**: Latest SwiftUI patterns and best practices
- **iOS 17+**: Uses SwiftData with @Model macro

## 📱 What You Can Do

### Fetch Todos
- Opens with automatic fetch from network
- First 20 todos are cached locally
- Swipe down to refresh

### Add Todo
- Tap the `+` button
- Enter a title
- Syncs to network and saves locally
- Automatically rolls back on failure

### Toggle Completion
- Tap the circle icon to mark complete/incomplete
- Updates locally first, then syncs to network

### Delete Todo
- Swipe left on any todo
- Tap Delete
- Removes from local storage and network

## 🏗️ Architecture

```
TodoRepository/
├── TodoRepositoryApp.swift          # App entry point
├── Models/
│   └── TodoItem.swift               # SwiftData model + DTO
├── Services/
│   └── NetworkService.swift         # Network layer
├── Repositories/
│   ├── RepositoryError.swift        # Error types
│   ├── RepositoryProtocol.swift     # Base protocol
│   ├── TodoItemRepository.swift     # Todo implementation
│   └── Repository.swift             # Main coordinator
└── Views/
    ├── ContentView.swift            # Main view
    ├── TodoItemRow.swift            # Todo row component
    └── AddTodoSheet.swift           # Add todo sheet
```

## 🔄 How It Works

### Fetch Flow
```
User opens app
    ↓
Check SwiftData
    ↓
Found? → Return immediately
    ↓
Not found? → Fetch from JSONPlaceholder
    ↓
Store in SwiftData
    ↓
Return to user
```

### Add Flow
```
User creates todo
    ↓
Send to JSONPlaceholder
    ↓
Success? → Save to SwiftData
    ↓
Failure? → Show error (no local save)
    ↓
Return to user
```

## 🌐 API Details

**Base URL**: `https://jsonplaceholder.typicode.com`

Endpoints used:
- `GET /todos` - Fetch all todos
- `GET /todos/:id` - Fetch single todo
- `POST /todos` - Create new todo
- `PUT /todos/:id` - Update todo
- `DELETE /todos/:id` - Delete todo

**Note**: JSONPlaceholder is a fake REST API. POST/PUT/DELETE requests appear to work but don't actually persist. Perfect for testing!

## 📦 Data Model

### TodoItem (SwiftData)
```swift
@Model
final class TodoItem {
    var id: Int              // Unique ID
    var userId: Int          // User ID from API
    var title: String        // Todo title
    var isCompleted: Bool    // Completion status
    var createdAt: Date      // Local creation time
    var updatedAt: Date      // Local update time
}
```

### TodoItemDTO (Network)
```swift
struct TodoItemDTO: Codable {
    let id: Int?
    let userId: Int
    let title: String
    let completed: Bool
}
```

## 🔧 Configuration

### Change API Base URL

In `ContentView.swift`, line 86:
```swift
repository = Repository(
    modelContext: modelContext,
    baseURL: "https://your-api.com"  // Change this
)
```

### Adjust Fetch Limit

In `TodoItemRepository.swift`, line 67:
```swift
let items = dtos.prefix(20).map { $0.toModel() }  // Change 20 to your limit
```

## 🧪 Testing

### Test Network Errors
1. Turn on Airplane Mode
2. Try to add a todo
3. See error handling in action

### Test Caching
1. Load todos (fetches from network)
2. Turn on Airplane Mode
3. Close and reopen app
4. Todos load from SwiftData cache

### Test Background Sync
1. Load todos
2. Don't close the app
3. Wait a few seconds
4. Data syncs in background

## 🛠️ Extending the Project

### Add a New Repository

1. Create a new model:
```swift
@Model
final class User {
    var id: Int
    var name: String
    // ...
}
```

2. Create a repository:
```swift
@MainActor
final class UserRepository: RepositoryProtocol {
    typealias Model = User
    typealias DTO = UserDTO
    // Implement fetch, add, update, delete
}
```

3. Add to main Repository:
```swift
@MainActor
final class Repository {
    // ...
    private(set) lazy var users: UserRepository = {
        UserRepository(modelContext: modelContext, networkService: networkService)
    }()
}
```

## 📋 Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+

## 🎓 Learning Points

This project demonstrates:
- SwiftData with `@Model` macro
- Repository pattern
- Network layer abstraction
- Error handling strategies
- Async/await networking
- SwiftUI data flow
- MVVM-like architecture
- Optimistic UI updates

## 🐛 Known Limitations

- JSONPlaceholder is read-only, so POST/PUT/DELETE return success but don't persist
- Background sync is simple and doesn't handle conflicts
- No authentication (JSONPlaceholder is public)
- Limited to 20 todos to avoid overwhelming local storage

## 📝 License

Free to use for learning and personal projects.

## 🤝 Contributing

This is a demo project. Feel free to fork and adapt to your needs!

## 📚 Resources

- [SwiftData Documentation](https://developer.apple.com/documentation/swiftdata)
- [JSONPlaceholder Guide](https://jsonplaceholder.typicode.com/guide/)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)

---

**Built with ❤️ using SwiftUI and SwiftData**
