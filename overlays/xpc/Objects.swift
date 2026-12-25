// SPDX-License-Identifier: BSD-2-Clause
// XPC objects inside Codable values: XPCCodableObject, XPCEndpoint and the SPI around the coder.  On the wire the object
// goes into the message's _CodableOutOfLine4CodableObject array and the body holds its index; the array is what the
// userInfo key "_XPCCodable" names while coding (observed on macOS 26.7.2).
import XPC
import PearXPCShims

extension CodingUserInfoKey {
	public static var xpcCodable: CodingUserInfoKey { CodingUserInfoKey(rawValue: "_XPCCodable")! }
}

private struct MissingUserInfoKey: Error, CustomStringConvertible {
	var description: String { "Missing CodingUserInfoKey \(CodingUserInfoKey.xpcCodable)" }
}

private func objects(_ userInfo: [CodingUserInfoKey: Any]) throws -> xpc_object_t {
	guard let array = userInfo[.xpcCodable] as? xpc_object_t else { throw MissingUserInfoKey() }
	return array
}

public struct XPCCodableObject {
	internal let object: xpc_object_t

	public init(copying object: xpc_object_t) {
		self.object = pear_xpc_copy(object) ?? object
	}
	public func copyUnderlyingXPCObject() -> xpc_object_t { pear_xpc_copy(object) ?? object }
	public var type: xpc_type_t { xpc_get_type(object) }
}

extension XPCCodableObject: Codable {
	public func encode(to encoder: any Encoder) throws {
		let array = try objects(encoder.userInfo)
		let index = xpc_array_get_count(array)
		xpc_array_append_value(array, object)
		var c = encoder.singleValueContainer()
		try c.encode(index)
	}
	public init(from decoder: any Decoder) throws {
		let array = try objects(decoder.userInfo)
		let index = try decoder.singleValueContainer().decode(Int.self)
		guard index >= 0, index < xpc_array_get_count(array) else {
			throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "no XPC object \(index)"))
		}
		object = xpc_array_get_value(array, index)
	}
}

extension XPCCodableObject: Equatable, Hashable, CustomDebugStringConvertible {
	public static func == (lhs: XPCCodableObject, rhs: XPCCodableObject) -> Bool { xpc_equal(lhs.object, rhs.object) }
	public func hash(into hasher: inout Hasher) { hasher.combine(xpc_hash(object)) }
	public var debugDescription: String { "XPCCodableObject (containing: \(description(of: object)))" }
}

public protocol XPCCodableObjectRepresentable {
	static var validXPCObjectTypes: Set<xpc_type_t> { get }
	init?(from object: XPCCodableObject)
	var xpcCodableObject: XPCCodableObject { get }
}

extension XPCCodableObjectRepresentable {
	public static var validXPCObjectTypes: Set<xpc_type_t> { [] }
}

public struct XPCEndpoint: @unchecked Sendable {
	internal let codable: XPCCodableObject

	public init(_ endpoint: xpc_endpoint_t) { codable = XPCCodableObject(copying: endpoint) }
	public var _endpoint: xpc_endpoint_t { codable.object }
}

extension XPCEndpoint: Codable {
	public func encode(to encoder: any Encoder) throws {
		var c = encoder.singleValueContainer()
		try c.encode(codable)
	}
	public init(from decoder: any Decoder) throws {
		codable = try decoder.singleValueContainer().decode(XPCCodableObject.self)
	}
}

extension XPCEndpoint: Equatable, Hashable, CustomDebugStringConvertible {
	public static func == (a: XPCEndpoint, b: XPCEndpoint) -> Bool { a.codable == b.codable }
	public func hash(into hasher: inout Hasher) { hasher.combine(codable) }
	public var debugDescription: String { codable.debugDescription }
}

// SPI of the coder.

/// A value encoded on its own, to be decoded later.
public struct XPCEncodedContents {
	private let message: xpc_object_t

	public init(value: any Encodable, userInfo: [CodingUserInfoKey: Any]) throws {
		message = xpc_dictionary_create(nil, nil, 0)
		try encodeBody(value, into: message, userInfo: userInfo, codable: false)
	}
	public func decode<T: Decodable>(as type: T.Type, userInfo: [CodingUserInfoKey: Any]) throws -> T {
		try decodeBody(type, from: message, userInfo: userInfo, codable: false)
	}
}

public class TopLevelGraphEncodingNode {
	internal let message: xpc_object_t
	internal init(message: xpc_object_t) { self.message = message }
}

public func encodeToEncodingContainer<T: Encodable>(_ value: T, userInfo: [CodingUserInfoKey: Any]) throws -> TopLevelGraphEncodingNode {
	let message = xpc_dictionary_create(nil, nil, 0)
	try encodeBody(value, into: message, userInfo: userInfo, codable: false)
	return TopLevelGraphEncodingNode(message: message)
}

public func decodeFromEncodingContainer<T: Decodable>(_ type: T.Type, from node: TopLevelGraphEncodingNode,
		userInfo: [CodingUserInfoKey: Any]) throws -> T {
	try decodeBody(type, from: node.message, userInfo: userInfo, codable: false)
}

public func testEncodeDecodePipeline<T: Codable>(_ value: T, userInfo: [CodingUserInfoKey: Any]) throws -> T {
	try decodeFromEncodingContainer(T.self, from: try encodeToEncodingContainer(value, userInfo: userInfo), userInfo: userInfo)
}

public func testEncodeDecodePipelineWithSerialization<T: Codable>(_ value: T, userInfo: [CodingUserInfoKey: Any]) throws -> T {
	try testEncodeDecodePipeline(value, userInfo: userInfo)
}

// Apple's library exports these default values; a module built here does not on its own.
@_silgen_name("$s3XPC18XPCEncodedContentsV5value8userInfoACSE_p_SDys010CodingUserF3KeyVypGtKcfcfA0_")
public func _pearDefaultContentsUserInfo() -> [CodingUserInfoKey: Any] { [:] }
@_silgen_name("$s3XPC18XPCEncodedContentsV6decode2as8userInfoxxm_SDys010CodingUserG3KeyVypGtKSeRzlFfA0_")
public func _pearDefaultDecodeUserInfo<T: Decodable>(_ type: T.Type) -> [CodingUserInfoKey: Any] { [:] }
