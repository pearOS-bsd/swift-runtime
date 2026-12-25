// SPDX-License-Identifier: BSD-2-Clause
// Interpolated integers, floating point numbers and booleans, and how they are formatted.

// ---- alignment

@usableFromInline
internal enum OSLogCollectionBound {
	case start
	case end
}

@frozen
public struct OSLogStringAlignment {
	@usableFromInline internal var minimumColumnWidth: (() -> Int)?
	@usableFromInline internal var anchor: OSLogCollectionBound

	@usableFromInline @_transparent
	internal init(minimumColumnWidth: (() -> Int)? = nil, anchor: OSLogCollectionBound = .end) {
		self.minimumColumnWidth = minimumColumnWidth
		self.anchor = anchor
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var none: OSLogStringAlignment { OSLogStringAlignment(anchor: .end) }
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func right(columns: @autoclosure @escaping () -> Int) -> OSLogStringAlignment {
		OSLogStringAlignment(minimumColumnWidth: columns, anchor: .end)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func left(columns: @autoclosure @escaping () -> Int) -> OSLogStringAlignment {
		OSLogStringAlignment(minimumColumnWidth: columns, anchor: .start)
	}
}

// ---- integer formats

@frozen
public struct OSLogIntegerFormatting {
	@usableFromInline internal var radix: Int
	@usableFromInline internal var explicitPositiveSign: Bool
	@usableFromInline internal var includePrefix: Bool
	@usableFromInline internal var uppercase: Bool
	@usableFromInline internal var minDigits: (() -> Int)?

	@usableFromInline @_transparent
	internal init(radix: Int = 10, explicitPositiveSign: Bool = false, includePrefix: Bool = false, uppercase: Bool = false,
			minDigits: (() -> Int)?) {
		self.radix = radix
		self.explicitPositiveSign = explicitPositiveSign
		self.includePrefix = includePrefix
		self.uppercase = uppercase
		self.minDigits = minDigits
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func decimal(explicitPositiveSign: Bool = false,
			minDigits: @autoclosure @escaping () -> Int) -> OSLogIntegerFormatting {
		return OSLogIntegerFormatting(radix: 10, explicitPositiveSign: explicitPositiveSign, minDigits: minDigits)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func decimal(explicitPositiveSign: Bool = false) -> OSLogIntegerFormatting {
		return OSLogIntegerFormatting(radix: 10, explicitPositiveSign: explicitPositiveSign, minDigits: nil)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var decimal: OSLogIntegerFormatting { .decimal() }

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func hex(explicitPositiveSign: Bool = false, includePrefix: Bool = false, uppercase: Bool = false,
			minDigits: @autoclosure @escaping () -> Int) -> OSLogIntegerFormatting {
		return OSLogIntegerFormatting(radix: 16, explicitPositiveSign: explicitPositiveSign, includePrefix: includePrefix,
			uppercase: uppercase, minDigits: minDigits)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func hex(explicitPositiveSign: Bool = false, includePrefix: Bool = false,
			uppercase: Bool = false) -> OSLogIntegerFormatting {
		return OSLogIntegerFormatting(radix: 16, explicitPositiveSign: explicitPositiveSign, includePrefix: includePrefix,
			uppercase: uppercase, minDigits: nil)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var hex: OSLogIntegerFormatting { .hex() }

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func octal(explicitPositiveSign: Bool = false, includePrefix: Bool = false, uppercase: Bool = false,
			minDigits: @autoclosure @escaping () -> Int) -> OSLogIntegerFormatting {
		OSLogIntegerFormatting(radix: 8, explicitPositiveSign: explicitPositiveSign, includePrefix: includePrefix,
			uppercase: uppercase, minDigits: minDigits)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func octal(explicitPositiveSign: Bool = false, includePrefix: Bool = false,
			uppercase: Bool = false) -> OSLogIntegerFormatting {
		OSLogIntegerFormatting(radix: 8, explicitPositiveSign: explicitPositiveSign, includePrefix: includePrefix,
			uppercase: uppercase, minDigits: nil)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var octal: OSLogIntegerFormatting { .octal() }
}

extension OSLogIntegerFormatting {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal var _prefix: String {
		guard includePrefix else { return "" }
		switch radix {
		case 2: return "0b"
		case 8: return "0o"
		case 16: return "0x"
		default: return ""
		}
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal static func formatSpecifierLengthModifier<I: FixedWidthInteger>(_ type: I.Type) -> String? {
		switch type {
		case is CChar.Type: return "hh"
		case is CUnsignedChar.Type: return "hh"
		case is CShort.Type: return "h"
		case is CUnsignedShort.Type: return "h"
		case is CInt.Type: return ""
		case is CUnsignedInt.Type: return ""
		case is CLong.Type: return "l"
		case is CUnsignedLong.Type: return "l"
		case is CLongLong.Type: return "ll"
		case is CUnsignedLongLong.Type: return "ll"
		default: return nil
		}
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_effects(readonly)
	internal func formatSpecifier<I: FixedWidthInteger>(for type: I.Type, align: OSLogStringAlignment, privacy: OSLogPrivacy,
			attributes: String) -> String {
		if (type.isSigned && radix != 10) {
			fatalError("Signed integers must be formatted using .decimal")
		}
		var specification = _prefix
		specification += "%"
		if let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes) {
			specification += "{"
			specification += privacyAndAttr
			specification += "}"
		}
		if explicitPositiveSign {
			// an unsigned conversion has no "+" flag: the sign is a literal in front of the specifier
			if type.isSigned {
				specification += "+"
			} else {
				var newSpecification = "+"
				newSpecification += specification
				specification = newSpecification
			}
		}
		if case .start = align.anchor {
			specification += "-"
		}
		if let _ = align.minimumColumnWidth {
			specification += "*"
		}
		if let _ = minDigits {
			specification += ".*"
		}
		guard let lengthModifier = OSLogIntegerFormatting.formatSpecifierLengthModifier(type) else {
			fatalError("Integer type has unknown byte length")
		}
		specification += lengthModifier
		switch radix {
		case 10: specification += type.isSigned ? "d" : "u"
		case 8: specification += "o"
		case 16: specification += uppercase ? "X" : "x"
		default: fatalError("radix must be 10, 8 or 16")
		}
		return specification
	}
}

// ---- integers

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int8,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int16,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int32,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int64,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> UInt,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> UInt8,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> UInt16,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> UInt32,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> UInt64,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInteger(number, format: format, align: align, privacy: privacy)
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation<T: FixedWidthInteger>(_ number: @autoclosure @escaping () -> T,
			format: OSLogIntegerFormatting = .decimal, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto,
			attributes: String) {
		appendInteger(number, format: format, align: align, privacy: privacy, attributes: attributes)
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none)
	internal mutating func appendInteger<T: FixedWidthInteger>(_ number: @escaping () -> T, format: OSLogIntegerFormatting,
			align: OSLogStringAlignment, privacy: OSLogPrivacy, attributes: String = "") {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += format.formatSpecifier(for: T.self, align: align, privacy: privacy, attributes: attributes)
		if let minColumns = align.minimumColumnWidth {
			appendAlignmentArgument(minColumns)
		}
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		if let minDigits = format.minDigits {
			appendPrecisionArgument(minDigits)
		}
		addIntHeaders(privacy, sizeForEncoding(T.self))
		arguments.append(number)
		argumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func addIntHeaders(_ privacy: OSLogPrivacy, _ byteCount: Int) {
		let argumentHeader = getArgumentHeader(privacy: privacy, type: .scalar)
		arguments.append(argumentHeader)
		arguments.append(UInt8(byteCount))
		totalBytesForSerializingArguments += byteCount + 2
		preamble = getUpdatedPreamble(privacy: privacy, isScalar: true)
	}
}

extension OSLogArguments {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append<T: FixedWidthInteger>(_ value: @escaping () -> T) {
		argumentClosures.append({ (position, _, _) in serialize(value(), at: &position) })
	}
}

@_transparent @_alwaysEmitIntoClient
internal func sizeForEncoding<T: FixedWidthInteger>(_ type: T.Type) -> Int {
	return type.bitWidth &>> logBitsPerByte
}

@_alwaysEmitIntoClient @inline(__always)
internal func serialize<T: FixedWidthInteger>(_ value: T, at bufferPosition: inout ByteBufferPointer) {
	let byteCount = sizeForEncoding(T.self)
	let dest = UnsafeMutableRawBufferPointer(start: bufferPosition, count: byteCount)
	withUnsafeBytes(of: value) { dest.copyMemory(from: $0) }
	bufferPosition += byteCount
}

// ---- named formats of integers: the system's log viewer decodes them

public enum OSLogBoolFormat {
	case truth
	case answer
}

public enum OSLogInt32ExtendedFormat {
	case ipv4Address
	case secondsSince1970
	case darwinErrno
	case darwinMode
	case darwinSignal
	case machErrno
	case bitrate
	case bitrateIEC
	case byteCount
	case byteCountIEC
	case truth
	case answer
}

public enum OSLogIntExtendedFormat {
	case bitrate
	case bitrateIEC
	case byteCount
	case byteCountIEC
	case secondsSince1970

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none)
	internal var tag: String {
		switch self {
		case .bitrate: return "bitrate"
		case .bitrateIEC: return "iec-bitrate"
		case .byteCount: return "bytes"
		case .byteCountIEC: return "iec-bytes"
		case .secondsSince1970: return "time_t"
		default: return ""
		}
	}
}

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int32,
			format: OSLogInt32ExtendedFormat, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(number(), format: format, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int32,
			format: OSLogInt32ExtendedFormat, privacy: OSLogPrivacy = .auto, attributes: String) {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += getExtendedFormatSpecifier(format, privacy, attributes)
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		addIntHeaders(privacy, sizeForEncoding(Int32.self))
		arguments.append(number)
		argumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ boolean: @autoclosure @escaping () -> Bool, format: OSLogBoolFormat = .truth,
			privacy: OSLogPrivacy = .auto) {
		appendInterpolation(boolean() ? Int32(1) : Int32(0), format: getInt32BoolFormat(format), privacy: privacy)
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Int, format: OSLogIntExtendedFormat,
			privacy: OSLogPrivacy = .auto, attributes: String = "") {
		let tag = format.tag
		let attrWithFormat = attributes == "" ? tag : tag + "," + attributes
		appendInteger(number, format: .decimal, align: .none, privacy: privacy, attributes: attrWithFormat)
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal func getInt32BoolFormat(_ format: OSLogBoolFormat) -> OSLogInt32ExtendedFormat {
		switch format {
		case .answer: return .answer
		default: return .truth
		}
	}

	@_alwaysEmitIntoClient @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getExtendedFormatSpecifier(_ format: OSLogInt32ExtendedFormat, _ privacy: OSLogPrivacy,
			_ attributes: String) -> String {
		var specifier = "%{"
		switch format {
		case .secondsSince1970: specifier += "time_t"
		case .ipv4Address: specifier += "network:in_addr"
		case .darwinErrno: specifier += "darwin.errno"
		case .darwinMode: specifier += "darwin.mode"
		case .machErrno: specifier += "mach.errno"
		case .darwinSignal: specifier += "darwin.signal"
		case .bitrate: specifier += "bitrate"
		case .bitrateIEC: specifier += "iec-bitrate"
		case .byteCount: specifier += "bytes"
		case .byteCountIEC: specifier += "iec-bytes"
		case .truth: specifier += "bool"
		case .answer: specifier += "BOOL"
		default: break
		}
		if let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes) {
			specifier += ","
			specifier += privacyAndAttr
		}
		specifier += "}d"
		return specifier
	}
}

// ---- floating point

@frozen
public struct OSLogFloatFormatting {
	@usableFromInline internal var explicitPositiveSign: Bool
	@usableFromInline internal var uppercase: Bool
	@usableFromInline internal var precision: (() -> Int)?

	@usableFromInline internal enum Notation {
		case hex
		case fixed
		case exponential
		case hybrid
	}

	@usableFromInline internal var notation: Notation

	@usableFromInline @_transparent
	internal init(explicitPositiveSign: Bool = false, uppercase: Bool = false, precision: (() -> Int)?, notation: Notation) {
		self.explicitPositiveSign = explicitPositiveSign
		self.uppercase = uppercase
		self.precision = precision
		self.notation = notation
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var fixed: OSLogFloatFormatting { .fixed() }
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func fixed(precision: @autoclosure @escaping () -> Int, explicitPositiveSign: Bool = false,
			uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: precision,
			notation: .fixed)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func fixed(explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: nil,
			notation: .fixed)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var hex: OSLogFloatFormatting { .hex() }
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func hex(explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: nil,
			notation: .hex)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var exponential: OSLogFloatFormatting { .exponential() }
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func exponential(precision: @autoclosure @escaping () -> Int, explicitPositiveSign: Bool = false,
			uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: precision,
			notation: .exponential)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func exponential(explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: nil,
			notation: .exponential)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static var hybrid: OSLogFloatFormatting { .hybrid() }
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func hybrid(precision: @autoclosure @escaping () -> Int, explicitPositiveSign: Bool = false,
			uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: precision,
			notation: .hybrid)
	}
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	public static func hybrid(explicitPositiveSign: Bool = false, uppercase: Bool = false) -> OSLogFloatFormatting {
		return OSLogFloatFormatting(explicitPositiveSign: explicitPositiveSign, uppercase: uppercase, precision: nil,
			notation: .hybrid)
	}
}

extension OSLogFloatFormatting {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal static func _formatStringLengthModifier<I: FloatingPoint>(_ type: I.Type) -> String? {
		switch type {
		case is Float.Type: return ""
		case is Double.Type: return ""
		case is Float80.Type: return "L"
		default: return nil
		}
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none)
	internal func formatSpecifier<I: FloatingPoint>(for type: I.Type, align: OSLogStringAlignment, privacy: OSLogPrivacy,
			attributes: String) -> String {
		var specification = "%"
		if let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes) {
			specification += "{"
			specification += privacyAndAttr
			specification += "}"
		}
		if explicitPositiveSign {
			specification += "+"
		}
		if case .start = align.anchor {
			specification += "-"
		}
		if let _ = align.minimumColumnWidth {
			specification += "*"
		}
		if let _ = precision {
			specification += ".*"
		}
		guard let lengthModifier = OSLogFloatFormatting._formatStringLengthModifier(type) else {
			fatalError("Float type has unknown length")
		}
		specification += lengthModifier
		switch notation {
		case .fixed: specification += (uppercase ? "F" : "f")
		case .exponential: specification += (uppercase ? "E" : "e")
		case .hybrid: specification += (uppercase ? "G" : "g")
		case .hex: specification += (uppercase ? "A" : "a")
		default: fatalError("Unknown float notation")
		}
		return specification
	}
}

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Float,
			format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(Double(number()), format: format, align: align, privacy: privacy)
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Float,
			format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto,
			attributes: String) {
		appendInterpolation(Double(number()), format: format, align: align, privacy: privacy, attributes: attributes)
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Double,
			format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(number(), format: format, align: align, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ number: @autoclosure @escaping () -> Double,
			format: OSLogFloatFormatting = .fixed, align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto,
			attributes: String) {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += format.formatSpecifier(for: Double.self, align: align, privacy: privacy, attributes: attributes)
		if let minColumns = align.minimumColumnWidth {
			appendAlignmentArgument(minColumns)
		}
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		if let precision = format.precision {
			appendPrecisionArgument(precision)
		}
		addDoubleHeaders(privacy)
		arguments.append(number)
		argumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func addDoubleHeaders(_ privacy: OSLogPrivacy) {
		let argumentHeader = getArgumentHeader(privacy: privacy, type: .scalar)
		arguments.append(argumentHeader)
		let byteCount = doubleSizeInBytes()
		arguments.append(UInt8(byteCount))
		totalBytesForSerializingArguments += byteCount + 2
		preamble = getUpdatedPreamble(privacy: privacy, isScalar: true)
	}
}

extension OSLogArguments {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append(_ value: @escaping () -> Double) {
		argumentClosures.append({ (position, _, _) in serialize(value(), at: &position) })
	}
}

@_transparent @_alwaysEmitIntoClient internal func doubleSizeInBytes() -> Int { return 8 }

@_alwaysEmitIntoClient @inline(__always)
internal func serialize(_ value: Double, at bufferPosition: inout ByteBufferPointer) {
	let byteCount = doubleSizeInBytes()
	let dest = UnsafeMutableRawBufferPointer(start: bufferPosition, count: byteCount)
	withUnsafeBytes(of: value) { dest.copyMemory(from: $0) }
	bufferPosition += byteCount
}

// Exported for programs built before the attributes argument existed.
extension OSLogInterpolation {
	@usableFromInline @available(*, unavailable)
	internal mutating func appendInteger<T: FixedWidthInteger>(_ number: @escaping () -> T, format: OSLogIntegerFormatting,
			align: OSLogStringAlignment, privacy: OSLogPrivacy) {
		appendInteger(number, format: format, align: align, privacy: privacy, attributes: "")
	}

	@usableFromInline @available(*, unavailable)
	internal func getExtendedFormatSpecifier(_ format: OSLogInt32ExtendedFormat, _ privacy: OSLogPrivacy) -> String {
		return getExtendedFormatSpecifier(format, privacy, "")
	}
}

extension OSLogIntegerFormatting {
	@usableFromInline @available(*, unavailable)
	internal func formatSpecifier<I: FixedWidthInteger>(for type: I.Type, align: OSLogStringAlignment,
			privacy: OSLogPrivacy) -> String {
		return formatSpecifier(for: type, align: align, privacy: privacy, attributes: "")
	}
}

extension OSLogFloatFormatting {
	@usableFromInline @available(*, unavailable)
	internal func formatSpecifier<I: FloatingPoint>(for type: I.Type, align: OSLogStringAlignment, privacy: OSLogPrivacy) -> String {
		return formatSpecifier(for: type, align: align, privacy: privacy, attributes: "")
	}
}
