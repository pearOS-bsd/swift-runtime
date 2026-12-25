// SPDX-License-Identifier: BSD-2-Clause
// libswift_DarwinFoundation2: the C streams and the time conversions.
@_exported import _DarwinFoundation2
import _DarwinFoundation2._stdio
import _DarwinFoundation2._time
import _DarwinFoundation2.sys_time.timeval

public var stdin: UnsafeMutablePointer<FILE> {
	get { __stdinp }
	set { __stdinp = newValue }
}
public var stdout: UnsafeMutablePointer<FILE> {
	get { __stdoutp }
	set { __stdoutp = newValue }
}
public var stderr: UnsafeMutablePointer<FILE> {
	get { __stderrp }
	set { __stderrp = newValue }
}

public func dprintf(_ fd: Int, _ format: UnsafePointer<Int8>, _ args: CVarArg...) -> Int32 {
	withVaList(args) { vdprintf(Int32(fd), format, $0) }
}

public func snprintf(ptr: UnsafeMutablePointer<Int8>, _ len: Int, _ format: UnsafePointer<Int8>, _ args: CVarArg...) -> Int32 {
	withVaList(args) { vsnprintf(ptr, len, format, $0) }
}

@available(macOS 13.0, *)
extension timespec {
	public init(_ duration: Duration) {
		let (seconds, attoseconds) = duration.components
		self.init(tv_sec: Int(seconds), tv_nsec: Int(attoseconds / 1_000_000_000))
	}
}

@available(macOS 13.0, *)
extension timeval {
	public init(_ duration: Duration) {
		let (seconds, attoseconds) = duration.components
		self.init(tv_sec: Int(seconds), tv_usec: Int32(attoseconds / 1_000_000_000_000))
	}
}

@available(macOS 13.0, *)
extension Duration {
	public init(_ tv: timeval) {
		self = .seconds(tv.tv_sec) + .microseconds(Int64(tv.tv_usec))
	}

	public init(_ ts: timespec) {
		self = .seconds(ts.tv_sec) + .nanoseconds(ts.tv_nsec)
	}
}
