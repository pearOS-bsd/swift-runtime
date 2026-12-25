// SPDX-License-Identifier: BSD-2-Clause
// libswiftXPC, written for pearOS: the C constants as Swift values.
@_exported import XPC
import PearXPCShims

public var XPC_BOOL_TRUE: xpc_object_t { pear_XPC_BOOL_TRUE() }
public var XPC_BOOL_FALSE: xpc_object_t { pear_XPC_BOOL_FALSE() }
public var XPC_ERROR_CONNECTION_INTERRUPTED: xpc_object_t { pear_XPC_ERROR_CONNECTION_INTERRUPTED() }
public var XPC_ERROR_CONNECTION_INVALID: xpc_object_t { pear_XPC_ERROR_CONNECTION_INVALID() }
public var XPC_ERROR_PEER_CODE_SIGNING_REQUIREMENT: xpc_object_t { pear_XPC_ERROR_PEER_CODE_SIGNING_REQUIREMENT() }
public var XPC_ERROR_TERMINATION_IMMINENT: xpc_object_t { pear_XPC_ERROR_TERMINATION_IMMINENT() }
public var XPC_TYPE_ACTIVITY: xpc_type_t { pear_XPC_TYPE_ACTIVITY() }
public var XPC_TYPE_ARRAY: xpc_type_t { pear_XPC_TYPE_ARRAY() }
public var XPC_TYPE_BOOL: xpc_type_t { pear_XPC_TYPE_BOOL() }
public var XPC_TYPE_BUNDLE: xpc_type_t { pear_XPC_TYPE_BUNDLE() }
public var XPC_TYPE_CONNECTION: xpc_type_t { pear_XPC_TYPE_CONNECTION() }
public var XPC_TYPE_DATA: xpc_type_t { pear_XPC_TYPE_DATA() }
public var XPC_TYPE_DATE: xpc_type_t { pear_XPC_TYPE_DATE() }
public var XPC_TYPE_DICTIONARY: xpc_type_t { pear_XPC_TYPE_DICTIONARY() }
public var XPC_TYPE_DOUBLE: xpc_type_t { pear_XPC_TYPE_DOUBLE() }
public var XPC_TYPE_ENDPOINT: xpc_type_t { pear_XPC_TYPE_ENDPOINT() }
public var XPC_TYPE_ERROR: xpc_type_t { pear_XPC_TYPE_ERROR() }
public var XPC_TYPE_FD: xpc_type_t { pear_XPC_TYPE_FD() }
public var XPC_TYPE_FILE_TRANSFER: xpc_type_t { pear_XPC_TYPE_FILE_TRANSFER() }
public var XPC_TYPE_INT64: xpc_type_t { pear_XPC_TYPE_INT64() }
public var XPC_TYPE_MACH_RECV: xpc_type_t { pear_XPC_TYPE_MACH_RECV() }
public var XPC_TYPE_MACH_SEND: xpc_type_t { pear_XPC_TYPE_MACH_SEND() }
public var XPC_TYPE_MACH_SEND_ONCE: xpc_type_t { pear_XPC_TYPE_MACH_SEND_ONCE() }
public var XPC_TYPE_NULL: xpc_type_t { pear_XPC_TYPE_NULL() }
public var XPC_TYPE_PIPE: xpc_type_t { pear_XPC_TYPE_PIPE() }
public var XPC_TYPE_POINTER: xpc_type_t { pear_XPC_TYPE_POINTER() }
public var XPC_TYPE_RICH_ERROR: xpc_type_t { pear_XPC_TYPE_RICH_ERROR() }
public var XPC_TYPE_SERIALIZER: xpc_type_t { pear_XPC_TYPE_SERIALIZER() }
public var XPC_TYPE_SERVICE: xpc_type_t { pear_XPC_TYPE_SERVICE() }
public var XPC_TYPE_SERVICE_INSTANCE: xpc_type_t { pear_XPC_TYPE_SERVICE_INSTANCE() }
public var XPC_TYPE_SHMEM: xpc_type_t { pear_XPC_TYPE_SHMEM() }
public var XPC_TYPE_STRING: xpc_type_t { pear_XPC_TYPE_STRING() }
public var XPC_TYPE_UINT64: xpc_type_t { pear_XPC_TYPE_UINT64() }
public var XPC_TYPE_UUID: xpc_type_t { pear_XPC_TYPE_UUID() }
public var XPC_ARRAY_APPEND: Int { pear_XPC_ARRAY_APPEND() }
public var XPC_ERROR_KEY_DESCRIPTION: UnsafePointer<CChar> { pear_XPC_ERROR_KEY_DESCRIPTION() }
public var XPC_EVENT_KEY_NAME: UnsafePointer<CChar> { pear_XPC_EVENT_KEY_NAME() }
