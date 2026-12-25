// SPDX-License-Identifier: BSD-2-Clause
// The Swift methods of os_workgroup objects.
import Darwin
import os.workgroup
@_implementationOnly import PearOSShims

private func check(_ error: Int32, _ what: String) {
	if error != 0 {
		fatalError("\(what) with error \(error)")
	}
}

extension os_workgroup_t {
	public func copyPort() -> mach_port_t {
		var port: mach_port_t = 0
		check(pear_wg_copy_port(self, &port), "Failed to copy port from WorkGroup")
		return port
	}

	public convenience init?(port: mach_port_t, name: String? = nil) {
		if let name = name {
			self.init(__name: name, port: port)
		} else {
			self.init(__name: nil, port: port)
		}
	}

	public func copy(name: String? = nil) -> os_workgroup_t? {
		if let name = name {
			return name.withCString { pear_wg_copy($0, self) }
		}
		return pear_wg_copy(nil, self)
	}

	/// What join() returns and leave(token:) takes: the os_workgroup_join_token_s of the C interface.
	public struct JoinToken {
		internal var token: (UInt32, UInt32, UInt64, UInt64, UInt64, UInt64) = (0, 0, 0, 0, 0, 0)
	}

	public func join() -> JoinToken {
		var token = JoinToken()
		check(withUnsafeMutableBytes(of: &token) { pear_wg_join(self, $0.baseAddress!) }, "Unable to join workgroup")
		return token
	}

	public func leave(token: JoinToken) {
		var token = token
		withUnsafeMutableBytes(of: &token) { pear_wg_leave(self, $0.baseAddress!) }
	}

	public func cancel() { pear_wg_cancel(self) }

	public var isCancelled: Bool {
		@_effects(readonly) get { pear_wg_testcancel(self) }
	}

	public var maxParallelThreads: Int {
		@_effects(readonly) get { Int(pear_wg_max_parallel_threads(self)) }
	}

	public func setWorkingArena(arena: UnsafeMutableRawPointer?, max_workers: UInt32,
			destruct: @convention(c) (UnsafeMutableRawPointer?) -> Void) {
		check(pear_wg_set_working_arena(self, arena, max_workers, destruct), "Failed to set the working arena")
	}

	public typealias Index = UInt32

	public var workingArena: (UnsafeMutableRawPointer?, Index) {
		@_effects(readonly) get {
			var index: UInt32 = 0
			let arena = pear_wg_get_working_arena(self, &index)
			return (arena, index)
		}
	}

	public func start(at timestamp: UInt64, deadline: UInt64) {
		check(pear_wg_interval_start(self, timestamp, deadline), "Failed to start the repeatable workgroup")
	}

	public func updateDeadline(deadline: UInt64) {
		check(pear_wg_interval_update(self, deadline), "Failed to updateDeadline of the repeatable workgroup")
	}

	public func finish() {
		check(pear_wg_interval_finish(self), "Failed to finish the repeatable workgroup")
	}
}

extension WorkGroupParallel {
	public convenience init?(name: String? = nil) {
		if let name = name {
			self.init(__name: name, attr: nil)
		} else {
			self.init(__name: nil, attr: nil)
		}
	}
}
