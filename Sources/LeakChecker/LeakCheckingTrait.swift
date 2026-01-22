import Testing

/// Trait for automatic memory leak checking in Swift Testing.
///
/// Can be applied to both `@Test` and `@Suite`. When applied to a suite,
/// leak checking is automatically enabled for all tests in that suite.
///
/// Usage:
/// ```swift
/// @Suite(.leakChecking)
/// struct MyTests {
///     let sut: MyClass
///
///     init() {
///         sut = #track(MyClass())
///     }
///
///     @Test func testSomething() {
///         sut.doWork()
///     }
/// }
/// ```
///
/// Or on individual tests:
/// ```swift
/// @Test(.leakChecking)
/// func testSomething() {
///     let sut = #track(MyClass())
///     sut.doWork()
/// }
/// ```
///
/// For verification tests where you expect leaks to be detected:
/// ```swift
/// @Suite(.leakChecking(expectingLeaks: true))
/// struct LeakVerificationTests {
///     let sut: LeakyClass
///
///     init() {
///         sut = #track(LeakyClass())
///     }
///
///     @Test func testDetectsLeak() {
///         sut.doWork()  // Test passes if leak IS detected
///     }
/// }
/// ```
public struct LeakCheckingTrait: TestTrait, SuiteTrait, TestScoping {
    /// When true, wraps leak checking in `withKnownIssue` so tests pass when leaks are detected.
    private let expectingLeaks: Bool

    /// When true, applies leak checking to all tests in the suite.
    public var isRecursive: Bool { true }

    public func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        if expectingLeaks {
            await withKnownIssue {
                try await withLeakChecking {
                    try await function()
                }
            }
        } else {
            try await withLeakChecking {
                try await function()
            }
        }
    }

    public init(expectingLeaks: Bool = false) {
        self.expectingLeaks = expectingLeaks
    }
}

extension Trait where Self == LeakCheckingTrait {
    /// Apply automatic leak checking to a test or all tests in a suite.
    public static var leakChecking: Self { Self() }

    /// Apply leak checking that expects leaks to be detected.
    /// Tests pass when leaks ARE found, fail when no leaks are found.
    public static func leakChecking(expectingLeaks: Bool) -> Self {
        Self(expectingLeaks: expectingLeaks)
    }
}
