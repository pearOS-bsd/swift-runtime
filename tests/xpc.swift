// XPCSession and XPCListener over a launchd Mach service: `xpc serve` is the job, `xpc` the client (tests/xpc.sh).
// The server decodes each message as the type of its place in the list and replies with the value, so every value crosses
// the wire twice; either end can run Apple's library or ours.
import XPC
import Foundation
import Dispatch

let service = "org.pearos.test.swiftxpc"
struct Inner: Codable { var x: Int; var y: [String] }
struct M: Codable { var b: Bool; var i: Int; var i8: Int8; var u: UInt64; var f: Float; var d: Double; var s: String; var data: Data; var opt: Int?; var none: Int?; var arr: [Int]; var dict: [String: Int]; var inner: Inner; var inners: [Inner]; var date: Date; var uuid: UUID }
struct T: Codable { var f: Bool; var a: Int16; var b: Int32; var c: Int64; var d: UInt; var e: UInt8; var g: UInt16; var h: UInt32; var s: String }
enum E: Codable { case a, b(Int), c(name: String) }
class Base: Codable { var x = 1 }
final class Derived: Base {
	var y = 2
	override init() { super.init() }
	required init(from d: Decoder) throws {
		let c = try d.container(keyedBy: K.self)
		y = try c.decode(Int.self, forKey: .y)
		try super.init(from: c.superDecoder())
	}
	override func encode(to e: Encoder) throws {
		var c = e.container(keyedBy: K.self)
		try c.encode(y, forKey: .y)
		try super.encode(to: c.superEncoder())
	}
	enum K: CodingKey { case y }
}

// endpoints of anonymous listeners cross the connection both ways
struct Door: Codable { var name: String; var door: XPCEndpoint }
let doors = DispatchQueue(label: "doors")
func anonymous(_ name: String) -> XPCListener {
	XPCListener(targetQueue: doors) { request in
		request.accept { (question: String) -> (any Encodable)? in "\(name) heard \(question)" }
	}
}

if CommandLine.arguments.count > 1 {
	let inside = anonymous("server")
	let decoders: [(XPCReceivedMessage) throws -> any Encodable] = [
		{ try $0.decode(as: M.self) },
		{ try $0.decode(as: T.self) },
		{ try $0.decode(as: Int.self) },
		{ try $0.decode(as: String.self) },
		{ try $0.decode(as: [Int].self) },
		{ try $0.decode(as: [[Int]].self) },
		{ try $0.decode(as: [Int?].self) },
		{ try $0.decode(as: Int?.self) },
		{ try $0.decode(as: Data.self) },
		{ try $0.decode(as: [Data].self) },
		{ try $0.decode(as: [Int: String].self) },
		{ try $0.decode(as: Bool.self) },
		{ try $0.decode(as: Float.self) },
		{ try $0.decode(as: Derived.self) },
		{ try $0.decode(as: [E].self) },
	]
	let listener = try XPCListener(service: service) { request in
		var next = 0
		return request.accept { (message: XPCReceivedMessage) -> (any Encodable)? in
			if let visitor = try? message.decode(as: Door.self) {
				do {
					let caller = try XPCSession(endpoint: visitor.door)
					defer { caller.cancel(reason: "done") }	// Apple traps on a session released without it
					let answer: String = try caller.sendSync("knock").decode(as: String.self)
					return Door(name: answer, door: inside.endpoint)
				} catch { return Door(name: "ERROR \(error)", door: inside.endpoint) }
			}
			defer { next += 1 }
			do { return try decoders[next % decoders.count](message) } catch { return "ERROR \(error)" }
		}
	}
	withExtendedLifetime(listener) { dispatchMain() }
}

let session = try XPCSession(machService: service)
func check<V: Codable>(_ value: V) {
	let json = JSONEncoder()
	json.outputFormatting = .sortedKeys
	let want = String(data: try! json.encode(value), encoding: .utf8)!
	do {
		let got = String(data: try json.encode(try session.sendSync(value).decode(as: V.self)), encoding: .utf8)!
		print(got == want ? "same \(V.self) \(want)" : "DIFFER \(V.self) \(want) \(got)")
	} catch { print("ERROR \(V.self) \(error)") }
}
check(M(b: true, i: -5, i8: 3, u: 7, f: 1.5, d: 2.5, s: "héllo", data: Data([1, 2, 3]), opt: 9, none: nil, arr: [1, 2], dict: ["k": 1], inner: Inner(x: 1, y: ["a"]), inners: [], date: Date(timeIntervalSinceReferenceDate: 10), uuid: UUID(uuidString: "00112233-4455-6677-8899-AABBCCDDEEFF")!) as M)
check(T(f: false, a: 1, b: 2, c: 3, d: 4, e: 5, g: 6, h: 7, s: "") as T)
check(42 as Int)
check("str" as String)
check([1, 2, 3] as [Int])
check([[1], [2]] as [[Int]])
check([1, nil] as [Int?])
check(nil as Int?)
check(Data() as Data)
check([Data([9]), Data([8, 7])] as [Data])
check([1: "x"] as [Int: String])
check(true as Bool)
check(1.5 as Float)
check(Derived() as Derived)
check([E.a, E.b(2), E.c(name: "n")] as [E])

let outside = anonymous("client")
do {
	let back: Door = try session.sendSync(Door(name: "open", door: outside.endpoint)).decode(as: Door.self)
	let inner = try XPCSession(endpoint: back.door)
	print(back.name, try inner.sendSync("hello").decode(as: String.self), back.door == outside.endpoint)
	inner.cancel(reason: "end")
} catch { print("ERROR door \(error)") }

var d = XPCDictionary()
d["b"] = true
d["s"] = "text"
d["i"] = Int(-4)
d["u"] = UInt(4)
d["f"] = 1.25
print(d["b", as: Bool.self]!, d["s", as: String.self]!, d["i", as: Int.self]!, d["u", as: Int.self]!, d["f", as: Double.self]!)
print(d.count, d.keys.sorted(), d["s", as: Bool.self] == nil)
session.cancel(reason: "end")
