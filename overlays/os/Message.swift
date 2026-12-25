// SPDX-License-Identifier: BSD-2-Clause
// OSLogMessage and its interpolation.  The compiler evaluates these functions while it compiles a program (the semantics
// attributes), so the format string is a constant there and only the arguments are computed at run time.
import ObjectiveC

@usableFromInline internal typealias StringStorageType = Any
@usableFromInline internal typealias ObjectType = NSObject
@usableFromInline internal typealias ByteBufferPointer = UnsafeMutablePointer<UInt8>
@usableFromInline internal typealias ObjectStorage<T> = UnsafeMutablePointer<T>?
@usableFromInline internal typealias ArgumentClosures =
	[(inout ByteBufferPointer, inout ObjectStorage<ObjectType?>, inout ObjectStorage<Any>) -> ()]

/// The most interpolations one message can hold.
@_semantics("constant_evaluable") @inlinable @_optimize(none)
public var maxOSLogArgumentCount: UInt8 { return 48 }

@_transparent @_alwaysEmitIntoClient internal var logBitsPerByte: Int { return 3 }
@_transparent @_alwaysEmitIntoClient internal func pointerSizeInBytes() -> Int { return Int.bitWidth &>> logBitsPerByte }

@usableFromInline @frozen
internal struct OSLogArguments {
	@usableFromInline internal var argumentClosures: ArgumentClosures

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal init() { argumentClosures = [] }

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append(_ header: UInt8) {
		argumentClosures.append({ (position, _, _) in serialize(header, at: &position) })
	}
}

@frozen
public struct OSLogInterpolation: StringInterpolationProtocol {
	@usableFromInline internal var formatString: String
	@usableFromInline internal var arguments: OSLogArguments

	// the kinds of the os_log buffer
	@usableFromInline internal enum ArgumentType {
		case scalar, count, string, pointer, object, mask

		@inlinable internal var rawValue: UInt8 {
			switch self {
			case .scalar: return 0
			case .count: return 1
			case .string: return 2
			case .pointer: return 3
			case .mask: return 7
			default: return 4
			}
		}
	}

	@usableFromInline internal var preamble: UInt8
	@_semantics("constant_evaluable") @inlinable @_optimize(none) internal var privateBitMask: UInt8 { 0x1 }
	@_semantics("constant_evaluable") @inlinable @_optimize(none) internal var nonScalarBitMask: UInt8 { 0x2 }
	@usableFromInline internal var argumentCount: UInt8
	@usableFromInline internal var totalBytesForSerializingArguments: Int
	@usableFromInline internal var stringArgumentCount: Int
	@usableFromInline internal var objectArgumentCount: Int

	@_semantics("oslog.interpolation.init") @_semantics("constant_evaluable") @inlinable @_optimize(none)
	public init(literalCapacity: Int, interpolationCount: Int) {
		formatString = ""
		arguments = OSLogArguments()
		preamble = 0
		argumentCount = 0
		totalBytesForSerializingArguments = 0
		stringArgumentCount = 0
		objectArgumentCount = 0
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public mutating func appendLiteral(_ literal: String) {
		formatString += literal.percentEscapedString
	}

	@inlinable @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getArgumentHeader(privacy: OSLogPrivacy, type: ArgumentType) -> UInt8 {
		return (type.rawValue &<< 4) | privacy.argumentFlag
	}

	@inlinable @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getUpdatedPreamble(privacy: OSLogPrivacy, isScalar: Bool) -> UInt8 {
		var preamble = self.preamble
		if privacy.isAtleastPrivate {
			preamble |= privateBitMask
		}
		if !isScalar || privacy.hasMask {
			preamble |= nonScalarBitMask
		}
		return preamble
	}

	// a width or a precision given by the program: an int of its own before the value
	@_transparent @inlinable
	internal mutating func appendPrecisionAlignCount(_ count: @escaping () -> Int, _ argumentHeader: UInt8) {
		arguments.append(argumentHeader)
		arguments.append(4)
		totalBytesForSerializingArguments += 6
		arguments.append({ CInt(count()) })
		argumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func appendPrecisionArgument(_ count: @escaping () -> Int) {
		appendPrecisionAlignCount(count, getArgumentHeader(privacy: .auto, type: .count))
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func appendAlignmentArgument(_ count: @escaping () -> Int) {
		appendPrecisionAlignCount(count, getArgumentHeader(privacy: .auto, type: .scalar))
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func appendMaskArgument(_ privacy: OSLogPrivacy) {
		arguments.append(getArgumentHeader(privacy: .auto, type: .mask))
		arguments.append(8)
		totalBytesForSerializingArguments += 10
		let maskValue = privacy.maskValue
		arguments.append({ maskValue })
		argumentCount += 1
	}
}

extension String {
	// "%" written as "%%", so that the literal parts survive as a format string
	@inlinable internal var percentEscapedString: String {
		@_semantics("string.escapePercent.get") @_effects(readonly) @_optimize(none)
		get {
			return self.split(separator: "%", omittingEmptySubsequences: false).joined(separator: "%%")
		}
	}
}

@frozen
public struct OSLogMessage: ExpressibleByStringInterpolation, ExpressibleByStringLiteral {
	public let interpolation: OSLogInterpolation

	@inlinable @_optimize(none) @_semantics("oslog.message.init_interpolation") @_semantics("constant_evaluable")
	public init(stringInterpolation: OSLogInterpolation) {
		self.interpolation = stringInterpolation
	}

	@inlinable @_optimize(none) @_semantics("oslog.message.init_stringliteral") @_semantics("constant_evaluable")
	public init(stringLiteral value: String) {
		var s = OSLogInterpolation(literalCapacity: 1, interpolationCount: 0)
		s.appendLiteral(value)
		self.interpolation = s
	}

	// two bytes of summary and count before the arguments
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public var bufferSize: Int {
		return interpolation.totalBytesForSerializingArguments + 2
	}
}

@_alwaysEmitIntoClient @inline(__always)
internal func serialize(_ value: UInt8, at bufferPosition: inout ByteBufferPointer) {
	bufferPosition[0] = value
	bufferPosition += 1
}

@_alwaysEmitIntoClient @inline(__always)
internal func createStorage<T>(capacity: Int, type: T.Type) -> ObjectStorage<T> {
	return capacity == 0 ? nil : UnsafeMutablePointer<T>.allocate(capacity: capacity)
}

@_alwaysEmitIntoClient @inline(__always)
internal func initializeAndAdvance<T>(_ storageOpt: inout ObjectStorage<T>, to value: T) {
	if let storage = storageOpt {
		storage.initialize(to: value)
		storageOpt = storage.advanced(by: 1)
	}
}

@_alwaysEmitIntoClient @inline(__always)
internal func destroyStorage<T>(_ storageOpt: ObjectStorage<T>, count: Int) {
	if let storage = storageOpt {
		storage.deinitialize(count: count)
		storage.deallocate()
	}
}

// ---- privacy

@frozen
public struct OSLogPrivacy {
	@usableFromInline internal enum PrivacyOption {
		case `private`
		case `public`
		case sensitive
		case auto
	}

	public enum Mask {
		case hash
		case none
		case _mailName
		case _mailAddress
		case _mailSubject
		case _mailSummary
		case _mailAccount
		case _mailbox
		case _mailboxPath
		case _mailAttachmentFileName
	}

	public enum _MailMask {
		case name
		case address
		case subject
		case summary
		case account
		case mailbox
		case mailboxPath
		case attachmentFileName
	}

	@usableFromInline internal var privacy: PrivacyOption
	@usableFromInline internal var mask: Mask

	@usableFromInline @_transparent
	internal init(privacy: PrivacyOption, mask: Mask) {
		self.privacy = privacy
		self.mask = mask
	}

	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static var `public`: OSLogPrivacy { OSLogPrivacy(privacy: .public, mask: .none) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static var `private`: OSLogPrivacy { OSLogPrivacy(privacy: .private, mask: .none) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static func `private`(mask: Mask) -> OSLogPrivacy { OSLogPrivacy(privacy: .private, mask: mask) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static var sensitive: OSLogPrivacy { OSLogPrivacy(privacy: .sensitive, mask: .none) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static func sensitive(mask: Mask) -> OSLogPrivacy { OSLogPrivacy(privacy: .sensitive, mask: mask) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static var auto: OSLogPrivacy { OSLogPrivacy(privacy: .auto, mask: .none) }
	@_semantics("constant_evaluable") @_optimize(none) @inlinable
	public static func auto(mask: Mask) -> OSLogPrivacy { OSLogPrivacy(privacy: .auto, mask: mask) }

	/// The parts of a mail message are sensitive data with a mask of their own.
	public static func mail(_ part: _MailMask) -> OSLogPrivacy {
		let mask: Mask
		switch part {
		case .name: mask = ._mailName
		case .address: mask = ._mailAddress
		case .subject: mask = ._mailSubject
		case .summary: mask = ._mailSummary
		case .account: mask = ._mailAccount
		case .mailbox: mask = ._mailbox
		case .mailboxPath: mask = ._mailboxPath
		case .attachmentFileName: mask = ._mailAttachmentFileName
		}
		return OSLogPrivacy(privacy: .sensitive, mask: mask)
	}

	@inlinable @_semantics("constant_evaluable") @_optimize(none)
	internal var argumentFlag: UInt8 {
		switch privacy {
		case .private: return 0x1
		case .public: return 0x2
		case .sensitive: return 0x5
		default: return 0
		}
	}

	@inlinable @_semantics("constant_evaluable") @_optimize(none)
	internal var isAtleastPrivate: Bool {
		switch privacy {
		case .public: return false
		case .auto: return false
		default: return true
		}
	}

	@inlinable @_semantics("constant_evaluable") @_optimize(none)
	internal var needsPrivacySpecifier: Bool {
		if case .hash = mask {
			return true
		}
		switch privacy {
		case .auto: return false
		default: return true
		}
	}

	@inlinable @_transparent
	internal var hasMask: Bool {
		if case .none = mask {
			return false
		}
		return true
	}

	// the first eight letters of the mask's name, as a little endian number
	@inlinable @_transparent
	internal var maskValue: UInt64 {
		switch mask {
		case ._mailName: return 0x656d616e6c69616d
		case ._mailAddress: return 0x726464616c69616d
		case ._mailSubject: return 0x6a6275736c69616d
		case ._mailSummary: return 0x6d6d75736c69616d
		case ._mailAccount: return 0x6f6363616c69616d
		case ._mailbox: return 0x786f626c69616d
		case ._mailboxPath: return 0x7075626d6c69616d
		case ._mailAttachmentFileName: return 0x617474616c69616d
		default: return 0x68736168
		}
	}

	@inlinable @_transparent
	internal var maskSpecifier: String {
		switch mask {
		case ._mailName: return "mailname"
		case ._mailAddress: return "mailaddr"
		case ._mailSubject: return "mailsubj"
		case ._mailSummary: return "mailsumm"
		case ._mailAccount: return "mailacco"
		case ._mailbox: return "mailbox"
		case ._mailboxPath: return "mailmbup"
		case ._mailAttachmentFileName: return "mailatta"
		default: return "hash"
		}
	}

	@inlinable @_semantics("constant_evaluable") @_optimize(none)
	internal var privacySpecifier: String? {
		let hasMask = self.hasMask
		var isAuto = false
		if case .auto = privacy {
			isAuto = true
		}
		if isAuto, !hasMask {
			return nil
		}
		var specifier: String
		switch privacy {
		case .public: specifier = "public"
		case .private: specifier = "private"
		case .sensitive: specifier = "sensitive"
		default: specifier = ""
		}
		if hasMask {
			if !isAuto {
				specifier += ","
			}
			specifier += "mask."
			specifier += maskSpecifier
		}
		return specifier
	}
}

// what goes between the braces of a specifier: the program's attributes, then the privacy
@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none)
internal func concatPrivacyAndAttributes(privacy: OSLogPrivacy, attributes: String) -> String? {
	let hasPrivacy: Bool = privacy.needsPrivacySpecifier
	let hasAttr: Bool = !(attributes == "")
	let hasBoth = hasPrivacy && hasAttr
	var tagString = attributes
	if hasBoth {
		tagString += ","
	}
	if let privacySpecifier = privacy.privacySpecifier {
		tagString += privacySpecifier
	}
	return (tagString == "") ? nil : tagString
}
