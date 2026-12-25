// XPCDictionary, XPCArray, XPCEndpoint and anonymous listeners, compiled against the SDK: the same lines with either library.
import Darwin
import XPC
import Dispatch

setvbuf(stdout, nil, _IONBF, 0)

var d = XPCDictionary()
d["i"] = 1 as Int?; d["u"] = 300 as UInt?; d["f"] = 1.5 as Float?; d["b"] = true as Bool?; d["s"] = "x" as String?
d["o"] = xpc_int64_create(1) as xpc_object_t?; d["d"] = XPCDictionary() as XPCDictionary?
print(d.keys.sorted())
d["i"] = nil as Int?; d["b"] = nil as Bool?; d["o"] = nil as xpc_object_t?; d["s"] = nil as String?; d["d"] = nil as XPCDictionary?
print(d.keys.sorted())
print(d["i", as: UInt.self] as Any, d["u", as: Int8.self] as Any, d["i", as: Double.self] as Any, d["f", as: Int.self] as Any,
	d["f"] as Float? as Any, d["x", default: 2.5], d.count, d.isEmpty, d == d, d["f", as: XPC_TYPE_DOUBLE] != nil)

var a = XPCArray()
print(a.count, a.isEmpty)
a.withUnsafeUnderlyingArray { r in
	xpc_array_append_value(r, xpc_int64_create(-1))
	xpc_array_append_value(r, xpc_uint64_create(9))
	xpc_array_append_value(r, xpc_double_create(2.5))
	xpc_array_append_value(r, xpc_string_create("s"))
	xpc_array_append_value(r, xpc_bool_create(true))
}
for i in 0..<a.count {
	print(i, a[i] as Int? as Any, a[i] as UInt? as Any, a[i] as Double? as Any, a[i, as: String.self] as Any,
		a[i, as: Bool.self] as Any, a[i, as: XPC_TYPE_BOOL] != nil)
}
a[0] = nil as Int?; a[3] = nil as String?
print(a[0] as Int? as Any, a[3] as String? as Any)
a[0] = "now a string" as String?
print(a[0] as String? as Any, a.map { $0.index }, a == a)
a.forEach { (i: Int, _: xpc_object_t) in print(i, terminator: " ") }
print()

// an anonymous listener in this process, reached through its endpoint
let queue = DispatchQueue(label: "server")
final class Peer: XPCPeerHandler {
	func handleIncomingRequest(_ message: XPCDictionary) -> XPCDictionary? {
		var reply = XPCDictionary()
		reply["twice"] = (message["n", as: Int.self] ?? 0) * 2
		return reply
	}
	func handleCancellation(error: XPCRichError) {}
}
let typed = XPCListener(targetQueue: queue) { request in request.accept { _ in Peer() } }
let endpoint = typed.endpoint
let session = try XPCSession(endpoint: endpoint)
var m = XPCDictionary()
m["n"] = 21
print(try session.sendSync(message: m)["twice", as: Int.self] as Any)
let done = DispatchSemaphore(value: 0)
session.send(message: m) { result in
	if case .success(let r) = result { print("async", r["twice", as: Int.self] as Any) }
	done.signal()
}
done.wait()
session.cancel(reason: "end")

struct Hello: Codable { var name: String; var peer: XPCEndpoint? }
let codable = XPCListener(targetQueue: queue) { request in
	request.accept { (h: Hello) -> (any Encodable)? in Hello(name: "hello \(h.name)", peer: h.peer) }
}
let s2 = try XPCSession(endpoint: codable.endpoint)
let back: Hello = try s2.sendSync(Hello(name: "pear", peer: endpoint))
print(back.name, back.peer == endpoint, endpoint == codable.endpoint)
try s2.send(Hello(name: "async", peer: nil)) { (r: Result<Hello, any Error>) in
	if case .success(let h) = r { print(h.name, h.peer == nil) }
	done.signal()
}
done.wait()
let third = try XPCSession(endpoint: back.peer!)
print(try third.sendSync(message: m)["twice", as: Int.self] as Any)

let handoff = XPCListener(targetQueue: queue) { request in
	request.accept { (message: XPCReceivedMessage) -> (any Encodable)? in
		print("expects reply", message.expectsReply, "sync", message.isSync)
		return message.handoffReply(to: .global()) { message.reply("later") }
	}
}
let s3 = try XPCSession(endpoint: handoff.endpoint)
print(try s3.sendSync("now").decode(as: String.self))

let refusing = XPCListener(targetQueue: queue) { $0.reject(reason: "no") }
let s4 = try XPCSession(endpoint: refusing.endpoint)
do { _ = try s4.sendSync(message: m); print("accepted") } catch let e as XPCRichError { print("rejected, can retry", e.canRetry, e.debugDescription) }

func attempt(_ name: String, _ body: () throws -> Void) {
	do { try body(); print(name, "ok") }
	catch let e as XPCRichError { print(name, e.canRetry, e) }
	catch { print(name, "other", error) }
}
attempt("after refusal") { _ = try s4.sendSync(message: m) }
let s5 = try XPCSession(endpoint: typed.endpoint, cancellationHandler: { e in print("cancel handler", e.canRetry, e); done.signal() })
s5.cancel(reason: "x")
done.wait()
attempt("after cancel") { try s5.send(message: m) }
s5.send(message: m) { r in print("async after cancel", r) }
usleep(100000)
attempt("no such mach service") {
	let s6 = try XPCSession(machService: "org.pearos.nothing.here")
	_ = try s6.sendSync(message: m)
}
typed.cancel()
