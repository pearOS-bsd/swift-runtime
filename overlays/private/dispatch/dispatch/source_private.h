/* SPDX-License-Identifier: BSD-2-Clause */
/* What Apple's Dispatch overlay uses of libdispatch's private source API (libdispatch private/source_private.h). */
#pragma once
#include <dispatch/dispatch.h>

__BEGIN_DECLS
#define DISPATCH_SOURCE_TYPE_EXCLAVES_NOTIFICATION (&_dispatch_source_type_exclaves_notification)
DISPATCH_SOURCE_TYPE_DECL_SWIFT(exclaves_notification, DispatchSourceExclavesNotification);
__END_DECLS
