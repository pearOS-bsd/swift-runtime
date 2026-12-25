/* SPDX-License-Identifier: BSD-2-Clause */
/* The C side of libswiftos: the calls that need the image handle and the caller's address. */
#include <stdio.h>
#include <string.h>
#include "shim.h"

__attribute__((visibility("hidden"))) void
pear_os_log(const void *dso, os_log_t log, os_log_type_t type, const char *format, va_list args)
{
	(void)dso;
	os_log_with_args(log, type, format, args, __builtin_return_address(0));
}

/* Inlined into Swift programs that pass a format string to os_signpost.  Names and intervals are exact; the arguments are
 * formatted here and recorded as one public string, not packed as os_log does. */
__attribute__((visibility("default"))) void
_swift_os_signpost_with_format(void *dso, const void *ra, os_log_t log, os_signpost_type_t type, const char *name,
    os_signpost_id_t id, const char *format, va_list args)
{
	(void)ra;
	if (!os_signpost_enabled(log) || id == OS_SIGNPOST_ID_NULL || id == OS_SIGNPOST_ID_INVALID)
		return;
	if (format == NULL || format[0] == '\0') {
		uint8_t empty[2] = { 0, 0 };
		_os_signpost_emit_with_name_impl(dso, log, type, id, name, "", empty, sizeof(empty));
		return;
	}
	char text[1024];
	vsnprintf(text, sizeof(text), format, args);
	__attribute__((section("__TEXT,__oslogstring,cstring_literals"))) static const char one[] = "%{public}s";
	uint8_t buf[12] = { 2, 1, 0x22, 8 };
	const char *p = text;
	memcpy(buf + 4, &p, sizeof(p));
	_os_signpost_emit_with_name_impl(dso, log, type, id, name, one, buf, sizeof(buf));
}
