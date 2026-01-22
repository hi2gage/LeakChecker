import Testing

/// Property wrapper that checks for memory leaks when deallocated.
///
/// > Note: This is a legacy API. Prefer using `@Suite(.leakChecking)` with `#track()` or `assertNoLeak()`.
///
/// Usage:
/// ```swift
/// struct MyTests {
///     @LegacyLeakChecked var sut = MyClass()
///
///     @Test func test() { sut.doWork() }
/// }
/// ```
@available(*, deprecated, message: "Use @Suite(.leakChecking) with #track() instead")
@propertyWrapper
public final class LegacyLeakChecked<T: Checkable>: @unchecked Sendable {
    public var wrappedValue: T
    private weak var weakRef: Checkable?
    private let sourceLocation: SourceLocation

    public init(
        wrappedValue: T,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: Int = #line,
        column: Int = #column
    ) {
        self.wrappedValue = wrappedValue
        self.weakRef = wrappedValue
        self.sourceLocation = SourceLocation(
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }

    deinit {
        if weakRef != nil {
            Issue.record(
                "Potential memory leak detected",
                sourceLocation: sourceLocation
            )
        }
    }
}
