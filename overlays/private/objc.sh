#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# The private modules Apple's ObjectiveC overlay imports, cut from the objc4 headers and declared for dyld.
#   sh objc.sh OBJC4 OUTDIR
set -e
mkdir -p "$2/ObjectiveC_Private" "$2/MachO_Private"
{
	printf '#include <objc/runtime.h>\n#include <stddef.h>\n#include <stdint.h>\n'
	sed -n '/^typedef struct objc_class_enumerator {/,/^} objc_class_enumerator_t;/p' "$1/runtime/objc-internal.h"
	cat <<'H'
void _objc_beginClassEnumeration(const void * _Nullable image, const char * _Nullable namePrefix, Protocol * _Nullable conformingTo,
	Class _Nullable subclassing, objc_class_enumerator_t * _Nonnull enumerator);
Class _Nullable _objc_enumerateNextClass(objc_class_enumerator_t * _Nonnull enumerator);
void _objc_endClassEnumeration(objc_class_enumerator_t * _Nonnull enumerator);
H
} > "$2/ObjectiveC_Private/objc_internal.h"
cat > "$2/MachO_Private/dyld.h" <<'H'
#include <mach-o/dyld.h>
/* exported by dyld, declared in no public header */
const struct mach_header * _Nullable _dyld_get_dlopen_image_header(void * _Nonnull handle);
H
cat > "$2/module.modulemap" <<'M'
module ObjectiveC_Private {
	module objc_internal { header "ObjectiveC_Private/objc_internal.h" export * }
}
module MachO_Private {
	module dyld { header "MachO_Private/dyld.h" export * }
}
M
