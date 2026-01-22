import Testing

/// A standalone tracker for property-level leak checking.
///
/// > Note: This is a legacy API. Prefer using `@Suite(.leakChecking)` with `#track()` or `assertNoLeak()`.
///
/// Usage:
/// ```swift
/// struct MyTests {
///     let tracker = LegacyLeakTracker()
///     let sut: MyClass
///
///     init() {
///         sut = tracker.track(MyClass())
///     }
///
///     @Test func test() { sut.doWork() }
/// }
/// ```
@available(*, deprecated, message: "Use @Suite(.leakChecking) with #track() instead")
public final class LegacyLeakTracker: @unchecked Sendable {
    private var checks: [LegacyLeakCheck] = []

    public init() {}

    /// Track an instance for memory leak detection.
    @discardableResult
    public func track<T: Checkable>(
        _ instance: @autoclosure () -> T,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: Int = #line,
        column: Int = #column
    ) -> T {
        let obj = instance()
        checks.append(LegacyLeakCheck(
            obj,
            sourceLocation: SourceLocation(
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
        ))
        return obj
    }

    deinit {
        for check in checks where check.isLeaking {
            Issue.record(
                "Potential memory leak detected",
                sourceLocation: check.sourceLocation
            )
        }
    }

    private struct LegacyLeakCheck: @unchecked Sendable {
        let sourceLocation: SourceLocation
        private weak var weakReference: AnyObject?

        var isLeaking: Bool { weakReference != nil }

        init(_ instance: AnyObject, sourceLocation: SourceLocation) {
            self.weakReference = instance
            self.sourceLocation = sourceLocation
        }
    }
}
