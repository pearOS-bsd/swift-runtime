// Apple's Swift frameworks of the shared cache (Foundation, Combine, SwiftUI) on top of our runtime libraries:
// run with Apple's cache only (tests/cache.sh).
import Combine
import Dispatch
import Foundation
import SwiftUI

struct P: Codable, Hashable { let name: String; let n: Int; let when: Date }
let p = P(name: "héllo", n: 7, when: Date(timeIntervalSince1970: 0))
let encoder = JSONEncoder()
encoder.outputFormatting = .sortedKeys
encoder.dateEncodingStrategy = .iso8601
let data = try encoder.encode(p)
print(String(decoding: data, as: UTF8.self))
let decoder = JSONDecoder()
decoder.dateDecodingStrategy = .iso8601
print(try decoder.decode(P.self, from: data) == p)
let ns = "a,b,c" as NSString
print(ns.components(separatedBy: ","), (["k": 1] as NSDictionary)["k"] as? Int ?? 0)
let any: Any = NSNumber(value: 3)
print(any as? Int ?? 0, any as? Double ?? 0, any is CustomStringConvertible, any as? any Encodable == nil)
print([3, 1, 2].publisher.map { $0 * 2 }.collect().map { $0.sorted() }.sink { print($0) })
let subject = PassthroughSubject<Int, Never>()
var seen = [Int]()
let c = subject.filter { $0 > 1 }.sink { seen.append($0) }
[1, 2, 3].forEach(subject.send)
print(seen)
c.cancel()
print(URL(string: "https://example.org/a/b?c=1")!.pathComponents, UUID(uuidString: "00112233-4455-6677-8899-AABBCCDDEEFF")!)
var a = AttributedString("bold")
a.font = .headline
print(a.characters.count, a.runs.count)
var path = NavigationPath()
path.append(1)
path.append("two")
print(path.count, Color.red.description, Text("x") == Text("x"))
let group = DispatchGroup()
Task.detached(priority: .userInitiated) { [group] in
	try await Task.sleep(nanoseconds: 1_000_000)
	print("task", Thread.isMainThread)
	group.leave()
}
group.enter()
group.wait()
NotificationCenter.default.post(name: .init("n"), object: nil)
print(RunLoop.main.run(mode: .default, before: Date()) || true, "done")
