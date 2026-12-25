// SPDX-License-Identifier: BSD-2-Clause
// libswiftos, written for pearOS: the ABI of Apple's overlay (its export names), our code.
// Not here: OSLogMessage and its interpolation, signpost metadata, workgroups.
@_exported import os
@_exported import os.log
@_exported import os.signpost
import PearOSShims

extension OSLogType {
	public static var `default`: OSLogType { OSLogType(rawValue: 0x00) }
	public static var info: OSLogType { OSLogType(rawValue: 0x01) }
	public static var debug: OSLogType { OSLogType(rawValue: 0x02) }
	public static var error: OSLogType { OSLogType(rawValue: 0x10) }
	public static var fault: OSLogType { OSLogType(rawValue: 0x11) }
}

extension OSSignpostType {
	public static var event: OSSignpostType { OSSignpostType(rawValue: 0x00) }
	public static var begin: OSSignpostType { OSSignpostType(rawValue: 0x01) }
	public static var end: OSSignpostType { OSSignpostType(rawValue: 0x02) }
}

extension OSLog {
	public static let disabled: OSLog = pear_os_log_disabled()
	public static let `default`: OSLog = pear_os_log_default()

	public convenience init(subsystem: String, category: String) {
		self.init(__subsystem: subsystem, category: category)
	}

	public struct Category: Sendable {
		public let rawValue: String
		public static let pointsOfInterest = Category(rawValue: String(cString: pear_os_log_points_of_interest()))
	}

	public convenience init(subsystem: String, category: Category) {
		self.init(__subsystem: subsystem, category: category.rawValue)
	}

	public var signpostsEnabled: Bool { __os_signpost_enabled(self) }
}

public func os_log(_ type: OSLogType, dso: UnsafeRawPointer = #dsohandle, log: OSLog = .default,
		_ message: StaticString, _ args: CVarArg...) {
	guard log.isEnabled(type: type) else { return }
	message.withUTF8Buffer { utf8 in
		utf8.baseAddress!.withMemoryRebound(to: CChar.self, capacity: utf8.count) { format in
			withVaList(args) { pear_os_log(dso, log, type, format, $0) }
		}
	}
}

public func os_log(_ message: StaticString, dso: UnsafeRawPointer? = #dsohandle, log: OSLog = .default,
		type: OSLogType = .default, _ args: CVarArg...) {
	guard log.isEnabled(type: type) else { return }
	message.withUTF8Buffer { utf8 in
		utf8.baseAddress!.withMemoryRebound(to: CChar.self, capacity: utf8.count) { format in
			withVaList(args) { pear_os_log(dso, log, type, format, $0) }
		}
	}
}

public struct Logger: @unchecked Sendable {
	@usableFromInline internal let logObject: OSLog

	public static var disabled: Logger { Logger(OSLog.disabled) }
	public init(subsystem: String, category: String) { logObject = OSLog(subsystem: subsystem, category: category) }
	public init() { logObject = .default }
	public init(_ logObj: OSLog) { logObject = logObj }
	public func isEnabled(type: OSLogType) -> Bool { logObject.isEnabled(type: type) }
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

@usableFromInline internal enum OSSignpostError {
	case doubleEnd
	case none
}

public class OSSignpostIntervalState: Codable, @unchecked Sendable {
	@usableFromInline internal final let signpostID: OSSignpostID
	internal var isOpen: Bool
	internal let lock = OSAllocatedUnfairLock()

	@usableFromInline internal init(id: OSSignpostID, isOpen: Bool = true) {
		signpostID = id
		self.isOpen = isOpen
	}

	@inlinable @inline(__always) public static func beginState(id: OSSignpostID) -> OSSignpostIntervalState {
		OSSignpostIntervalState(id: id)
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
		lock.withLock {
			defer { isOpen = false }
			return isOpen
		}
	}
}

@usableFromInline internal func checkForErrorAndConsumeState(state: OSSignpostIntervalState) -> OSSignpostError {
	state.consume() ? .none : .doubleEnd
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

	@inlinable @inline(__always) public func makeSignpostID() -> OSSignpostID { OSSignpostID(log: logHandle) }
	@inlinable @inline(__always) public func makeSignpostID(from object: AnyObject) -> OSSignpostID {
		OSSignpostID(log: logHandle, object: object)
	}
}

@frozen public struct OSAllocatedUnfairLock<State>: @unchecked Sendable {
	@usableFromInline internal let __lock: ManagedBuffer<State, os_unfair_lock>

	@_alwaysEmitIntoClient public init(uncheckedState initialState: State) {
		__lock = .create(minimumCapacity: 1) { buffer in
			buffer.withUnsafeMutablePointerToElements { $0.initialize(to: os_unfair_lock()) }
			return initialState
		}
	}

	@_alwaysEmitIntoClient public func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R {
		try __lock.withUnsafeMutablePointers { state, lock in
			os_unfair_lock_lock(lock)
			defer { os_unfair_lock_unlock(lock) }
			return try body(&state.pointee)
		}
	}
}

extension OSAllocatedUnfairLock where State == Void {
	@_alwaysEmitIntoClient public init() { self.init(uncheckedState: ()) }
	@_alwaysEmitIntoClient public func withLock<R>(_ body: () throws -> R) rethrows -> R {
		try withLockUnchecked { _ in try body() }
	}
}
