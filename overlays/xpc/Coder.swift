// SPDX-License-Identifier: BSD-2-Clause
// The Codable body Apple's libswiftXPC puts on the wire, as observed on macOS 26.7.2 (tests/xpcwire.swift prints ours):
// a message is {_CodableBody: data, _CodableOutOfLine: [data], _CodableOutOfLine4CodableObject: [], _CodableCoderVersion: 1,
// _CodableIsSync: bool}.  The body is a list of objects separated by 15; object 0 is the message.  An object starts with
// 13 0a (keyed), 13 0b (unkeyed) or 13 0c (single).  Inside: 11 + length + bytes + NUL is a key, 10 is the key "super",
// 14 + index refers to another object, 12 + index to out-of-line data; other tags are the values below.
import Darwin
import XPC
import PearXPCShims

// Foundation is not linked, as Apple's library does not: Data is known by its name and read as the bytes it is.
private func bytesOfData(_ value: any Encodable) -> [UInt8]? {
	guard String(reflecting: type(of: value)) == "Foundation.Data", let bytes = value as? any Sequence else { return nil }
	func array<S: Sequence>(_ s: S) -> [UInt8]? { Array(s) as? [UInt8] }
	return array(bytes)
}

private enum Tag: UInt8 {
	case null = 0x00, isTrue, isFalse, string, float, double, int, int8, int16, int32, int64, uint, uint8, uint16, uint32, uint64
	case superKey = 0x10, key = 0x11, outOfLine = 0x12, container = 0x13, ref = 0x14, next = 0x15
}
private let keyedKind: UInt8 = 0x0a, unkeyedKind: UInt8 = 0x0b, singleKind: UInt8 = 0x0c

private extension Array where Element == UInt8 {
	mutating func put<T: FixedWidthInteger>(_ v: T) { Swift.withUnsafeBytes(of: v.littleEndian) { append(contentsOf: $0) } }
	mutating func put(_ tag: Tag) { append(tag.rawValue) }
	mutating func put(text: String) {
		put(UInt64(text.utf8.count))
		append(contentsOf: text.utf8)
		append(0)
	}
}

private final class Node {
	var bytes: [UInt8] = []
	var kind: UInt8 = keyedKind
	var count = 0
}

private final class EncoderState {
	var userInfo: [CodingUserInfoKey: Any] = [:]
	var nodes: [Node] = []
	var pending: [(Int, any Encodable, [CodingKey])] = []
	var outOfLine: [[UInt8]] = []

	func newNode() -> Int {
		nodes.append(Node())
		return nodes.count - 1
	}
	// Values are queued and encoded after the object that holds them, which gives Apple's order of objects.
	func reference(_ value: any Encodable, _ path: [CodingKey]) -> Int {
		let index = newNode()
		pending.append((index, value, path))
		return index
	}
	func run(_ value: any Encodable) throws -> [UInt8] {
		_ = reference(value, [])
		var i = 0
		while i < pending.count {
			let (index, value, path) = pending[i]
			i += 1
			if let data = bytesOfData(value) {
				nodes[index].kind = unkeyedKind
				nodes[index].bytes.put(.outOfLine)
				nodes[index].bytes.put(UInt32(outOfLine.count))
				outOfLine.append(data)
			} else {
				try value.encode(to: WireEncoder(state: self, index: index, codingPath: path))
			}
		}
		var body: [UInt8] = []
		for (i, node) in nodes.enumerated() {
			if i > 0 { body.put(.next) }
			body.put(.container)
			body.append(node.kind)
			body.append(contentsOf: node.bytes)
		}
		return body
	}
}

private struct WireEncoder: Encoder {
	let state: EncoderState
	let index: Int
	let codingPath: [CodingKey]
	var userInfo: [CodingUserInfoKey: Any] { state.userInfo }

	func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> {
		state.nodes[index].kind = keyedKind
		return KeyedEncodingContainer(Keyed<Key>(state: state, index: index, codingPath: codingPath))
	}
	func unkeyedContainer() -> UnkeyedEncodingContainer {
		state.nodes[index].kind = unkeyedKind
		return Unkeyed(state: state, index: index, codingPath: codingPath)
	}
	func singleValueContainer() -> SingleValueEncodingContainer {
		state.nodes[index].kind = singleKind
		return Single(state: state, index: index, codingPath: codingPath)
	}
}

private protocol ValueSink {
	var state: EncoderState { get }
	var index: Int { get }
}
extension ValueSink {
	func tag(_ t: Tag) { state.nodes[index].bytes.put(t) }
	func int<T: FixedWidthInteger>(_ t: Tag, _ v: T) {
		tag(t)
		state.nodes[index].bytes.put(v)
	}
	func value(_ v: Bool) { tag(v ? .isTrue : .isFalse) }
	func value(_ v: String) {
		tag(.string)
		state.nodes[index].bytes.put(text: v)
	}
	func value(_ v: Float) { int(.float, v.bitPattern) }
	func value(_ v: Double) { int(.double, v.bitPattern) }
	func value(_ v: Int) { int(.int, v) }
	func value(_ v: Int8) { int(.int8, v) }
	func value(_ v: Int16) { int(.int16, v) }
	func value(_ v: Int32) { int(.int32, v) }
	func value(_ v: Int64) { int(.int64, v) }
	func value(_ v: UInt) { int(.uint, v) }
	func value(_ v: UInt8) { int(.uint8, v) }
	func value(_ v: UInt16) { int(.uint16, v) }
	func value(_ v: UInt32) { int(.uint32, v) }
	func value(_ v: UInt64) { int(.uint64, v) }
	// the root object has no number: reference 0 is the object after it
	func reference(_ ref: Int) { int(.ref, UInt32(ref - 1)) }
}

private struct Keyed<Key: CodingKey>: KeyedEncodingContainerProtocol, ValueSink {
	let state: EncoderState
	let index: Int
	let codingPath: [CodingKey]

	private func key(_ k: CodingKey) {
		if k.stringValue == "super" {
			tag(.superKey)
		} else {
			tag(.key)
			state.nodes[index].bytes.put(text: k.stringValue)
		}
	}
	mutating func encodeNil(forKey k: Key) throws { key(k); tag(.null) }
	mutating func encode(_ v: Bool, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: String, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Float, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Double, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Int, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Int8, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Int16, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Int32, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: Int64, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: UInt, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: UInt8, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: UInt16, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: UInt32, forKey k: Key) throws { key(k); value(v) }
	mutating func encode(_ v: UInt64, forKey k: Key) throws { key(k); value(v) }
	mutating func encode<T: Encodable>(_ v: T, forKey k: Key) throws { key(k); reference(state.reference(v, codingPath + [k])) }
	mutating func nestedContainer<N: CodingKey>(keyedBy type: N.Type, forKey k: Key) -> KeyedEncodingContainer<N> {
		key(k)
		let n = state.newNode()
		reference(n)
		return WireEncoder(state: state, index: n, codingPath: codingPath + [k]).container(keyedBy: type)
	}
	mutating func nestedUnkeyedContainer(forKey k: Key) -> UnkeyedEncodingContainer {
		key(k)
		let n = state.newNode()
		reference(n)
		return WireEncoder(state: state, index: n, codingPath: codingPath + [k]).unkeyedContainer()
	}
	private mutating func child(_ k: CodingKey) -> Encoder {
		key(k)
		let n = state.newNode()
		reference(n)
		return WireEncoder(state: state, index: n, codingPath: codingPath + [k])
	}
	mutating func superEncoder() -> Encoder { child(SuperKey()) }
	mutating func superEncoder(forKey k: Key) -> Encoder { child(k) }
}

private struct SuperKey: CodingKey {
	var stringValue: String { "super" }
	var intValue: Int? { nil }
	init() {}
	init?(stringValue: String) { nil }
	init?(intValue: Int) { nil }
}

private struct IndexKey: CodingKey {
	let index: Int
	var stringValue: String { "Index \(index)" }
	var intValue: Int? { index }
	init(_ index: Int) { self.index = index }
	init?(stringValue: String) { nil }
	init?(intValue: Int) { index = intValue }
}

private struct Unkeyed: UnkeyedEncodingContainer, ValueSink {
	let state: EncoderState
	let index: Int
	let codingPath: [CodingKey]
	var count: Int { state.nodes[index].count }

	private func counted() { state.nodes[index].count += 1 }
	mutating func encodeNil() throws { counted(); tag(.null) }
	mutating func encode(_ v: Bool) throws { counted(); value(v) }
	mutating func encode(_ v: String) throws { counted(); value(v) }
	mutating func encode(_ v: Float) throws { counted(); value(v) }
	mutating func encode(_ v: Double) throws { counted(); value(v) }
	mutating func encode(_ v: Int) throws { counted(); value(v) }
	mutating func encode(_ v: Int8) throws { counted(); value(v) }
	mutating func encode(_ v: Int16) throws { counted(); value(v) }
	mutating func encode(_ v: Int32) throws { counted(); value(v) }
	mutating func encode(_ v: Int64) throws { counted(); value(v) }
	mutating func encode(_ v: UInt) throws { counted(); value(v) }
	mutating func encode(_ v: UInt8) throws { counted(); value(v) }
	mutating func encode(_ v: UInt16) throws { counted(); value(v) }
	mutating func encode(_ v: UInt32) throws { counted(); value(v) }
	mutating func encode(_ v: UInt64) throws { counted(); value(v) }
	mutating func encode<T: Encodable>(_ v: T) throws {
		let path = codingPath + [IndexKey(count)]
		counted()
		reference(state.reference(v, path))
	}
	private mutating func child() -> WireEncoder {
		let path = codingPath + [IndexKey(count)]
		counted()
		let n = state.newNode()
		reference(n)
		return WireEncoder(state: state, index: n, codingPath: path)
	}
	mutating func nestedContainer<N: CodingKey>(keyedBy type: N.Type) -> KeyedEncodingContainer<N> { child().container(keyedBy: type) }
	mutating func nestedUnkeyedContainer() -> UnkeyedEncodingContainer { child().unkeyedContainer() }
	mutating func superEncoder() -> Encoder { child() }
}

private struct Single: SingleValueEncodingContainer, ValueSink {
	let state: EncoderState
	let index: Int
	let codingPath: [CodingKey]

	mutating func encodeNil() throws { tag(.null) }
	mutating func encode(_ v: Bool) throws { value(v) }
	mutating func encode(_ v: String) throws { value(v) }
	mutating func encode(_ v: Float) throws { value(v) }
	mutating func encode(_ v: Double) throws { value(v) }
	mutating func encode(_ v: Int) throws { value(v) }
	mutating func encode(_ v: Int8) throws { value(v) }
	mutating func encode(_ v: Int16) throws { value(v) }
	mutating func encode(_ v: Int32) throws { value(v) }
	mutating func encode(_ v: Int64) throws { value(v) }
	mutating func encode(_ v: UInt) throws { value(v) }
	mutating func encode(_ v: UInt8) throws { value(v) }
	mutating func encode(_ v: UInt16) throws { value(v) }
	mutating func encode(_ v: UInt32) throws { value(v) }
	mutating func encode(_ v: UInt64) throws { value(v) }
	mutating func encode<T: Encodable>(_ v: T) throws { reference(state.reference(v, codingPath)) }
}

/// Writes `value` into an XPC message the way Apple's XPCSession does.
internal func encodeBody(_ value: any Encodable, into message: xpc_object_t, isSync: Bool = false,
		userInfo: [CodingUserInfoKey: Any], codable: Bool = true) throws {
	let state = EncoderState()
	let objects = xpc_array_create(nil, 0)
	state.userInfo = userInfo
	if codable { state.userInfo[.xpcCodable] = objects }
	let body = try state.run(value)
	body.withUnsafeBytes { xpc_dictionary_set_data(message, "_CodableBody", $0.baseAddress!, $0.count) }
	let data = xpc_array_create(nil, 0)
	for d in state.outOfLine {
		d.withUnsafeBytes { xpc_array_append_value(data, xpc_data_create($0.baseAddress, $0.count)) }
	}
	xpc_dictionary_set_value(message, "_CodableOutOfLine", data)
	xpc_dictionary_set_value(message, "_CodableOutOfLine4CodableObject", objects)
	xpc_dictionary_set_int64(message, "_CodableCoderVersion", 1)
	xpc_dictionary_set_bool(message, "_CodableIsSync", isSync)
}

// Decoding.

private indirect enum Value {
	case null, bool(Bool), string(String), float(Float), double(Double), signed(Int64), unsigned(UInt64), ref(Int), outOfLine(Int)
}

private struct Object {
	var kind: UInt8
	var keys: [String: Value] = [:]
	var values: [Value] = []
}

private func corrupt(_ what: String) -> Error {
	DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: what))
}

private func parse(_ b: [UInt8]) throws -> [Object] {
	var i = 0
	func byte() throws -> UInt8 {
		guard i < b.count else { throw corrupt("truncated body") }
		i += 1
		return b[i - 1]
	}
	func number(_ n: Int) throws -> UInt64 {
		var v: UInt64 = 0
		for k in 0..<n { v |= UInt64(try byte()) << (8 * k) }
		return v
	}
	func text() throws -> String {
		let n = try number(8)
		guard n < UInt64(b.count - i) else { throw corrupt("truncated string") }
		let s = String(decoding: b[i..<i + Int(n)], as: UTF8.self)
		i += Int(n) + 1
		return s
	}
	func value(_ tag: Tag) throws -> Value {
		switch tag {
		case .null: return .null
		case .isTrue: return .bool(true)
		case .isFalse: return .bool(false)
		case .string: return .string(try text())
		case .float: return .float(Float(bitPattern: UInt32(try number(4))))
		case .double: return .double(Double(bitPattern: try number(8)))
		case .int, .int64: return .signed(Int64(bitPattern: try number(8)))
		case .int8: return .signed(Int64(Int8(truncatingIfNeeded: try number(1))))
		case .int16: return .signed(Int64(Int16(truncatingIfNeeded: try number(2))))
		case .int32: return .signed(Int64(Int32(truncatingIfNeeded: try number(4))))
		case .uint, .uint64: return .unsigned(try number(8))
		case .uint8: return .unsigned(try number(1))
		case .uint16: return .unsigned(try number(2))
		case .uint32: return .unsigned(try number(4))
		case .ref: return .ref(Int(try number(4)) + 1)
		case .outOfLine: return .outOfLine(Int(try number(4)))
		default: throw corrupt("unexpected tag")
		}
	}
	func tag() throws -> Tag {
		guard let t = Tag(rawValue: try byte()) else { throw corrupt("unknown tag") }
		return t
	}
	var objects: [Object] = []
	repeat {
		guard try tag() == .container else { throw corrupt("no container") }
		var object = Object(kind: try byte())
		while i < b.count {
			let t = try tag()
			if t == .next { break }
			if object.kind == keyedKind {
				let key: String
				if t == .superKey { key = "super" } else if t == .key { key = try text() } else { throw corrupt("no key") }
				object.keys[key] = try value(try tag())
			} else {
				object.values.append(try value(t))
			}
		}
		objects.append(object)
	} while i < b.count
	return objects
}

private final class DecoderState {
	let objects: [Object]
	let outOfLine: [[UInt8]]
	var userInfo: [CodingUserInfoKey: Any] = [:]
	init(objects: [Object], outOfLine: [[UInt8]]) {
		self.objects = objects
		self.outOfLine = outOfLine
	}

	func decode<T: Decodable>(_ type: T.Type, _ value: Value, _ path: [CodingKey]) throws -> T {
		if case .ref = value { return try T(from: try object(value, path)) }
		return try T(from: WireDecoder(state: self, object: Object(kind: singleKind, values: [value]), codingPath: path))
	}
	func object(_ value: Value, _ path: [CodingKey]) throws -> WireDecoder {
		guard case .ref(let n) = value, n < objects.count, path.count < 512 else { throw corrupt("not a container") }
		var object = objects[n]
		if object.kind == unkeyedKind, case .outOfLine(let d)? = object.values.first, d < outOfLine.count {
			object.values = outOfLine[d].map { .unsigned(UInt64($0)) }
		}
		return WireDecoder(state: self, object: object, codingPath: path)
	}
}

private func mismatch<T>(_ type: T.Type, _ path: [CodingKey]) -> Error {
	DecodingError.typeMismatch(type, .init(codingPath: path, debugDescription: "wrong type in XPC message"))
}

private func scalar<T>(_ type: T.Type, _ value: Value, _ path: [CodingKey]) throws -> T {
	let result: Any?
	switch value {
	case .bool(let v): result = v
	case .string(let v): result = v
	case .float(let v): result = T.self == Float.self ? v : nil
	case .double(let v): result = T.self == Double.self ? v : nil
	case .signed(let v): result = integer(T.self, v)
	case .unsigned(let v): result = integer(T.self, v)
	default: result = nil
	}
	guard let r = result as? T else { throw mismatch(type, path) }
	return r
}

private func integer<T, I: BinaryInteger>(_ type: T.Type, _ v: I) -> Any? {
	guard let t = T.self as? any FixedWidthInteger.Type else { return nil }
	return t.init(exactly: v)
}

private struct WireDecoder: Decoder {
	let state: DecoderState
	let object: Object
	let codingPath: [CodingKey]
	var userInfo: [CodingUserInfoKey: Any] { state.userInfo }

	func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
		guard object.kind == keyedKind else { throw mismatch([String: Any].self, codingPath) }
		return KeyedDecodingContainer(KeyedSource<Key>(state: state, object: object, codingPath: codingPath))
	}
	func unkeyedContainer() throws -> UnkeyedDecodingContainer {
		guard object.kind == unkeyedKind else { throw mismatch([Any].self, codingPath) }
		return UnkeyedSource(state: state, object: object, codingPath: codingPath)
	}
	func singleValueContainer() throws -> SingleValueDecodingContainer {
		SingleSource(state: state, object: object, codingPath: codingPath)
	}
}

private struct KeyedSource<Key: CodingKey>: KeyedDecodingContainerProtocol {
	let state: DecoderState
	let object: Object
	let codingPath: [CodingKey]

	var allKeys: [Key] { object.keys.keys.compactMap { Key(stringValue: $0) } }
	func contains(_ key: Key) -> Bool { object.keys[key.stringValue] != nil }
	private func find(_ key: CodingKey) throws -> Value {
		guard let v = object.keys[key.stringValue] else {
			throw DecodingError.valueNotFound(Any.self, .init(codingPath: codingPath + [key], debugDescription: "no value"))
		}
		return v
	}
	private func get<T>(_ type: T.Type, _ key: Key) throws -> T { try scalar(type, try find(key), codingPath + [key]) }
	func decodeNil(forKey key: Key) throws -> Bool {
		if case .null = try find(key) { return true }
		return false
	}
	func decode(_ t: Bool.Type, forKey k: Key) throws -> Bool { try get(t, k) }
	func decode(_ t: String.Type, forKey k: Key) throws -> String { try get(t, k) }
	func decode(_ t: Float.Type, forKey k: Key) throws -> Float { try get(t, k) }
	func decode(_ t: Double.Type, forKey k: Key) throws -> Double { try get(t, k) }
	func decode(_ t: Int.Type, forKey k: Key) throws -> Int { try get(t, k) }
	func decode(_ t: Int8.Type, forKey k: Key) throws -> Int8 { try get(t, k) }
	func decode(_ t: Int16.Type, forKey k: Key) throws -> Int16 { try get(t, k) }
	func decode(_ t: Int32.Type, forKey k: Key) throws -> Int32 { try get(t, k) }
	func decode(_ t: Int64.Type, forKey k: Key) throws -> Int64 { try get(t, k) }
	func decode(_ t: UInt.Type, forKey k: Key) throws -> UInt { try get(t, k) }
	func decode(_ t: UInt8.Type, forKey k: Key) throws -> UInt8 { try get(t, k) }
	func decode(_ t: UInt16.Type, forKey k: Key) throws -> UInt16 { try get(t, k) }
	func decode(_ t: UInt32.Type, forKey k: Key) throws -> UInt32 { try get(t, k) }
	func decode(_ t: UInt64.Type, forKey k: Key) throws -> UInt64 { try get(t, k) }
	func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T {
		try state.decode(type, try find(key), codingPath + [key])
	}
	func nestedContainer<N: CodingKey>(keyedBy type: N.Type, forKey key: Key) throws -> KeyedDecodingContainer<N> {
		try state.object(try find(key), codingPath + [key]).container(keyedBy: type)
	}
	func nestedUnkeyedContainer(forKey key: Key) throws -> UnkeyedDecodingContainer {
		try state.object(try find(key), codingPath + [key]).unkeyedContainer()
	}
	func superDecoder() throws -> Decoder { try state.object(try find(SuperKey()), codingPath + [SuperKey()]) }
	func superDecoder(forKey key: Key) throws -> Decoder { try state.object(try find(key), codingPath + [key]) }
}

private struct UnkeyedSource: UnkeyedDecodingContainer {
	let state: DecoderState
	let object: Object
	let codingPath: [CodingKey]
	var currentIndex = 0
	var count: Int? { object.values.count }
	var isAtEnd: Bool { currentIndex >= object.values.count }

	private var path: [CodingKey] { codingPath + [IndexKey(currentIndex)] }
	private func peek() throws -> Value {
		guard !isAtEnd else {
			throw DecodingError.valueNotFound(Any.self, .init(codingPath: path, debugDescription: "unkeyed container at end"))
		}
		return object.values[currentIndex]
	}
	private mutating func get<T>(_ type: T.Type) throws -> T {
		let r = try scalar(type, try peek(), path)
		currentIndex += 1
		return r
	}
	mutating func decodeNil() throws -> Bool {
		if case .null = try peek() {
			currentIndex += 1
			return true
		}
		return false
	}
	mutating func decode(_ t: Bool.Type) throws -> Bool { try get(t) }
	mutating func decode(_ t: String.Type) throws -> String { try get(t) }
	mutating func decode(_ t: Float.Type) throws -> Float { try get(t) }
	mutating func decode(_ t: Double.Type) throws -> Double { try get(t) }
	mutating func decode(_ t: Int.Type) throws -> Int { try get(t) }
	mutating func decode(_ t: Int8.Type) throws -> Int8 { try get(t) }
	mutating func decode(_ t: Int16.Type) throws -> Int16 { try get(t) }
	mutating func decode(_ t: Int32.Type) throws -> Int32 { try get(t) }
	mutating func decode(_ t: Int64.Type) throws -> Int64 { try get(t) }
	mutating func decode(_ t: UInt.Type) throws -> UInt { try get(t) }
	mutating func decode(_ t: UInt8.Type) throws -> UInt8 { try get(t) }
	mutating func decode(_ t: UInt16.Type) throws -> UInt16 { try get(t) }
	mutating func decode(_ t: UInt32.Type) throws -> UInt32 { try get(t) }
	mutating func decode(_ t: UInt64.Type) throws -> UInt64 { try get(t) }
	mutating func decode<T: Decodable>(_ type: T.Type) throws -> T {
		let r = try state.decode(type, try peek(), path)
		currentIndex += 1
		return r
	}
	private mutating func child() throws -> WireDecoder {
		let r = try state.object(try peek(), path)
		currentIndex += 1
		return r
	}
	mutating func nestedContainer<N: CodingKey>(keyedBy type: N.Type) throws -> KeyedDecodingContainer<N> {
		try child().container(keyedBy: type)
	}
	mutating func nestedUnkeyedContainer() throws -> UnkeyedDecodingContainer { try child().unkeyedContainer() }
	mutating func superDecoder() throws -> Decoder { try child() }
}

private struct SingleSource: SingleValueDecodingContainer {
	let state: DecoderState
	let object: Object
	let codingPath: [CodingKey]

	private var value: Value { object.values.first ?? .null }
	private func get<T>(_ type: T.Type) throws -> T { try scalar(type, value, codingPath) }
	func decodeNil() -> Bool {
		if case .null = value { return true }
		return false
	}
	func decode(_ t: Bool.Type) throws -> Bool { try get(t) }
	func decode(_ t: String.Type) throws -> String { try get(t) }
	func decode(_ t: Float.Type) throws -> Float { try get(t) }
	func decode(_ t: Double.Type) throws -> Double { try get(t) }
	func decode(_ t: Int.Type) throws -> Int { try get(t) }
	func decode(_ t: Int8.Type) throws -> Int8 { try get(t) }
	func decode(_ t: Int16.Type) throws -> Int16 { try get(t) }
	func decode(_ t: Int32.Type) throws -> Int32 { try get(t) }
	func decode(_ t: Int64.Type) throws -> Int64 { try get(t) }
	func decode(_ t: UInt.Type) throws -> UInt { try get(t) }
	func decode(_ t: UInt8.Type) throws -> UInt8 { try get(t) }
	func decode(_ t: UInt16.Type) throws -> UInt16 { try get(t) }
	func decode(_ t: UInt32.Type) throws -> UInt32 { try get(t) }
	func decode(_ t: UInt64.Type) throws -> UInt64 { try get(t) }
	func decode<T: Decodable>(_ type: T.Type) throws -> T { try state.decode(type, value, codingPath) }
}

/// Reads the value out of a message made by `encodeBody` or by Apple's XPCSession.
internal func decodeBody<T: Decodable>(_ type: T.Type, from message: xpc_object_t,
		userInfo: [CodingUserInfoKey: Any], codable: Bool = true) throws -> T {
	var n = 0
	guard xpc_get_type(message) == pear_XPC_TYPE_DICTIONARY(), let p = xpc_dictionary_get_data(message, "_CodableBody", &n) else {
		throw corrupt("not a Codable message")
	}
	var outOfLine: [[UInt8]] = []
	if let a = xpc_dictionary_get_value(message, "_CodableOutOfLine"), xpc_get_type(a) == pear_XPC_TYPE_ARRAY() {
		for i in 0..<xpc_array_get_count(a) {
			var len = 0
			let d = xpc_array_get_data(a, i, &len)
			outOfLine.append(d.map { Array(UnsafeRawBufferPointer(start: $0, count: len)) } ?? [])
		}
	}
	let objects = try parse(Array(UnsafeRawBufferPointer(start: p, count: n)))
	let state = DecoderState(objects: objects, outOfLine: outOfLine)
	state.userInfo = userInfo
	if codable { state.userInfo[.xpcCodable] = xpc_dictionary_get_value(message, "_CodableOutOfLine4CodableObject") ?? xpc_array_create(nil, 0) }
	return try state.decode(type, .ref(0), [])
}
