// SPDX-License-Identifier: BSD-2-Clause
// libswiftCore's _swift_stdlib_CFStringCreateTaggedPointerString.  Apple's passes its two arguments on to CoreFoundation's
// _CFStringCreateTaggedPointerString (a tail call through a delay-initialisation stub: decompiled from macOS 26.7.2).
// Weak, so that a CoreFoundation without the function leaves the library loadable; the answer is then "no tagged string".
#include <stddef.h>
#include <stdint.h>

extern const void *_CFStringCreateTaggedPointerString(const uint8_t *bytes, long length) __attribute__((weak_import));

__attribute__((visibility("default")))
const void *_swift_stdlib_CFStringCreateTaggedPointerString(const uint8_t *bytes, long length) {
	if (!_CFStringCreateTaggedPointerString) return NULL;
	return _CFStringCreateTaggedPointerString(bytes, length);
}
