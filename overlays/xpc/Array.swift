// SPDX-License-Identifier: BSD-2-Clause
// XPCArray of libswiftXPC: an index outside the array stops the program, as with Apple's library.
import XPC
import PearXPCShims

public struct XPCArray {
	internal let object: xpc_object_t

	public init(_ value: xpc_object_t) {
		precondition(xpc_get_type(value) == pear_XPC_TYPE_ARRAY(), "not an array")
		object = value
	}
	public init() { object = xpc_array_create(nil, 0) }

	public func withUnsafeUnderlyingArray<ReturnType>(_ closure: (xpc_object_t) throws -> ReturnType) rethrows -> ReturnType {
		try closure(object)
	}

	public var count: Int { xpc_array_get_count(object) }
	public var isEmpty: Bool { count == 0 }

	private func get(_ index: Int) -> xpc_object_t? {
		precondition(index >= 0 && index < count, "XPCArray index out of range")
		return xpc_array_get_value(object, index)
	}
	private func set(_ index: Int, _ value: xpc_object_t?) {
		precondition(index >= 0 && index < count, "XPCArray index out of range")
		if let value { xpc_array_set_value(object, index, value) }
	}

	public subscript(index: Int) -> xpc_object_t? {
		get { self.get(index) }
		set { set(index, newValue) }
	}
	public subscript(index: Int) -> Bool? {
		get { boolValue(get(index)) }
		set { set(index, newValue.map { xpc_bool_create($0) }) }
	}
	public subscript(index: Int) -> String? {
		get { stringValue(get(index)) }
		set { set(index, newValue.map { xpc_string_create($0) }) }
	}
	public subscript(index: Int) -> XPCDictionary? {
		get { typed(get(index), pear_XPC_TYPE_DICTIONARY()).map { XPCDictionary($0) } }
		set { set(index, newValue?.object) }
	}
	public subscript<T: SignedInteger>(index: Int) -> T? {
		get { integerValue(get(index)) }
		set { set(index, newValue.map { xpc_int64_create(Int64($0)) }) }
	}
	public subscript<T: UnsignedInteger>(index: Int) -> T? {
		get { integerValue(get(index)) }
		set { set(index, newValue.map { xpc_uint64_create(UInt64($0)) }) }
	}
	public subscript<T: BinaryFloatingPoint>(index: Int) -> T? {
		get { floatingValue(get(index)) }
		set { set(index, newValue.map { xpc_double_create(Double($0)) }) }
	}

	public subscript(index: Int, as type: any OS_xpc_object.Type = xpc_object_t.self) -> xpc_object_t? { self.get(index) }
	public subscript(index: Int, as type: xpc_type_t) -> xpc_object_t? { typed(get(index), type) }
	public subscript(index: Int, as type: Bool.Type = Bool.self) -> Bool? { boolValue(get(index)) }
	public subscript(index: Int, as type: Bool.Type = Bool.self, default defaultValue: @autoclosure () -> Bool) -> Bool {
		boolValue(get(index)) ?? defaultValue()
	}
	public subscript(index: Int, as type: String.Type = String.self) -> String? { stringValue(get(index)) }
	public subscript(index: Int, as type: XPCDictionary.Type = XPCDictionary.self) -> XPCDictionary? { self[index] }
	public subscript<T: BinaryInteger>(index: Int, as type: T.Type = T.self) -> T? { integerValue(get(index)) }
	public subscript<T: BinaryFloatingPoint>(index: Int, as type: T.Type = T.self) -> T? { floatingValue(get(index)) }
	public subscript<T: BinaryFloatingPoint>(index: Int, as type: T.Type = T.self, default defaultValue: @autoclosure () -> T) -> T {
		floatingValue(get(index)) ?? defaultValue()
	}

	public func copy(into destination: XPCArray) {
		for i in 0..<count { xpc_array_set_value(destination.object, i, xpc_array_get_value(object, i)) }
	}

	public typealias IndexValuePair = (index: Int, value: xpc_object_t)
	public func forEach(_ body: (Int, xpc_object_t) throws -> Void) rethrows {
		for i in 0..<count { try body(i, xpc_array_get_value(object, i)) }
	}
	public func forEach(_ body: (IndexValuePair) throws -> Void) rethrows {
		for i in 0..<count { try body((i, xpc_array_get_value(object, i))) }
	}
	public func map<ReturnType>(_ transform: (IndexValuePair) throws -> ReturnType) rethrows -> [ReturnType] {
		var result: [ReturnType] = []
		for i in 0..<count { result.append(try transform((i, xpc_array_get_value(object, i)))) }
		return result
	}
}

extension XPCArray: Equatable, Hashable {
	public static func == (lhs: XPCArray, rhs: XPCArray) -> Bool { xpc_equal(lhs.object, rhs.object) }
	public func hash(into hasher: inout Hasher) { hasher.combine(xpc_hash(object)) }
}

extension XPCArray: CustomDebugStringConvertible {
	public var debugDescription: String { description(of: object) }
}
