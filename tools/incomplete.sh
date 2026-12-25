#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# macOS (x86_64): which of our libraries lack a name that an image of the shared cache imports from them.  dyld sets the use of
# such a name to 0xBAD4007 when a file replaces the cache's library, so a listed library must not replace Apple's while the
# cache is in use (the image build leaves it out).
#   sh tools/incomplete.sh LIBDIR OUT     OUT/swift-incomplete.txt (one library per line), OUT/swift-incomplete.tsv (names)
R=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2" || exit 1
t=$(mktemp) || exit 1
dyld_info -imports -all_dyld_cache > "$t" || exit 1
python3 -I "$R/incomplete.py" "$1" "$t" "$2"
rm -f "$t"
