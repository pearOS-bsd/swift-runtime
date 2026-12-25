/* SPDX-License-Identifier: BSD-2-Clause */
/* The C side of libswiftos. */
#include <errno.h>
#include <objc/message.h>
#include <objc/runtime.h>
#include <os/object.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>
#include "shim.h"

#define EXPORT __attribute__((visibility("default")))
#define HIDDEN __attribute__((visibility("hidden")))

/* exported by libsystem_trace, not in the public headers */
extern uint8_t *_os_log_pack_fill(void *pack, size_t size, int saved_errno, const void *dso, const char *format);
extern void os_log_pack_send(void *pack, os_log_t log, os_log_type_t type);
extern size_t _os_log_pack_size(size_t buffer_size);
extern uint8_t *_os_signpost_pack_fill(void *pack, size_t size, int saved_errno, const void *dso, const char *format,
    const char *name, os_signpost_id_t id);
extern void _os_signpost_pack_send(void *pack, os_log_t log, os_signpost_type_t type);

/* the return address of the function that called this one */
EXPORT __attribute__((noinline)) const void *
_swift_os_log_return_address(void)
{
	return __builtin_return_address(1);
}

/*
 * The argument buffer of os_log: a summary byte (1: something private, 2: something that is not a plain number), the number of
 * items, then for each item a byte of kind and privacy, a byte of size and the value.  The arguments are a Swift program's:
 * what %s takes is the NSString a Swift String becomes as a CVarArg.  Mask annotations are not recorded.
 */
enum { SCALAR = 0, COUNT = 1, STRING = 2, DATA = 3, OBJECT = 4 };
enum { PRIVATE = 1, PUBLIC = 2, SENSITIVE = 5 };

struct out { uint8_t *buf; size_t cap, len; uint8_t summary, count; };

static void
put(struct out *o, int kind, int flags, const void *value, size_t size)
{
	if (o->count == 48 || o->len + 2 + size > o->cap)
		return;
	o->buf[o->len++] = (uint8_t)(kind << 4 | flags);
	o->buf[o->len++] = (uint8_t)size;
	memcpy(o->buf + o->len, value, size);
	o->len += size;
	o->count++;
	if (flags & PRIVATE)
		o->summary |= 1;
	if (kind != SCALAR && kind != COUNT)
		o->summary |= 2;
}

/* the word "name" among the comma separated words of {...} */
static int
has(const char *s, const char *end, const char *name)
{
	size_t n = strlen(name);
	while (s < end) {
		while (s < end && (*s == ' ' || *s == ','))
			s++;
		const char *e = s;
		while (e < end && *e != ',')
			e++;
		const char *t = e;
		while (t > s && t[-1] == ' ')
			t--;
		if ((size_t)(t - s) == n && memcmp(s, name, n) == 0)
			return 1;
		s = e;
	}
	return 0;
}

static const char *
utf8(id string)
{
	return string == nil ? NULL : ((const char *(*)(id, SEL))objc_msgSend)(string, sel_registerName("UTF8String"));
}

HIDDEN size_t
pear_os_log_encode(uint8_t *buf, size_t cap, const char *format, va_list args, int err)
{
	struct out o = { .buf = buf, .cap = cap, .len = 2 };
	va_list ap;
	va_copy(ap, args);
	for (const char *p = format; (p = strchr(p, '%')) != NULL;) {
		p++;
		if (*p == '%') {
			p++;
			continue;
		}
		int flags = 0;
		if (*p == '{') {
			const char *end = strchr(p, '}');
			if (end == NULL)
				break;
			if (has(p + 1, end, "sensitive"))
				flags = SENSITIVE;
			else if (has(p + 1, end, "private"))
				flags = PRIVATE;
			else if (has(p + 1, end, "public"))
				flags = PUBLIC;
			p = end + 1;
		}
		while (*p != '\0' && strchr("-+ #'", *p) != NULL)
			p++;
		int width = 0, precision = 0, has_width = 0, dynamic = 0, fixed = 0;
		if (*p == '*') {
			has_width = 1;
			p++;
		}
		while (*p >= '0' && *p <= '9')
			p++;
		if (*p == '.') {
			p++;
			if (*p == '*') {
				dynamic = 1;
				p++;
			} else {
				fixed = 1;
				while (*p >= '0' && *p <= '9')
					precision = precision < 1024 ? precision * 10 + (*p++ - '0') : (p++, precision);
			}
		}
		int longs = 0, longdouble = 0;
		for (; *p != '\0' && strchr("hlqzjtL", *p) != NULL; p++) {
			if (*p == 'L')
				longdouble = 1;
			else if (*p != 'h')
				longs++;
		}
		if (*p == '\0')
			break;
		if (has_width) {
			width = va_arg(ap, int);
			put(&o, SCALAR, 0, &width, sizeof(width));
		}
		/* strings and data take their length as a count, a number its precision as one more number */
		int counted = *p == 's' || *p == 'P';
		if (dynamic)
			precision = va_arg(ap, int);
		if (counted ? dynamic || fixed : dynamic)
			put(&o, counted ? COUNT : SCALAR, fixed ? flags : 0, &precision, sizeof(precision));
		switch (*p) {
		case 'd': case 'i': case 'o': case 'u': case 'x': case 'X': case 'c': case 'C': case 'D': case 'O': case 'U':
			if (longs != 0) {
				long long v = va_arg(ap, long long);
				put(&o, SCALAR, flags, &v, sizeof(v));
			} else {
				int v = va_arg(ap, int);
				put(&o, SCALAR, flags, &v, sizeof(v));
			}
			break;
		case 'a': case 'A': case 'e': case 'E': case 'f': case 'F': case 'g': case 'G':
			if (longdouble) {
				long double v = va_arg(ap, long double);
				put(&o, SCALAR, flags, &v, sizeof(v));
			} else {
				double v = va_arg(ap, double);
				put(&o, SCALAR, flags, &v, sizeof(v));
			}
			break;
		case 's': {
			const char *v = utf8(va_arg(ap, id));
			put(&o, STRING, flags, &v, sizeof(v));
			break;
		}
		case 'P': case '@': case 'p': {
			const void *v = va_arg(ap, const void *);
			put(&o, *p == 'P' ? DATA : *p == '@' ? OBJECT : SCALAR, flags, &v, sizeof(v));
			break;
		}
		case 'm':
			put(&o, SCALAR, flags, &err, sizeof(err));
			break;
		}
		p++;
	}
	va_end(ap);
	o.buf[0] = o.summary;
	o.buf[1] = o.count;
	return o.len;
}

/*
 * The arguments are a Swift program's (%s takes an NSString), so the library lays them out itself and hands a finished pack
 * to libsystem_trace.  The caller's address is the pack's fifth word.
 */
enum { BUFFER = 928 };

EXPORT void
_swift_os_log(const void *dso, const void *ra, os_log_t log, os_log_type_t type, const char *format, va_list args)
{
	os_retain(log);
	int err = errno;
	uint8_t data[BUFFER];
	size_t len = pear_os_log_encode(data, sizeof(data), format, args, err);
	size_t size = _os_log_pack_size(len);
	uint64_t pack[(size + 7) / 8 + 1];
	uint8_t *p = _os_log_pack_fill(pack, size, err, dso, format);
	pack[4] = (uint64_t)(uintptr_t)ra;
	memcpy(p, data, len);
	os_log_pack_send(pack, log, type);
	os_release(log);
}

EXPORT void
_swift_os_signpost_with_format(void *dso, const void *ra, os_log_t log, os_signpost_type_t type, const char *name,
    os_signpost_id_t id, const char *format, va_list args)
{
	os_retain(log);
	int err = errno;
	uint8_t data[BUFFER];
	size_t len = pear_os_log_encode(data, sizeof(data), format != NULL ? format : "", args, err);
	size_t size = _os_log_pack_size(len);
	uint64_t pack[(size + 7) / 8 + 1];
	uint8_t *p = _os_signpost_pack_fill(pack, size, err, dso, format, name, id);
	pack[4] = (uint64_t)(uintptr_t)ra;
	memcpy(p, data, len);
	_os_signpost_pack_send(pack, log, type);
	os_release(log);
}

static void
signpost_no_arguments(void *dso, const void *ra, os_log_t log, os_signpost_type_t type, const char *name, os_signpost_id_t id, ...)
{
	va_list none;
	va_start(none, id);
	_swift_os_signpost_with_format(dso, ra, log, type, name, id, "", none);
	va_end(none);
}

EXPORT void
_swift_os_signpost(void *dso, const void *ra, os_log_t log, os_signpost_type_t type, const char *name, os_signpost_id_t id)
{
	signpost_no_arguments(dso, ra, log, type, name, id);
}

/* ---- work groups */
HIDDEN int pear_wg_copy_port(os_workgroup_t wg, uint32_t *port) { return os_workgroup_copy_port(wg, port); }
HIDDEN os_workgroup_t
pear_wg_copy(const char *name, os_workgroup_t wg)
{
	return os_workgroup_create_with_workgroup(name, wg);
}
HIDDEN int pear_wg_join(os_workgroup_t wg, void *token) { return os_workgroup_join(wg, token); }
HIDDEN void pear_wg_leave(os_workgroup_t wg, void *token) { os_workgroup_leave(wg, token); }
HIDDEN void pear_wg_cancel(os_workgroup_t wg) { os_workgroup_cancel(wg); }
HIDDEN bool pear_wg_testcancel(os_workgroup_t wg) { return os_workgroup_testcancel(wg); }
HIDDEN int pear_wg_max_parallel_threads(os_workgroup_t wg) { return os_workgroup_max_parallel_threads(wg, NULL); }
HIDDEN int pear_wg_set_working_arena(os_workgroup_t wg, void *arena, uint32_t max, void (*destructor)(void *))
{ return os_workgroup_set_working_arena(wg, arena, max, destructor); }
HIDDEN void *pear_wg_get_working_arena(os_workgroup_t wg, uint32_t *index) { return os_workgroup_get_working_arena(wg, index); }
HIDDEN int pear_wg_interval_start(os_workgroup_t wg, uint64_t start, uint64_t deadline)
{ return os_workgroup_interval_start((os_workgroup_interval_t)wg, start, deadline, NULL); }
HIDDEN int pear_wg_interval_update(os_workgroup_t wg, uint64_t deadline)
{ return os_workgroup_interval_update((os_workgroup_interval_t)wg, deadline, NULL); }
HIDDEN int pear_wg_interval_finish(os_workgroup_t wg)
{ return os_workgroup_interval_finish((os_workgroup_interval_t)wg, NULL); }

/* ---- metrics: SPI of libsystem_trace, signatures as Apple's library calls them */
extern void *os_metric_dimensions_create(uint8_t count);
extern bool os_metric_dimensions_add(void *dimensions, const char *key, const char *value);
extern void *os_metric_group_create(const char *subsystem, const char *category, void *dimensions);
typedef void *create_fn(void *group, const char *label, void *dimensions, uint8_t type, uint8_t level, uint8_t bins,
    uint32_t interval, uint8_t flags);
extern create_fn _os_metric_int64_create_impl, _os_metric_uint64_create_impl, _os_metric_double_create_impl;
extern void _os_metric_set_unit_impl(void *metric, uint8_t unit);
extern void _os_metric_set_scale_impl(void *metric, int8_t scale);
extern void _os_metric_int64_op_impl(void *metric, uint8_t op, int64_t value, const void *dso);
extern void _os_metric_uint64_op_impl(void *metric, uint8_t op, uint64_t value, const void *dso);
extern void _os_metric_double_op_impl(void *metric, uint8_t op, double value, const void *dso);

HIDDEN void *pear_metric_dimensions_create(uint8_t count) { return os_metric_dimensions_create(count); }
HIDDEN void pear_metric_dimensions_add(void *d, const char *key, const char *value) { os_metric_dimensions_add(d, key, value); }
HIDDEN void *pear_metric_group_create(const char *subsystem, const char *category, void *dimensions)
{ return os_metric_group_create(subsystem, category, dimensions); }
HIDDEN void *
pear_metric_create(int kind, void *group, const char *label, void *dimensions, uint8_t type, uint8_t level, uint8_t bins,
    uint32_t interval, uint8_t flags)
{
	create_fn *create = kind == 0 ? _os_metric_int64_create_impl : kind == 1 ? _os_metric_uint64_create_impl :
	    _os_metric_double_create_impl;
	return create(group, label, dimensions, type, level, bins, interval, flags);
}
HIDDEN void pear_metric_release(void *object) { if (object != NULL) os_release(object); }
HIDDEN void pear_metric_set_unit(void *m, uint8_t unit) { _os_metric_set_unit_impl(m, unit); }
HIDDEN void pear_metric_set_scale(void *m, int8_t scale) { _os_metric_set_scale_impl(m, scale); }
HIDDEN void pear_metric_int64_op(void *m, uint8_t op, int64_t v, const void *dso) { _os_metric_int64_op_impl(m, op, v, dso); }
HIDDEN void pear_metric_uint64_op(void *m, uint8_t op, uint64_t v, const void *dso) { _os_metric_uint64_op_impl(m, op, v, dso); }
HIDDEN void pear_metric_double_op(void *m, uint8_t op, double v, const void *dso) { _os_metric_double_op_impl(m, op, v, dso); }
