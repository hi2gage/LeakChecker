import XCTest

// MARK: - XCTest Integration (Legacy)

/// > Note: These APIs are for XCTest. For Swift Testing, use `@Suite(.leakChecking)` with `#track()`.

extension XCTestCase {
    /// Track an instance for memory leaks. Asserts in teardown if the instance wasn't deallocated.
    @available(*, deprecated, message: "Migrate to Swift Testing with @Suite(.leakChecking) and #track()")
    public func trackForMemoryLeak<T: AnyObject>(
        instance: T,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let weakBox = LegacyWeakBox(instance)
        addTeardownBlock {
            XCTAssertNil(
                weakBox.value,
                "Potential memory leak: \(String(describing: weakBox.value))",
                file: file,
                line: line
            )
        }
    }
}

/// A box that holds a weak reference to an object.
@available(*, deprecated, message: "Migrate to Swift Testing with @Suite(.leakChecking) and #track()")
public final class LegacyWeakBox<T: AnyObject>: @unchecked Sendable {
    public weak var value: T?

    public init(_ value: T) {
        self.value = value
    }
}

/// Memory tracker for XCTest that automatically tracks and verifies object deallocation.
@available(*, deprecated, message: "Migrate to Swift Testing with @Suite(.leakChecking) and #track()")
public final class LegacyMemory<Root: XCTestCase & Sendable>: @unchecked Sendable {
    private weak var root: Root?
    private var checks: [LeakCheck] = []

    public init(_ root: Root) {
        self.root = root
    }

    @MainActor
    @discardableResult
    public func callAsFunction<T: AnyObject>(
        _ keyPath: ReferenceWritableKeyPath<Root, T?>,
        _ instance: @autoclosure () -> T,
        file: StaticString = #file,
        line: UInt = #line
    ) -> T {
        guard let root else {
            fatalError("Memory tracker root is nil")
        }

        let object = instance()
        let weakBox = LegacyWeakBox(object)

        root.addTeardownBlock { [weak root, file, line] in
            root?[keyPath: keyPath] = nil
            if weakBox.value != nil {
                XCTFail("Object leaked!", file: file, line: line)
            }
        }

        root[keyPath: keyPath] = object
        return object
    }

    private func assertNoLeaks(file: StaticString = #file, line: UInt = #line) {
        for check in checks {
            if check.isLeaking {
                XCTFail(
                    "Potential memory leak detected",
                    file: check.file,
                    line: check.line
                )
            }
        }
    }

    private struct LeakCheck: @unchecked Sendable {
        private weak var weakRef: AnyObject?
        let file: StaticString
        let line: UInt

        init(weakRef: AnyObject? = nil, file: StaticString, line: UInt) {
            self.weakRef = weakRef
            self.file = file
            self.line = line
        }

        var isLeaking: Bool { weakRef != nil }
    }
}
