# 🧪 How to Run Tests

Quick reference for running unit tests.

## Quick Start

### Option 1: Xcode (Recommended)

```bash
# Open project
open TodoRepository.xcodeproj

# Then press: Cmd + U
```

That's it! Tests will run in Xcode.

### Option 2: Command Line

```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## What Will Run

**68 Unit Tests** across 4 test suites:

1. **TodoItemTests** (16 tests)
   - Model initialization
   - DTO conversions
   - SwiftData persistence
   - JSON encoding/decoding
   - Queries and predicates

2. **NetworkServiceTests** (15 tests)
   - HTTP requests (GET, POST, PUT, DELETE)
   - Error handling
   - JSON parsing
   - Network failures

3. **TodoItemRepositoryTests** (22 tests)
   - Cache-first fetching
   - Network fallback
   - Add/Update/Delete operations
   - Error handling
   - Concurrent access

4. **RepositoryTests** (15 tests)
   - Repository coordinator
   - Sub-repository management
   - End-to-end workflows
   - State management

## Expected Output

```
Test Suite 'All tests' started
Test Suite 'TodoItemTests' started
✓ testTodoItemInitialization (0.001s)
✓ testTodoItemDefaultValues (0.001s)
...
Test Suite 'TodoItemTests' passed
    16 tests passed in 0.123s

Test Suite 'NetworkServiceTests' started
✓ testFetchSuccess (0.003s)
✓ testFetchInvalidURL (0.001s)
...
Test Suite 'NetworkServiceTests' passed
    15 tests passed in 0.089s

Test Suite 'TodoItemRepositoryTests' started
✓ testFetchItemFromCache (0.005s)
✓ testFetchItemFromNetwork (0.007s)
...
Test Suite 'TodoItemRepositoryTests' passed
    22 tests passed in 0.234s

Test Suite 'RepositoryTests' started
✓ testRepositoryInitialization (0.002s)
✓ testFetchThroughMainRepository (0.006s)
...
Test Suite 'RepositoryTests' passed
    15 tests passed in 0.156s

Test Suite 'All tests' passed
    68 tests passed in 0.602s
```

## Run Specific Tests

### In Xcode

**Single Test:**
- Click the diamond (◇) next to the test method
- Or: Cmd + Click on test name

**Test Class:**
- Click the diamond next to the class name

**Test File:**
- Right-click file → Run tests

### Command Line

**Single test class:**
```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  -only-testing:TodoRepositoryTests/TodoItemTests
```

**Single test method:**
```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  -only-testing:TodoRepositoryTests/TodoItemTests/testTodoItemInitialization
```

## Test with Coverage

### Xcode
1. Product → Scheme → Edit Scheme
2. Test → Options → ✓ Code Coverage
3. Run tests (Cmd + U)
4. View coverage: Report Navigator (Cmd + 9)

### Command Line
```bash
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  -enableCodeCoverage YES
```

View coverage:
```bash
xcrun xccov view --report \
  ~/Library/Developer/Xcode/DerivedData/TodoRepository-*/Logs/Test/*.xcresult
```

## Troubleshooting

### Tests Won't Run

**Problem**: "No such module 'TodoRepository'"
```bash
# Solution: Clean and rebuild
xcodebuild clean -project TodoRepository.xcodeproj
xcodebuild build -project TodoRepository.xcodeproj -scheme TodoRepository
xcodebuild test -project TodoRepository.xcodeproj -scheme TodoRepository
```

**Problem**: "Destination not found"
```bash
# List available destinations
xcodebuild -showdestinations -project TodoRepository.xcodeproj -scheme TodoRepository

# Use any listed simulator
xcodebuild test ... -destination 'platform=iOS Simulator,name=iPhone 14'
```

**Problem**: Simulator issues
```bash
# List simulators
xcrun simctl list devices

# Reset simulator
xcrun simctl erase <DEVICE_ID>

# Or create new simulator in Xcode:
# Window → Devices and Simulators → Simulators → +
```

### Tests Are Slow

Tests should complete in < 1 second total.

If slow:
- ❌ Check for network calls (should use mocks)
- ❌ Check for file I/O (should use in-memory)
- ❌ Check for sleep/delays in tests

### Tests Are Flaky

If tests pass sometimes, fail others:
- Check for timing issues in async tests
- Check for shared state between tests
- Ensure tearDown cleans up properly
- Check for race conditions

## CI/CD Integration

### GitHub Actions

```yaml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v3
      - name: Run tests
        run: |
          xcodebuild test \
            -project TodoRepository.xcodeproj \
            -scheme TodoRepository \
            -destination 'platform=iOS Simulator,name=iPhone 15' \
            -enableCodeCoverage YES
```

### GitLab CI

```yaml
test:
  stage: test
  tags:
    - macos
  script:
    - xcodebuild test
        -project TodoRepository.xcodeproj
        -scheme TodoRepository
        -destination 'platform=iOS Simulator,name=iPhone 15'
        -enableCodeCoverage YES
```

## Pre-commit Hook

Add to `.git/hooks/pre-commit`:

```bash
#!/bin/bash
echo "Running tests..."
xcodebuild test \
  -project TodoRepository.xcodeproj \
  -scheme TodoRepository \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  -quiet

if [ $? -ne 0 ]; then
  echo "❌ Tests failed. Commit aborted."
  exit 1
fi

echo "✅ Tests passed!"
```

Make executable:
```bash
chmod +x .git/hooks/pre-commit
```

## Performance Benchmarks

Expected test execution times:

| Test Suite | Tests | Time |
|------------|-------|------|
| TodoItemTests | 16 | ~0.12s |
| NetworkServiceTests | 15 | ~0.09s |
| TodoItemRepositoryTests | 22 | ~0.23s |
| RepositoryTests | 15 | ~0.16s |
| **Total** | **68** | **~0.60s** |

If your tests are significantly slower, something is wrong!

## What Tests Cover

✅ **Models**
- SwiftData CRUD operations
- DTO conversions
- JSON serialization
- Validation and constraints

✅ **Networking**
- HTTP methods (GET, POST, PUT, DELETE)
- Status codes (200, 404, 500, etc.)
- Error handling
- Request/response parsing

✅ **Repository**
- Cache-first strategy
- Network fallback
- Optimistic updates
- Rollback on failure
- Concurrent access

✅ **Integration**
- End-to-end workflows
- Error propagation
- State management
- Memory management

## Next Steps

After running tests successfully:

1. **View Coverage**: See what code is tested
2. **Add Tests**: For new features you build
3. **Refactor**: With confidence tests will catch breaks
4. **CI/CD**: Set up automated testing

## More Info

- Full testing guide: [TESTING.md](TESTING.md)
- Test patterns and best practices
- Writing new tests
- Code coverage analysis

---

**Happy Testing! 🎉**
