/* SPDX-License-Identifier: BSD-2-Clause */
/* C calls that Swift does not import (refined, unavailable or private), and the private calls of libxpc. */
#include <xpc/xpc.h>
#include <bsm/libbsm.h>

#pragma clang assume_nonnull begin

extern bool xpc_dictionary_expects_reply(xpc_object_t message);
extern char *_Nullable xpc_connection_copy_invalidation_reason(xpc_connection_t connection);
extern void xpc_dictionary_handoff_reply(xpc_object_t message, dispatch_queue_t queue, dispatch_block_t block);
extern void xpc_dictionary_get_audit_token(xpc_object_t message, audit_token_t *token);
extern void xpc_connection_get_audit_token(xpc_connection_t connection, audit_token_t *token);
extern void xpc_connection_set_target_user_session_uid(xpc_connection_t connection, uid_t uid);
extern bool _xpc_peer_requirement_match_token(xpc_object_t requirement, xpc_object_t _Nullable *_Nullable error, audit_token_t token);

static inline xpc_object_t _Nullable pear_xpc_copy(xpc_object_t object) { return xpc_copy(object); }

static inline xpc_object_t _Nullable pear_requirement_exists(const char *entitlement) {
	return (xpc_object_t)xpc_peer_requirement_create_entitlement_exists(entitlement, NULL);
}
static inline xpc_object_t _Nullable pear_requirement_matches(const char *entitlement, xpc_object_t value) {
	return (xpc_object_t)xpc_peer_requirement_create_entitlement_matches_value(entitlement, value, NULL);
}
static inline xpc_object_t _Nullable pear_requirement_team(const char *_Nullable identifier) {
	return (xpc_object_t)xpc_peer_requirement_create_team_identity(identifier, NULL);
}
static inline xpc_object_t _Nullable pear_requirement_platform(const char *_Nullable identifier) {
	return (xpc_object_t)xpc_peer_requirement_create_platform_identity(identifier, NULL);
}
static inline xpc_object_t _Nullable pear_requirement_lwcr(xpc_object_t lwcr) {
	return (xpc_object_t)xpc_peer_requirement_create_lwcr(lwcr, NULL);
}
static inline void pear_connection_set_requirement(xpc_connection_t connection, xpc_object_t requirement) {
	xpc_connection_set_peer_requirement(connection, (xpc_peer_requirement_t)requirement);
}
static inline bool pear_requirement_match_message(xpc_object_t requirement, xpc_object_t message) {
	return xpc_peer_requirement_match_received_message((xpc_peer_requirement_t)requirement, message, NULL);
}
static inline bool pear_requirement_match_token(xpc_object_t requirement, audit_token_t token) {
	return _xpc_peer_requirement_match_token(requirement, NULL, token);
}

static inline xpc_object_t pear_uuid_create(const void *bytes) { return xpc_uuid_create((const unsigned char *)bytes); }
static inline const unsigned char *_Nullable pear_uuid_get_bytes(xpc_object_t uuid) { return xpc_uuid_get_bytes(uuid); }

typedef void (^pear_object_handler)(xpc_object_t);
typedef void (^pear_reply_handler)(xpc_object_t _Nullable, xpc_object_t _Nullable);

static inline xpc_object_t _Nullable pear_session_create_xpc_service(const char *name, dispatch_queue_t _Nullable queue,
		uint64_t flags, xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	xpc_session_t s = xpc_session_create_xpc_service(name, queue, (xpc_session_create_flags_t)flags, &e);
	*error = (xpc_object_t)e;
	return (xpc_object_t)s;
}
static inline xpc_object_t _Nullable pear_session_create_mach_service(const char *name, dispatch_queue_t _Nullable queue,
		uint64_t flags, xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	xpc_session_t s = xpc_session_create_mach_service(name, queue, (xpc_session_create_flags_t)flags, &e);
	*error = (xpc_object_t)e;
	return (xpc_object_t)s;
}
static inline void pear_session_set_incoming_message_handler(xpc_object_t session, pear_object_handler handler) {
	xpc_session_set_incoming_message_handler((xpc_session_t)session, handler);
}
static inline void pear_session_set_cancel_handler(xpc_object_t session, pear_object_handler handler) {
	xpc_session_set_cancel_handler((xpc_session_t)session, ^(xpc_rich_error_t e) { handler((xpc_object_t)e); });
}
static inline void pear_session_set_target_queue(xpc_object_t session, dispatch_queue_t _Nullable queue) {
	xpc_session_set_target_queue((xpc_session_t)session, queue);
}
static inline bool pear_session_activate(xpc_object_t session, xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	bool ok = xpc_session_activate((xpc_session_t)session, &e);
	*error = (xpc_object_t)e;
	return ok;
}
static inline void pear_session_cancel(xpc_object_t session) { xpc_session_cancel((xpc_session_t)session); }
static inline char *_Nullable pear_session_copy_description(xpc_object_t session) {
	return xpc_session_copy_description((xpc_session_t)session);
}
static inline xpc_object_t _Nullable pear_session_send_message(xpc_object_t session, xpc_object_t message) {
	return (xpc_object_t)xpc_session_send_message((xpc_session_t)session, message);
}
static inline xpc_object_t _Nullable pear_session_send_message_with_reply_sync(xpc_object_t session, xpc_object_t message,
		xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	xpc_object_t reply = xpc_session_send_message_with_reply_sync((xpc_session_t)session, message, &e);
	*error = (xpc_object_t)e;
	return reply;
}
static inline void pear_session_send_message_with_reply_async(xpc_object_t session, xpc_object_t message, pear_reply_handler handler) {
	xpc_session_send_message_with_reply_async((xpc_session_t)session, message,
		^(xpc_object_t _Nullable reply, xpc_rich_error_t _Nullable e) { handler(reply, (xpc_object_t)e); });
}

static inline xpc_listener_t _Nullable pear_listener_create(const char *service, dispatch_queue_t _Nullable queue,
		uint64_t flags, pear_object_handler handler, xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	xpc_listener_t l = xpc_listener_create(service, queue, (xpc_listener_create_flags_t)flags,
		^(xpc_session_t peer) { handler((xpc_object_t)peer); }, &e);
	*error = (xpc_object_t)e;
	return l;
}
static inline bool pear_listener_activate(xpc_listener_t listener, xpc_object_t _Nullable *_Nonnull error) {
	xpc_rich_error_t e = NULL;
	bool ok = xpc_listener_activate(listener, &e);
	*error = (xpc_object_t)e;
	return ok;
}
static inline void pear_listener_cancel(xpc_listener_t listener) { xpc_listener_cancel(listener); }
static inline char *_Nullable pear_listener_copy_description(xpc_listener_t listener) {
	return xpc_listener_copy_description(listener);
}
static inline void pear_listener_reject_peer(xpc_object_t peer, const char *reason) {
	xpc_listener_reject_peer((xpc_session_t)peer, reason);
}

#pragma clang assume_nonnull end
