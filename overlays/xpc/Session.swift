// SPDX-License-Identifier: BSD-2-Clause
// XPCReceivedMessage and XPCSession of libswiftXPC, over the C connection API.
import Darwin
import XPC
import PearXPCShims
import Dispatch

// Set by handoffReply while a handler runs: the handler's own answer is not the reply.
private final class Handoff {
	var detached = false
}

public struct XPCReceivedMessage {
	internal let message: xpc_object_t
	private let handoff = Handoff()

	internal init(message: xpc_object_t) { self.message = message }
	public init(dictionary: XPCDictionary) { message = dictionary.object }

	public var expectsReply: Bool { xpc_dictionary_expects_reply(message) }
	public var isSync: Bool { xpc_dictionary_get_bool(message, "_CodableIsSync") }
	public var auditToken: audit_token_t { XPCDictionary(message).auditToken }
	public func senderSatisfies(_ requirement: XPCPeerRequirement) -> Bool { requirement.matches(message: message) }

	public func decode<T: Decodable>(as type: T.Type = T.self) throws -> T { try decodeBody(T.self, from: message, userInfo: [:]) }
	public func decode<T: Decodable>(as type: T.Type, userInfo: [CodingUserInfoKey: Any]) throws -> T {
		try decodeBody(T.self, from: message, userInfo: userInfo)
	}

	public func reply<Message: Encodable>(_ object: Message) { reply(object, userInfo: [:]) }
	public func reply<Message: Encodable>(_ object: Message, userInfo: [CodingUserInfoKey: Any]) {
		guard let reply = XPCDictionary(message).createReply() else { return }
		do {
			try encodeBody(object, into: reply.object, userInfo: userInfo)
			reply.sendReply()
		} catch {
			fatalError("XPCReceivedMessage.reply: \(error)")
		}
	}

	/// Runs `continuation` on `queue`, which replies; the handler returns what this returns.
	@preconcurrency
	public func handoffReply(to queue: DispatchQueue, _ continuation: @escaping @Sendable () -> Void) -> (any Encodable)? {
		handoff.detached = true
		xpc_dictionary_handoff_reply(message, queue, continuation)
		return nil
	}
	public func detachHandoff() { handoff.detached = true }
	internal var detached: Bool { handoff.detached }
}

internal enum MessageHandler {
	case none
	case received((XPCReceivedMessage) -> (any Encodable)?)
	case dictionary((XPCDictionary) -> XPCDictionary?)

	static func decodable<Message: Decodable>(_ handler: @escaping (Message) -> (any Encodable)?) -> MessageHandler {
		.received { received in
			guard let message = try? received.decode(as: Message.self) else { return nil }
			return handler(message)
		}
	}

	func handle(_ event: xpc_object_t) {
		switch self {
		case .none:
			break
		case .received(let handler):
			let received = XPCReceivedMessage(message: event)
			if let answer = handler(received), !received.detached { received.reply(answer) }
		case .dictionary(let handler):
			if let answer = handler(XPCDictionary(event)), let reply = XPCDictionary(event).createReply() {
				answer.copy(into: reply)
				reply.sendReply()
			}
		}
	}
}

private func connect(service: String, queue: DispatchQueue?) -> xpc_connection_t { xpc_connection_create(service, queue) }
private func connect(mach: String, queue: DispatchQueue?, options: XPCSession.InitializationOptions) -> xpc_connection_t {
	xpc_connection_create_mach_service(mach, queue, options.contains(.privileged) ? UInt64(XPC_CONNECTION_MACH_SERVICE_PRIVILEGED) : 0)
}
private func connect(endpoint: XPCEndpoint) -> xpc_connection_t { xpc_connection_create_from_endpoint(endpoint._endpoint) }

public class XPCSession: @unchecked Sendable {
	public struct InitializationOptions: OptionSet, Sendable {
		public let rawValue: UInt64
		public init(rawValue: UInt64) { self.rawValue = rawValue }
		public static let none = InitializationOptions([])
		public static let inactive = InitializationOptions(rawValue: 1)
		public static let privileged = InitializationOptions(rawValue: 2)
	}

	internal let connection: xpc_connection_t
	internal var handler = MessageHandler.none
	internal var cancellationHandler: ((XPCRichError) -> Void)?
	private var active = false
	fileprivate var cancelled = false
	// Why the session ended: the first cause wins and the cancellation handler hears it once.  Messages as libxpc's sessions.
	private var cause: XPCRichError?
	private var reported = false
	private var told = false	// a send has thrown the cause
	private let lock = DispatchQueue(label: "XPCSession")

	@discardableResult
	fileprivate func end(_ event: xpc_object_t) -> XPCRichError {
		let error: XPCRichError = lock.sync {
			if let cause { return cause }
			let new: XPCRichError
			if xpc_equal(event, pear_XPC_ERROR_CONNECTION_INVALID()) {
				let why = xpc_connection_copy_invalidation_reason(connection)
				new = XPCRichError(reason: "Underlying connection was invalidated. Reason: \(why.map { String(cString: $0) } ?? "Unknown")")
				free(why)
			} else if xpc_equal(event, pear_XPC_ERROR_CONNECTION_INTERRUPTED()) {
				new = XPCRichError(reason: "Underlying connection interrupted")
			} else {
				new = XPCRichError(event)
			}
			cause = new
			cancelled = true
			return new
		}
		xpc_connection_cancel(connection)
		return error
	}

	internal init(connection: xpc_connection_t, targetQueue: DispatchQueue?) {
		self.connection = connection
		if let targetQueue { xpc_connection_set_target_queue(connection, targetQueue) }
	}

	private convenience init(_ connection: xpc_connection_t, _ targetQueue: DispatchQueue?, _ options: InitializationOptions,
			_ handler: MessageHandler, _ cancellationHandler: ((XPCRichError) -> Void)?, _ requirement: XPCPeerRequirement? = nil) throws {
		self.init(connection: connection, targetQueue: targetQueue)
		self.handler = handler
		self.cancellationHandler = cancellationHandler
		if let requirement, requirement.apply(to: connection) != 0 {
			xpc_connection_activate(connection)
			xpc_connection_cancel(connection)
			throw XPCRichError(reason: "invalid peer requirement")
		}
		if !options.contains(.inactive) { try activate() }
	}

	// The connection keeps the session until it is cancelled, as a live XPCSession does.
	internal func start() {
		active = true
		xpc_connection_set_event_handler(connection) { event in
			if xpc_get_type(event) == pear_XPC_TYPE_ERROR() {
				let error = self.end(event)
				if !self.reported {
					self.reported = true
					self.cancellationHandler?(error)
				}
			} else {
				self.handler.handle(event)
			}
		}
		xpc_connection_activate(connection)
	}

	@preconcurrency
	public convenience init(fromConnection connection: xpc_connection_t, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connection, targetQueue, options, .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(fromConnection connection: xpc_connection_t, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connection, targetQueue, options, incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(fromConnection connection: xpc_connection_t, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connection, targetQueue, options, incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(fromConnection connection: xpc_connection_t, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connection, targetQueue, options, incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler)
	}

	// Services inside the application bundle.
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options, .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(xpcService: String, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options, .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(xpcService: String, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, requirement: XPCPeerRequirement,
			incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(service: xpcService, queue: targetQueue), nil, options,
			incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler, requirement)
	}

	// Mach services of launchd jobs.
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options, .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(machService: String, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options, .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement, incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler, requirement)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(machService: String, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, requirement: XPCPeerRequirement,
			incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(mach: machService, queue: targetQueue, options: options), nil, options,
			incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler, requirement)
	}

	// Anonymous listeners.
	@preconcurrency
	public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(endpoint: endpoint), targetQueue, options, .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCDictionary) -> XPCDictionary?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(endpoint: endpoint), targetQueue, options,
			incomingMessageHandler.map { .dictionary($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingMessageHandler: (@Sendable (XPCReceivedMessage) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(endpoint: endpoint), targetQueue, options,
			incomingMessageHandler.map { .received($0) } ?? .none, cancellationHandler)
	}
	@preconcurrency
	public convenience init<Message: Decodable>(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil,
			options: InitializationOptions = .none, incomingMessageHandler: (@Sendable (Message) -> (any Encodable)?)? = nil,
			cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) throws {
		try self.init(connect(endpoint: endpoint), targetQueue, options,
			incomingMessageHandler.map { .decodable($0) } ?? .none, cancellationHandler)
	}

	@preconcurrency
	public func setIncomingMessageHandler(_ incomingMessageHandler: @escaping @Sendable (XPCDictionary) -> XPCDictionary?) {
		handler = .dictionary(incomingMessageHandler)
	}
	@preconcurrency
	public func setIncomingMessageHandler(_ incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?) {
		handler = .received(incomingMessageHandler)
	}
	@preconcurrency
	public func setIncomingMessageHandler<Message: Decodable>(_ incomingMessageHandler: @escaping @Sendable (Message) -> (any Encodable)?) {
		handler = .decodable(incomingMessageHandler)
	}
	@preconcurrency
	public func setCancellationHandler(_ cancellationHandler: @escaping @Sendable (XPCRichError) -> Void) {
		self.cancellationHandler = cancellationHandler
	}
	public func setTargetQueue(_ targetQueue: DispatchQueue) { xpc_connection_set_target_queue(connection, targetQueue) }
	public func activate() throws { start() }

	public func cancel(reason: String) {
		lock.sync {
			if cause == nil { cause = XPCRichError(reason: "Session manually canceled") }
			told = true
			cancelled = true
		}
		xpc_connection_cancel(connection)
	}

	fileprivate func check() throws {
		guard cancelled else { return }
		// The first send after the connection failed by itself says why, later ones that the session is canceled.
		let why: XPCRichError? = lock.sync {
			if told { return nil }
			told = true
			return cause
		}
		throw why ?? XPCRichError(reason: "Attempting to send message using a canceled session")
	}
	fileprivate func body<Message: Encodable>(_ message: Message, sync: Bool = false,
			userInfo: [CodingUserInfoKey: Any] = [:]) throws -> xpc_object_t {
		let m = xpc_dictionary_create(nil, nil, 0)
		try encodeBody(message, into: m, isSync: sync, userInfo: userInfo)
		return m
	}
	private func roundTrip(_ message: xpc_object_t) throws -> xpc_object_t {
		let reply = xpc_connection_send_message_with_reply_sync(connection, message)
		if xpc_get_type(reply) == pear_XPC_TYPE_ERROR() {
			let error = end(reply)
			lock.sync { told = true }
			throw error
		}
		return reply
	}
	fileprivate func exchange(_ message: xpc_object_t, _ reply: @escaping (Result<xpc_object_t, XPCRichError>) -> Void) {
		xpc_connection_send_message_with_reply(connection, message, nil) { answer in
			reply(xpc_get_type(answer) == pear_XPC_TYPE_ERROR() ? .failure(self.end(answer)) : .success(answer))
		}
	}

	public func send(message: XPCDictionary) throws {
		try check()
		xpc_connection_send_message(connection, message.object)
	}
	public func sendSync(message: XPCDictionary) throws -> XPCDictionary {
		try check()
		return XPCDictionary(try roundTrip(message.object))
	}
	public func send<Message: Encodable>(_ message: Message) throws {
		try check()
		xpc_connection_send_message(connection, try body(message))
	}
	public func sendSync<Message: Encodable, Reply: Decodable>(_ message: Message) throws -> Reply {
		try (sendSync(message) as XPCReceivedMessage).decode(as: Reply.self)
	}
	public func sendSync<Message: Encodable>(_ message: Message) throws -> XPCReceivedMessage {
		try check()
		return XPCReceivedMessage(message: try roundTrip(try body(message, sync: true)))
	}

	@preconcurrency
	public func send(message: XPCDictionary, replyHandler: @escaping @Sendable (Result<XPCDictionary, XPCRichError>) -> Void) {
		do { try check() } catch { return replyHandler(.failure(error as! XPCRichError)) }
		exchange(message.object) { replyHandler($0.map { XPCDictionary($0) }) }
	}
	@preconcurrency
	public func send<Message: Encodable>(_ message: Message,
			replyHandler: @escaping @Sendable (Result<XPCReceivedMessage, XPCRichError>) -> Void) throws {
		try send(message, userInfo: [:], replyHandler: replyHandler)
	}
	@preconcurrency
	public func send<Message: Encodable, Reply: Decodable>(_ message: Message,
			replyHandler: @escaping @Sendable (Result<Reply, any Error>) -> Void) throws {
		try check()
		exchange(try body(message)) { result in
			switch result {
			case .failure(let error): replyHandler(.failure(error))
			case .success(let answer): replyHandler(Result { try XPCReceivedMessage(message: answer).decode(as: Reply.self) })
			}
		}
	}
}

extension XPCSession {
	public func setPeerRequirement(_ requirement: XPCPeerRequirement) { _ = requirement.apply(to: connection) }
	public func setTargetUserSession(userIdentifier: uid_t) { xpc_connection_set_target_user_session_uid(connection, userIdentifier) }

	/// The connection underneath; the session is not to be used afterwards.
	public func extractConnection() -> xpc_connection_t { connection }

	public var auditToken: audit_token_t {
		var token = audit_token_t()
		xpc_connection_get_audit_token(connection, &token)
		return token
	}

	public func send<Message: Encodable>(_ message: Message, userInfo: [CodingUserInfoKey: Any],
			replyHandler: @escaping @Sendable (Result<XPCReceivedMessage, XPCRichError>) -> Void) throws {
		try check()
		exchange(try body(message, userInfo: userInfo)) { replyHandler($0.map { XPCReceivedMessage(message: $0) }) }
	}
}

extension XPCSession: CustomDebugStringConvertible {
	public var debugDescription: String {
		let name = xpc_connection_get_name(connection).map { String(cString: $0) } ?? "(anonymous)"
		return "Session<\(name)>(\(cancelled ? "Cancelled" : active ? "Active" : "Inactive"))"
	}
}

// Apple's library exports this default value; a module built here does not on its own.
@_silgen_name("$s3XPC18XPCReceivedMessageV6decode2as8userInfoxxm_SDys010CodingUserG3KeyVypGtKSeRzlFfA_")
public func _pearDefaultDecodedType<T: Decodable>() -> T.Type { T.self }
