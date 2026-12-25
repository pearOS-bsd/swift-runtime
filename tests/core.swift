// SPDX-License-Identifier: BSD-2-Clause
// Standard library only.  Deterministic output: the same program must print the same lines with Apple's libraries and with ours.
protocol Shape: CustomStringConvertible { var area: Double { get } }
struct Square: Shape { let side: Double; var area: Double { side * side }; var description: String { "Square(\(side))" } }
final class Circle: Shape { let r: Double; init(_ r: Double) { self.r = r }; deinit { print("deinit circle", r) }
	var area: Double { 3.14159265358979 * r * r }; var description: String { "Circle(\(r))" } }
enum Oops: Error, Equatable { case bad(Int) }
func check(_ n: Int) throws -> Int { guard n % 3 != 0 else { throw Oops.bad(n) }; return n * n }
func largest<T: Comparable>(_ a: [T]) -> T? { a.max() }

do {
	let shapes: [any Shape] = [Square(side: 2), Circle(1.5), Square(side: 0.5)]
	for s in shapes.sorted(by: { $0.area < $1.area }) { print(s, s.area) }
}
for i in 1...6 { do { print("check", i, try check(i)) } catch { print("error", error) } }
var words: [String: Int] = [:]
for w in "to be or not to be that is the question".split(separator: " ") { words[String(w), default: 0] += 1 }
for (k, v) in words.sorted(by: { $0.key < $1.key }) { print(k, v) }
let u = "héllo wörld 👨‍👩‍👧 🇷🇴 e\u{301}"
print(u.count, u.unicodeScalars.count, u.utf16.count, u.utf8.count, u.uppercased(), String(u.reversed()))
print(u == "héllo wörld 👨‍👩‍👧 🇷🇴 é", largest([3, 9, 2])!, largest(["pear", "apple"])!)
print((1...100).reduce(0, +), (0..<10).map { $0 * $0 }.filter { $0 % 2 == 0 }, stride(from: 0.0, to: 1.0, by: 0.25).map { $0 })
print(Int.max, Int64.min, UInt8(200) &+ 100, 1.0 / 3.0, Float(1) / 7, Double("2.5e10")!, Int("-42")!, String(255, radix: 16, uppercase: true))
let m = Mirror(reflecting: Square(side: 4))
print(m.subjectType, m.children.map { "\($0.label!)=\($0.value)" })
print(Set([3, 1, 2, 3, 1]).sorted(), Array(zip("abc", [1, 2, 3])), type(of: shapesDummy()))
func shapesDummy() -> Any { [1: ["a"]] }
var big = Array((0..<100_000).reversed()); big.sort()
print(big[0], big[99_999], big.count, Dictionary(grouping: big.prefix(12), by: { $0 % 4 }).sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" })
