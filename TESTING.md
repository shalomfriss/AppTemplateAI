# Testing Guide

Comprehensive unit tests for the TodoRepository project.

## 📊 Test Coverage

### Test Files (7 total)

#### Mocks (3 files)
- **MockNetworkService.swift** - Mock implementation of NetworkServiceProtocol
- **MockURLProtocol.swift** - URLProtocol mock for testing actual NetworkService
- **TestHelpers.swift** - Helper utilities for creating test data

#### Tests (4 files)
- **TodoItemTests.swift** - TodoItem model and SwiftData persistence tests
- **NetworkServiceTests.swift** - Network layer tests
- **TodoItemRepositoryTests.swift** - Repository logic tests
- **RepositoryTests.swift** - Main coordinator tests

## 🚀 Running Tests

### Via Xcode

1. Open the project:
   ```bash
   open TodoRepository.xcodeproj
   ```

2. Run all tests:
   - Press `Cmd + U`
   - Or: Product → Test

3. Run specific test:
   - Click the diamond next to any test method
   - Or: Right-click test class → Run tests

### Via Command Line

Run all tests:
```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest'
```

Run with coverage:
```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest' \
  -enableCodeCoverage YES
```

View available destinations:
```bash
xcodebuild -showdestinations -project TodoRepository.xcodeproj -scheme TodoRepository
```

## 📋 Test Summary

### TodoItemTests (16 tests)

**Initialization Tests:**
- `testTodoItemInitialization` - Verifies proper initialization
- `testTodoItemDefaultValues` - Tests default parameter values

**DTO Conversion Tests:**
- `testToDTOConversion` - Model → DTO conversion
- `testToDTOConversionWithZeroId` - Handles zero ID (nil in DTO)
- `testFromDTOConversion` - DTO → Model conversion
- `testFromDTOConversionWithNilId` - Handles nil ID from DTO

**SwiftData Persistence Tests:**
- `testInsertTodoItem` - Insert and save
- `testDeleteTodoItem` - Delete from context
- `testUpdateTodoItem` - Update and save
- `testUniqueIdConstraint` - @Attribute(.unique) constraint

**DTO Codable Tests:**
- `testDTOEncoding` - JSON encoding
- `testDTODecoding` - JSON decoding
- `testDTODecodingWithNilId` - Handle optional ID field

**Query Tests:**
- `testFetchByPredicate` - Filter with predicates
- `testFetchWithSorting` - Sort descriptors
- `testFetchById` - Find by ID

### NetworkServiceTests (15 tests)

**Fetch Tests:**
- `testFetchSuccess` - Successful GET request
- `testFetchInvalidURL` - Invalid URL handling
- `testFetchHTTPError` - HTTP error codes (404, 500, etc.)
- `testFetchDecodingError` - Invalid JSON handling
- `testFetchNetworkError` - Network connectivity errors
- `testFetchArraySuccess` - Array responses

**Create Tests:**
- `testCreateSuccess` - Successful POST request
- `testCreateEncodingError` - Request body encoding
- `testCreateHTTPError` - HTTP errors on creation

**Update Tests:**
- `testUpdateSuccess` - Successful PUT request
- `testUpdateHTTPError` - HTTP errors on update

**Delete Tests:**
- `testDeleteSuccess` - Successful DELETE request
- `testDeleteHTTPError` - HTTP errors on delete

**Error Tests:**
- `testNetworkErrorDescriptions` - Error message formatting
- `testFetchRequestHeaders` - HTTP headers

### TodoItemRepositoryTests (22 tests)

**Fetch Single Item Tests:**
- `testFetchItemFromCache` - Cache hit, no network call
- `testFetchItemFromNetwork` - Cache miss, fetches from network
- `testFetchItemNetworkError` - Network failure handling
- `testFetchItemPersistenceError` - SwiftData errors

**Fetch All Tests:**
- `testFetchAllFromCache` - Returns cached items
- `testFetchAllFromNetwork` - Fetches when cache empty
- `testFetchAllNetworkError` - Handles network failures
- `testFetchAllLimitsTo20Items` - Limits to 20 items

**Add Item Tests:**
- `testAddItemSuccess` - Successful add flow
- `testAddItemNetworkError` - Rollback on network failure
- `testAddItemRequestBody` - Verifies request payload

**Update Item Tests:**
- `testUpdateItemSuccess` - Successful update flow
- `testUpdateItemUpdatesTimestamp` - Auto-updates timestamp
- `testUpdateItemNetworkFailureStillKeepsLocalChanges` - Local changes persist

**Delete Item Tests:**
- `testDeleteItemSuccess` - Successful deletion
- `testDeleteNonExistentItem` - Throws notFound error
- `testDeleteItemNetworkFailure` - Continues despite network error

**Error Tests:**
- `testRepositoryErrorDescriptions` - Error messages

**Integration Tests:**
- `testAddThenFetch` - Add → Fetch workflow
- `testAddMultipleThenFetchAll` - Multiple adds
- `testUpdateThenFetch` - Update → Fetch workflow
- `testConcurrentFetches` - Concurrent access

### RepositoryTests (15 tests)

**Initialization Tests:**
- `testRepositoryInitialization` - Basic init
- `testRepositoryWithBaseURLInitialization` - Convenience init

**Sub-repository Tests:**
- `testTodoItemsRepositoryAccess` - Access sub-repository
- `testTodoItemsRepositorySharesSameContext` - Shared context
- `testTodoItemsRepositorySharesSameNetworkService` - Shared service

**Integration Tests:**
- `testFetchThroughMainRepository` - Fetch via coordinator
- `testAddThroughMainRepository` - Add via coordinator
- `testUpdateThroughMainRepository` - Update via coordinator
- `testDeleteThroughMainRepository` - Delete via coordinator
- `testFetchAllThroughMainRepository` - Fetch all via coordinator

**Lazy Initialization:**
- `testTodoItemsRepositoryIsLazilyInitialized` - Singleton pattern

**Multiple Operations:**
- `testMultipleOperationsThroughSameRepository` - Full CRUD cycle

**Error Propagation:**
- `testNetworkErrorPropagation` - Errors bubble up

**State Management:**
- `testRepositoryMaintainsStateAcrossOperations` - Consistent state

**Concurrent Access:**
- `testConcurrentAccessToSubRepositories` - Thread safety

**Memory Tests:**
- `testRepositoryDoesNotLeakContext` - Memory management

## 🎯 What's Tested

### Models
- ✅ SwiftData model initialization
- ✅ DTO conversions (Model ↔ DTO)
- ✅ JSON encoding/decoding
- ✅ SwiftData persistence (CRUD)
- ✅ Unique constraints
- ✅ Predicates and sorting

### Network Layer
- ✅ GET, POST, PUT, DELETE requests
- ✅ HTTP status codes (200, 404, 500, etc.)
- ✅ JSON encoding/decoding
- ✅ Network errors
- ✅ Invalid URLs
- ✅ Request headers
- ✅ Error messages

### Repository Layer
- ✅ Cache-first fetching
- ✅ Network fallback
- ✅ Add with rollback on failure
- ✅ Update with timestamp
- ✅ Delete operations
- ✅ Error handling
- ✅ Concurrent operations
- ✅ State management

### Repository Coordinator
- ✅ Initialization
- ✅ Sub-repository access
- ✅ Shared resources
- ✅ End-to-end workflows
- ✅ Error propagation
- ✅ Memory management

## 🔍 Test Patterns Used

### In-Memory Testing
```swift
let modelContainer = try TestHelpers.createInMemoryModelContainer()
let modelContext = ModelContext(modelContainer)
```
Tests use in-memory SwiftData to avoid file system dependencies.

### Mock Network Service
```swift
let mockService = MockNetworkService()
mockService.mockFetchResponse = TodoItemDTO(...)
mockService.shouldFail = true
```
Full control over network responses without actual HTTP calls.

### URLProtocol Mocking
```swift
MockURLProtocol.requestHandler = { request in
    let response = HTTPURLResponse(url: request.url!, statusCode: 200, ...)
    return (response, data)
}
```
Test actual NetworkService with mocked URLSession.

### Async Testing
```swift
func testAsyncOperation() async throws {
    let result = try await repository.fetch(id: 1)
    XCTAssertEqual(result.id, 1)
}
```
Modern async/await test patterns.

### Concurrent Testing
```swift
async let fetch1 = repository.fetch(id: 1)
async let fetch2 = repository.fetch(id: 2)
let results = try await [fetch1, fetch2]
```
Verify thread safety and concurrent access.

## 📈 Code Coverage

To generate code coverage reports:

1. Enable coverage in scheme:
   - Product → Scheme → Edit Scheme
   - Test → Options → Code Coverage ✓

2. Run tests (`Cmd + U`)

3. View coverage:
   - Report Navigator (Cmd + 9)
   - Select latest test run
   - Click "Coverage" tab

Expected coverage:
- **Models**: ~95% (excluding UI-specific code)
- **Network Layer**: ~90%
- **Repository Layer**: ~85%
- **Overall**: ~85-90%

## 🧪 Test Philosophy

### What We Test
- ✅ Business logic
- ✅ Error handling
- ✅ Edge cases
- ✅ Integration between layers
- ✅ State management
- ✅ Concurrent access

### What We Don't Test
- ❌ SwiftUI views (use Preview/UI tests)
- ❌ Third-party frameworks
- ❌ iOS SDK internals
- ❌ JSONPlaceholder API (external dependency)

### Test Principles
1. **Fast**: In-memory, no network, no file I/O
2. **Isolated**: Each test is independent
3. **Repeatable**: Same result every time
4. **Self-documenting**: Clear test names
5. **Comprehensive**: Cover happy path + errors

## 🐛 Debugging Failed Tests

### View Test Logs
```bash
xcodebuild test ... 2>&1 | grep -A 10 "Test Case.*failed"
```

### Common Issues

**"No such module 'TodoRepository'"**
- Clean build folder: `Cmd + Shift + K`
- Build for testing: `Cmd + Shift + U`

**"Use of unresolved identifier"**
- Ensure files are in test target membership
- Check `@testable import TodoRepository`

**SwiftData errors**
- Verify in-memory container creation
- Check model schema is correct

**Async test timeouts**
- Increase timeout or check for deadlocks
- Verify async/await usage

## 📝 Writing New Tests

### Template
```swift
import XCTest
import SwiftData
@testable import TodoRepository

@MainActor
final class MyNewTests: XCTestCase {
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    var mockNetworkService: MockNetworkService!
    var repository: TodoItemRepository!

    override func setUp() async throws {
        try await super.setUp()
        modelContainer = try TestHelpers.createInMemoryModelContainer()
        modelContext = ModelContext(modelContainer)
        mockNetworkService = MockNetworkService()
        repository = TodoItemRepository(
            modelContext: modelContext,
            networkService: mockNetworkService
        )
    }

    override func tearDown() async throws {
        repository = nil
        mockNetworkService = nil
        modelContext = nil
        modelContainer = nil
        try await super.tearDown()
    }

    func testMyFeature() async throws {
        // Arrange
        let expectedItem = TestHelpers.createTestTodoItem(id: 1)

        // Act
        let result = try await repository.fetch(id: 1)

        // Assert
        XCTAssertEqual(result.id, expectedItem.id)
    }
}
```

### Best Practices
1. **Arrange-Act-Assert** pattern
2. **One concept per test**
3. **Descriptive test names** (testWhatWhenThen)
4. **Use helpers** for common setup
5. **Test edge cases** (nil, empty, max values)
6. **Clean up** in tearDown

## 🎓 Learning Resources

- [XCTest Documentation](https://developer.apple.com/documentation/xctest)
- [Testing SwiftData](https://developer.apple.com/documentation/swiftdata/testing)
- [Async Testing](https://developer.apple.com/documentation/xctest/asynchronous_tests_and_expectations)

---

**Total Tests: 68**
**Test Files: 7**
**Mocks: 3**
**Coverage: ~85-90%**
