// SPDX-License-Identifier: BSD-2-Clause
// libswiftUniformTypeIdentifiers, written for pearOS: UTType is a value around the framework's Objective-C class.
import Foundation
@_exported import UniformTypeIdentifiers
import PearUTShims

public struct UTType: Sendable {
	internal let ref: UTTypeReference

	internal init(_ ref: UTTypeReference) { self.ref = ref }
	internal init(object: AnyObject) { ref = unsafeDowncast(object, to: UTTypeReference.self) }
	internal init(constant identifier: String) { self.init(object: pear_ut_identifier(identifier)!) }
}

public struct UTTagClass: Sendable, Hashable, RawRepresentable, CustomStringConvertible {
	public let rawValue: String
	public init(rawValue: String) { self.rawValue = rawValue }
	public static var filenameExtension: UTTagClass { UTTagClass(rawValue: "public.filename-extension") }
	public static var mimeType: UTTagClass { UTTagClass(rawValue: "public.mime-type") }
	public var description: String { rawValue }
}

extension UTTagClass {
	public static func == (a: UTTagClass, b: UTTagClass) -> Bool { a.rawValue == b.rawValue }
	public func hash(into hasher: inout Hasher) { hasher.combine(rawValue) }
	public var debugDescription: String { rawValue }
	public static var _pasteboardType: UTTagClass { UTTagClass(rawValue: "com.apple.nspboard-type") }
	public static var _hfsTypeCode: UTTagClass { UTTagClass(rawValue: "com.apple.ostype") }
	public static var _deviceModelCode: UTTagClass { UTTagClass(rawValue: "com.apple.device-model-code") }
}

extension UTTagClass: CustomDebugStringConvertible {}

extension UTTagClass: Codable {
	public init(from decoder: any Decoder) throws {
		self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
	}
	public func encode(to encoder: any Encoder) throws {
		var c = encoder.singleValueContainer()
		try c.encode(rawValue)
	}
}

/// The enclosure colour of a device.  There is no such hardware here: the current colour is none.
public enum UTHardwareColor: Hashable, Codable, Sendable {
	case indexed(Int32)
	case rgb(UInt8, UInt8, UInt8)

	public static var currentEnclosureColor: UTHardwareColor? { nil }
}

extension UTType {
	public init?(_deviceModelCode code: String, enclosureColor: UTHardwareColor?) {
		self.init(tag: code, tagClass: ._deviceModelCode, conformingTo: nil)
	}
}

extension UTType {
	public init?(_ identifier: String) {
		guard let r = pear_ut_identifier(identifier) else { return nil }
		self.init(object: r)
	}
	public init?(filenameExtension: String, conformingTo supertype: UTType = .data) {
		guard let r = pear_ut_extension(filenameExtension, supertype.ref) else { return nil }
		self.init(object: r)
	}
	public init?(mimeType: String, conformingTo supertype: UTType = .data) {
		guard let r = pear_ut_mime(mimeType, supertype.ref) else { return nil }
		self.init(object: r)
	}
	public init?(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) {
		guard let r = pear_ut_tag(tag, tagClass.rawValue, supertype?.ref) else { return nil }
		self.init(object: r)
	}
	public static func types(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
		pear_ut_tags(tag, tagClass.rawValue, supertype?.ref).map { UTType(object: $0 as AnyObject) }
	}
	public init(exportedAs identifier: String, conformingTo parentType: UTType? = nil) {
		self.init(object: pear_ut_exported(identifier, parentType?.ref))
	}
	public init(importedAs identifier: String, conformingTo parentType: UTType? = nil) {
		self.init(object: pear_ut_imported(identifier, parentType?.ref))
	}

	public var identifier: String { ref.identifier }
	public var preferredFilenameExtension: String? { ref.preferredFilenameExtension }
	public var preferredMIMEType: String? { ref.preferredMIMEType }
	public var localizedDescription: String? { ref.localizedDescription }
	public var version: Int? { ref.version?.intValue }
	public var referenceURL: URL? { ref.referenceURL }
	public var isDynamic: Bool { ref.isDynamic }
	public var isDeclared: Bool { ref.isDeclared }
	public var isPublic: Bool { ref.isPublic }

	public var tags: [UTTagClass: [String]] {
		Dictionary(uniqueKeysWithValues: ref.tags.map { (UTTagClass(rawValue: $0.key), $0.value) })
	}

	public func conforms(to type: UTType) -> Bool { ref.conforms(to: type) }
	public func isSupertype(of type: UTType) -> Bool { ref.isSupertype(of: type) }
	public func isSubtype(of type: UTType) -> Bool { ref.isSubtype(of: type) }
	public var supertypes: Set<UTType> { Set(ref.supertypes.map { UTType(object: $0 as AnyObject) }) }
}

extension UTType: Equatable, Hashable {
	public static func == (lhs: UTType, rhs: UTType) -> Bool { lhs.ref.isEqual(rhs.ref) }
	public func hash(into hasher: inout Hasher) { hasher.combine(ref) }
}

extension UTType: CustomStringConvertible, CustomDebugStringConvertible {
	public var description: String { ref.description }
	public var debugDescription: String { ref.debugDescription }
}

extension UTType: ReferenceConvertible {
	public typealias ReferenceType = UTTypeReference

	public func _bridgeToObjectiveC() -> UTTypeReference { ref }
	public static func _forceBridgeFromObjectiveC(_ source: UTTypeReference, result: inout UTType?) { result = UTType(source) }
	public static func _conditionallyBridgeFromObjectiveC(_ source: UTTypeReference, result: inout UTType?) -> Bool {
		result = UTType(source)
		return true
	}
	public static func _unconditionallyBridgeFromObjectiveC(_ source: UTTypeReference?) -> UTType { UTType(source!) }
}

extension UTType: Codable {
	private enum CodingKeys: String, CodingKey { case identifier }

	public func encode(to encoder: any Encoder) throws {
		var c = encoder.container(keyedBy: CodingKeys.self)
		try c.encode(identifier, forKey: .identifier)
	}
	public init(from decoder: any Decoder) throws {
		let c = try decoder.container(keyedBy: CodingKeys.self)
		let id = try c.decode(String.self, forKey: .identifier)
		guard let r = pear_ut_identifier(id) else {
			throw DecodingError.dataCorruptedError(forKey: .identifier, in: c, debugDescription: "unknown type identifier \(id)")
		}
		self.init(object: r)
	}
}

extension URL {
	public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> URL {
		(self as NSURL).appendingPathComponent(partialName, conformingTo: contentType)
	}
	public mutating func appendPathComponent(_ partialName: String, conformingTo contentType: UTType) {
		self = appendingPathComponent(partialName, conformingTo: contentType)
	}
	public func appendingPathExtension(for contentType: UTType) -> URL {
		(self as NSURL).appendingPathExtension(for: contentType)
	}
	public mutating func appendPathExtension(for contentType: UTType) {
		self = appendingPathExtension(for: contentType)
	}
}

extension URLResourceValues {
	public var contentType: UTType? { (allValues[.contentTypeKey] as? UTTypeReference).map { UTType($0) } }
}

extension NSItemProvider {
	public convenience init(contentsOf fileURL: URL, contentType: UTType?, openInPlace: Bool = false, coordinated: Bool = false,
			visibility: NSItemProviderRepresentationVisibility = .all) {
		self.init()
		let type = contentType ?? UTType(filenameExtension: fileURL.pathExtension) ?? .data
		suggestedName = fileURL.lastPathComponent
		registerFileRepresentation(for: type, visibility: visibility, openInPlace: openInPlace) { done in
			done(fileURL, openInPlace, nil)
			return nil
		}
	}
	public func registerDataRepresentation(for contentType: UTType, visibility: NSItemProviderRepresentationVisibility = .all,
			loadHandler: @escaping @Sendable (@escaping (Data?, (any Error)?) -> Void) -> Progress?) {
		registerDataRepresentation(forTypeIdentifier: contentType.identifier, visibility: visibility) { done in
			loadHandler { done($0, $1) }
		}
	}
	public func registerFileRepresentation(for contentType: UTType, visibility: NSItemProviderRepresentationVisibility = .all,
			openInPlace: Bool = false,
			loadHandler: @escaping @Sendable (@escaping (URL?, Bool, (any Error)?) -> Void) -> Progress?) {
		registerFileRepresentation(forTypeIdentifier: contentType.identifier, fileOptions: openInPlace ? .openInPlace : [],
				visibility: visibility) { done in
			loadHandler { done($0, $1, $2) }
		}
	}
	public func loadDataRepresentation(for contentType: UTType,
			completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) -> Progress {
		loadDataRepresentation(forTypeIdentifier: contentType.identifier, completionHandler: completionHandler)
	}
	public func loadFileRepresentation(for contentType: UTType, openInPlace: Bool = false,
			completionHandler: @escaping @Sendable (URL?, Bool, (any Error)?) -> Void) -> Progress {
		if openInPlace {
			return loadInPlaceFileRepresentation(forTypeIdentifier: contentType.identifier, completionHandler: completionHandler)
		}
		return loadFileRepresentation(forTypeIdentifier: contentType.identifier) { completionHandler($0, false, $1) }
	}
}

extension String {
	@available(*, unavailable, message: "Use appendingPathExtension(for:) on URL instead.")
	public func appendingPathExtension(for contentType: UTType) -> Never { fatalError() }
	@available(*, unavailable, message: "Use appendingPathComponent(_:conformingTo:) on URL instead.")
	public func appendingPathComponent(_ partialName: String, conformingTo contentType: UTType) -> Never { fatalError() }
}
