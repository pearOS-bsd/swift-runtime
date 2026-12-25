// SPDX-License-Identifier: BSD-2-Clause
// Concurrency: tasks, task groups, actors, async streams.
actor Counter { var n = 0; func add(_ d: Int) -> Int { n += d; return n } }
func square(_ i: Int) async -> Int { await Task.yield(); return i * i }

@main struct Main {
	static func main() async {
		let c = Counter()
		let total = await withTaskGroup(of: Int.self) { g -> Int in
			for i in 1...200 { g.addTask { _ = await c.add(1); return await square(i) } }
			return await g.reduce(0, +)
		}
		print("total", total, "count", await c.n)
		async let a = square(7), b = square(9)
		print("async let", await a + b)
		let s = AsyncStream<Int> { k in for i in 0..<5 { k.yield(i) }; k.finish() }
		var got: [Int] = []
		for await v in s { got.append(v) }
		print("stream", got)
		let t = Task { () throws -> String in try await Task.sleep(nanoseconds: 20_000_000); try Task.checkCancellation(); return "slept" }
		print(try! await t.value)
		let k = Task { try await Task.sleep(nanoseconds: 10_000_000_000) }
		k.cancel()
		do { try await k.value } catch { print("cancelled", type(of: error)) }
		await MainActor.run { print("main actor ok") }
	}
}
