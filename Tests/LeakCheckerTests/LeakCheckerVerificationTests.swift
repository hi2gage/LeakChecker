import Testing
import LeakChecker

// MARK: - Leak Detection Tests
// These tests verify that LeakChecker correctly identifies memory leaks.
// Tests PASS when the expected leak IS detected (using expectLeak: true).

@Suite(.leakChecking)
struct ClosureLeakDetectionTests {
    let sut: ClosureRetainCycle

    init() {
        sut = #track(ClosureRetainCycle(), expectLeak: true)
    }

    @Test
    func detectsClosureRetainCycle() {
        sut.increment()
    }
}

@Suite(.leakChecking)
struct ImplicitCaptureDetectionTests {
    let sut: ImplicitSelfCapture

    init() {
        sut = #track(ImplicitSelfCapture(), expectLeak: true)
    }

    @Test
    func detectsImplicitSelfCapture() {
        _ = sut.name
    }
}

@Suite(.leakChecking)
struct DelegateLeakDetectionTests {
    let controller: LeakingController

    init() {
        controller = #track(LeakingController(), expectLeak: true)
    }

    @Test
    func detectsDelegateRetainCycle() {
        controller.service.doWork()
    }
}

@Suite(.leakChecking)
struct ParentChildLeakDetectionTests {
    let parent: LeakingParent

    init() {
        parent = #track(LeakingParent(), expectLeak: true)
    }

    @Test
    func detectsParentChildCycle() {
        parent.addChild()
    }
}

@Suite(.leakChecking)
struct CircularChainDetectionTests {
    let nodeA: NodeA

    init() {
        nodeA = #track(createCircularChain(), expectLeak: true)
    }

    @Test
    func detectsCircularReferenceChain() {
        _ = nodeA.nodeB?.nodeC?.nodeA
    }
}

@Suite(.leakChecking)
struct ObserverLeakDetectionTests {
    let observable: LeakingObservable
    let observer: LeakingObserver

    init() {
        observable = #track(LeakingObservable(), expectLeak: true)
        observer = #track(LeakingObserver(observable: observable), expectLeak: true)
    }

    @Test
    func detectsObserverRetainCycle() {
        observable.notify()
    }
}

@Suite(.leakChecking)
struct NestedClosureDetectionTests {
    let sut: NestedClosureLeak

    init() {
        sut = #track(NestedClosureLeak(), expectLeak: true)
    }

    @Test(.leakChecking)
    func detectsNestedClosureLeak() {
        _ = sut.data
    }
}

@Suite(.leakChecking)
struct AsyncOperationDetectionTests {
    let sut: AsyncOperationLeak

    init() {
        sut = #track(AsyncOperationLeak(), expectLeak: true)
    }

    @Test
    func detectsAsyncOperationLeak() {
        sut.startOperation()
    }
}

// MARK: - No False Positives Tests
// These tests verify that LeakChecker does NOT report leaks for safe code.

@Suite(.leakChecking)
struct SafeClosureTests {
    let weakSelf: WeakSelfClosure
    let unownedSelf: UnownedSelfClosure

    init() {
        weakSelf = #track(WeakSelfClosure())
        unownedSelf = #track(UnownedSelfClosure())
    }

    @Test
    func noLeakWithWeakSelf() {
        weakSelf.increment()
    }

    @Test
    func noLeakWithUnownedSelf() {
        unownedSelf.increment()
    }
}

@Suite(.leakChecking)
struct SafeDelegateTests {
    let controller: SafeController

    init() {
        controller = #track(SafeController())
    }

    @Test
    func noLeakWithWeakDelegate() {
        controller.service.doWork()
    }
}

@Suite(.leakChecking)
struct SafeParentChildTests {
    let parent: SafeParent

    init() {
        parent = #track(SafeParent())
    }

    @Test
    func noLeakWithWeakParent() {
        parent.addChild()
        parent.addChild()
    }
}

@Suite(.leakChecking)
struct SafeObserverTests {
    let observable: SafeObservable
    let observer: SafeObserver

    init() {
        observable = #track(SafeObservable())
        observer = #track(SafeObserver(observable: observable))
    }

    @Test
    func noLeakWithSafeObserver() {
        observable.notify()
    }
}

@Suite(.leakChecking)
struct SimpleClassTests {
    let manager: SimpleDataManager
    let processor: DataProcessor

    init() {
        manager = #track(SimpleDataManager())
        processor = #track(DataProcessor(items: [1, 2, 3]))
    }

    @Test
    func noLeakWithSimpleClass() {
        manager.add("test")
        manager.clear()
    }

    @Test
    func noLeakWithNonStoredClosure() {
        let doubled = processor.process { $0 * 2 }
        #expect(doubled == [2, 4, 6])
    }
}

// MARK: - Per-Test Leak Checking with @Test(.leakChecking)
// These tests demonstrate using the trait on individual tests instead of suites.

struct PerTestLeakCheckingTests {

    @Test(.leakChecking)
    func detectsClosureLeak() {
        let sut = #track(ClosureRetainCycle(), expectLeak: true)
        sut.increment()
    }

    @Test(.leakChecking)
    func detectsDelegateLeak() {
        let controller = #track(LeakingController(), expectLeak: true)
        controller.service.doWork()
    }

    @Test(.leakChecking)
    func detectsParentChildLeak() {
        let parent = #track(LeakingParent(), expectLeak: true)
        parent.addChild()
    }

    @Test(.leakChecking)
    func detectsNestedClosureLeak() {
        let sut = #track(NestedClosureLeak(), expectLeak: true)
        _ = sut.data
    }

    @Test(.leakChecking)
    func noLeakWithWeakSelf() {
        let sut = #track(WeakSelfClosure())
        sut.increment()
    }

    @Test(.leakChecking)
    func noLeakWithSafeDelegate() {
        let controller = #track(SafeController())
        controller.service.doWork()
    }

    @Test(.leakChecking)
    func noLeakWithSimpleClass() {
        let manager = #track(SimpleDataManager())
        manager.add("test")
    }
}

// MARK: - Advanced Leak Pattern Tests

struct AdvancedLeakPatternTests {

    @Test(.leakChecking)
    func detectsWorkItemLeak() {
        let sut = #track(WorkItemLeak(), expectLeak: true)
        sut.execute()
    }

    @Test(.leakChecking)
    func detectsClosureCollectionLeak() {
        let sut = #track(ClosureCollectionLeak(), expectLeak: true)
        sut.addHandler()
        sut.executeAll()
    }

    @Test(.leakChecking)
    func detectsTwoWayBindingLeak() {
        let viewModel = #track(ViewModelLeak(), expectLeak: true)
        let view = #track(ViewLeak(viewModel: viewModel), expectLeak: true)
        view.refresh()
    }

    @Test(.leakChecking)
    func detectsNotificationLeak() {
        let sut = #track(NotificationLeak(), expectLeak: true)
        _ = sut.message
    }

    @Test(.leakChecking)
    func detectsListenerLeak() {
        let sut = #track(ListenerLeak(), expectLeak: true)
        _ = sut.name
    }

    @Test(.leakChecking)
    func detectsStoredTransformLeak() {
        let sut = #track(StoredTransformLeak(), expectLeak: true)
        _ = sut.apply(5)
    }

    @Test(.leakChecking)
    func detectsProtocolHandlerLeak() {
        let sut = #track(ProtocolHandlerLeak(), expectLeak: true)
        sut.onComplete?()
    }

    @Test(.leakChecking)
    func detectsRecursiveNodeLeak() {
        let parent = #track(RecursiveNodeLeak(value: 1), expectLeak: true)
        parent.addChild(2)
    }
}

// MARK: - Advanced Safe Pattern Tests

struct AdvancedSafePatternTests {

    @Test(.leakChecking)
    func noLeakWithSafeLazyVar() {
        let sut = #track(SafeLazyVar())
        sut.greet()
    }

    @Test(.leakChecking)
    func noLeakWithSafeWorkItem() {
        let sut = #track(SafeWorkItem())
        sut.execute()
    }

    @Test(.leakChecking)
    func noLeakWithSafeClosureCollection() {
        let sut = #track(SafeClosureCollection())
        sut.addHandler()
        sut.executeAll()
    }

    @Test(.leakChecking)
    func noLeakWithSafeTwoWayBinding() {
        let viewModel = #track(SafeViewModel())
        let view = #track(SafeView(viewModel: viewModel))
        view.refresh()
    }

    @Test(.leakChecking)
    func noLeakWithSafeNotification() {
        let sut = #track(SafeNotificationObserver())
        _ = sut.message
    }

    @Test(.leakChecking)
    func noLeakWithSafeListener() {
        let sut = #track(SafeListener())
        _ = sut.name
    }

    @Test(.leakChecking)
    func noLeakWithSafeRecursiveNode() {
        let parent = #track(SafeRecursiveNode(value: 1))
        parent.addChild(2)
    }
}
