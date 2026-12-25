// SPDX-License-Identifier: BSD-2-Clause
// Logger, and the code its calls put into a program: the message is turned into a format string at compile time and a buffer
// of arguments at run time, and _os_log_impl takes both.
import ObjectiveC

public struct Logger: @unchecked Sendable {
	@usableFromInline internal let logObject: OSLog

	public static var disabled: Logger { Logger(OSLog.disabled) }
	public init(subsystem: String, category: String) { logObject = OSLog(subsystem: subsystem, category: category) }
	public init() { logObject = .default }
	public init(_ logObj: OSLog) { logObject = logObj }
	public func isEnabled(type: OSLogType) -> Bool { logObject.isEnabled(type: type) }

	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func log(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .default) }
	@_transparent @_optimize(none) @_semantics("oslog.log_with_level")
	public func log(level: OSLogType, _ message: OSLogMessage) { osLogInternal(message, log: logObject, type: level) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func trace(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .debug) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func debug(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .debug) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func info(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .info) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func notice(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .default) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func warning(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .error) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func error(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .error) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func critical(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .fault) }
	@_transparent @_optimize(none) @_semantics("oslog.requires_constant_arguments")
	public func fault(_ message: OSLogMessage) { osLogInternal(message, log: logObject, type: .fault) }
}

// the argument buffer of one message, alive while body runs; the objects and strings it points at are held until then
@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func withArgumentBuffer<T>(preamble: UInt8, argumentCount: UInt8, bufferSize: Int, objectCount: Int, stringCount: Int,
		argumentClosures: ArgumentClosures, _ body: (UnsafeMutablePointer<UInt8>, UInt32) throws -> T) rethrows -> T {
	let size = UInt32(bufferSize)
	let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
	let objects = createStorage(capacity: objectCount, type: ObjectType?.self)
	let strings = createStorage(capacity: stringCount, type: StringStorageType.self)
	var position = buffer
	var objectPosition = objects
	var stringPosition = strings
	serialize(preamble, at: &position)
	serialize(argumentCount, at: &position)
	argumentClosures.forEach { $0(&position, &objectPosition, &stringPosition) }
	let result = try body(buffer, size)
	destroyStorage(objects, count: objectCount)
	destroyStorage(strings, count: stringCount)
	buffer.deallocate()
	return result
}

@_transparent @_alwaysEmitIntoClient @_optimize(none)
internal func osLogInternal(_ message: OSLogMessage, log logObject: OSLog, type logLevel: OSLogType) {
	let formatString = message.interpolation.formatString
	let preamble = message.interpolation.preamble
	let argumentCount = message.interpolation.argumentCount
	let bufferSize = message.bufferSize
	let objectCount = message.interpolation.objectArgumentCount
	let stringCount = message.interpolation.stringArgumentCount
	let argumentClosures = message.interpolation.arguments.argumentClosures
	let format = _getGlobalStringTablePointer(formatString)
	guard logObject.isEnabled(type: logLevel) else { return }
	withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: bufferSize, objectCount: objectCount,
			stringCount: stringCount, argumentClosures: argumentClosures) {
		___os_log_impl(UnsafeMutableRawPointer(mutating: #dsohandle), logObject, logLevel, format, $0, $1)
	}
}

/// For tests: what a log call would hand to the system.
@_transparent @_optimize(none)
public func _checkFormatStringAndBuffer(_ message: OSLogMessage, with assertion: (String, UnsafeBufferPointer<UInt8>) -> Void) {
	let formatString = message.interpolation.formatString
	let preamble = message.interpolation.preamble
	let argumentCount = message.interpolation.argumentCount
	let bufferSize = message.bufferSize
	let objectCount = message.interpolation.objectArgumentCount
	let stringCount = message.interpolation.stringArgumentCount
	let argumentClosures = message.interpolation.arguments.argumentClosures
	withArgumentBuffer(preamble: preamble, argumentCount: argumentCount, bufferSize: bufferSize, objectCount: objectCount,
			stringCount: stringCount, argumentClosures: argumentClosures) { buffer, _ in
		assertion(formatString, UnsafeBufferPointer(start: UnsafePointer(buffer), count: bufferSize))
	}
}
