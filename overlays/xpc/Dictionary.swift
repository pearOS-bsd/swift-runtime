// SPDX-License-Identifier: BSD-2-Clause
// XPCDictionary and XPCRichError of libswiftXPC.  The accessors behave as Apple's do on macOS 26.7.2 (tests/xpcvalues.swift):
// the number getters take either integer type, assigning nil to a number, Bool or plain object does nothing.
import Darwin
import XPC
import PearXPCShims

internal func typed(_ v: xpc_object_t?, _ type: xpc_type_t) -> xpc_object_t? {
	guard let v, xpc_get_type(v) == type else { return nil }
	return v
}
internal func integerValue<T: BinaryInteger>(_ v: xpc_object_t?) -> T? {
	if let v = typed(v, pear_XPC_TYPE_INT64()) { return T(exactly: xpc_int64_get_value(v)) }
	if let v = typed(v, pear_XPC_TYPE_UINT64()) { return T(exactly: xpc_uint64_get_value(v)) }
	return nil
}
internal func floatingValue<T: BinaryFloatingPoint>(_ v: xpc_object_t?) -> T? {
	if let v = typed(v, pear_XPC_TYPE_DOUBLE()) { return T(xpc_double_get_value(v)) }
	if let v = typed(v, pear_XPC_TYPE_INT64()) { return T(xpc_int64_get_value(v)) }
	if let v = typed(v, pear_XPC_TYPE_UINT64()) { return T(xpc_uint64_get_value(v)) }
	return nil
}
internal func boolValue(_ v: xpc_object_t?) -> Bool? { typed(v, pear_XPC_TYPE_BOOL()).map { xpc_bool_get_value($0) } }
internal func stringValue(_ v: xpc_object_t?) -> String? {
	typed(v, pear_XPC_TYPE_STRING()).map { String(cString: xpc_string_get_string_ptr($0)!) }
}
internal func description(of object: xpc_object_t) -> String {
	let c = xpc_copy_description(object)
	defer { free(c) }
	return String(cString: c)
}

public struct XPCDictionary {
	internal let object: xpc_object_t

	public init(_ value: xpc_object_t) {
		precondition(xpc_get_type(value) == pear_XPC_TYPE_DICTIONARY(), "not a dictionary")
		object = value
	}
	public init() { object = xpc_dictionary_create(nil, nil, 0) }

	public func withUnsafeUnderlyingDictionary<ReturnType>(_ closure: (xpc_object_t) throws -> ReturnType) rethrows -> ReturnType {
		try closure(object)
	}

	private func get(_ key: String) -> xpc_object_t? { xpc_dictionary_get_value(object, key) }
	private func set(_ key: String, _ value: xpc_object_t?) { xpc_dictionary_set_value(object, key, value) }

	public subscript(key: String) -> xpc_object_t? {
		get { self.get(key) }
		set { if let newValue { set(key, newValue) } }
	}
	public subscript(key: String) -> Bool? {
		get { boolValue(get(key)) }
		set { if let newValue { set(key, xpc_bool_create(newValue)) } }
	}
	public subscript(key: String) -> String? {
		get { stringValue(get(key)) }
		set { set(key, newValue.map { xpc_string_create($0) }) }
	}
	public subscript(key: String) -> [UInt8]? {
		get {
			typed(get(key), pear_XPC_TYPE_DATA()).map {
				[UInt8](UnsafeRawBufferPointer(start: xpc_data_get_bytes_ptr($0), count: xpc_data_get_length($0)))
			}
		}
		set { set(key, newValue.map { a in a.withUnsafeBytes { xpc_data_create($0.baseAddress, $0.count) } }) }
	}
	public subscript(key: String) -> XPCDictionary? {
		get { typed(get(key), pear_XPC_TYPE_DICTIONARY()).map { XPCDictionary($0) } }
		set { set(key, newValue?.object) }
	}
	public subscript(key: String) -> XPCArray? {
		get { typed(get(key), pear_XPC_TYPE_ARRAY()).map { XPCArray($0) } }
		set { set(key, newValue?.object) }
	}
	public subscript(key: String) -> XPCEndpoint? {
		get { typed(get(key), pear_XPC_TYPE_ENDPOINT()).map { XPCEndpoint($0) } }
		set { set(key, newValue?._endpoint) }
	}
	public subscript<T: SignedInteger>(key: String) -> T? {
		get { integerValue(get(key)) }
		set { if let newValue { set(key, xpc_int64_create(Int64(newValue))) } }
	}
	public subscript<T: UnsignedInteger>(key: String) -> T? {
		get { integerValue(get(key)) }
		set { if let newValue { set(key, xpc_uint64_create(UInt64(newValue))) } }
	}
	public subscript<T: BinaryFloatingPoint>(key: String) -> T? {
		get { floatingValue(get(key)) }
		set { if let newValue { set(key, xpc_double_create(Double(newValue))) } }
	}

	public subscript(key: String, as type: any OS_xpc_object.Type = xpc_object_t.self) -> xpc_object_t? { self.get(key) }
	public subscript(key: String, as type: xpc_type_t) -> xpc_object_t? { typed(get(key), type) }
	public subscript(key: String, as type: Bool.Type = Bool.self) -> Bool? { boolValue(get(key)) }
	public subscript(key: String, as type: Bool.Type = Bool.self, default defaultValue: @autoclosure () -> Bool) -> Bool {
		boolValue(get(key)) ?? defaultValue()
	}
	public subscript(key: String, as type: String.Type = String.self) -> String? { stringValue(get(key)) }
	public subscript(key: String, as type: [UInt8].Type = [UInt8].self) -> [UInt8]? { self[key] }
	public subscript(key: String, as type: XPCDictionary.Type = XPCDictionary.self) -> XPCDictionary? { self[key] }
	public subscript(key: String, as type: XPCArray.Type = XPCArray.self) -> XPCArray? { self[key] }
	public subscript(key: String, as type: XPCEndpoint.Type = XPCEndpoint.self) -> XPCEndpoint? { self[key] }
	public subscript<T: BinaryInteger>(key: String, as type: T.Type = T.self) -> T? { integerValue(get(key)) }
	public subscript<T: BinaryFloatingPoint>(key: String, as type: T.Type = T.self) -> T? { floatingValue(get(key)) }
	public subscript<T: BinaryFloatingPoint>(key: String, as type: T.Type = T.self, default defaultValue: @autoclosure () -> T) -> T {
		floatingValue(get(key)) ?? defaultValue()
	}

	@discardableResult
	public func removeValue(forKey key: String) -> xpc_object_t? {
		let old = get(key)
		set(key, nil)
		return old
	}
	public func copy(into destination: XPCDictionary) {
		xpc_dictionary_apply(object) { key, v in
			xpc_dictionary_set_value(destination.object, key, v)
			return true
		}
	}
	public var count: Int { xpc_dictionary_get_count(object) }
	public var isEmpty: Bool { count == 0 }
	public var keys: [String] { map { $0.key } }
	public var values: [xpc_object_t] { map { $0.value } }
	public func contains(key: String) -> Bool { get(key) != nil }

	public typealias KeyValuePair = (key: String, value: xpc_object_t)
	private var pairs: [KeyValuePair] {
		var result: [KeyValuePair] = []
		xpc_dictionary_apply(object) { key, v in
			result.append((String(cString: key), v))
			return true
		}
		return result
	}
	public func forEach(_ body: (String, xpc_object_t) throws -> Void) rethrows {
		for p in pairs { try body(p.key, p.value) }
	}
	public func forEach(_ body: (KeyValuePair) throws -> Void) rethrows {
		for p in pairs { try body(p) }
	}
	public func map<ReturnType>(_ transform: (KeyValuePair) throws -> ReturnType) rethrows -> [ReturnType] {
		var result: [ReturnType] = []
		for p in pairs { result.append(try transform(p)) }
		return result
	}

	/// The reply to a received message, to be filled and sent with `sendReply()`.
	public func createReply() -> XPCDictionary? { xpc_dictionary_create_reply(object).map { XPCDictionary($0) } }
	public func sendReply() {
		guard let connection = xpc_dictionary_get_remote_connection(object) else { return }
		xpc_connection_send_message(connection, object)
	}
	public func reply(_ reply: XPCDictionary) {
		guard let answer = createReply() else { return }
		reply.copy(into: answer)
		answer.sendReply()
	}

	public var auditToken: audit_token_t {
		var token = audit_token_t()
		xpc_dictionary_get_audit_token(object, &token)
		return token
	}

	public func encode<T: Encodable>(_ value: T, forKey key: String) throws {
		try encode(value, forKey: key, withUserInfo: [:])
	}
	public func encode<T: Encodable>(_ value: T, forKey key: String, withUserInfo userInfo: [CodingUserInfoKey: Any]) throws {
		let body = xpc_dictionary_create(nil, nil, 0)
		try encodeBody(value, into: body, userInfo: userInfo)
		set(key, body)
	}
	public func decode<T: Decodable>(as type: T.Type, forKey key: String) throws -> T {
		try decode(as: type, forKey: key, withUserInfo: [:])
	}
	public func decode<T: Decodable>(as type: T.Type, forKey key: String, withUserInfo userInfo: [CodingUserInfoKey: Any]) throws -> T {
		guard let body = get(key) else { throw XPCRichError(reason: "no value for key \(key)") }
		return try decodeBody(type, from: body, userInfo: userInfo)
	}
}

extension XPCDictionary: Equatable, Hashable {
	public static func == (lhs: XPCDictionary, rhs: XPCDictionary) -> Bool { xpc_equal(lhs.object, rhs.object) }
	public func hash(into hasher: inout Hasher) { hasher.combine(xpc_hash(object)) }
}

extension XPCDictionary: CustomDebugStringConvertible {
	public var debugDescription: String { description(of: object) }
}

public struct XPCRichError: Error, Sendable {
	public let canRetry: Bool
	internal let reason: String

	internal init(_ event: xpc_object_t) {
		canRetry = xpc_equal(event, pear_XPC_ERROR_CONNECTION_INTERRUPTED())
		reason = xpc_dictionary_get_string(event, pear_XPC_ERROR_KEY_DESCRIPTION()).map { String(cString: $0) } ?? "XPC error"
	}
	internal init(reason: String, canRetry: Bool = false) {
		self.reason = reason
		self.canRetry = canRetry
	}
}

extension XPCRichError: CustomDebugStringConvertible {
	public var debugDescription: String { reason }
}
