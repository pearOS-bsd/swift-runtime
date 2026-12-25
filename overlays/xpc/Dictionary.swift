// SPDX-License-Identifier: BSD-2-Clause
// XPCDictionary and XPCRichError of libswiftXPC.  Not here yet: XPCArray and the typed peer-handler API.
import Darwin
import XPC
import PearXPCShims

public struct XPCDictionary {
	internal let object: xpc_object_t

	public init(_ value: xpc_object_t) {
		precondition(xpc_get_type(value) == XPC_TYPE_DICTIONARY, "not a dictionary")
		object = value
	}
	public init() { object = xpc_dictionary_create(nil, nil, 0) }

	public func withUnsafeUnderlyingDictionary<ReturnType>(_ closure: (xpc_object_t) throws -> ReturnType) rethrows -> ReturnType {
		try closure(object)
	}

	private func value(_ key: String, _ type: xpc_type_t) -> xpc_object_t? {
		guard let v = xpc_dictionary_get_value(object, key), xpc_get_type(v) == type else { return nil }
		return v
	}
	private func set(_ key: String, _ value: xpc_object_t?) { xpc_dictionary_set_value(object, key, value) }

	public subscript(key: String) -> xpc_object_t? {
		get { xpc_dictionary_get_value(object, key) }
		nonmutating set { set(key, newValue) }
	}
	public subscript(key: String) -> Bool? {
		get { value(key, XPC_TYPE_BOOL).map { xpc_bool_get_value($0) } }
		nonmutating set { set(key, newValue.map { xpc_bool_create($0) }) }
	}
	public subscript(key: String) -> String? {
		get { value(key, XPC_TYPE_STRING).map { String(cString: xpc_string_get_string_ptr($0)!) } }
		nonmutating set { set(key, newValue.map { xpc_string_create($0) }) }
	}
	public subscript(key: String) -> [UInt8]? {
		get {
			value(key, XPC_TYPE_DATA).map {
				Array(UnsafeRawBufferPointer(start: xpc_data_get_bytes_ptr($0), count: xpc_data_get_length($0)))
			}
		}
		nonmutating set { set(key, newValue.map { a in a.withUnsafeBytes { xpc_data_create($0.baseAddress, $0.count) } }) }
	}
	public subscript(key: String) -> XPCDictionary? {
		get { value(key, XPC_TYPE_DICTIONARY).map { XPCDictionary($0) } }
		nonmutating set { set(key, newValue?.object) }
	}
	public subscript<T: SignedInteger>(key: String) -> T? {
		get { value(key, XPC_TYPE_INT64).flatMap { T(exactly: xpc_int64_get_value($0)) } }
		nonmutating set { set(key, newValue.map { xpc_int64_create(Int64($0)) }) }
	}
	public subscript<T: UnsignedInteger>(key: String) -> T? {
		get { value(key, XPC_TYPE_UINT64).flatMap { T(exactly: xpc_uint64_get_value($0)) } }
		nonmutating set { set(key, newValue.map { xpc_uint64_create(UInt64($0)) }) }
	}
	public subscript<T: BinaryFloatingPoint>(key: String) -> T? {
		get { value(key, XPC_TYPE_DOUBLE).map { T(xpc_double_get_value($0)) } }
		nonmutating set { set(key, newValue.map { xpc_double_create(Double($0)) }) }
	}

	public subscript(key: String, as type: xpc_object_t.Type) -> xpc_object_t? { self[key] }
	public subscript(key: String, as type: xpc_type_t) -> xpc_object_t? { value(key, type) }
	public subscript(key: String, as type: Bool.Type) -> Bool? { self[key] }
	public subscript(key: String, as type: Bool.Type, default defaultValue: @autoclosure () -> Bool) -> Bool {
		(self[key] as Bool?) ?? defaultValue()
	}
	public subscript(key: String, as type: String.Type) -> String? { self[key] }
	public subscript(key: String, as type: [UInt8].Type) -> [UInt8]? { self[key] }
	public subscript(key: String, as type: XPCDictionary.Type) -> XPCDictionary? { self[key] }
	public subscript<T: BinaryInteger>(key: String, as type: T.Type) -> T? {
		if let v = value(key, XPC_TYPE_INT64) { return T(exactly: xpc_int64_get_value(v)) }
		if let v = value(key, XPC_TYPE_UINT64) { return T(exactly: xpc_uint64_get_value(v)) }
		return nil
	}
	public subscript<T: BinaryFloatingPoint>(key: String, as type: T.Type) -> T? { self[key] }
	public subscript<T: BinaryFloatingPoint>(key: String, as type: T.Type, default defaultValue: @autoclosure () -> T) -> T {
		(self[key] as T?) ?? defaultValue()
	}

	public func removeValue(forKey key: String) -> xpc_object_t? {
		let old = xpc_dictionary_get_value(object, key)
		xpc_dictionary_set_value(object, key, nil)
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
	public var keys: [String] {
		var result: [String] = []
		xpc_dictionary_apply(object) { key, _ in
			result.append(String(cString: key))
			return true
		}
		return result
	}
	public var values: [xpc_object_t] {
		var result: [xpc_object_t] = []
		xpc_dictionary_apply(object) { _, v in
			result.append(v)
			return true
		}
		return result
	}
}

extension XPCDictionary: Equatable, Hashable {
	public static func == (lhs: XPCDictionary, rhs: XPCDictionary) -> Bool { xpc_equal(lhs.object, rhs.object) }
	public func hash(into hasher: inout Hasher) { hasher.combine(xpc_hash(object)) }
}

extension XPCDictionary: CustomDebugStringConvertible {
	public var debugDescription: String {
		let c = xpc_copy_description(object)
		defer { free(c) }
		return String(cString: c)
	}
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
