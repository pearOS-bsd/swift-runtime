// SPDX-License-Identifier: BSD-2-Clause
// libswiftos, written for pearOS: the ABI of Apple's overlay (its export names), our code.
// This file: log objects, log types, os_log with C format strings.
@_exported import os
@_exported import os.log
@_exported import os.signpost
@_exported import os.workgroup
import ObjectiveC
@_implementationOnly import PearOSShims

extension OSLogType {
	public static let `default`: OSLogType = OSLogType(rawValue: 0x00)
	public static let info: OSLogType = OSLogType(rawValue: 0x01)
	public static let debug: OSLogType = OSLogType(rawValue: 0x02)
	public static let error: OSLogType = OSLogType(rawValue: 0x10)
	public static let fault: OSLogType = OSLogType(rawValue: 0x11)
}

@available(*, unavailable, renamed: "OSLogType.default")
public var OS_LOG_TYPE_DEFAULT: OSLogType { fatalError() }
@available(*, unavailable, renamed: "OSLogType.info")
public var OS_LOG_TYPE_INFO: OSLogType { fatalError() }
@available(*, unavailable, renamed: "OSLogType.debug")
public var OS_LOG_TYPE_DEBUG: OSLogType { fatalError() }
@available(*, unavailable, renamed: "OSLogType.error")
public var OS_LOG_TYPE_ERROR: OSLogType { fatalError() }
@available(*, unavailable, renamed: "OSLogType.fault")
public var OS_LOG_TYPE_FAULT: OSLogType { fatalError() }

extension OSLog: @unchecked Sendable {
	public static let disabled: OSLog = pear_os_log_disabled()
	public static let `default`: OSLog = pear_os_log_default()

	public convenience init(subsystem: String, category: String) {
		self.init(__subsystem: subsystem, category: category)
	}
}

extension OSLog {
	public struct Category: Sendable {
		public let rawValue: String
		public static let pointsOfInterest = Category(rawValue: "PointsOfInterest")
	}

	public convenience init(subsystem: String, category: OSLog.Category) {
		self.init(__subsystem: subsystem, category: category.rawValue)
	}

	public var signpostsEnabled: Bool { __os_signpost_enabled(self) }
}

extension OSLog.Category {
	public static let dynamicTracing = OSLog.Category(rawValue: "DynamicTracing")
	public static let dynamicStackTracing = OSLog.Category(rawValue: "DynamicStackTracing")
}

// the format string and arguments of a C-style call, handed to the C side
private func logFormat(_ dso: UnsafeRawPointer?, _ ra: UnsafeRawPointer?, _ log: OSLog, _ type: OSLogType,
		_ message: StaticString, _ args: [CVarArg]) {
	message.withUTF8Buffer { utf8 in
		utf8.baseAddress!.withMemoryRebound(to: CChar.self, capacity: utf8.count) { format in
			withVaList(args) { _swift_os_log(dso, ra, log, type, format, $0) }
		}
	}
}

public func os_log(_ type: OSLogType, dso: UnsafeRawPointer = #dsohandle, log: OSLog = .default,
		_ message: StaticString, _ args: CVarArg...) {
	guard log.isEnabled(type: type) else { return }
	logFormat(dso, _swift_os_log_return_address(), log, type, message, args)
}

public func os_log(_ message: StaticString, dso: UnsafeRawPointer? = #dsohandle, log: OSLog = .default,
		type: OSLogType = .default, _ args: CVarArg...) {
	guard log.isEnabled(type: type) else { return }
	logFormat(dso, _swift_os_log_return_address(), log, type, message, args)
}

@_disfavoredOverload
@_transparent
@_optimize(none)
@_semantics("oslog.log_with_level")
public func os_log(_ logLevel: OSLogType = .default, log logObject: OSLog = .default, _ message: OSLogMessage) {
	osLogInternal(message, log: logObject, type: logLevel)
}

@_disfavoredOverload
@_transparent
@_optimize(none)
@_semantics("oslog.requires_constant_arguments")
@_alwaysEmitIntoClient
public func os_log(_ message: OSLogMessage) {
	osLogInternal(message, log: .default, type: .default)
}
