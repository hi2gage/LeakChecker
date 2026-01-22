# LeakChecker

A memory leak detection library for Swift Testing framework. Track objects and automatically verify they're deallocated when tests complete.

## Features

- Simple `#track()` macro for tracking instances
- Integrates with Swift Testing via `@Test(.leakChecking)` and `@Suite(.leakChecking)` traits
- Detects common retain cycle patterns: closures, delegates, parent-child relationships, and more
- Support for expected leaks with `expectLeak: true` parameter
- Clear error messages with class names and source locations

## Requirements

- Swift 6.0+
- macOS 15+

## Installation

Add LeakChecker to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/hi2gage/LeakChecker.git", from: "1.0.0")
]
```

Then add it to your test target:

```swift
.testTarget(
    name: "MyTests",
    dependencies: ["LeakChecker"]
)
```

## Usage

### Basic Usage

Use the `.leakChecking` trait on tests or suites, then track instances with `#track()`:

```swift
import Testing
import LeakChecker

@Test(.leakChecking)
func testNoMemoryLeak() {
    let viewModel = #track(MyViewModel())
    viewModel.loadData()
    // Test passes if viewModel is deallocated when test ends
}
```

### Suite-Level Tracking

Apply leak checking to all tests in a suite:

```swift
@Suite(.leakChecking)
struct MyViewModelTests {
    let sut: MyViewModel

    init() {
        sut = #track(MyViewModel())
    }

    @Test
    func loadsData() {
        sut.loadData()
    }

    @Test
    func refreshes() {
        sut.refresh()
    }
}
```

### Expected Leaks

For verification tests or known issues, mark expected leaks:

```swift
@Test(.leakChecking)
func testDetectsRetainCycle() {
    // This test PASSES when a leak IS detected
    let leaky = #track(LeakyClass(), expectLeak: true)
    leaky.createCycle()
}
```

Expected leaks appear as gray "known issues" in test results rather than failures.

### Using assertNoLeak Directly

The `#track()` macro expands to `assertNoLeak()`, which you can use directly:

```swift
@Test(.leakChecking)
func testSomething() {
    let sut = assertNoLeak(MyClass())
    sut.doWork()
}
```

## Common Leak Patterns Detected

LeakChecker helps catch these common memory leak patterns:

| Pattern | Cause | Fix |
|---------|-------|-----|
| Closure retain cycle | `self.closure = { self.value }` | Use `[weak self]` |
| Strong delegate | `var delegate: MyDelegate?` | Use `weak var delegate` |
| Parent-child cycle | Child holds strong ref to parent | Use `weak var parent` |
| Timer retain cycle | `Timer.scheduledTimer(target: self, ...)` | Use block-based timer with `[weak self]` |
| NotificationCenter | Strong self in notification block | Use `[weak self]` in block |
| Two-way binding | View ↔ ViewModel strong refs | Make one reference weak |

## How It Works

1. `#track()` registers a weak reference to the instance
2. When the test scope ends, LeakChecker verifies all tracked instances were deallocated
3. If an instance is still alive, it reports a potential memory leak with the class name and source location

## License

MIT License
