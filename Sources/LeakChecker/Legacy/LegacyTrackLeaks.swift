import Testing

/// Automatically track all reference-type properties of a struct for leak checking using Mirror reflection.
///
/// > Note: This is a legacy API. Prefer using `@Suite(.leakChecking)` with `#track()` or `assertNoLeak()`.
/// > All leaks will report the same source location (the `legacyTrackLeaks` call site).
///
/// Usage:
/// ```swift
/// @Suite(.leakChecking)
/// struct MyTests {
///     let sut: MyClass
///     let dependency: OtherClass
///
///     init() {
///         sut = MyClass()
///         dependency = OtherClass()
///         legacyTrackLeaks(in: self)
///     }
/// }
/// ```
@available(*, deprecated, message: "Use #track() on each property for accurate source locations")
public func legacyTrackLeaks<T>(
    in instance: T,
    fileID: String = #fileID,
    filePath: String = #filePath,
    line: Int = #line,
    column: Int = #column
) {
    guard let checker = LeakChecker.current else {
        Issue.record(
            "legacyTrackLeaks used outside of leak checking context",
            sourceLocation: SourceLocation(
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
        )
        return
    }

    let mirror = Mirror(reflecting: instance)
    for child in mirror.children {
        guard type(of: child.value) is AnyClass else { continue }
        let object = child.value as AnyObject
        checker.trackAnyObject(
            object,
            sourceLocation: SourceLocation(
                fileID: fileID,
                filePath: filePath,
                line: line,
                column: column
            )
        )
    }
}
