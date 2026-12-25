// SPDX-License-Identifier: BSD-2-Clause
// Interpolated strings, objects, errors, types and raw memory.
import ObjectiveC

// ---- strings

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ argumentString: @autoclosure @escaping () -> String,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(argumentString(), align: align, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ argumentString: @autoclosure @escaping () -> String,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += getStringFormatSpecifier(align, privacy, attributes)
		if let minColumns = align.minimumColumnWidth {
			appendAlignmentArgument(minColumns)
		}
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		addStringHeaders(privacy)
		arguments.append(argumentString)
		argumentCount += 1
		stringArgumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func addStringHeaders(_ privacy: OSLogPrivacy) {
		let header = getArgumentHeader(privacy: privacy, type: .string)
		arguments.append(header)
		let byteCount = pointerSizeInBytes()
		arguments.append(UInt8(byteCount))
		totalBytesForSerializingArguments += byteCount + 2
		preamble = getUpdatedPreamble(privacy: privacy, isScalar: false)
	}

	@_alwaysEmitIntoClient @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getStringFormatSpecifier(_ align: OSLogStringAlignment, _ privacy: OSLogPrivacy, _ attributes: String) -> String {
		var specifier = "%"
		if let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes) {
			specifier += "{"
			specifier += privacyAndAttr
			specifier += "}"
		}
		if case .start = align.anchor {
			specifier += "-"
		}
		if let _ = align.minimumColumnWidth {
			specifier += "*"
		}
		specifier += "s"
		return specifier
	}
}

extension OSLogArguments {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append(_ value: @escaping () -> String) {
		argumentClosures.append({ (position, _, stringArgumentOwners) in
			serializeImpl(value(), at: &position, storingStringOwnersIn: &stringArgumentOwners)
		})
	}
}

@_alwaysEmitIntoClient @inline(__always)
internal func serializeImpl(_ stringValue: String, at bufferPosition: inout ByteBufferPointer,
		storingStringOwnersIn stringArgumentOwners: inout ObjectStorage<Any>) {
	let stringPointer = getNullTerminatedUTF8PointerImpl(stringValue, storingStringOwnersIn: &stringArgumentOwners)
	let byteCount = pointerSizeInBytes()
	let dest = UnsafeMutableRawBufferPointer(start: bufferPosition, count: byteCount)
	withUnsafeBytes(of: stringPointer) { dest.copyMemory(from: $0) }
	bufferPosition += byteCount
}

// the C string of a Swift string, and what has to stay alive for it
@_alwaysEmitIntoClient @inline(never)
internal func getNullTerminatedUTF8PointerImpl(_ stringValue: String,
		storingStringOwnersIn stringArgumentOwners: inout ObjectStorage<Any>) -> UnsafeRawPointer {
	let (optStorage, bytePointer, _, _, _): (AnyObject?, UnsafeRawPointer, Int, Bool, Bool) =
		stringValue._deconstructUTF8(scratch: nil)
	if let storage = optStorage {
		initializeAndAdvance(&stringArgumentOwners, to: storage)
	} else {
		initializeAndAdvance(&stringArgumentOwners, to: stringValue)
	}
	return bytePointer
}

// Exported for programs built with older SDKs.
@usableFromInline
internal func serialize(_ stringValue: String, at bufferPosition: inout UnsafeMutablePointer<UInt8>,
		using stringStorage: inout ObjectStorage<Any>) {
	serializeImpl(stringValue, at: &bufferPosition, storingStringOwnersIn: &stringStorage)
}

@usableFromInline
internal func getNullTerminatedUTF8Pointer(_ stringValue: String, using stringStorage: inout ObjectStorage<Any>) -> UnsafeRawPointer {
	return getNullTerminatedUTF8PointerImpl(stringValue, storingStringOwnersIn: &stringStorage)
}

extension OSLogInterpolation {
	@_optimize(none) @_transparent @_semantics("oslog.requires_constant_arguments") @_disfavoredOverload
	public mutating func appendInterpolation<T: CustomStringConvertible>(_ value: @autoclosure @escaping () -> T,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(value().description, align: align, privacy: privacy)
	}

	@_optimize(none) @_transparent @_alwaysEmitIntoClient @_semantics("oslog.requires_constant_arguments") @_disfavoredOverload
	public mutating func appendInterpolation<T: CustomStringConvertible>(_ value: @autoclosure @escaping () -> T,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) {
		appendInterpolation(value().description, align: align, privacy: privacy, attributes: attributes)
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ value: @autoclosure @escaping () -> Any.Type,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(_typeName(value(), qualified: false), align: align, privacy: privacy)
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ value: @autoclosure @escaping () -> Any.Type,
			align: OSLogStringAlignment = .none, privacy: OSLogPrivacy = .auto, attributes: String) {
		appendInterpolation(_typeName(value(), qualified: false), align: align, privacy: privacy, attributes: attributes)
	}
}

// ---- objects and errors

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ argumentObject: @autoclosure @escaping () -> NSObject,
			privacy: OSLogPrivacy = .auto) {
		appendInterpolation(argumentObject() as Optional, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ argumentObject: @autoclosure @escaping () -> NSObject,
			privacy: OSLogPrivacy = .auto, attributes: String) {
		appendInterpolation(argumentObject() as Optional, privacy: privacy, attributes: attributes)
	}

	@_alwaysEmitIntoClient @_optimize(none) @_semantics("constant_evaluable") @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ object: @autoclosure @escaping () -> NSObject?,
			privacy: OSLogPrivacy = .auto, attributes: String = "") {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += getNSObjectFormatSpecifier(privacy, attributes)
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		addNSObjectHeaders(privacy)
		arguments.append(object)
		argumentCount += 1
		objectArgumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func addNSObjectHeaders(_ privacy: OSLogPrivacy) {
		let header = getArgumentHeader(privacy: privacy, type: .object)
		arguments.append(header)
		let byteCount = pointerSizeInBytes()
		arguments.append(UInt8(byteCount))
		totalBytesForSerializingArguments += byteCount + 2
		preamble = getUpdatedPreamble(privacy: privacy, isScalar: false)
	}

	@_alwaysEmitIntoClient @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getNSObjectFormatSpecifier(_ privacy: OSLogPrivacy, _ attributes: String) -> String {
		var specifier = "%"
		if let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes) {
			specifier += "{"
			specifier += privacyAndAttr
			specifier += "}"
		}
		specifier += "@"
		return specifier
	}

	@_disfavoredOverload @_alwaysEmitIntoClient @_optimize(none) @_semantics("constant_evaluable")
	@_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ error: @autoclosure @escaping () -> any Error,
			privacy: OSLogPrivacy = .auto, attributes: String = "") {
		appendInterpolation(unsafeBitCast(_bridgeErrorToNSError(error()), to: NSObject.self), privacy: privacy,
			attributes: attributes)
	}

	@_disfavoredOverload @_alwaysEmitIntoClient @_optimize(none) @_semantics("constant_evaluable")
	@_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ error: @autoclosure @escaping () -> (any Error)?,
			privacy: OSLogPrivacy = .auto, attributes: String = "") {
		appendInterpolation(error().map({ unsafeBitCast(_bridgeErrorToNSError($0), to: NSObject.self) }), privacy: privacy,
			attributes: attributes)
	}
}

extension OSLogArguments {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append(_ value: @escaping () -> NSObject?) {
		argumentClosures.append({ (position, objectArguments, _) in
			serialize(value(), at: &position, storingObjectsIn: &objectArguments)
		})
	}
}

@_alwaysEmitIntoClient @inline(__always)
internal func serialize(_ object: ObjectType?, at bufferPosition: inout ByteBufferPointer,
		storingObjectsIn objectArguments: inout ObjectStorage<ObjectType?>) {
	let byteCount = pointerSizeInBytes()
	let dest = UnsafeMutableRawBufferPointer(start: bufferPosition, count: byteCount)
	if let object = object {
		let objectAddress = Unmanaged.passUnretained(object).toOpaque()
		withUnsafeBytes(of: objectAddress) { dest.copyMemory(from: $0) }
	} else {
		withUnsafeBytes(of: 0) { dest.copyMemory(from: $0) }
	}
	bufferPosition += byteCount
	initializeAndAdvance(&objectArguments, to: object)
}

// ---- raw memory

public enum OSLogPointerFormat {
	case ipv6Address
	case timeval
	case timespec
	case uuid
	case sockaddr
	case none
}

extension OSLogInterpolation {
	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ pointer: @autoclosure @escaping () -> UnsafeRawBufferPointer,
			format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(pointer().baseAddress!, bytes: pointer().count, format: format, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ pointer: @autoclosure @escaping () -> UnsafeRawBufferPointer,
			format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto, attributes: String) {
		appendInterpolation(pointer().baseAddress!, bytes: pointer().count, format: format, privacy: privacy,
			attributes: attributes)
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ pointer: @autoclosure @escaping () -> UnsafeRawPointer,
			bytes: @autoclosure @escaping () -> Int, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto) {
		appendInterpolation(pointer(), bytes: bytes(), format: format, privacy: privacy, attributes: "")
	}

	@_semantics("constant_evaluable") @_alwaysEmitIntoClient @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public mutating func appendInterpolation(_ pointer: @autoclosure @escaping () -> UnsafeRawPointer,
			bytes: @autoclosure @escaping () -> Int, format: OSLogPointerFormat = .none, privacy: OSLogPrivacy = .auto,
			attributes: String) {
		guard argumentCount < maxOSLogArgumentCount else { return }
		formatString += getPointerFormatSpecifier(format, privacy, attributes)
		if privacy.hasMask {
			appendMaskArgument(privacy)
		}
		appendPrecisionArgument(bytes)
		addPointerHeaders(privacy)
		arguments.append(pointer)
		argumentCount += 1
	}

	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func addPointerHeaders(_ privacy: OSLogPrivacy) {
		let header = getArgumentHeader(privacy: privacy, type: .pointer)
		arguments.append(header)
		let byteCount = pointerSizeInBytes()
		arguments.append(UInt8(byteCount))
		totalBytesForSerializingArguments += byteCount + 2
		preamble = getUpdatedPreamble(privacy: privacy, isScalar: false)
	}

	@_alwaysEmitIntoClient @_semantics("constant_evaluable") @_effects(readonly) @_optimize(none)
	internal func getPointerFormatSpecifier(_ format: OSLogPointerFormat, _ privacy: OSLogPrivacy, _ attributes: String) -> String {
		var hasFormat: Bool = true
		if case .none = format {
			hasFormat = false
		}
		let privacyAndAttr = concatPrivacyAndAttributes(privacy: privacy, attributes: attributes)
		let hasPrivacyAndAttr: Bool = privacyAndAttr != nil
		let hasTag = hasFormat || hasPrivacyAndAttr
		let hasBoth = hasFormat && hasPrivacyAndAttr
		var specifier = "%"
		if hasTag {
			specifier += "{"
		}
		switch format {
		case .ipv6Address: specifier += "network:in6_addr"
		case .timeval: specifier += "timeval"
		case .timespec: specifier += "timespec"
		case .uuid: specifier += "uuid_t"
		case .sockaddr: specifier += "network:sockaddr"
		default: break
		}
		if hasBoth {
			specifier += ","
		}
		if let privacyAndAttr = privacyAndAttr {
			specifier += privacyAndAttr
		}
		if hasTag {
			specifier += "}"
		}
		specifier += ".*P"
		return specifier
	}
}

extension OSLogArguments {
	@_semantics("constant_evaluable") @inlinable @_optimize(none)
	internal mutating func append(_ value: @escaping () -> UnsafeRawPointer) {
		argumentClosures.append({ (position, _, _) in serialize(value(), at: &position) })
	}
}

@_alwaysEmitIntoClient @inline(__always)
internal func serialize(_ pointer: UnsafeRawPointer, at bufferPosition: inout ByteBufferPointer) {
	let byteCount = pointerSizeInBytes()
	let dest = UnsafeMutableRawBufferPointer(start: bufferPosition, count: byteCount)
	withUnsafeBytes(of: pointer) { dest.copyMemory(from: $0) }
	bufferPosition += byteCount
}

// Exported for programs built before the attributes argument existed.
extension OSLogInterpolation {
	@usableFromInline @available(*, unavailable)
	internal func getNSObjectFormatSpecifier(_ privacy: OSLogPrivacy) -> String {
		return getNSObjectFormatSpecifier(privacy, "")
	}

	@usableFromInline @available(*, unavailable)
	internal func getPointerFormatSpecifier(_ format: OSLogPointerFormat, _ privacy: OSLogPrivacy) -> String {
		return getPointerFormatSpecifier(format, privacy, "")
	}

	@usableFromInline @available(*, unavailable)
	internal func getStringFormatSpecifier(_ align: OSLogStringAlignment, _ privacy: OSLogPrivacy) -> String {
		return getStringFormatSpecifier(align, privacy, "")
	}
}
