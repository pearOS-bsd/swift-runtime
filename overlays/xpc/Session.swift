// SPDX-License-Identifier: BSD-2-Clause
// XPCSession, XPCListener, XPCReceivedMessage and XPCPeerRequirement of libswiftXPC, over the C connection API.
import Darwin
import XPC
import PearXPCShims
import Dispatch
import Foundation

public struct XPCReceivedMessage {
	internal let message: xpc_object_t
	internal let connection: xpc_connection_t?

	public var expectsReply: Bool { xpc_dictionary_expects_reply(message) }

	public func decode<T: Decodable>(as type: T.Type = T.self) throws -> T { try _pearXPCDecode(T.self, from: message) }

	public func reply<Message: Encodable>(_ object: Message) {
		guard let connection, let reply = xpc_dictionary_create_reply(message) else { return }
		do {
			try _pearXPCEncode(object, into: reply)
			xpc_connection_send_message(connection, reply)
		} catch {
			fatalError("XPCReceivedMessage.reply: \(error)")
		}
	}
}

public class XPCSession {
	public struct InitializationOptions: OptionSet, Sendable {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }
		public static let none = InitializationOptions([])
		public static let inactive = InitializationOptions(rawValue: 1)
		public static let privileged = InitializationOptions(rawValue: 2)
	}

	internal let connection: xpc_connection_t
	internal var messageHandler: ((XPCReceivedMessage) -> (any Encodable)?)?
	internal var dictionaryHandler: ((XPCDictionary) -> XPCDictionary?)?
	internal var cancellationHandler: ((XPCRichError) -> Void)?
	private var cancelled = false

	internal init(connection: xpc_connection_t, targetQueue: DispatchQueue?) {
		self.connection = connection
		if let targetQueue { xpc_connection_set_target_queue(connection, targetQueue) }
	}

	// The connection keeps the session until it is cancelled, as a live XPCSession does.
	internal func start() {
		xpc_connection_set_event_handler(connection) { event in self.receive(event) }
		xpc_connection_activate(connection)
	}

	private func receive(_ event: xpc_object_t) {
		if xpc_get_type(event) == pear_XPC_TYPE_ERROR() {
			cancellationHandler?(XPCRichError(event))
			return
		}
		if let messageHandler {
			let received = XPCReceivedMessage(message: event, connection: connection)
			if let answer = messageHandler(received) { received.reply(answer) }
		} else if let dictionaryHandler, let answer = dictionaryHandler(XPCDictionary(event)),
				let reply = xpc_dictionary_create_reply(event) {
			answer.copy(into: XPCDictionary(reply))
			xpc_connection_send_message(connection, reply)
		}
	}

	@preconcurrency
	public convenience init(fromConnection connection: xpc_connection_t, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: connection, targetQueue: targetQueue)
		messageHandler = incomingMessageHandler
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create(xpcService, targetQueue), targetQueue: nil)
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create(xpcService, targetQueue), targetQueue: nil)
		dictionaryHandler = incomingMessageHandler
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create(xpcService, targetQueue), targetQueue: nil)
		messageHandler = incomingMessageHandler
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create_mach_service(machService, targetQueue, options.contains(.privileged) ? UInt64(XPC_CONNECTION_MACH_SERVICE_PRIVILEGED) : 0), targetQueue: nil)
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create_mach_service(machService, targetQueue, options.contains(.privileged) ? UInt64(XPC_CONNECTION_MACH_SERVICE_PRIVILEGED) : 0), targetQueue: nil)
		dictionaryHandler = incomingMessageHandler
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		self.init(connection: xpc_connection_create_mach_service(machService, targetQueue, options.contains(.privileged) ? UInt64(XPC_CONNECTION_MACH_SERVICE_PRIVILEGED) : 0), targetQueue: nil)
		messageHandler = incomingMessageHandler
		self.cancellationHandler = cancellationHandler
		if !options.contains(.inactive) { try activate() }
	}

	@preconcurrency
	public func setIncomingMessageHandler(_ incomingMessageHandler: @escaping @Sendable (XPCDictionary) -> XPCDictionary?) {
		dictionaryHandler = incomingMessageHandler
	}
	@preconcurrency
	public func setIncomingMessageHandler(_ incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?) {
		messageHandler = incomingMessageHandler
	}
	@preconcurrency
	public func setCancellationHandler(_ cancellationHandler: @escaping @Sendable (XPCRichError) -> Void) {
		self.cancellationHandler = cancellationHandler
	}
	public func setTargetQueue(_ targetQueue: DispatchQueue) { xpc_connection_set_target_queue(connection, targetQueue) }

	public func send(message: XPCDictionary) throws {
		if cancelled { throw XPCRichError(reason: "session cancelled") }
		message.withUnsafeUnderlyingDictionary { xpc_connection_send_message(connection, $0) }
	}
	public func sendSync(message: XPCDictionary) throws -> XPCDictionary {
		if cancelled { throw XPCRichError(reason: "session cancelled") }
		let reply = message.withUnsafeUnderlyingDictionary { xpc_connection_send_message_with_reply_sync(connection, $0) }
		if xpc_get_type(reply) == pear_XPC_TYPE_ERROR() { throw XPCRichError(reply) }
		return XPCDictionary(reply)
	}
	public func sendSync<Message: Encodable, Reply: Decodable>(_ message: Message) throws -> Reply {
		try (sendSync(message) as XPCReceivedMessage).decode(as: Reply.self)
	}

	public func activate() throws { start() }

	public func cancel(reason: String) {
		guard !cancelled else { return }
		cancelled = true
		xpc_connection_cancel(connection)
	}

	public func send<Message: Encodable>(_ message: Message) throws {
		if cancelled { throw XPCRichError(reason: "session cancelled") }
		let m = xpc_dictionary_create(nil, nil, 0)
		try _pearXPCEncode(message, into: m)
		xpc_connection_send_message(connection, m)
	}

	public func sendSync<Message: Encodable>(_ message: Message) throws -> XPCReceivedMessage {
		if cancelled { throw XPCRichError(reason: "session cancelled") }
		let m = xpc_dictionary_create(nil, nil, 0)
		try _pearXPCEncode(message, into: m, isSync: true)
		let reply = xpc_connection_send_message_with_reply_sync(connection, m)
		if xpc_get_type(reply) == pear_XPC_TYPE_ERROR() { throw XPCRichError(reply) }
		return XPCReceivedMessage(message: reply, connection: nil)
	}
}

public struct XPCPeerRequirement: Sendable {
	internal enum Kind: Sendable {
		case exists(String)
		case matches(String, Bool)
	}
	internal let kind: Kind

	public static func hasEntitlement(_ entitlement: String) -> XPCPeerRequirement { XPCPeerRequirement(kind: .exists(entitlement)) }
	public static func entitlement(_ entitlement: String, matches value: Bool) -> XPCPeerRequirement {
		XPCPeerRequirement(kind: .matches(entitlement, value))
	}

	internal func apply(to connection: xpc_connection_t) -> Int32 {
		switch kind {
		case .exists(let name): return xpc_connection_set_peer_entitlement_exists_requirement(connection, name)
		case .matches(let name, let value):
			return xpc_connection_set_peer_entitlement_matches_value_requirement(connection, name, xpc_bool_create(value))
		}
	}
}

public class XPCListener {
	public struct InitializationOptions: OptionSet, Sendable {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }
		public static let none = InitializationOptions([])
		public static let inactive = InitializationOptions(rawValue: 1)
	}

	public class IncomingSessionRequest {
		public struct Decision {
			internal let accepted: Bool
		}
		internal let session: XPCSession
		internal init(session: XPCSession) { self.session = session }

		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCDictionary) -> XPCDictionary?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> Decision {
			session.dictionaryHandler = incomingMessageHandler
			session.cancellationHandler = cancellationHandler
			return Decision(accepted: true)
		}
		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> Decision {
			session.messageHandler = incomingMessageHandler
			session.cancellationHandler = cancellationHandler
			return Decision(accepted: true)
		}
		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> (Decision, XPCSession) {
			(accept(incomingMessageHandler: incomingMessageHandler, cancellationHandler: cancellationHandler) as Decision, session)
		}
		public func reject(reason: String) -> Decision { Decision(accepted: false) }
	}

	internal let connection: xpc_connection_t

	internal init(connection: xpc_connection_t, targetQueue: DispatchQueue?, options: InitializationOptions,
			handler: @escaping (IncomingSessionRequest) -> IncomingSessionRequest.Decision) throws {
		self.connection = connection
		xpc_connection_set_event_handler(connection) { event in
			guard xpc_get_type(event) == pear_XPC_TYPE_CONNECTION() else { return }
			let peer = event as! xpc_connection_t
			let session = XPCSession(connection: peer, targetQueue: targetQueue)
			if handler(IncomingSessionRequest(session: session)).accepted {
				session.start()
			} else {
				xpc_connection_set_event_handler(peer) { _ in }
				xpc_connection_activate(peer)
				xpc_connection_cancel(peer)
			}
		}
		if !options.contains(.inactive) { try activate() }
	}

	/// `service` is a name in the MachServices of a launchd job.
	@preconcurrency
	public convenience init(service: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) throws {
		try self.init(connection: xpc_connection_create_mach_service(service, targetQueue, UInt64(XPC_CONNECTION_MACH_SERVICE_LISTENER)),
			targetQueue: targetQueue, options: options, handler: incomingSessionHandler)
	}

	@preconcurrency
	public convenience init(service: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement,
			incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) throws {
		let c = xpc_connection_create_mach_service(service, targetQueue, UInt64(XPC_CONNECTION_MACH_SERVICE_LISTENER))
		guard requirement.apply(to: c) == 0 else { throw XPCRichError(reason: "invalid peer requirement") }
		try self.init(connection: c, targetQueue: targetQueue, options: options, handler: incomingSessionHandler)
	}

	public func activate() throws { xpc_connection_activate(connection) }
	public func cancel() { xpc_connection_cancel(connection) }
}
