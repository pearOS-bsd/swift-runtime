// SPDX-License-Identifier: BSD-2-Clause
// OSAllocatedUnfairLock: an os_unfair_lock and the state it guards in one heap buffer.  Almost all of it is inlined into the
// program that uses it.
import Darwin

public struct OSAllocatedUnfairLockFlags: OptionSet {
	public let rawValue: UInt32
	public init(rawValue: UInt32) { self.rawValue = rawValue }
	public static let adaptiveSpin = OSAllocatedUnfairLockFlags(rawValue: 2)

	@usableFromInline internal var _translatedValue: __os_unfair_lock_flags_t {
		__os_unfair_lock_flags_t(rawValue: rawValue == 2 ? 0x40000 : 0)
	}
}

@frozen public struct OSAllocatedUnfairLock<State>: @unchecked Sendable {
	@_alwaysEmitIntoClient internal let __lock: ManagedBuffer<State, os_unfair_lock>

	@_alwaysEmitIntoClient public init(uncheckedState initialState: State) {
		__lock = .create(minimumCapacity: 1) { buffer in
			buffer.withUnsafeMutablePointerToElements { $0.initialize(to: os_unfair_lock()) }
			return initialState
		}
	}

	@_alwaysEmitIntoClient internal func withLockUncheckedInternal<R>(body: (inout State) throws -> R) rethrows -> R {
		return try __lock.withUnsafeMutablePointers { state, lock in
			os_unfair_lock_lock(lock)
			defer { os_unfair_lock_unlock(lock) }
			return try body(&state.pointee)
		}
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient internal func withLockUncheckedInternal<R>(flags: OSAllocatedUnfairLockFlags,
			body: (inout State) throws -> R) rethrows -> R {
		return try __lock.withUnsafeMutablePointers { state, lock in
			if !flags.isEmpty {
				os_unfair_lock_lock_with_flags(lock, flags._translatedValue)
			} else {
				os_unfair_lock_lock(lock)
			}
			defer { os_unfair_lock_unlock(lock) }
			return try body(&state.pointee)
		}
	}

	@_alwaysEmitIntoClient public func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R {
		return try withLockUncheckedInternal(body: body)
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient public func withLockUnchecked<R>(flags: OSAllocatedUnfairLockFlags,
			_ body: (inout State) throws -> R) rethrows -> R {
		return try withLockUncheckedInternal(flags: flags, body: body)
	}

	@_alwaysEmitIntoClient public func withLock<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R {
		return try withLockUncheckedInternal(body: body)
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient public func withLock<R: Sendable>(flags: OSAllocatedUnfairLockFlags,
			_ body: @Sendable (inout State) throws -> R) rethrows -> R {
		return try withLockUncheckedInternal(flags: flags, body: body)
	}

	@_alwaysEmitIntoClient internal func withLockIfAvailableUncheckedInternal<R>(
			_ body: (inout State) throws -> R) rethrows -> R? {
		return try __lock.withUnsafeMutablePointers { state, lock in
			guard os_unfair_lock_trylock(lock) else { return nil }
			defer { os_unfair_lock_unlock(lock) }
			return try body(&state.pointee)
		}
	}

	@_alwaysEmitIntoClient public func withLockIfAvailableUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R? {
		return try withLockIfAvailableUncheckedInternal(body)
	}

	@_alwaysEmitIntoClient public func withLockIfAvailable<R: Sendable>(
			_ body: @Sendable (inout State) throws -> R) rethrows -> R? {
		return try withLockIfAvailableUncheckedInternal(body)
	}

	@frozen public enum Ownership: Sendable {
		case owner
		case notOwner
	}

	@_alwaysEmitIntoClient internal func _preconditionTest(_ condition: Ownership) -> Bool {
		__lock.withUnsafeMutablePointerToElements { lock in
			switch condition {
			case .owner: os_unfair_lock_assert_owner(lock)
			case .notOwner: os_unfair_lock_assert_not_owner(lock)
			}
		}
		return true
	}

	@_transparent @_alwaysEmitIntoClient public func precondition(_ condition: Ownership) {
		Swift.precondition(_preconditionTest(condition), "lockPrecondition failure")
	}
}

extension OSAllocatedUnfairLock where State == Void {
	@_alwaysEmitIntoClient public init() { self.init(uncheckedState: ()) }

	@_alwaysEmitIntoClient public func withLockUnchecked<R>(_ body: () throws -> R) rethrows -> R {
		return try withLockUnchecked { _ in try body() }
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient public func withLockUnchecked<R>(flags: OSAllocatedUnfairLockFlags,
			_ body: () throws -> R) rethrows -> R {
		return try withLockUnchecked(flags: flags) { _ in try body() }
	}

	@_alwaysEmitIntoClient public func withLock<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R {
		return try withLock { _ in try body() }
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient public func withLock<R: Sendable>(flags: OSAllocatedUnfairLockFlags,
			_ body: @Sendable () throws -> R) rethrows -> R {
		return try withLock(flags: flags) { _ in try body() }
	}

	@_alwaysEmitIntoClient public func withLockIfAvailableUnchecked<R>(_ body: () throws -> R) rethrows -> R? {
		return try withLockIfAvailableUnchecked { _ in try body() }
	}

	@_alwaysEmitIntoClient public func withLockIfAvailable<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R? {
		return try withLockIfAvailable { _ in try body() }
	}

	@_alwaysEmitIntoClient @_unavailableFromAsync(message: "Use withLock for scoped locking")
	public func lock() {
		__lock.withUnsafeMutablePointerToElements { os_unfair_lock_lock($0) }
	}

	@available(macOS 15.0, *)
	@_alwaysEmitIntoClient @_unavailableFromAsync(message: "Use withLock for scoped locking")
	public func lock(flags: OSAllocatedUnfairLockFlags) {
		__lock.withUnsafeMutablePointerToElements { lock in
			if !flags.isEmpty {
				os_unfair_lock_lock_with_flags(lock, flags._translatedValue)
			} else {
				os_unfair_lock_lock(lock)
			}
		}
	}

	@_alwaysEmitIntoClient @_unavailableFromAsync(message: "Use withLock for scoped locking")
	public func unlock() {
		__lock.withUnsafeMutablePointerToElements { os_unfair_lock_unlock($0) }
	}

	@_alwaysEmitIntoClient @_unavailableFromAsync(message: "Use withLockIfAvailable for scoped locking")
	public func lockIfAvailable() -> Bool {
		return __lock.withUnsafeMutablePointerToElements { os_unfair_lock_trylock($0) }
	}
}

extension OSAllocatedUnfairLock where State: Sendable {
	@_alwaysEmitIntoClient public init(initialState: State) { self.init(uncheckedState: initialState) }
}
