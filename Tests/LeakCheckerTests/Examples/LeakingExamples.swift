import Foundation

// MARK: - Simple Retain Cycles

/// Closure captures self strongly, creating a retain cycle.
final class ClosureRetainCycle: @unchecked Sendable {
    private var closure: (() -> Void)?
    var value: Int = 0

    init() {
        // BAD: Strong capture of self
        self.closure = { [self] in
            self.value += 1
        }
    }

    func increment() {
        closure?()
    }
}

/// Closure captures self via implicit reference.
final class ImplicitSelfCapture: @unchecked Sendable {
    private var handler: (() -> Void)?
    var name: String = "test"

    init() {
        // BAD: Implicit self capture (self.name without [weak self])
        self.handler = {
            print(self.name)
        }
    }
}

// MARK: - Delegate Retain Cycles

protocol ServiceDelegate: AnyObject {
    func serviceDidComplete()
}

/// Service holds strong reference to delegate.
final class LeakingService: @unchecked Sendable {
    // BAD: Should be weak
    var delegate: ServiceDelegate?

    init() {}

    func doWork() {
        delegate?.serviceDidComplete()
    }
}

/// Controller that owns the service but is also its delegate.
final class LeakingController: ServiceDelegate, @unchecked Sendable {
    let service: LeakingService

    init() {
        service = LeakingService()
        service.delegate = self // Creates retain cycle
    }

    func serviceDidComplete() {
        print("Done")
    }
}

// MARK: - Parent-Child Retain Cycles

final class LeakingParent: @unchecked Sendable {
    var children: [LeakingChild] = []

    init() {}

    func addChild() {
        let child = LeakingChild(parent: self)
        children.append(child)
    }
}

final class LeakingChild: @unchecked Sendable {
    // BAD: Should be weak
    let parent: LeakingParent

    init(parent: LeakingParent) {
        self.parent = parent
    }
}

// MARK: - Timer Retain Cycles

final class LeakingTimer: @unchecked Sendable {
    private var timer: Timer?

    init() {
        // BAD: Timer holds strong reference to target (self)
        timer = Timer.scheduledTimer(
            timeInterval: 1.0,
            target: self,
            selector: #selector(tick),
            userInfo: nil,
            repeats: true
        )
    }

    @objc private func tick() {
        print("tick")
    }

    // Even with deinit, it never gets called due to the cycle
    deinit {
        timer?.invalidate()
    }
}

// MARK: - Nested Closure Retain Cycles

final class NestedClosureLeak: @unchecked Sendable {
    private var outerHandler: (() -> Void)?
    var data: [String] = []

    init() {
        // BAD: Nested closures both capture self strongly
        self.outerHandler = { [self] in
            let innerHandler = { [self] in
                self.data.append("item")
            }
            innerHandler()
        }
    }
}

// MARK: - Escaping Closure Stored Property

final class AsyncOperationLeak: @unchecked Sendable {
    private var completionHandler: ((String) -> Void)?
    var result: String = ""

    init() {}

    func startOperation() {
        // BAD: Storing closure that captures self
        self.completionHandler = { [self] value in
            self.result = value
        }

        DispatchQueue.global().async {
            self.completionHandler?("done")
        }
    }
}

// MARK: - Circular Reference Chain

final class NodeA: @unchecked Sendable {
    var nodeB: NodeB?
    init() {}
}

final class NodeB: @unchecked Sendable {
    var nodeC: NodeC?
    init() {}
}

final class NodeC: @unchecked Sendable {
    // BAD: Creates A -> B -> C -> A cycle
    var nodeA: NodeA?
    init() {}
}

/// Creates a circular chain of references.
func createCircularChain() -> NodeA {
    let a = NodeA()
    let b = NodeB()
    let c = NodeC()

    a.nodeB = b
    b.nodeC = c
    c.nodeA = a // Completes the cycle

    return a
}

// MARK: - Observation Pattern Leak

final class LeakingObservable: @unchecked Sendable {
    // BAD: Stores observers strongly
    private var observers: [LeakingObserver] = []

    init() {}

    func addObserver(_ observer: LeakingObserver) {
        observers.append(observer)
    }

    func notify() {
        observers.forEach { $0.onUpdate() }
    }
}

final class LeakingObserver: @unchecked Sendable {
    let observable: LeakingObservable

    init(observable: LeakingObservable) {
        self.observable = observable
        observable.addObserver(self) // Creates cycle
    }

    func onUpdate() {
        print("Updated")
    }
}

// MARK: - DispatchWorkItem Leak

final class WorkItemLeak: @unchecked Sendable {
    private var workItem: DispatchWorkItem?
    var count: Int = 0

    init() {
        // BAD: WorkItem captures self strongly
        workItem = DispatchWorkItem { [self] in
            self.count += 1
        }
    }

    func execute() {
        workItem?.perform()
    }
}

// MARK: - Closure in Collection Leak

final class ClosureCollectionLeak: @unchecked Sendable {
    private var handlers: [() -> Void] = []
    var value: Int = 0

    init() {}

    func addHandler() {
        // BAD: Storing closure that captures self in array
        handlers.append { [self] in
            self.value += 1
        }
    }

    func executeAll() {
        handlers.forEach { $0() }
    }
}

// MARK: - Two-Way Binding Leak

final class ViewModelLeak: @unchecked Sendable {
    // BAD: Strong reference to view
    var view: ViewLeak?
    var data: String = "initial"

    init() {}

    func updateData(_ newData: String) {
        data = newData
        view?.refresh()
    }
}

final class ViewLeak: @unchecked Sendable {
    // BAD: Strong reference to viewModel creates cycle
    let viewModel: ViewModelLeak

    init(viewModel: ViewModelLeak) {
        self.viewModel = viewModel
        viewModel.view = self // Completes cycle
    }

    func refresh() {
        print("Refreshing with: \(viewModel.data)")
    }
}

// MARK: - NotificationCenter Block Leak

final class NotificationLeak: @unchecked Sendable {
    private var observer: NSObjectProtocol?
    var message: String = ""

    init() {
        // BAD: Block captures self strongly, observer stored indefinitely
        observer = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TestNotification"),
            object: nil,
            queue: .main
        ) { [self] notification in
            self.message = notification.name.rawValue
        }
    }

    // Even with deinit, it won't be called
    deinit {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
    }
}

// MARK: - Singleton Holding Closure Leak

final class SingletonClosureLeak: @unchecked Sendable {
    static let shared = SingletonClosureLeak()

    // BAD: Singleton holds closure that may capture instances
    var onEvent: (() -> Void)?

    private init() {}
}

final class ListenerLeak: @unchecked Sendable {
    var name: String = "listener"

    init() {
        // BAD: Singleton holds strong reference via closure
        SingletonClosureLeak.shared.onEvent = { [self] in
            print(self.name)
        }
    }
}

// MARK: - Map/Filter Closure Leak

final class StoredTransformLeak: @unchecked Sendable {
    private var transform: ((Int) -> Int)?
    var multiplier: Int = 2

    init() {
        // BAD: Stored transform captures self
        transform = { [self] value in
            value * self.multiplier
        }
    }

    func apply(_ value: Int) -> Int {
        transform?(value) ?? value
    }
}

// MARK: - Protocol with Closure Property Leak

protocol HandlerProtocol {
    var onComplete: (() -> Void)? { get set }
}

final class ProtocolHandlerLeak: HandlerProtocol, @unchecked Sendable {
    var onComplete: (() -> Void)?
    var status: String = "pending"

    init() {
        // BAD: Closure captures self
        onComplete = { [self] in
            self.status = "complete"
        }
    }
}

// MARK: - Recursive Structure Leak

final class RecursiveNodeLeak: @unchecked Sendable {
    var value: Int
    // BAD: Children hold strong reference back to parent via closure
    var children: [RecursiveNodeLeak] = []
    var onTap: (() -> Void)?

    init(value: Int, parent: RecursiveNodeLeak? = nil) {
        self.value = value
        if let parent {
            // BAD: Captures parent strongly
            onTap = {
                print("Parent value: \(parent.value)")
            }
        }
    }

    func addChild(_ value: Int) {
        children.append(RecursiveNodeLeak(value: value, parent: self))
    }
}
