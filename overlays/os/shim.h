/* SPDX-License-Identifier: BSD-2-Clause */
/* The C side of libswiftos: what Swift cannot say (variadic buffers, return addresses, calls outside the public headers). */
#include <os/log.h>
#include <os/signpost.h>
#include <os/workgroup.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* The names Apple's library exports for the code inlined into Swift programs. */
void _swift_os_log(const void * _Nullable dso, const void * _Nullable ra, os_log_t _Nonnull log, os_log_type_t type,
    const char * _Nonnull format, va_list args);
const void * _Nullable _swift_os_log_return_address(void);
void _swift_os_signpost(void * _Nonnull dso, const void * _Nullable ra, os_log_t _Nonnull log, os_signpost_type_t type,
    const char * _Nonnull name, os_signpost_id_t id);
void _swift_os_signpost_with_format(void * _Nonnull dso, const void * _Nullable ra, os_log_t _Nonnull log,
    os_signpost_type_t type, const char * _Nonnull name, os_signpost_id_t id, const char * _Nullable format, va_list args);

/* The argument buffer of a format string, laid out as __builtin_os_log_format does.  Returns its length. */
size_t pear_os_log_encode(uint8_t * _Nonnull buf, size_t cap, const char * _Nonnull format, va_list args, int err);

static inline os_log_t _Nonnull pear_os_log_default(void) { return OS_LOG_DEFAULT; }
static inline os_log_t _Nonnull pear_os_log_disabled(void) { return OS_LOG_DISABLED; }

#ifdef __OBJC__
#define PEAR_RETAINED __attribute__((ns_returns_retained))
#else
#define PEAR_RETAINED
#endif

/* Work groups: the calls are hidden from Swift by the SDK's headers. */
int pear_wg_copy_port(os_workgroup_t _Nonnull wg, uint32_t * _Nonnull port);
os_workgroup_t _Nullable pear_wg_copy(const char * _Nullable name, os_workgroup_t _Nonnull wg) PEAR_RETAINED;
int pear_wg_join(os_workgroup_t _Nonnull wg, void * _Nonnull token);
void pear_wg_leave(os_workgroup_t _Nonnull wg, void * _Nonnull token);
void pear_wg_cancel(os_workgroup_t _Nonnull wg);
bool pear_wg_testcancel(os_workgroup_t _Nonnull wg);
int pear_wg_max_parallel_threads(os_workgroup_t _Nonnull wg);
int pear_wg_set_working_arena(os_workgroup_t _Nonnull wg, void * _Nullable arena, uint32_t max_workers,
    void (* _Nonnull destructor)(void * _Nullable));
void * _Nullable pear_wg_get_working_arena(os_workgroup_t _Nonnull wg, uint32_t * _Nonnull index);
int pear_wg_interval_start(os_workgroup_t _Nonnull wg, uint64_t start, uint64_t deadline);
int pear_wg_interval_update(os_workgroup_t _Nonnull wg, uint64_t deadline);
int pear_wg_interval_finish(os_workgroup_t _Nonnull wg);

/* Metrics of libsystem_trace.  Objects travel as retained pointers. */
void * _Nullable pear_metric_dimensions_create(uint8_t count);
void pear_metric_dimensions_add(void * _Nonnull dimensions, const char * _Nonnull key, const char * _Nonnull value);
void * _Nullable pear_metric_group_create(const char * _Nonnull subsystem, const char * _Nonnull category,
    void * _Nullable dimensions);
void * _Nullable pear_metric_create(int kind, void * _Nullable group, const char * _Nonnull label, void * _Nullable dimensions,
    uint8_t type, uint8_t level, uint8_t bins, uint32_t interval, uint8_t flags);
void pear_metric_release(void * _Nullable object);
void pear_metric_set_unit(void * _Nonnull metric, uint8_t unit);
void pear_metric_set_scale(void * _Nonnull metric, int8_t scale);
void pear_metric_int64_op(void * _Nonnull metric, uint8_t op, int64_t value, const void * _Nonnull dso);
void pear_metric_uint64_op(void * _Nonnull metric, uint8_t op, uint64_t value, const void * _Nonnull dso);
void pear_metric_double_op(void * _Nonnull metric, uint8_t op, double value, const void * _Nonnull dso);
