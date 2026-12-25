// SPDX-License-Identifier: BSD-2-Clause
// The underscored members: not in the public interface, but exported.  Each one asks the framework's class.
import Foundation
import PearUTShims

extension UTType {
	private func wrap(_ objects: [Any]) -> [UTType] { objects.map { UTType(object: $0 as AnyObject) } }

	public init?(_identifier identifier: String, allowUndeclared: Bool) {
		guard let r = pear_ut_allowing(identifier, allowUndeclared) else { return nil }
		self.init(object: r)
	}
	public init(_exportedAs identifier: String, from bundle: Bundle, conformingTo parentType: UTType?) {
		self.init(object: pear_ut_exported_from(identifier, bundle, parentType?.ref))
	}
	public init(_importedAs identifier: String, from bundle: Bundle, conformingTo parentType: UTType?) {
		self.init(object: pear_ut_imported_from(identifier, bundle, parentType?.ref))
	}
	public init(_ofItemAt url: URL) throws {
		var failure: NSError?
		guard let r = pear_ut_of_item(url, &failure) else { throw failure! }
		self.init(object: r)
	}
	public init(_forPromiseFileAt url: URL) throws {
		var failure: NSError?
		guard let r = pear_ut_of_promise(url, &failure) else { throw failure! }
		self.init(object: r)
	}
	public init?(_hfsTypeCode code: UInt32, conformingTo supertype: UTType) {
		guard let r = pear_ut_hfs(code, supertype.ref) else { return nil }
		self.init(object: r)
	}
	public init?(_rawBluetoothProductID productID: UInt32, rawVendorID: UInt16) {
		guard let r = pear_ut_bluetooth(productID, rawVendorID) else { return nil }
		self.init(object: r)
	}

	public static func _types(identifiers: Set<String>) -> [String: UTType] {
		pear_ut_types(identifiers).mapValues { UTType(object: $0 as AnyObject) }
	}

	public static func _enumerateAllDeclaredTypes(using body: (UTType, inout Bool) throws -> Void) throws {
		var failure: (any Error)?
		withoutActuallyEscaping(body) { body in
			pear_ut_enumerate { object, stop in
				var done = false
				do {
					try body(UTType(object: object as AnyObject), &done)
					stop.pointee = ObjCBool(done)
				} catch {
					stop.pointee = true
					failure = error
				}
			}
		}
		if let failure { throw failure }
	}

	public static func _enumerateAllDeclaredTypes(using body: (UTType, inout Bool) -> Void) {
		withoutActuallyEscaping(body) { body in
			pear_ut_enumerate { object, stop in
				var done = false
				body(UTType(object: object as AnyObject), &done)
				stop.pointee = ObjCBool(done)
			}
		}
	}

	public var _isCoreType: Bool { ref._isCoreType }
	public var _isExported: Bool { ref._isExported }
	public var _isImported: Bool { ref._isImported }
	public var _isWildcard: Bool { ref._isWildcard }
	public var _childTypes: Set<UTType> { Set(wrap(ref._childTypes.map { $0.base })) }
	public var _subtypes: Set<UTType> { Set(wrap(ref._subtypes.map { $0.base })) }
	public var _parentTypes: [UTType] { wrap(Array(ref._parentTypes)) }

	public var _kindString: String? { ref._kindString }
	public func _kindString(using localizations: [String]) -> String? { ref._kindString(withPreferredLocalizations: localizations) }
	public func _localizedDescription(using localizations: [String]) -> String? {
		ref._localizedDescription(withPreferredLocalizations: localizations)
	}
	public var _kindStringDictionary: [String: String] { ref._kindStringDictionary }
	public var _localizedDescriptionDictionary: [String: String] { ref._localizedDescriptionDictionary }

	public var referenceAccessoryURL: URL? { ref.referenceAccessoryURL }

	public var _preferredHFSTypeCode: UInt32? {
		var code: UInt32 = 0x3f3f3f3f
		return ref._getPreferredHFSTypeCode(&code) ? code : nil
	}
	// Apple's library asks the framework for these two lists with room for none of them (macOS 26.7.2), so both are
	// always empty; programs see the same here.
	public var _hfsTypeCodes: [UInt32] {
		var none: UInt32 = 0
		return Array(repeating: 0, count: Int(ref._getHFSTypeCodes(&none, count: 0)))
	}

	public var _enclosureColor: UTHardwareColor? {
		var color = PearHardwareColor()
		return ref._get(enclosureColor: &color) ? UTHardwareColor(color) : nil
	}
	public var _preferredEnclosureColor: UTHardwareColor? {
		var color = PearHardwareColor()
		return ref._getPreferredEnclosureColor(&color) ? UTHardwareColor(color) : nil
	}
	public var _enclosureColors: [UTHardwareColor] {
		var none = PearHardwareColor()
		return Array(repeating: UTHardwareColor(none), count: Int(ref._getEnclosureColors(&none, count: 0)))
	}

	public func setDefaultHandler(to application: LSApplicationRecord?,
			completionHandler: @escaping (Bool, (any Error)?) -> Void) {
		ref._setDefaultHandler(to: application) { completionHandler($0, $1) }
	}
}
