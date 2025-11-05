# 🚀 Quick Start Guide

## Open the Project

```bash
cd /Users/206845153/Desktop/code/claude
open TodoRepository.xcodeproj
```

## Run the App

1. **Select a target**: Choose any iOS simulator (iPhone 15 recommended) or a physical device
2. **Build and Run**: Press `Cmd + R` or click the Play button
3. **Watch it work**: The app will automatically fetch todos from JSONPlaceholder API

## What You'll See

### First Launch
- App fetches first 20 todos from https://jsonplaceholder.typicode.com
- Todos are cached in SwiftData locally
- List displays with completion status

### Try These Features

**Add a Todo** (Tap + button)
- Enter a title like "Test my app"
- Taps Add
- Syncs to network, then saves locally
- Shows at top of list

**Mark Complete** (Tap circle icon)
- Changes from circle to checkmark
- Strikes through text
- Updates locally first, syncs to network

**Delete** (Swipe left)
- Swipe left on any todo
- Tap Delete
- Removes from both local and network

**Refresh** (Tap refresh icon)
- Re-fetches from network
- Updates local cache

## Test Offline Mode

1. Load the app (fetches todos)
2. Turn on Airplane Mode
3. Close the app completely
4. Reopen the app
5. **Result**: Todos load from SwiftData cache!

## Architecture Highlights

### Single Source of Truth
```swift
// Initialize once
let repository = Repository(
    modelContext: modelContext,
    baseURL: "https://jsonplaceholder.typicode.com"
)

// Access sub-repositories
repository.todoItems.fetchAll()
repository.todoItems.add(newTodo)
```

### Automatic Caching
- **Fetch**: Checks SwiftData → Falls back to network → Caches result
- **Add**: Syncs to network → Saves locally → Rolls back on error
- **Update**: Saves locally → Syncs to network
- **Delete**: Removes locally → Syncs deletion

## Project Structure

```
TodoRepository/
├── TodoRepositoryApp.swift          # Entry point
├── Models/
│   └── TodoItem.swift               # SwiftData model
├── Services/
│   └── NetworkService.swift         # HTTP client
├── Repositories/
│   ├── Repository.swift             # Main coordinator ⭐
│   ├── TodoItemRepository.swift     # Todo logic
│   ├── RepositoryProtocol.swift     # Base protocol
│   └── RepositoryError.swift        # Error types
└── Views/
    ├── ContentView.swift            # Main UI
    ├── TodoItemRow.swift            # List item
    └── AddTodoSheet.swift           # Add form
```

## Customization

### Use Your Own API

Edit `TodoRepository/Views/ContentView.swift` around line 86:

```swift
repository = Repository(
    modelContext: modelContext,
    baseURL: "https://your-api.com"  // Change this!
)
```

### Add Another Repository

1. Create model in `Models/`
2. Create repository in `Repositories/`
3. Add to `Repository.swift`:

```swift
private(set) lazy var users: UserRepository = {
    UserRepository(modelContext: modelContext, networkService: networkService)
}()
```

## Requirements

- macOS with Xcode 15.0+
- iOS 17.0+ Simulator or Device
- Internet connection (for first fetch)

## Troubleshooting

**Build fails?**
- Make sure you opened `TodoRepository.xcodeproj` (not the folder)
- Clean build folder: `Cmd + Shift + K`
- Rebuild: `Cmd + B`

**No data showing?**
- Check internet connection
- Look at console logs for errors
- Try tapping the refresh button

**Simulator issues?**
- Try resetting simulator: Device → Erase All Content and Settings
- Restart Xcode
- Select a different simulator (iPhone 15 recommended)

## Next Steps

- Read `TodoRepository/README.md` for detailed documentation
- Explore the code starting from `TodoRepositoryApp.swift`
- Try adding a new repository type
- Connect to your own backend API

## API Information

**JSONPlaceholder**: Free fake REST API for testing
- Website: https://jsonplaceholder.typicode.com
- No signup required
- No rate limits
- Perfect for testing and learning
- POST/PUT/DELETE requests return success but don't persist (by design)

## Support

This is a demo/learning project. Check the code comments for implementation details!

---

**Happy Coding! 🎉**
