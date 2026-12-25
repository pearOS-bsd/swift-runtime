// SPDX-License-Identifier: BSD-2-Clause
// XPCListener (Mach services and anonymous) and XPCPeerHandler of libswiftXPC.
import Darwin
import XPC
import PearXPCShims
import Dispatch

@preconcurrency
public protocol XPCPeerHandler: Sendable {
	associatedtype Input
	associatedtype Output
	func handleIncomingRequest(_ request: Input) -> Output?
	func handleCancellation(error: XPCRichError)
}

extension XPCPeerHandler {
	public func handleCancellation(error: XPCRichError) {}
}

public class XPCListener: @unchecked Sendable {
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

		private func take(_ handler: MessageHandler, _ cancellationHandler: ((XPCRichError) -> Void)?) -> Decision {
			session.handler = handler
			session.cancellationHandler = cancellationHandler
			return Decision(accepted: true)
		}

		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCDictionary) -> XPCDictionary?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> Decision {
			take(.dictionary(incomingMessageHandler), cancellationHandler)
		}
		@preconcurrency
		public func accept<Message: Decodable>(incomingMessageHandler: @escaping @Sendable (Message) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> Decision {
			take(.decodable(incomingMessageHandler), cancellationHandler)
		}
		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> Decision {
			take(.received(incomingMessageHandler), cancellationHandler)
		}
		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCDictionary) -> XPCDictionary?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> (Decision, XPCSession) {
			(take(.dictionary(incomingMessageHandler), cancellationHandler), session)
		}
		@preconcurrency
		public func accept<Message: Decodable>(incomingMessageHandler: @escaping @Sendable (Message) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> (Decision, XPCSession) {
			(take(.decodable(incomingMessageHandler), cancellationHandler), session)
		}
		@preconcurrency
		public func accept(incomingMessageHandler: @escaping @Sendable (XPCReceivedMessage) -> (any Encodable)?,
				cancellationHandler: (@Sendable (XPCRichError) -> Void)? = nil) -> (Decision, XPCSession) {
			(take(.received(incomingMessageHandler), cancellationHandler), session)
		}

		public func accept<Handler: XPCPeerHandler>(_ inactiveSessionHandler: (XPCSession) -> Handler) -> Decision
				where Handler.Input == XPCDictionary, Handler.Output == XPCDictionary {
			let peer = inactiveSessionHandler(session)
			return take(.dictionary { peer.handleIncomingRequest($0) }) { peer.handleCancellation(error: $0) }
		}
		public func accept<Handler: XPCPeerHandler>(_ inactiveSessionHandler: (XPCSession) -> Handler) -> Decision
				where Handler.Input: Decodable, Handler.Output == any Encodable {
			let peer = inactiveSessionHandler(session)
			return take(.decodable { (message: Handler.Input) in peer.handleIncomingRequest(message) }) { peer.handleCancellation(error: $0) }
		}
		public func accept<Handler: XPCPeerHandler>(_ inactiveSessionHandler: (XPCSession) -> Handler) -> Decision
				where Handler.Input == XPCReceivedMessage, Handler.Output == any Encodable {
			let peer = inactiveSessionHandler(session)
			return take(.received { peer.handleIncomingRequest($0) }) { peer.handleCancellation(error: $0) }
		}

		/// The caller sets up the session itself.
		public func _accept(_ setUp: (XPCSession) -> Void) -> Decision {
			setUp(session)
			return Decision(accepted: true)
		}
		public func reject(reason: String) -> Decision { Decision(accepted: false) }

	}

	internal let connection: xpc_connection_t
	internal let queue: DispatchQueue?
	private var handler: (IncomingSessionRequest) -> IncomingSessionRequest.Decision
	private var active = false
	private var cancelled = false

	private func listen() {
		xpc_connection_set_event_handler(connection) { [weak self] event in
			guard let self, xpc_get_type(event) == pear_XPC_TYPE_CONNECTION() else { return }
			let peer = event as! xpc_connection_t
			let session = XPCSession(connection: peer, targetQueue: self.queue)
			if self.handler(IncomingSessionRequest(session: session)).accepted {
				session.start()
			} else {
				xpc_connection_set_event_handler(peer) { _ in }
				xpc_connection_activate(peer)
				xpc_connection_cancel(peer)
			}
		}
	}

	/// `service` is a name in the MachServices of a launchd job.
	@preconcurrency
	public init(service: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) throws {
		connection = xpc_connection_create_mach_service(service, targetQueue, UInt64(XPC_CONNECTION_MACH_SERVICE_LISTENER))
		queue = targetQueue
		handler = incomingSessionHandler
		listen()
		if !options.contains(.inactive) { try activate() }
	}

	/// An anonymous listener, reached through its `endpoint`.
	@preconcurrency
	public init(targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) {
		connection = xpc_connection_create(nil, targetQueue)
		queue = targetQueue
		handler = incomingSessionHandler
		listen()
		if !options.contains(.inactive) {
			active = true
			xpc_connection_activate(connection)
		}
	}

	@preconcurrency
	public convenience init(service: String, targetQueue: DispatchQueue? = nil, options: InitializationOptions = .none,
			requirement: XPCPeerRequirement,
			incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) throws {
		try self.init(service: service, targetQueue: targetQueue, options: .inactive, incomingSessionHandler: incomingSessionHandler)
		guard requirement.apply(to: connection) == 0 else { throw XPCRichError(reason: "invalid peer requirement") }
		if !options.contains(.inactive) { try activate() }
	}

	public func setIncomingSessionHandler(_ incomingSessionHandler: @escaping @Sendable (IncomingSessionRequest) -> IncomingSessionRequest.Decision) {
		handler = incomingSessionHandler
	}
	public func activate() throws {
		active = true
		xpc_connection_activate(connection)
	}
	public func cancel() {
		cancelled = true
		xpc_connection_cancel(connection)
	}
	deinit {
		if !active { xpc_connection_activate(connection) }
		if !cancelled { xpc_connection_cancel(connection) }
	}
}

extension XPCListener.IncomingSessionRequest {
	public func withUnsafeAuditToken<T>(_ body: (audit_token_t) throws -> T) rethrows -> T { try body(session.auditToken) }
	public func satisfies(requirement: XPCPeerRequirement) -> Bool { session.auditToken.satisfies(requirement: requirement) }
}

extension XPCListener {
	public var targetQueue: DispatchQueue? { queue }
	public func setPeerRequirement(_ requirement: XPCPeerRequirement) { _ = requirement.apply(to: connection) }
	public var endpoint: XPCEndpoint { XPCEndpoint(xpc_endpoint_create(connection)) }
}

extension XPCListener: CustomDebugStringConvertible {
	public var debugDescription: String {
		let name = xpc_connection_get_name(connection).map { String(cString: $0) } ?? "(anonymous)"
		return "Listener<\(name)>(\(cancelled ? "Cancelled" : active ? "Active" : "Inactive"))"
	}
}
