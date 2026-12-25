// What libswiftXPC exports beyond its public interface, compiled against our module (the names are Apple's, so the same
// program runs with either library): the same lines with both.
import Darwin
import Foundation
import XPC

setvbuf(stdout, nil, _IONBF, 0)

var t = audit_token_t()
t.val = (1, 2, 3, 4, 5, 6, 7, 8)
print(t.auid, t.euid, t.egid, t.ruid, t.rgid, t.pid, t.asid, t.execcnt, t.isValid)
for i in 0..<8 {
	var u = t
	withUnsafeMutableBytes(of: &u) { $0.storeBytes(of: 99, toByteOffset: i * 4, as: UInt32.self) }
	print(i, t.fromSameProcessAs(u), terminator: "; ")
}
for i in [5, 7] {
	for x: UInt32 in [0, ~0] {
		var v = t
		withUnsafeMutableBytes(of: &v) { $0.storeBytes(of: x, toByteOffset: i * 4, as: UInt32.self) }
		print(i, x, v.isValid)
	}
}
var z = audit_token_t()
print(z.isValid)
z.val = (~0, ~0, ~0, ~0, ~0, ~0, ~0, ~0)
print(z.isValid)
print([UInt8]([0, 1, 0xab, 0xff]).byteDescription, [UInt8]([]).byteDescription, [UInt8](repeating: 7, count: 40).byteDescription)

struct S: Codable { var a = 1; var b = "two" }
var d = XPCDictionary()
try d.encode(S(), forKey: "k")
print(try d.decode(as: S.self, forKey: "k").b, d.contains(key: "k"), d.contains(key: "no"), d.createReply() == nil)
print(d["k", as: XPC_TYPE_DICTIONARY] != nil)

for o in [xpc_int64_create(3), xpc_string_create("hi"), xpc_bool_create(true)] {
	let c = XPCCodableObject(copying: o)
	print(c.type == xpc_get_type(o), c == XPCCodableObject(copying: o), c.hashValue == XPCCodableObject(copying: o).hashValue,
		xpc_equal(c.copyUnderlyingXPCObject(), o))
}
// XPC objects travel only in the messages of sessions and dictionaries, not through the coder's SPI
let object = XPCCodableObject(copying: xpc_int64_create(5))
do { _ = try testEncodeDecodePipeline(object, userInfo: [:]) } catch { print(error) }
do { _ = try XPCEncodedContents(value: object, userInfo: [:]) } catch { print(error) }
do { _ = try encodeToEncodingContainer(object, userInfo: [:]) } catch { print(error) }
var holder = XPCDictionary()
try holder.encode(object, forKey: "o")
print(xpc_int64_get_value(try holder.decode(as: XPCCodableObject.self, forKey: "o").copyUnderlyingXPCObject()))
do { _ = try JSONEncoder().encode(object) } catch { print(error) }

let contents = try XPCEncodedContents(value: S(a: 4, b: "c"), userInfo: [:])
print(try contents.decode(as: S.self, userInfo: [:]).a)
let node = try encodeToEncodingContainer([1, 2, 3], userInfo: [:])
print(try decodeFromEncodingContainer([Int].self, from: node, userInfo: [:]))

struct U: Codable {
	var seen = ""
	init() {}
	init(from decoder: any Decoder) throws { seen = decoder.userInfo[CodingUserInfoKey(rawValue: "mine")!] as? String ?? "-" }
	func encode(to encoder: any Encoder) throws {
		print("encoding with", encoder.userInfo.keys.map { $0.rawValue }.sorted())
		var c = encoder.singleValueContainer()
		try c.encode(0)
	}
}
let key = CodingUserInfoKey(rawValue: "mine")!
print(try testEncodeDecodePipeline(U(), userInfo: [key: "value"]).seen)

print(xpc_uuid_get_uuid(xpc_uuid_create_with_uuid((1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16)))! .15)
let o = xpc_int64_create(8)
_ = xpc_retain(o)
xpc_release(o)
print(xpc_int64_get_value(o), xpc_session_create_flags_t.inactive.rawValue, xpc_session_create_flags_t.privileged.rawValue)

let queue = DispatchQueue(label: "server")
let listener = XPCListener(targetQueue: queue) { request in
	print("peer pid", request.withUnsafeAuditToken { $0.pid == UInt32(getpid()) })
	return request.accept { (m: XPCReceivedMessage) -> (any Encodable)? in
		print("from me", m.auditToken.pid == UInt32(getpid()), m.auditToken.isValid)
		m.reply("done", userInfo: [:])
		return nil
	}
}
print(listener.targetQueue === queue, listener.debugDescription, listener.endpoint.debugDescription.hasPrefix("XPCCodableObject (containing: <endpoint"))
let session = try XPCSession(endpoint: listener.endpoint)
print(session.debugDescription)
print(try session.sendSync(1).decode(as: String.self), session.auditToken.pid == UInt32(getpid()))
