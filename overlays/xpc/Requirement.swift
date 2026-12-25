// SPDX-License-Identifier: BSD-2-Clause
// XPCPeerRequirement over the C xpc_peer_requirement_t, and what libswiftXPC adds to audit_token_t.
import Darwin
import XPC
import PearXPCShims

public struct XPCPeerRequirement: @unchecked Sendable {
	internal let requirement: xpc_object_t?

	public static func hasEntitlement(_ entitlement: String) -> XPCPeerRequirement {
		XPCPeerRequirement(requirement: pear_requirement_exists(entitlement))
	}
	private static func matching(_ entitlement: String, _ value: xpc_object_t) -> XPCPeerRequirement {
		XPCPeerRequirement(requirement: pear_requirement_matches(entitlement, value))
	}
	public static func entitlement(_ entitlement: String, matches value: Bool) -> XPCPeerRequirement {
		matching(entitlement, xpc_bool_create(value))
	}
	public static func entitlement(_ entitlement: String, matches value: String) -> XPCPeerRequirement {
		matching(entitlement, xpc_string_create(value))
	}
	public static func entitlement(_ entitlement: String, matches value: Int) -> XPCPeerRequirement {
		matching(entitlement, xpc_int64_create(Int64(value)))
	}
	public static func isFromSameTeam(andMatchesSigningIdentifier identifier: String? = nil) -> XPCPeerRequirement {
		XPCPeerRequirement(requirement: pear_requirement_team(identifier))
	}
	public static func isPlatformCode(andMatchesSigningIdentifier identifier: String? = nil) -> XPCPeerRequirement {
		XPCPeerRequirement(requirement: pear_requirement_platform(identifier))
	}
	public static func fromLWCRData(_ data: UnsafeRawBufferPointer) -> XPCPeerRequirement {
		XPCPeerRequirement(requirement: pear_requirement_lwcr(xpc_data_create(data.baseAddress, data.count)))
	}
	internal init(requirement: xpc_object_t?) { self.requirement = requirement }
	public init(lightweightCodeRequirements dictionary: XPCDictionary) {
		requirement = pear_requirement_lwcr(dictionary.object)
	}

	/// 0 when the connection now has the requirement.
	internal func apply(to connection: xpc_connection_t) -> Int32 {
		guard let requirement else { return EINVAL }
		pear_connection_set_requirement(connection, requirement)
		return 0
	}
	internal func matches(message: xpc_object_t) -> Bool {
		guard let requirement else { return false }
		return pear_requirement_match_message(requirement, message)
	}
}

extension audit_token_t {
	public var auid: UInt32 { val.0 }
	public var euid: UInt32 { val.1 }
	public var egid: UInt32 { val.2 }
	public var ruid: UInt32 { val.3 }
	public var rgid: UInt32 { val.4 }
	public var pid: UInt32 { val.5 }
	public var asid: UInt32 { val.6 }
	public var execcnt: UInt32 { val.7 }
	public var isValid: Bool {
		val.5 != 0 && val.7 != ~0	// a process id and a process version (measured on macOS 26.7.2)
	}
	public func fromSameProcessAs(_ other: audit_token_t) -> Bool { val.5 == other.val.5 && val.7 == other.val.7 }
	public func satisfies(requirement: XPCPeerRequirement) -> Bool {
		guard let r = requirement.requirement else { return false }
		return pear_requirement_match_token(r, self)
	}
}

extension Array where Element == UInt8 {
	public var byteDescription: String {
		"[" + map { String($0, radix: 16) }.joined(separator: " ") + "]"
	}
}
