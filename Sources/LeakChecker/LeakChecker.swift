import Testing

// MARK: - Core Types

/// A reference type that can be tracked for memory leaks.
public typealias Checkable = AnyObject & Sendable

// MARK: - Public API

/// Track an instance for memory leaks. Syntax sugar for `assertNoLeak()`.
///
/// Usage:
/// ```swift
/// let sut = #track(MyClass())
/// ```
///
/// For verification tests where you expect a leak:
/// ```swift
/// let sut = #track(LeakyClass(), expectLeak: true)
/// ```
@freestanding(expression)
public macro track<T: Checkable>(_ instance: T, expectLeak: Bool) -> T = #externalMacro(module: "LeakCheckerMacros", type: "TrackMacro")

@freestanding(expression)
public macro track<T: Checkable>(_ instance: T) -> T = #externalMacro(module: "LeakCheckerMacros", type: "TrackMacro")

/// Track an instance for memory leaks.
///
/// Must be used within a `withLeakChecking` block or test marked with `.leakChecking` trait.
/// Reports an issue if the instance is still alive when the scope ends.
///
/// - Parameters:
///   - instance: The instance to track.
///   - expectLeak: If `true`, the test passes when a leak IS detected, and fails if no leak is found.
///
/// Usage:
/// ```swift
/// @Test(.leakChecking)
/// func testSomething() {
///     let sut = assertNoLeak(MyClass())
///     sut.doWork()
/// }
/// ```
///
/// For verification tests:
/// ```swift
/// @Test(.leakChecking)
/// func testDetectsLeak() {
///     let sut = assertNoLeak(LeakyClass(), expectLeak: true)
///     sut.doWork()  // passes when leak IS detected
/// }
/// ```
@discardableResult
public func assertNoLeak<T: Checkable>(
    _ instance: @autoclosure () -> T,
    expectLeak: Bool = false,
    fileID: String = #fileID,
    filePath: String = #filePath,
    line: Int = #line,
    column: Int = #column
) -> T {
    guard let checker = LeakChecker.current else {
        Issue.record(
            "assertNoLeak used outside of leak checking context",
            sourceLocation: SourceLocation(
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
        )
        return instance()
    }
    return checker.track(
        instance(),
        expectLeak: expectLeak,
        sourceLocation: SourceLocation(
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    )
}


/// Execute a block with leak checking enabled.
///
/// All instances tracked via `assertNoLeak` or `#track` will be verified
/// for deallocation when the block exits.
///
/// Usage:
/// ```swift
/// withLeakChecking {
///     let sut = assertNoLeak(MyClass())
///     sut.doWork()
/// }
/// ```
func withLeakChecking(
    _ body: () throws -> Void
) rethrows {
    let checker = LeakChecker()
    try LeakChecker.$current.withValue(checker) {
        try body()
    }
    checker.checkLeaks()
}

/// Async variant of `withLeakChecking`.
func withLeakChecking(
    _ body: () async throws -> Void
) async rethrows {
    let checker = LeakChecker()
    try await LeakChecker.$current.withValue(checker) {
        try await body()
    }
    checker.checkLeaks()
}

// MARK: - Internal Implementation

/// Internal leak checker that tracks instances and verifies deallocation.
final class LeakChecker: @unchecked Sendable {
    @TaskLocal
    static var current: LeakChecker?

    private var checks: [LeakCheck] = []

    func track<T: Checkable>(
        _ instance: T,
        expectLeak: Bool = false,
        sourceLocation: SourceLocation
    ) -> T {
        let typeName = String(describing: type(of: instance))
        checks.append(
            LeakCheck(
                instance,
                typeName: typeName,
                expectLeak: expectLeak,
                sourceLocation: sourceLocation
            )
        )
        return instance
    }

    func trackAnyObject(
        _ instance: AnyObject,
        sourceLocation: SourceLocation
    ) {
        let typeName = String(describing: type(of: instance))
        checks.append(
            LeakCheck(
                instance,
                typeName: typeName,
                expectLeak: false,
                sourceLocation: sourceLocation
            )
        )
    }

    func checkLeaks() {
        for check in checks {
            let isLeaking = check.isLeaking
            let expectLeak = check.expectLeak

            switch (isLeaking, expectLeak) {
            case (true, false):
                // Unexpected leak - fail
                Issue.record(
                    "Potential memory leak detected: \(check.typeName) was not deallocated",
                    sourceLocation: check.sourceLocation
                )
            case (false, true):
                // Expected leak but none found - fail
                Issue.record(
                    "Expected memory leak was not detected: \(check.typeName) was deallocated",
                    sourceLocation: check.sourceLocation
                )
            case (true, true):
                // Expected leak and found - show as known issue (gray)
                withKnownIssue("Consider fixing this leak") {
                    Issue.record(
                        "Potential memory leak detected: \(check.typeName) was not deallocated",
                        sourceLocation: check.sourceLocation
                    )
                }
            case (false, false):
                // No leak expected, none found - pass (no issue)
                break
            }
        }
    }
}

// MARK: - Shared Types

/// Tracks a weak reference to detect if an object was deallocated.
struct LeakCheck: @unchecked Sendable {
    let sourceLocation: SourceLocation
    let typeName: String
    let expectLeak: Bool
    private weak var weakReference: AnyObject?

    var isLeaking: Bool { weakReference != nil }

    init(_ instance: AnyObject, typeName: String, expectLeak: Bool, sourceLocation: SourceLocation) {
        self.weakReference = instance
        self.typeName = typeName
        self.expectLeak = expectLeak
        self.sourceLocation = sourceLocation
    }
}
