// SPDX-License-Identifier: BSD-2-Clause
// What interpolated messages and signposts hand to the system: the format string and the argument buffer.  Pointers in the
// buffer differ from run to run, so eight byte pointer values are printed as "ptr".
import Foundation
import os

// the buffer's items: kind and privacy, size, value
func items(_ buffer: UnsafeBufferPointer<UInt8>) -> String {
	var out = "\(buffer[0]) \(buffer[1]):"
	var i = 2
	while i + 1 < buffer.count {
		let descriptor = buffer[i], size = Int(buffer[i + 1])
		let kind = descriptor >> 4
		i += 2
		let value = buffer[i ..< min(i + size, buffer.count)]
		if kind == 2 || kind == 3 || kind == 4 {
			out += " [\(descriptor) \(size) \(value.allSatisfy { $0 == 0 } ? "nil" : "ptr")]"
		} else {
			out += " [\(descriptor) \(size) \(value.map { String($0) }.joined(separator: ","))]"
		}
		i += size
	}
	return out
}

func show(_ format: String, _ buffer: UnsafeBufferPointer<UInt8>) {
	print("\(format) | \(items(buffer))")
}

struct Point: CustomStringConvertible { var description: String { "point" } }
struct Failure: Error {}

setvbuf(stdout, nil, _IONBF, 0)
let number = 42, width = 8, text = "text", truth = true, big = UInt64(1) << 40
let bytes: [UInt8] = [1, 2, 3, 4]

_checkFormatStringAndBuffer("plain 100%", with: show)
_checkFormatStringAndBuffer("int \(number) \(Int8(-1)) \(UInt16(7)) \(Int32(9)) \(Int64(-2)) \(big)", with: show)
_checkFormatStringAndBuffer("priv \(number, privacy: .public) \(number, privacy: .private) \(number, privacy: .sensitive)", with: show)
_checkFormatStringAndBuffer("mask \(number, privacy: .private(mask: .hash)) \(text, privacy: .sensitive(mask: .hash)) \(number, privacy: .auto(mask: .none))", with: show)
_checkFormatStringAndBuffer("fmt \(UInt(number), format: .hex) \(UInt32(number), format: .hex(includePrefix: true, uppercase: true))", with: show)
_checkFormatStringAndBuffer("fmt \(UInt8(number), format: .octal(minDigits: 4)) \(number, format: .decimal(explicitPositiveSign: true, minDigits: width))", with: show)
_checkFormatStringAndBuffer("align \(number, align: .right(columns: width)) \(text, align: .left(columns: 12), privacy: .public)", with: show)
_checkFormatStringAndBuffer("str \(text) \(Point()) \(Int.self) \(text, privacy: .private)", with: show)
_checkFormatStringAndBuffer("float \(1.5) \(Float(2.5)) \(Double.pi, format: .fixed(precision: 3)) \(1e9, format: .exponential) \(0.5, format: .hybrid(precision: 2), align: .right(columns: 9))", with: show)
_checkFormatStringAndBuffer("float \(2.0, format: .hex(explicitPositiveSign: true, uppercase: true), privacy: .private)", with: show)
_checkFormatStringAndBuffer("bool \(truth) \(truth, format: .answer, privacy: .public) \(false, format: .truth)", with: show)
_checkFormatStringAndBuffer("ext \(Int32(2), format: .darwinErrno) \(Int32(420), format: .darwinMode) \(Int32(1), format: .ipv4Address, privacy: .private)", with: show)
_checkFormatStringAndBuffer("ext \(Int32(1), format: .darwinSignal) \(Int32(1), format: .machErrno) \(Int32(1), format: .secondsSince1970) \(Int32(1), format: .bitrate)", with: show)
_checkFormatStringAndBuffer("ext \(Int32(1), format: .bitrateIEC) \(Int32(1), format: .byteCount) \(Int32(1), format: .byteCountIEC) \(Int32(1), format: .truth) \(Int32(1), format: .answer)", with: show)
_checkFormatStringAndBuffer("ext \(number, format: .bitrate) \(number, format: .byteCountIEC, privacy: .public) \(number, format: .secondsSince1970)", with: show)
let object: NSObject = "o" as NSString
_checkFormatStringAndBuffer("obj \(object) \(object as NSObject?, privacy: .public) \(nil as NSObject?)", with: show)
_checkFormatStringAndBuffer("err \(Failure()) \(nil as (any Error)?, privacy: .public)", with: show)
bytes.withUnsafeBytes { raw in
	_checkFormatStringAndBuffer("raw \(raw) \(raw, format: .uuid, privacy: .public) \(raw.baseAddress!, bytes: 2, format: .sockaddr)", with: show)
	_checkFormatStringAndBuffer("raw \(raw, format: .ipv6Address) \(raw, format: .timeval, privacy: .private) \(raw, format: .timespec)", with: show)
}
_checkFormatStringAndBuffer("mail \(text, privacy: .private(mask: .hash))", with: show)

let poster = OSSignposter(subsystem: "org.pearos.test", category: "m")
let state = OSSignpostIntervalState.beginState(id: poster.makeSignpostID())
_checkSignpostFormatStringAndBuffer("signpost \(number) \(text, privacy: .public)", state: nil, with: show)
_checkAnimationSignpostFormatStringAndBuffer("animation \(number)", state: nil, with: show)
_checkSignpostBufferNoMessage(state: state, with: show)
let coded = try JSONEncoder().encode(OSSignpostIntervalState.beginState(id: OSSignpostID(7)))
let decoded = try JSONDecoder().decode(OSSignpostIntervalState.self, from: coded)
print("state", decoded._hasValue(id: OSSignpostID(7), isOpen: true), coded.count)

// the whole path, to the system's log: nothing to compare but that it runs
let logger = Logger(subsystem: "org.pearos.test", category: "m")
logger.log("log \(number) \(text) \(object)")
logger.log(level: .debug, "level \(1.0)")
logger.trace("trace"); logger.debug("debug"); logger.info("info \(number)"); logger.notice("notice")
logger.warning("warning"); logger.error("error \(text, privacy: .public)"); logger.critical("critical"); logger.fault("fault")
os_log(.info, log: .default, "os_log \(number)")
os_log("os_log \(number)")
let signpostLog = OSLog(subsystem: "org.pearos.test", category: .pointsOfInterest)
os_signpost(.event, log: signpostLog, name: "event")
os_signpost(.event, log: signpostLog, name: "event", "value %d %{public}s", 3, "x")
os_signpost(.animationBegin, log: signpostLog, name: "animation")
os_signpost(.animationBegin, log: signpostLog, name: "animation", signpostID: OSSignpostID(log: signpostLog), "n %d", 1)
poster.emitEvent("emit")
poster.emitEvent("emit", "n \(number)")
let interval = poster.beginInterval("interval", "from \(number)")
poster.endInterval("interval", interval, "to \(text)")
let animated = poster.beginAnimationInterval("animated", id: poster.makeSignpostID(from: object))
poster.endInterval("animated", animated)
poster.endInterval("animated2", poster.beginAnimationInterval("animated2", "n \(number)"))
print(poster.withIntervalSignpost("around") { 1 }, poster.withIntervalSignpost("around", "n \(number)") { 2 })
print(OSSignpostID(1) < OSSignpostID(2), OSSignpostID(3) == OSSignpostID(3))

// locks and work groups
let lock = OSAllocatedUnfairLock()
lock.lock(); lock.precondition(.owner); lock.unlock(); lock.precondition(.notOwner)
print(lock.lockIfAvailable(), lock.lockIfAvailable()); lock.unlock()
let guarded = OSAllocatedUnfairLock(initialState: [Int]())
guarded.withLock { $0.append(1) }
if #available(macOS 15, *) {
	guarded.withLock(flags: .adaptiveSpin) { $0.append(2) }
}
print(guarded.withLock { $0 }, guarded.withLockIfAvailable { $0.count } ?? -1)

if let group = WorkGroupParallel(name: "test") {
	print("group", group.isCancelled, group.maxParallelThreads > 0)
	let token = group.join()
	group.leave(token: token)
	print("copy", group.copy(name: "copy") != nil)
	group.cancel()
	print("cancelled", group.isCancelled)
}
print("done")
