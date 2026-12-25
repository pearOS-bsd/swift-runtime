// SPDX-License-Identifier: BSD-2-Clause
// audit_token_t of the macOS 26 overlay: Codable as the eight words in order, Equatable and Hashable over them.

public let INVALID_AUDIT_TOKEN_VALUE: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32) =
	(~0, ~0, ~0, ~0, ~0, ~0, ~0, ~0)
public let KERNEL_AUDIT_TOKEN_VALUE: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32) =
	(0, 0, 0, 0, 0, 0, 0, 0)

private func words(_ t: audit_token_t) -> [UInt32] {
	let v = t.val
	return [v.0, v.1, v.2, v.3, v.4, v.5, v.6, v.7]
}

extension audit_token_t: Codable, Equatable, Hashable {
	public func encode(to encoder: any Encoder) throws {
		var c = encoder.unkeyedContainer()
		for w in words(self) { try c.encode(w) }
	}
	public init(from decoder: any Decoder) throws {
		var c = try decoder.unkeyedContainer()
		self.init()
		val = try (c.decode(UInt32.self), c.decode(UInt32.self), c.decode(UInt32.self), c.decode(UInt32.self),
			c.decode(UInt32.self), c.decode(UInt32.self), c.decode(UInt32.self), c.decode(UInt32.self))
	}
	public static func == (lhs: audit_token_t, rhs: audit_token_t) -> Bool { words(lhs) == words(rhs) }
	public func hash(into hasher: inout Hasher) {
		for w in words(self) { hasher.combine(w) }
	}
}

extension extern_proc {
	@_transparent public var p_starttime: timeval {
		@_transparent get { return self.p_un.__p_starttime }
		@_transparent set { self.p_un.__p_starttime = newValue }
	}
}
