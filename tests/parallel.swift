// SPDX-License-Identifier: BSD-2-Clause
// Concurrency under load, Synchronization and Observation: printed lines must equal Apple's.
import Darwin
import Synchronization
import Observation

actor Counter {
    private(set) var value = 0
    func add(_ n: Int) { value += n }
}
struct Boom: Error { let n: Int }
enum Local { @TaskLocal static var name = "none" }
@MainActor func onMain() -> Bool { pthread_main_np() == 1 }
@globalActor actor Other { static let shared = Other() }
@Other func elsewhere() -> Bool { pthread_main_np() == 0 }

@Observable final class Model { var name = "a"; var count = 0; @ObservationIgnored var hidden = 0 }

@main struct Main {
    static func main() async {
        let c = Counter()
        await withTaskGroup(of: Void.self) { g in
            for i in 1...20_000 { g.addTask { await c.add(i) } }
        }
        print("actor", await c.value)

        let atomic = Atomic<Int>(0), lock = Mutex<[Int]>([])
        await withDiscardingTaskGroup { g in
            for i in 0..<10_000 {
                g.addTask {
                    atomic.wrappingAdd(1, ordering: .relaxed)
                    lock.withLock { $0.append(i) }
                }
            }
        }
        print("atomic", atomic.load(ordering: .sequentiallyConsistent), lock.withLock { ($0.count, $0.reduce(0, +)) })
        let ex = atomic.compareExchange(expected: 10_000, desired: 5, ordering: .acquiringAndReleasing)
        print(ex.exchanged, ex.original, atomic.exchange(9, ordering: .releasing), atomic.bitwiseOr(6, ordering: .relaxed))
        let wide = Atomic<WordPair>(WordPair(first: 1, second: 2))
        let old = wide.exchange(WordPair(first: 3, second: 4), ordering: .relaxed)
        print(old.first, old.second, wide.load(ordering: .relaxed).second, lock.withLockIfAvailable { $0.count } ?? -1)

        do {
            try await withThrowingTaskGroup(of: Int.self) { g in
                g.addTask { try await Task.sleep(for: .seconds(30)); return 1 }
                g.addTask { throw Boom(n: 7) }
                for try await v in g { print(v) }
            }
        } catch { print("caught", error) }

        let start = ContinuousClock.now
        await withTaskGroup(of: Int.self) { g in
            // 200 ms apart: the reference is one recording on a loaded macOS runner, and with 50 ms macOS itself printed [10, 30, 20, 40]
            // there (run 52436373068; its timers are coalesced or late by more than the gap), while ours printed the deadline order
            for i in [40, 10, 30, 20] { g.addTask { try? await Task.sleep(for: .milliseconds(i * 20)); return i } }
            var order: [Int] = []
            for await v in g { order.append(v) }
            print("order", order)
        }
        let waited = ContinuousClock.now - start
        print(waited >= .milliseconds(200), waited < .seconds(10))
        let t0 = SuspendingClock.now
        try? await Task.sleep(until: t0 + .milliseconds(50), tolerance: .zero, clock: .suspending)
        print(SuspendingClock.now - t0 >= .milliseconds(50))

        let task = Task { () -> String in
            while !Task.isCancelled { await Task.yield() }
            return "cancelled"
        }
        task.cancel()
        print(await task.value, task.isCancelled)
        let handled = Atomic<Bool>(false)
        let sleeper = Task {
            await withTaskCancellationHandler { try? await Task.sleep(for: .seconds(60)) } onCancel: { handled.store(true, ordering: .relaxed) }
        }
        sleeper.cancel(); await sleeper.value
        print("handler", handled.load(ordering: .relaxed))

        await Local.$name.withValue("bound") {
            print(Local.name, await Task { Local.name }.value, await Task.detached { Local.name }.value)
        }
        let stream = AsyncStream<Int> { k in Task { for i in 0..<1000 { k.yield(i) }; k.finish() } }
        print("stream", await stream.reduce(0, +))
        let (s, k) = AsyncThrowingStream.makeStream(of: Int.self, bufferingPolicy: .bufferingNewest(2))
        for i in 0..<5 { k.yield(i) }; k.finish(throwing: Boom(n: 1))
        do { for try await v in s { print(v) } } catch { print(error) }
        let resumed: Int = await withCheckedContinuation { cont in
            var th = pthread_t(bitPattern: 0)
            let box = Unmanaged.passRetained(Box(cont)).toOpaque()
            pthread_create(&th, nil, { p in Unmanaged<Box>.fromOpaque(p).takeRetainedValue().c.resume(returning: 42); return nil }, box)
            pthread_detach(th!)
        }
        print("thread", resumed)
        print(await onMain(), await elsewhere(), await MainActor.run { pthread_main_np() == 1 })
        async let a = fib(18), b = fib(17)
        print("fib", await a + b, Task.currentPriority.rawValue > 0)
        for p in [TaskPriority.high, .medium, .low, .background] {
            print(await Task.detached(priority: p) { Task.currentPriority.rawValue }.value)
        }

        let m = Model()
        let changes = Atomic<Int>(0)
        withObservationTracking { _ = m.name } onChange: { changes.wrappingAdd(1, ordering: .relaxed) }
        m.count = 1; m.hidden = 2; print("changes", changes.load(ordering: .relaxed))
        m.name = "b"; m.name = "c"; print("changes", changes.load(ordering: .relaxed), m.name, m.count, m.hidden)
    }
    static func fib(_ n: Int) async -> Int {
        if n < 2 { return n }
        async let a = fib(n - 1), b = fib(n - 2)
        return await a + b
    }
}
final class Box { let c: CheckedContinuation<Int, Never>; init(_ c: CheckedContinuation<Int, Never>) { self.c = c } }
