// SPDX-License-Identifier: BSD-2-Clause
// The names libswiftXPC keeps from macOS 13: the session and listener functions of C with Swift signatures, and the
// object helpers that the C headers do not import.
import Darwin
import XPC
import PearXPCShims
import Dispatch

public struct xpc_session_create_flags_t: OptionSet, @unchecked Sendable {
	public let rawValue: UInt64
	public init(rawValue: UInt64) { self.rawValue = rawValue }
	public static var none: xpc_session_create_flags_t { xpc_session_create_flags_t(rawValue: 0) }
	public static var inactive: xpc_session_create_flags_t { xpc_session_create_flags_t(rawValue: 1) }
	public static var privileged: xpc_session_create_flags_t { xpc_session_create_flags_t(rawValue: 2) }
}

public typealias xpc_session_t = OS_xpc_object

// The C flags, which Swift code cannot name: the type only appears in the signature of xpc_listener_create.
public struct xpc_listener_create_flags_t {}

public func xpc_session_create_xpc_service(_ name: UnsafePointer<CChar>, _ target_queue: dispatch_queue_t?,
		_ flags: xpc_session_create_flags_t, _ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> xpc_session_t? {
	var error: xpc_object_t?
	let s = pear_session_create_xpc_service(name, target_queue, flags.rawValue, &error)
	error_out?.pointee = error
	return s
}
public func xpc_session_create_mach_service(_ mach_service: UnsafePointer<CChar>, _ target_queue: dispatch_queue_t?,
		_ flags: xpc_session_create_flags_t, _ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> xpc_session_t? {
	var error: xpc_object_t?
	let s = pear_session_create_mach_service(mach_service, target_queue, flags.rawValue, &error)
	error_out?.pointee = error
	return s
}
public func xpc_session_set_incoming_message_handler(_ session: xpc_session_t, _ handler: @escaping (xpc_object_t) -> Void) {
	pear_session_set_incoming_message_handler(session, handler)
}
public func xpc_session_set_cancel_handler(_ session: xpc_session_t, _ cancel_handler: @escaping (xpc_rich_error_t) -> Void) {
	pear_session_set_cancel_handler(session, cancel_handler)
}
public func xpc_session_set_target_queue(_ session: xpc_session_t, _ target_queue: dispatch_queue_t?) {
	pear_session_set_target_queue(session, target_queue)
}
public func xpc_session_activate(_ session: xpc_session_t,
		_ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> Bool {
	var error: xpc_object_t?
	let ok = pear_session_activate(session, &error)
	error_out?.pointee = error
	return ok
}
public func xpc_session_cancel(_ session: xpc_session_t) { pear_session_cancel(session) }
public func xpc_session_copy_description(_ session: xpc_session_t) -> UnsafeMutablePointer<CChar>? {
	pear_session_copy_description(session)
}
public func xpc_session_send_message(_ session: xpc_session_t, _ message: xpc_object_t) -> xpc_rich_error_t? {
	pear_session_send_message(session, message)
}
public func xpc_session_send_message_with_reply_sync(_ session: xpc_session_t, _ message: xpc_object_t,
		_ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> xpc_object_t? {
	var error: xpc_object_t?
	let reply = pear_session_send_message_with_reply_sync(session, message, &error)
	error_out?.pointee = error
	return reply
}
public func xpc_session_send_message_with_reply_async(_ session: xpc_session_t, _ message: xpc_object_t,
		_ reply_handler: @escaping (xpc_object_t?, xpc_rich_error_t?) -> Void) {
	pear_session_send_message_with_reply_async(session, message, reply_handler)
}

public func xpc_listener_create(_ service: UnsafePointer<CChar>, _ target_queue: dispatch_queue_t?,
		_ flags: xpc_listener_create_flags_t, _ incoming_session_handler: @escaping (xpc_session_t) -> Void,
		_ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> xpc_listener_t? {
	var error: xpc_object_t?
	let l = pear_listener_create(service, target_queue, 0, incoming_session_handler, &error)
	error_out?.pointee = error
	return l
}
public func xpc_listener_activate(_ listener: xpc_listener_t,
		_ error_out: AutoreleasingUnsafeMutablePointer<xpc_rich_error_t?>?) -> Bool {
	var error: xpc_object_t?
	let ok = pear_listener_activate(listener, &error)
	error_out?.pointee = error
	return ok
}
public func xpc_listener_cancel(_ listener: xpc_listener_t) { pear_listener_cancel(listener) }
public func xpc_listener_copy_description(_ listener: xpc_listener_t) -> UnsafeMutablePointer<CChar>? {
	pear_listener_copy_description(listener)
}
public func xpc_listener_reject_peer(_ peer: xpc_session_t, _ reason: UnsafePointer<CChar>) {
	pear_listener_reject_peer(peer, reason)
}

public func xpc_retain(_ object: xpc_object_t) -> xpc_object_t {
	_ = Unmanaged.passRetained(object as AnyObject)
	return object
}
public func xpc_release(_ object: xpc_object_t) { Unmanaged.passUnretained(object as AnyObject).release() }

public func xpc_uuid_create_with_uuid(_ uuid: uuid_t) -> xpc_object_t {
	withUnsafeBytes(of: uuid) { pear_uuid_create($0.baseAddress!) }
}
public func xpc_uuid_get_uuid(_ xuuid: xpc_object_t) -> uuid_t? {
	guard let p = pear_uuid_get_bytes(xuuid) else { return nil }
	return UnsafeRawPointer(p).loadUnaligned(as: uuid_t.self)
}
