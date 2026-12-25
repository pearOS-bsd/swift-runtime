import Foundation
import os

let log = OSLog(subsystem: "org.pearos.test", category: "t")
os_log("hello %d %{public}s", log: log, type: .error, 5, "world")
print(OSLogType.default.rawValue, OSLogType.info.rawValue, OSLogType.debug.rawValue, OSLogType.error.rawValue, OSLogType.fault.rawValue)
print(OSSignpostType.event.rawValue, OSSignpostType.begin.rawValue, OSSignpostType.end.rawValue)
print(OSLog.Category.pointsOfInterest.rawValue)
print(OSSignpostID.exclusive.rawValue, OSSignpostID.invalid.rawValue, OSSignpostID.null.rawValue, OSSignpostID(42).rawValue)
let logger = Logger(subsystem: "org.pearos.test", category: "t")
logger.error("logger line")
print(Logger.disabled.isEnabled(type: .fault), OSSignposter.disabled.isEnabled)
let lock = OSAllocatedUnfairLock(initialState: 0)
DispatchQueue.concurrentPerform(iterations: 1000) { _ in lock.withLock { $0 += 1 } }
print(lock.withLock { $0 })
let poster = OSSignposter(logger: logger)
let state = poster.beginInterval("work", id: poster.makeSignpostID())
poster.endInterval("work", state)
print("done")
