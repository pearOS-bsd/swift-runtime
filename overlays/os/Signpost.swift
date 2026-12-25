// SPDX-License-Identifier: BSD-2-Clause
// Signposts: os_signpost with C format strings, OSSignposter and the animation forms.
@_implementationOnly import PearOSShims

extension OSSignpostType {
	public static let event: OSSignpostType = OSSignpostType(rawValue: 0x00)
	public static let begin: OSSignpostType = OSSignpostType(rawValue: 0x01)
	public static let end: OSSignpostType = OSSignpostType(rawValue: 0x02)
}

public struct OSSignpostID: Sendable {
	public let rawValue: os_signpost_id_t

	public static let exclusive = OSSignpostID(0xEEEE_B0B5_B2B2_EEEE)
	public static let invalid = OSSignpostID(UInt64.max)
	public static let null = OSSignpostID(0)

	public init(log: OSLog) { rawValue = __os_signpost_id_generate(log) }
	public init(log: OSLog, object: AnyObject) {
		rawValue = __os_signpost_id_make_with_pointer(log, UnsafeRawPointer(Unmanaged.passUnretained(object).toOpaque()))
	}
	public init(_ value: UInt64) { rawValue = value }
}

extension OSSignpostID: Comparable {
	public static func < (a: OSSignpostID, b: OSSignpostID) -> Bool { a.rawValue < b.rawValue }
	public static func == (a: OSSignpostID, b: OSSignpostID) -> Bool { a.rawValue == b.rawValue }
}

private func wanted(_ log: OSLog, _ id: OSSignpostID) -> Bool {
	id != .invalid && log.signpostsEnabled && id != .null
}

// format is nil for a signpost without arguments
private func emitFormat(_ dso: UnsafeRawPointer, _ ra: UnsafeRawPointer?, _ log: OSLog, _ type: OSSignpostType,
		_ name: StaticString, _ id: OSSignpostID, _ format: UnsafePointer<CChar>?, _ arguments: [CVarArg]) {
	name.withUTF8Buffer { utf8 in
		utf8.baseAddress!.withMemoryRebound(to: CChar.self, capacity: utf8.count) { cName in
			let dso = UnsafeMutableRawPointer(mutating: dso)
			if let format = format {
				withVaList(arguments) { _swift_os_signpost_with_format(dso, ra, log, type, cName, id.rawValue, format, $0) }
			} else {
				_swift_os_signpost(dso, ra, log, type, cName, id.rawValue)
			}
		}
	}
}

public func os_signpost(_ type: OSSignpostType, dso: UnsafeRawPointer = #dsohandle, log: OSLog, name: StaticString,
		signpostID: OSSignpostID = .exclusive) {
	guard wanted(log, signpostID) else { return }
	emitFormat(dso, _swift_os_log_return_address(), log, type, name, signpostID, nil, [])
}

public func os_signpost(_ type: OSSignpostType, dso: UnsafeRawPointer = #dsohandle, log: OSLog, name: StaticString,
		signpostID: OSSignpostID = .exclusive, _ format: StaticString, _ arguments: CVarArg...) {
	guard wanted(log, signpostID) else { return }
	let ra = _swift_os_log_return_address()
	format.withUTF8Buffer { utf8 in
		utf8.baseAddress!.withMemoryRebound(to: CChar.self, capacity: utf8.count) { cFormat in
			emitFormat(dso, ra, log, type, name, signpostID, cFormat, arguments)
		}
	}
}

// ---- animations

public enum OSSignpostAnimationBegin {
	case animationBegin
}

public enum AnimationFormatString {
	@inlinable @_optimize(none) @_semantics("constant_evaluable")
	internal static func constructOSLogInterpolation(_ formatString: String) -> OSLogInterpolation {
		var s = OSLogInterpolation(literalCapacity: 1, interpolationCount: 0)
		s.formatString += formatString
		s.formatString += " isAnimation=YES"
		return s
	}

	/// A literal C format string: its specifiers are kept, unlike an OSLogMessage's.
	@frozen public struct OSLogMessage: ExpressibleByStringLiteral {
		@usableFromInline internal var formatStringPointer: UnsafePointer<CChar>

		@_transparent public init(stringLiteral value: String) {
			let message = os.OSLogMessage(stringInterpolation: constructOSLogInterpolation(value))
			let formatString = message.interpolation.formatString
			formatStringPointer = _getGlobalStringTablePointer(formatString)
		}
	}
}

@usableFromInline
internal func animationBeginSignpostHelper(dso: UnsafeRawPointer, log: OSLog, name: StaticString, signpostID: OSSignpostID,
		formatStringPointer: UnsafePointer<CChar>, arguments: [CVarArg]) {
	guard wanted(log, signpostID) else { return }
	emitFormat(dso, _swift_os_log_return_address(), log, .begin, name, signpostID, formatStringPointer, arguments)
}

@_transparent public func os_signpost(_ animationBegin: OSSignpostAnimationBegin, dso: UnsafeRawPointer = #dsohandle,
		log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive,
		_ format: AnimationFormatString.OSLogMessage, _ arguments: CVarArg...) {
	animationBeginSignpostHelper(dso: dso, log: log, name: name, signpostID: signpostID,
		formatStringPointer: format.formatStringPointer, arguments: arguments)
}

@_transparent public func os_signpost(_ animationBegin: OSSignpostAnimationBegin, dso: UnsafeRawPointer = #dsohandle,
		log: OSLog, name: StaticString, signpostID: OSSignpostID = .exclusive) {
	let formatStringPointer = _getGlobalStringTablePointer("isAnimation=YES")
	animationBeginSignpostHelper(dso: dso, log: log, name: name, signpostID: signpostID,
		formatStringPointer: formatStringPointer, arguments: [])
}

// ---- OSSignposter

public typealias SignpostMetadata = OSLogMessage

@usableFromInline
internal enum OSSignpostError {
	case doubleEnd
	case none

	@_transparent @_alwaysEmitIntoClient
	internal static var doubleEndErrorString: String { return "[Error] Interval already ended" }
}

public class OSSignpostIntervalState: Codable, @unchecked Sendable {
	@usableFromInline internal final let signpostID: OSSignpostID
	fileprivate var isOpen: Bool

	@usableFromInline internal init(id: OSSignpostID, isOpen: Bool = true) {
		signpostID = id
		self.isOpen = isOpen
	}

	@inlinable @inline(__always) public static func beginState(id: OSSignpostID) -> OSSignpostIntervalState {
		return OSSignpostIntervalState(id: id)
	}

	private enum CodingKeys: CodingKey { case signpostID, isOpen }

	public required init(from decoder: any Decoder) throws {
		let c = try decoder.container(keyedBy: CodingKeys.self)
		signpostID = OSSignpostID(try c.decode(UInt64.self, forKey: .signpostID))
		isOpen = try c.decode(Bool.self, forKey: .isOpen)
	}

	public func encode(to encoder: any Encoder) throws {
		var c = encoder.container(keyedBy: CodingKeys.self)
		try c.encode(signpostID.rawValue, forKey: .signpostID)
		try c.encode(isOpen, forKey: .isOpen)
	}

	public func _hasValue(id: OSSignpostID, isOpen: Bool) -> Bool { signpostID == id && self.isOpen == isOpen }

	fileprivate func consume() -> Bool {
		defer { isOpen = false }
		return isOpen
	}
}

@usableFromInline internal func checkForErrorAndConsumeState(state: OSSignpostIntervalState) -> OSSignpostError {
	return state.consume() ? .none : .doubleEnd
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func _globalStringTablePointerOfStaticString(_ value: StaticString) -> UnsafePointer<CChar> {
	value.withUTF8Buffer { (valueBuf: UnsafeBufferPointer<UInt8>) in
		valueBuf.baseAddress!.withMemoryRebound(to: CChar.self, capacity: valueBuf.count) { return $0 }
	}
}

@_transparent @_optimize(none) @_alwaysEmitIntoClient @_semantics("constant_evaluable")
internal func animationFormatString(_ formatString: String) -> String {
	var s = ""
	s += formatString
	s += " isAnimation=YES"
	return s
}

@_transparent @_optimize(none) @_alwaysEmitIntoClient @_semantics("constant_evaluable")
internal func id(_ s: String) -> String {
	return s
}

// an interval ended twice is replaced by an error message without arguments
@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func checkStateAndGetFormatStringPointer(formatString: String, state: OSSignpostIntervalState?, preamble: inout UInt8,
		argumentCount: inout UInt8) -> UnsafePointer<CChar> {
	var formatStringPointer = _getGlobalStringTablePointer(formatString)
	if let state = state {
		switch checkForErrorAndConsumeState(state: state) {
		case .doubleEnd:
			assert(false, OSSignpostError.doubleEndErrorString)
			formatStringPointer = _getGlobalStringTablePointer(OSSignpostError.doubleEndErrorString)
			preamble = 0
			argumentCount = 0
		default:
			break
		}
	}
	return formatStringPointer
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func osSignpost(_ message: SignpostMetadata, log: OSLog, name: StaticString, id: OSSignpostID, type: OSSignpostType,
		state: OSSignpostIntervalState?, formatStringTransform: (String) -> String = id) {
	let formatString = formatStringTransform(message.interpolation.formatString)
	let preamble = message.interpolation.preamble
	let argumentCount = message.interpolation.argumentCount
	let bufferSize = message.bufferSize
	let objectCount = message.interpolation.objectArgumentCount
	let stringCount = message.interpolation.stringArgumentCount
	let argumentClosures = message.interpolation.arguments.argumentClosures
	guard log.signpostsEnabled else { return }
	var newPreamble = preamble
	var newArgumentCount = argumentCount
	let nameStringPointer = _globalStringTablePointerOfStaticString(name)
	let formatStringPointer = checkStateAndGetFormatStringPointer(formatString: formatString, state: state,
		preamble: &newPreamble, argumentCount: &newArgumentCount)
	withArgumentBuffer(preamble: newPreamble, argumentCount: newArgumentCount, bufferSize: bufferSize, objectCount: objectCount,
			stringCount: stringCount, argumentClosures: argumentClosures) {
		___os_signpost_emit_with_name_impl(UnsafeMutableRawPointer(mutating: #dsohandle), log, type, id.rawValue,
			nameStringPointer, formatStringPointer, $0, $1)
	}
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func osSignpostWithoutMessage(log: OSLog, name: StaticString, id: OSSignpostID, type: OSSignpostType,
		state: OSSignpostIntervalState?, formatString: String = "") {
	guard log.signpostsEnabled else { return }
	var preamble: UInt8 = 0
	var argumentCount: UInt8 = 0
	let nameStringPointer = _globalStringTablePointerOfStaticString(name)
	let formatStringPointer = checkStateAndGetFormatStringPointer(formatString: formatString, state: state, preamble: &preamble,
		argumentCount: &argumentCount)
	withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: 2, objectCount: 0, stringCount: 0,
			argumentClosures: []) {
		___os_signpost_emit_with_name_impl(UnsafeMutableRawPointer(mutating: #dsohandle), log, type, id.rawValue,
			nameStringPointer, formatStringPointer, $0, $1)
	}
}

@_transparent @_alwaysEmitIntoClient
internal func callSignpostAroundTask<T>(dsoHandle: UnsafeMutableRawPointer, log: OSLog, id: OSSignpostID,
		nameStringPointer: UnsafePointer<CChar>, formatStringPointer: UnsafePointer<CChar>,
		bufferMemory: UnsafeMutablePointer<UInt8>, uint32bufferSize: UInt32, task: () throws -> T) rethrows -> T {
	___os_signpost_emit_with_name_impl(dsoHandle, log, .begin, id.rawValue, nameStringPointer, formatStringPointer,
		bufferMemory, uint32bufferSize)
	let result = try task()
	___os_signpost_emit_with_name_impl(dsoHandle, log, .end, id.rawValue, nameStringPointer, formatStringPointer,
		bufferMemory, uint32bufferSize)
	return result
}

public struct OSSignposter: @unchecked Sendable {
	@usableFromInline internal let logHandle: OSLog

	public var isEnabled: Bool { logHandle.signpostsEnabled }
	public static var disabled: OSSignposter { OSSignposter(logHandle: .disabled) }
	public init(subsystem: String, category: String) { logHandle = OSLog(subsystem: subsystem, category: category) }
	public init(subsystem: String, category: OSLog.Category) { logHandle = OSLog(subsystem: subsystem, category: category) }
	public init() { logHandle = .default }
	public init(logHandle: OSLog) { self.logHandle = logHandle }
	public init(logger: Logger) { logHandle = logger.logObject }

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func emitEvent(_ name: StaticString, id: OSSignpostID = .exclusive, _ message: SignpostMetadata) {
		osSignpost(message, log: logHandle, name: name, id: id, type: .event, state: nil)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func emitEvent(_ name: StaticString, id: OSSignpostID = .exclusive) {
		osSignpostWithoutMessage(log: logHandle, name: name, id: id, type: .event, state: nil)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func beginInterval(_ name: StaticString, id: OSSignpostID = .exclusive,
			_ message: SignpostMetadata) -> OSSignpostIntervalState {
		osSignpost(message, log: logHandle, name: name, id: id, type: .begin, state: nil)
		return OSSignpostIntervalState(id: id)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func beginInterval(_ name: StaticString, id: OSSignpostID = .exclusive) -> OSSignpostIntervalState {
		osSignpostWithoutMessage(log: logHandle, name: name, id: id, type: .begin, state: nil)
		return OSSignpostIntervalState(id: id)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func beginAnimationInterval(_ name: StaticString, id: OSSignpostID = .exclusive) -> OSSignpostIntervalState {
		osSignpostWithoutMessage(log: logHandle, name: name, id: id, type: .begin, state: nil, formatString: "isAnimation=YES")
		return OSSignpostIntervalState(id: id)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func beginAnimationInterval(_ name: StaticString, id: OSSignpostID = .exclusive,
			_ message: SignpostMetadata) -> OSSignpostIntervalState {
		osSignpost(message, log: logHandle, name: name, id: id, type: .begin, state: nil,
			formatStringTransform: animationFormatString)
		return OSSignpostIntervalState(id: id)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func endInterval(_ name: StaticString, _ state: OSSignpostIntervalState, _ message: SignpostMetadata) {
		osSignpost(message, log: logHandle, name: name, id: state.signpostID, type: .end, state: state)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func endInterval(_ name: StaticString, _ state: OSSignpostIntervalState) {
		osSignpostWithoutMessage(log: logHandle, name: name, id: state.signpostID, type: .end, state: state)
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func withIntervalSignpost<T>(_ name: StaticString, id: OSSignpostID = .exclusive, _ message: SignpostMetadata,
			around task: () throws -> T) rethrows -> T {
		let formatString = message.interpolation.formatString
		let preamble = message.interpolation.preamble
		let argumentCount = message.interpolation.argumentCount
		let bufferSize = message.bufferSize
		let objectCount = message.interpolation.objectArgumentCount
		let stringCount = message.interpolation.stringArgumentCount
		let argumentClosures = message.interpolation.arguments.argumentClosures
		let nameStringPointer = _globalStringTablePointerOfStaticString(name)
		let formatStringPointer = _getGlobalStringTablePointer(formatString)
		return try withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: bufferSize,
				objectCount: objectCount, stringCount: stringCount, argumentClosures: argumentClosures) {
			try callSignpostAroundTask(dsoHandle: UnsafeMutableRawPointer(mutating: #dsohandle), log: logHandle, id: id,
				nameStringPointer: nameStringPointer, formatStringPointer: formatStringPointer, bufferMemory: $0,
				uint32bufferSize: $1, task: task)
		}
	}

	@_transparent @_optimize(none) @_semantics("constant_evaluable")
	public func withIntervalSignpost<T>(_ name: StaticString, id: OSSignpostID = .exclusive,
			around task: () throws -> T) rethrows -> T {
		let nameStringPointer = _globalStringTablePointerOfStaticString(name)
		let formatStringPointer = _getGlobalStringTablePointer("")
		return try withArgumentBuffer(preamble: 0, argumentCount: 0, bufferSize: 2, objectCount: 0, stringCount: 0,
				argumentClosures: []) {
			try callSignpostAroundTask(dsoHandle: UnsafeMutableRawPointer(mutating: #dsohandle), log: logHandle, id: id,
				nameStringPointer: nameStringPointer, formatStringPointer: formatStringPointer, bufferMemory: $0,
				uint32bufferSize: $1, task: task)
		}
	}

	@inlinable @inline(__always) public func makeSignpostID() -> OSSignpostID {
		return OSSignpostID(log: logHandle)
	}
	@inlinable @inline(__always) public func makeSignpostID(from object: AnyObject) -> OSSignpostID {
		return OSSignpostID(log: logHandle, object: object)
	}
}

// For tests: what OSSignposter would hand to the system.
@_transparent @_alwaysEmitIntoClient @_optimize(none)
public func _checkSignpostFormatStringAndBuffer(_ message: SignpostMetadata, state: OSSignpostIntervalState?,
		with assertion: (String, UnsafeBufferPointer<UInt8>) -> Void) {
	checkSignpost(message.interpolation.formatString, message, state, assertion)
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
public func _checkAnimationSignpostFormatStringAndBuffer(_ message: SignpostMetadata, state: OSSignpostIntervalState?,
		with assertion: (String, UnsafeBufferPointer<UInt8>) -> Void) {
	checkSignpost(animationFormatString(message.interpolation.formatString), message, state, assertion)
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func checkSignpost(_ formatString: String, _ message: SignpostMetadata, _ state: OSSignpostIntervalState?,
		_ assertion: (String, UnsafeBufferPointer<UInt8>) -> Void) {
	let preamble = message.interpolation.preamble
	let argumentCount = message.interpolation.argumentCount
	let bufferSize = message.bufferSize
	let objectCount = message.interpolation.objectArgumentCount
	let stringCount = message.interpolation.stringArgumentCount
	let argumentClosures = message.interpolation.arguments.argumentClosures
	var newPreamble = preamble
	var newArgumentCount = argumentCount
	let formatStringPointer = checkStateAndGetFormatStringPointer(formatString: formatString, state: state,
		preamble: &newPreamble, argumentCount: &newArgumentCount)
	let errorString = OSSignpostError.doubleEndErrorString
	let newFormatString = formatStringPointer == _getGlobalStringTablePointer(errorString) ? errorString : formatString
	withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: bufferSize, objectCount: objectCount,
			stringCount: stringCount, argumentClosures: argumentClosures) {
		assertion(newFormatString, UnsafeBufferPointer(start: UnsafePointer($0), count: Int($1)))
	}
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
public func _checkSignpostBufferNoMessage(state: OSSignpostIntervalState?,
		with assertion: (String, UnsafeBufferPointer<UInt8>) -> Void) {
	var preamble: UInt8 = 0
	var argumentCount: UInt8 = 0
	let formatStringPointer = checkStateAndGetFormatStringPointer(formatString: "", state: state, preamble: &preamble,
		argumentCount: &argumentCount)
	let errorString = OSSignpostError.doubleEndErrorString
	let newFormatString = formatStringPointer == _getGlobalStringTablePointer(errorString) ? errorString : ""
	withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: 2, objectCount: 0, stringCount: 0,
			argumentClosures: []) {
		assertion(newFormatString, UnsafeBufferPointer(start: UnsafePointer($0), count: Int($1)))
	}
}
