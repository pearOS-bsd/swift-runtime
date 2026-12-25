#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# Run the Mac-built test programs with OUR libraries on FreeBSD under darwinator, and compare with what macOS printed.
#   sh tests/run.sh ROOT SWIFTLIBS EXPECTED      (as root; darwinator loaded, kern.darwinator.dyld=1 use_cache=0)
# libswiftCore loads CoreFoundation, so ROOT must hold ours (System/Library/Frameworks).  INSERT (optional): paths inside ROOT to
# insert, for what that CoreFoundation build only finds in the flat namespace (libicucore).
# ROOT: the tree of libsystem/tools/full.sh; SWIFTLIBS: the dylibs of build.sh; EXPECTED: the folder of tests/expected.sh.
ROOT=$1; L=$2; E=$3
[ "$(sysctl -n kern.darwinator.use_cache)" = 0 ] && [ "$(sysctl -n kern.darwinator.dyld)" = 1 ] ||
	{ echo "INVALID: needs kern.darwinator.dyld=1 use_cache=0 (set them on a machine of your own)" >&2; exit 1; }
mkdir -p "$ROOT/usr/lib/swift" "$ROOT/tmp" "$ROOT/dev" "$ROOT/usr/local/bin"
cp "$L"/*.dylib "$ROOT/usr/lib/swift/" || exit 1
mounted=; mount | grep -q " $ROOT/dev " || { mount -t devfs devfs "$ROOT/dev" && mounted=1; }
bad=0
for n in ${NAMES:-core async regex dispatch darwin observation stringregex parallel system}; do
	cp "$E/$n" "$ROOT/usr/local/bin/" || { bad=1; continue; }
	rm -f "$ROOT/tmp/loaded.log"
	DYLD_INSERT_LIBRARIES=${INSERT:-} DYLD_PRINT_LIBRARIES=1 DYLD_PRINT_TO_FILE=/tmp/loaded.log timeout 120 chroot "$ROOT" /usr/local/bin/$n > "$ROOT/tmp/$n.ours" 2> "$ROOT/tmp/$n.err"; st=$?
	echo "$n: status $st, $(wc -l < "$ROOT/tmp/$n.ours" | tr -d ' ') lines"
	[ $st = 0 ] || { bad=1; head -8 "$ROOT/tmp/$n.err"; grep -m5 -i -E 'not found|missing' "$ROOT/tmp/loaded.log"; }
	grep -q " /usr/lib/swift/libswiftCore.dylib\$" "$ROOT/tmp/loaded.log" || { echo "  INVALID: libswiftCore not loaded from /usr/lib/swift"; bad=1; }
	if cmp -s "$E/$n.apple.txt" "$ROOT/tmp/$n.ours"; then echo "  same as macOS"; else
		bad=1; echo "  differs from macOS"; diff "$E/$n.apple.txt" "$ROOT/tmp/$n.ours" | head -20 | cut -c1-200; fi
done
[ -z "$mounted" ] || umount "$ROOT/dev"
exit $bad
