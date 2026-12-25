/* SPDX-License-Identifier: BSD-2-Clause */
/* The C macros of <xpc/xpc.h> that libswiftXPC exports as values. */
#include <xpc/xpc.h>

static inline xpc_object_t _Nonnull pear_XPC_BOOL_TRUE(void) { return (xpc_object_t)XPC_BOOL_TRUE; }
static inline xpc_object_t _Nonnull pear_XPC_BOOL_FALSE(void) { return (xpc_object_t)XPC_BOOL_FALSE; }
static inline xpc_object_t _Nonnull pear_XPC_ERROR_CONNECTION_INTERRUPTED(void) { return (xpc_object_t)XPC_ERROR_CONNECTION_INTERRUPTED; }
static inline xpc_object_t _Nonnull pear_XPC_ERROR_CONNECTION_INVALID(void) { return (xpc_object_t)XPC_ERROR_CONNECTION_INVALID; }
static inline xpc_object_t _Nonnull pear_XPC_ERROR_PEER_CODE_SIGNING_REQUIREMENT(void) { return (xpc_object_t)XPC_ERROR_PEER_CODE_SIGNING_REQUIREMENT; }
static inline xpc_object_t _Nonnull pear_XPC_ERROR_TERMINATION_IMMINENT(void) { return (xpc_object_t)XPC_ERROR_TERMINATION_IMMINENT; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_ACTIVITY(void) { return XPC_TYPE_ACTIVITY; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_ARRAY(void) { return XPC_TYPE_ARRAY; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_BOOL(void) { return XPC_TYPE_BOOL; }
extern const struct _xpc_type_s _xpc_type_bundle;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_BUNDLE(void) { return &_xpc_type_bundle; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_CONNECTION(void) { return XPC_TYPE_CONNECTION; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_DATA(void) { return XPC_TYPE_DATA; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_DATE(void) { return XPC_TYPE_DATE; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_DICTIONARY(void) { return XPC_TYPE_DICTIONARY; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_DOUBLE(void) { return XPC_TYPE_DOUBLE; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_ENDPOINT(void) { return XPC_TYPE_ENDPOINT; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_ERROR(void) { return XPC_TYPE_ERROR; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_FD(void) { return XPC_TYPE_FD; }
extern const struct _xpc_type_s _xpc_type_file_transfer;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_FILE_TRANSFER(void) { return &_xpc_type_file_transfer; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_INT64(void) { return XPC_TYPE_INT64; }
extern const struct _xpc_type_s _xpc_type_mach_recv;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_MACH_RECV(void) { return &_xpc_type_mach_recv; }
extern const struct _xpc_type_s _xpc_type_mach_send;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_MACH_SEND(void) { return &_xpc_type_mach_send; }
extern const struct _xpc_type_s _xpc_type_mach_send_once;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_MACH_SEND_ONCE(void) { return &_xpc_type_mach_send_once; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_NULL(void) { return XPC_TYPE_NULL; }
extern const struct _xpc_type_s _xpc_type_pipe;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_PIPE(void) { return &_xpc_type_pipe; }
extern const struct _xpc_type_s _xpc_type_pointer;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_POINTER(void) { return &_xpc_type_pointer; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_RICH_ERROR(void) { return XPC_TYPE_RICH_ERROR; }
extern const struct _xpc_type_s _xpc_type_serializer;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_SERIALIZER(void) { return &_xpc_type_serializer; }
extern const struct _xpc_type_s _xpc_type_service;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_SERVICE(void) { return &_xpc_type_service; }
extern const struct _xpc_type_s _xpc_type_service_instance;
static inline xpc_type_t _Nonnull pear_XPC_TYPE_SERVICE_INSTANCE(void) { return &_xpc_type_service_instance; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_SHMEM(void) { return XPC_TYPE_SHMEM; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_STRING(void) { return XPC_TYPE_STRING; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_UINT64(void) { return XPC_TYPE_UINT64; }
static inline xpc_type_t _Nonnull pear_XPC_TYPE_UUID(void) { return XPC_TYPE_UUID; }
static inline long pear_XPC_ARRAY_APPEND(void) { return (long)-1; }
static inline const char * _Nonnull pear_XPC_ERROR_KEY_DESCRIPTION(void) { return XPC_ERROR_KEY_DESCRIPTION; }
static inline const char * _Nonnull pear_XPC_EVENT_KEY_NAME(void) { return XPC_EVENT_KEY_NAME; }

/* exported by libxpc, declared in no public header */
extern bool xpc_dictionary_expects_reply(xpc_object_t message);
