/* SPDX-License-Identifier: BSD-2-Clause */
/* The private calls of libdispatch that Apple's Dispatch overlay makes (private/queue_private.h, swift_concurrency_private.h). */
#pragma once
#include <dispatch/dispatch.h>
#include <stdbool.h>

__BEGIN_DECLS
DISPATCH_REFINED_FOR_SWIFT void dispatch_async_swift_job(dispatch_queue_t _Nonnull queue, void * _Nonnull swift_job, dispatch_qos_class_t qos);
bool dispatch_verify_current_queue_4swiftonly(dispatch_queue_t _Nonnull expected_queue);
__END_DECLS
