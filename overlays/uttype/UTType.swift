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

extension Encoder {
	// A lone string is written for a value, except at the top of a property list, which has to be a container:
	// false then, and the caller writes a dictionary.
	fileprivate func encodeSingleValueSafely(_ value: String) throws -> Bool {
		if codingPath.isEmpty && String(describing: type(of: self)).hasPrefix("__PlistEncoder") {
			return false
		}
		var c = singleValueContainer()
		try c.encode(value)
		return true
	}
}

extension UTTagClass: Codable {
	private enum CodingKeys: String, CodingKey { case tagClass }

	public init(from decoder: any Decoder) throws {
		if let c = try? decoder.container(keyedBy: CodingKeys.self) {
			self.init(rawValue: try c.decode(String.self, forKey: .tagClass))
		} else {
			self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
		}
	}
	public func encode(to encoder: any Encoder) throws {
		if try encoder.encodeSingleValueSafely(rawValue) { return }
		var c = encoder.container(keyedBy: CodingKeys.self)
		try c.encode(rawValue, forKey: .tagClass)
	}
}

/// The enclosure colour of a device.
public enum UTHardwareColor: Hashable, Sendable {
	case rgb(UInt8, UInt8, UInt8)
	case indexed(Int32)

	public static var currentEnclosureColor: UTHardwareColor? {
		var color = PearHardwareColor()
		return pear_ut_current_color(&color) ? UTHardwareColor(color) : nil
	}

	internal init(_ color: PearHardwareColor) {
		if color.type == 1 {
			self = .indexed(color.value.index)
		} else {
			self = .rgb(color.value.rgb.r, color.value.rgb.g, color.value.rgb.b)
		}
	}

	internal var cValue: PearHardwareColor {
		var color = PearHardwareColor()
		switch self {
		case .indexed(let index):
			color.type = 1
			color.value.index = index
		case .rgb(let r, let g, let b):
			color.value.rgb.r = r
			color.value.rgb.g = g
			color.value.rgb.b = b
		}
		return color
	}
}

extension UTHardwareColor: Codable {
	private enum _CodingKey: String, CodingKey {
		case rgb
		case index
	}

	public init(from decoder: any Decoder) throws {
		let c = try decoder.container(keyedBy: _CodingKey.self)
		if let index = try c.decodeIfPresent(Int32.self, forKey: .index) {
			self = .indexed(index)
			return
		}
		let parts = try c.decode([UInt8].self, forKey: .rgb)
		guard parts.count == 3 else {
			throw DecodingError.dataCorruptedError(forKey: .rgb, in: c, debugDescription: "expected three color components")
		}
		self = .rgb(parts[0], parts[1], parts[2])
	}

	public func encode(to encoder: any Encoder) throws {
		var c = encoder.container(keyedBy: _CodingKey.self)
		switch self {
		case .indexed(let index): try c.encode(index, forKey: .index)
		case .rgb(let r, let g, let b): try c.encode([r, g, b], forKey: .rgb)
		}
	}
}

extension UTType {
	public init?(_deviceModelCode code: String, enclosureColor: UTHardwareColor?) {
		if let enclosureColor {
			guard let r = pear_ut_device(code, enclosureColor.cValue) else { return nil }
			self.init(object: r)
		} else {
			self.init(tag: code, tagClass: ._deviceModelCode, conformingTo: nil)
		}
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
	private enum _CodingKeys: String, CodingKey {
		case identifier
		case constantIndex
	}

	// A declared constant says which one it is; any other type is its identifier alone.
	public func encode(to encoder: any Encoder) throws {
		let index = pear_ut_constant_index(ref)
		if index < 0, try encoder.encodeSingleValueSafely(identifier) { return }
		var c = encoder.container(keyedBy: _CodingKeys.self)
		try c.encode(identifier, forKey: .identifier)
		if index >= 0 {
			try c.encode(index, forKey: .constantIndex)
		}
	}

	public init(from decoder: any Decoder) throws {
		let identifier: String
		var index = -1
		if let c = try? decoder.container(keyedBy: _CodingKeys.self) {
			identifier = try c.decode(String.self, forKey: .identifier)
			index = try c.decodeIfPresent(Int.self, forKey: .constantIndex) ?? -1
		} else {
			identifier = try decoder.singleValueContainer().decode(String.self)
		}
		var failure: NSError?
		guard let r = pear_ut_decoded(identifier, index, &failure) else { throw failure! }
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
