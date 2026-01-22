import Foundation

// MARK: - Proper Closure Handling

/// Uses weak self to break retain cycle.
final class WeakSelfClosure: @unchecked Sendable {
    private var closure: (() -> Void)?
    var value: Int = 0

    init() {
        // GOOD: Weak capture breaks cycle
        self.closure = { [weak self] in
            self?.value += 1
        }
    }

    func increment() {
        closure?()
    }
}

/// Uses unowned when self is guaranteed to outlive closure.
final class UnownedSelfClosure: @unchecked Sendable {
    private var closure: (() -> Void)?
    var value: Int = 0

    init() {
        // GOOD: Unowned when self outlives closure
        self.closure = { [unowned self] in
            self.value += 1
        }
    }

    func increment() {
        closure?()
    }
}

// MARK: - Proper Delegate Pattern

protocol SafeServiceDelegate: AnyObject {
    func serviceDidComplete()
}

/// Service with weak delegate reference.
final class SafeService: @unchecked Sendable {
    // GOOD: Weak delegate
    weak var delegate: SafeServiceDelegate?

    init() {}

    func doWork() {
        delegate?.serviceDidComplete()
    }
}

/// Controller with proper weak delegate relationship.
final class SafeController: SafeServiceDelegate, @unchecked Sendable {
    let service: SafeService

    init() {
        service = SafeService()
        service.delegate = self // No cycle - delegate is weak
    }

    func serviceDidComplete() {
        print("Done")
    }
}

// MARK: - Proper Parent-Child Relationship

final class SafeParent: @unchecked Sendable {
    var children: [SafeChild] = []

    init() {}

    func addChild() {
        let child = SafeChild(parent: self)
        children.append(child)
    }
}

final class SafeChild: @unchecked Sendable {
    // GOOD: Weak reference to parent
    weak var parent: SafeParent?

    init(parent: SafeParent) {
        self.parent = parent
    }
}

// MARK: - Proper Timer Handling

final class SafeTimer: @unchecked Sendable {
    private var timer: Timer?

    init() {
        // GOOD: Use block-based timer with weak self
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        print("tick")
    }

    deinit {
        timer?.invalidate()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Proper Nested Closures

final class SafeNestedClosure: @unchecked Sendable {
    private var outerHandler: (() -> Void)?
    var data: [String] = []

    init() {
        // GOOD: Capture weak self, pass to inner closure
        self.outerHandler = { [weak self] in
            guard let self else { return }
            let innerHandler = {
                self.data.append("item")
            }
            innerHandler()
        }
    }
}

// MARK: - Proper Async Completion

final class SafeAsyncOperation: @unchecked Sendable {
    var result: String = ""

    init() {}

    func startOperation(completion: @escaping (String) -> Void) {
        // GOOD: Don't store the closure, pass result through
        DispatchQueue.global().async {
            completion("done")
        }
    }

    func startOperationUpdatingSelf() {
        // GOOD: Weak self in async context
        DispatchQueue.global().async { [weak self] in
            self?.result = "done"
        }
    }
}

// MARK: - Proper Observation Pattern

final class SafeObservable: @unchecked Sendable {
    // GOOD: Store weak references to observers
    private var observers: [WeakObserver] = []

    init() {}

    func addObserver(_ observer: SafeObserver) {
        observers.append(WeakObserver(observer))
    }

    func notify() {
        observers = observers.filter { $0.value != nil }
        observers.forEach { $0.value?.onUpdate() }
    }

    private struct WeakObserver {
        weak var value: SafeObserver?
        init(_ value: SafeObserver) { self.value = value }
    }
}

final class SafeObserver: @unchecked Sendable {
    weak var observable: SafeObservable?

    init(observable: SafeObservable) {
        self.observable = observable
        observable.addObserver(self)
    }

    func onUpdate() {
        print("Updated")
    }
}

// MARK: - Value Types (No Retain Cycles Possible)

/// Structs can't have retain cycles with themselves.
struct DataContainer: Sendable {
    var items: [String]
    var count: Int

    init(items: [String] = []) {
        self.items = items
        self.count = items.count
    }

    mutating func addItem(_ item: String) {
        items.append(item)
        count = items.count
    }
}

/// Struct with closure - still safe as struct is copied.
struct EventHandler: Sendable {
    var handler: @Sendable () -> Void

    init(handler: @escaping @Sendable () -> Void) {
        self.handler = handler
    }

    func fire() {
        handler()
    }
}

// MARK: - Classes Without Stored Closures

/// Simple class with no closure properties.
final class SimpleDataManager: @unchecked Sendable {
    var data: [String] = []

    init() {}

    func add(_ item: String) {
        data.append(item)
    }

    func clear() {
        data.removeAll()
    }
}

/// Class that uses closures but doesn't store them.
final class DataProcessor: @unchecked Sendable {
    var items: [Int] = []

    init(items: [Int] = []) {
        self.items = items
    }

    func process(transform: (Int) -> Int) -> [Int] {
        // GOOD: Closure not stored, just used
        return items.map(transform)
    }

    func filter(predicate: (Int) -> Bool) -> [Int] {
        return items.filter(predicate)
    }
}

// MARK: - Safe Lazy Variable

final class SafeLazyVar: @unchecked Sendable {
    var name: String = "test"

    // GOOD: Lazy var computed once, doesn't need self capture
    // Or use a computed property instead
    var greeting: String {
        return "Hello, \(name)"
    }

    init() {}

    func greet() {
        print(greeting)
    }
}

// MARK: - Safe DispatchWorkItem

final class SafeWorkItem: @unchecked Sendable {
    private var workItem: DispatchWorkItem?
    var count: Int = 0

    init() {
        // GOOD: Weak self in work item
        workItem = DispatchWorkItem { [weak self] in
            self?.count += 1
        }
    }

    func execute() {
        workItem?.perform()
    }

    func cancel() {
        workItem?.cancel()
        workItem = nil
    }
}

// MARK: - Safe Closure Collection

final class SafeClosureCollection: @unchecked Sendable {
    private var handlers: [() -> Void] = []
    var value: Int = 0

    init() {}

    func addHandler() {
        // GOOD: Weak self in stored closure
        handlers.append { [weak self] in
            self?.value += 1
        }
    }

    func executeAll() {
        handlers.forEach { $0() }
    }

    func clearHandlers() {
        handlers.removeAll()
    }
}

// MARK: - Safe Two-Way Binding

final class SafeViewModel: @unchecked Sendable {
    // GOOD: Weak reference to view
    weak var view: SafeView?
    var data: String = "initial"

    init() {}

    func updateData(_ newData: String) {
        data = newData
        view?.refresh()
    }
}

final class SafeView: @unchecked Sendable {
    let viewModel: SafeViewModel

    init(viewModel: SafeViewModel) {
        self.viewModel = viewModel
        viewModel.view = self // Safe: viewModel.view is weak
    }

    func refresh() {
        print("Refreshing with: \(viewModel.data)")
    }
}

// MARK: - Safe NotificationCenter

final class SafeNotificationObserver: @unchecked Sendable {
    private var observer: NSObjectProtocol?
    var message: String = ""

    init() {
        // GOOD: Weak self in notification block
        observer = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TestNotification"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.message = notification.name.rawValue
        }
    }

    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}

// MARK: - Safe Singleton Usage

final class SafeSingleton: @unchecked Sendable {
    static let shared = SafeSingleton()

    // Store weak references instead
    var onEvent: (() -> Void)?

    private init() {}

    func clearHandler() {
        onEvent = nil
    }
}

final class SafeListener: @unchecked Sendable {
    var name: String = "listener"

    init() {
        // GOOD: Weak self when registering with singleton
        SafeSingleton.shared.onEvent = { [weak self] in
            guard let self else { return }
            print(self.name)
        }
    }

    deinit {
        SafeSingleton.shared.clearHandler()
    }
}

// MARK: - Safe Recursive Structure

final class SafeRecursiveNode: @unchecked Sendable {
    var value: Int
    var children: [SafeRecursiveNode] = []
    var onTap: (() -> Void)?

    init(value: Int, parent: SafeRecursiveNode? = nil) {
        self.value = value
        if let parent {
            // GOOD: Weak capture of parent
            onTap = { [weak parent] in
                guard let parent else { return }
                print("Parent value: \(parent.value)")
            }
        }
    }

    func addChild(_ value: Int) {
        children.append(SafeRecursiveNode(value: value, parent: self))
    }
}
