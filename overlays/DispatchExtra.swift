// SPDX-License-Identifier: BSD-2-Clause
// DispatchQueue methods of the macOS 26 overlay that Swift 5.3 lacks.  "Unsafe" means the block is not checked for Sendable;
// the work is the same.

extension DispatchQueue {
	public func asyncUnsafe(group: DispatchGroup? = nil, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
			execute work: @escaping @convention(block) () -> Void) {
		self.async(group: group, qos: qos, flags: flags, execute: work)
	}
	public func asyncAfterUnsafe(deadline: DispatchTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
			execute work: @escaping @convention(block) () -> Void) {
		self.asyncAfter(deadline: deadline, qos: qos, flags: flags, execute: work)
	}
	public func asyncAfterUnsafe(wallDeadline: DispatchWallTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
			execute work: @escaping @convention(block) () -> Void) {
		self.asyncAfter(wallDeadline: wallDeadline, qos: qos, flags: flags, execute: work)
	}
}
