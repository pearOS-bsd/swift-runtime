#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# The test programs on FreeBSD under darwinator WITH Apple's dyld shared cache (from a Mac's cache disk, macdeps), three ways:
#   apple   nothing of ours (the reference of the two others; it differs from macOS where the machine has no service or data)
#   disk    our libraries in /usr/lib/swift only: shows whether dyld takes them over the cache's copies
#   path    our libraries with DYLD_LIBRARY_PATH (how the image's desktop switches runtime libraries)
#   sh tests/cache.sh CACHE ROOT SWIFTLIBS EXPECTED     (as root; darwinator loaded)
# CACHE: folder with dyld (the Mac's) and Preboot/Cryptexes/OS/System/Library/dyld.  NAMES: the programs.
C=$1; ROOT=$2; L=$3; E=$4
S=$C/Preboot/Cryptexes/OS/System/Library/dyld
[ -f "$C/dyld" ] && [ -d "$S" ] || { echo "no dyld or shared cache under $C" >&2; exit 1; }
mkdir -p "$ROOT/usr/lib/swift" "$ROOT/usr/local/bin" "$ROOT/tmp" "$ROOT/dev" "$ROOT/System/Library/dyld" || exit 1
install -m 755 "$C/dyld" "$ROOT/usr/lib/dyld"
mount | grep -q " $ROOT/dev " || mount -t devfs devfs "$ROOT/dev" || exit 1
mount | grep -q " $ROOT/System/Library/dyld " || mount -t nullfs -o ro "$S" "$ROOT/System/Library/dyld" || exit 1
sysctl kern.darwinator.dyld=1 kern.darwinator.use_cache=1 >/dev/null || exit 1
run() { # name mode DYLD_LIBRARY_PATH
	cp "$E/$1" "$ROOT/usr/local/bin/" || return 1
	rm -f "$ROOT/tmp/loaded.log"
	DYLD_LIBRARY_PATH=$3 DYLD_PRINT_LIBRARIES=1 DYLD_PRINT_TO_FILE=/tmp/loaded.log timeout 120 chroot "$ROOT" /usr/local/bin/$1 > "$ROOT/tmp/$1.$2" 2> "$ROOT/tmp/$1.$2.err"; st=$?
	ref=$ROOT/tmp/$1.apple; if [ "$2" = apple ]; then ref=$E/$1.apple.txt; fi
	if cmp -s "$ref" "$ROOT/tmp/$1.$2"; then r=same; else r=DIFFERENT; fi
	disk=$(grep -c ' /usr/lib/swift/.*dylib$' "$ROOT/tmp/loaded.log" 2>/dev/null)
	core=$(grep -m1 'libswiftCore.dylib' "$ROOT/tmp/loaded.log" 2>/dev/null | sed 's/.*<\([0-9A-F-]*\)>.*/\1/')
	echo "$1 $2: status $st, $r, libswiftCore $core"
	[ $st = 0 ] || head -6 "$ROOT/tmp/$1.$2.err" | cut -c1-300
}
bad=0
N=${NAMES:-core async regex dispatch darwin observation uttype os foundation}
rm -f "$ROOT"/usr/lib/swift/*.dylib
for n in $N; do run $n apple ""; [ "$st" = 0 ] || bad=1; done
cp "$L"/*.dylib "$ROOT/usr/lib/swift/" || exit 1
for n in $N; do run $n disk ""; [ "$st" = 0 ] && [ "$r" = same ] || bad=1; run $n path /usr/lib/swift; [ "$st" = 0 ] && [ "$r" = same ] || bad=1; done
umount "$ROOT/System/Library/dyld"; umount "$ROOT/dev"
exit $bad
