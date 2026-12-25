#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# macOS: the programs of our own overlays print the same with Apple's libraries and with ours (XPC: every pair of ends).
#   sh tests/overlays.sh LIBDIR     LIBDIR holds the dylibs of build.sh
L=$(cd "$1" && pwd); T=$(cd "$(dirname "$0")" && pwd); D=/tmp/swoverlays; mkdir -p $D $D/module
bad=0
for t in uttype os additions; do
	xcrun swiftc -suppress-warnings -target x86_64-apple-macosx26.0 "$T/$t.swift" -o $D/t_$t || exit 1
	$D/t_$t > $D/$t.apple 2>/dev/null || bad=1
	DYLD_LIBRARY_PATH=$L $D/t_$t > $D/$t.ours 2>/dev/null || bad=1
	if cmp -s $D/$t.apple $D/$t.ours; then echo "$t: same"; else bad=1; echo "$t: DIFFERENT"; diff $D/$t.apple $D/$t.ours | head; fi
done
# XPC in one process: the public interface (anonymous listeners), then what only the module built here declares
xcrun swiftc -suppress-warnings -target x86_64-apple-macosx26.0 "$T/xpcvalues.swift" -o $D/t_xpcvalues || exit 1
X=$T/../overlays/xpc
xcrun swiftc -suppress-warnings -target x86_64-apple-macosx26.0 -emit-module -emit-module-path $D/module/XPC.swiftmodule \
	-enable-library-evolution -parse-as-library -module-name XPC -module-link-name swiftXPC -I "$X" "$X"/*.swift || exit 1
xcrun swiftc -suppress-warnings -target x86_64-apple-macosx26.0 -I $D/module -I "$X" "$T/xpcspi.swift" -o $D/t_xpcspi || exit 1
for t in xpcvalues xpcspi; do
	$D/t_$t > $D/$t.apple 2>/dev/null || bad=1
	DYLD_LIBRARY_PATH=$L $D/t_$t > $D/$t.ours 2>/dev/null || bad=1
	if cmp -s $D/$t.apple $D/$t.ours; then echo "$t: same"; else bad=1; echo "$t: DIFFERENT"; diff $D/$t.apple $D/$t.ours | head; fi
done
sh "$T/xpc.sh" "$L" > $D/xpc.log; cat $D/xpc.log
[ "$(grep -c ' SAME$' $D/xpc.log)" = 4 ] || bad=1
exit $bad
