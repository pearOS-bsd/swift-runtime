/* SPDX-License-Identifier: BSD-2-Clause */
#include <os/log.h>
#include <os/signpost.h>
#include <stdarg.h>

/* exported by libsystem_trace, not in the public headers */
extern void os_log_with_args(os_log_t _Nonnull oslog, os_log_type_t type, const char * _Nonnull format, va_list args,
    void * _Nonnull ret_addr);

static inline os_log_t _Nonnull pear_os_log_default(void) { return OS_LOG_DEFAULT; }
static inline os_log_t _Nonnull pear_os_log_disabled(void) { return OS_LOG_DISABLED; }
static inline const char * _Nonnull pear_os_log_points_of_interest(void) { return "PointsOfInterest"; }
void pear_os_log(const void * _Nullable dso, os_log_t _Nonnull log, os_log_type_t type, const char * _Nonnull format, va_list args);
