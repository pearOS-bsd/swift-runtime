#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# macOS: the programs of our own overlays print the same with Apple's libraries and with ours (XPC: every pair of ends).
#   sh tests/overlays.sh LIBDIR     LIBDIR holds the dylibs of build.sh
# Programs built against the SDK show that Apple's clients run on ours; programs built against the modules built here
# (the underscored and unlisted members) show that ours and Apple's export the same things.
L=$(cd "$1" && pwd); T=$(cd "$(dirname "$0")" && pwd); O=$T/../overlays; D=/tmp/swoverlays; mkdir -p $D $D/obj
TARGET=x86_64-apple-macosx26.0
bad=0

compare() { # name
	$D/t_$1 > $D/$1.apple 2>$D/$1.apple.err || { bad=1; echo "$1: failed with Apple's library"; }
	DYLD_LIBRARY_PATH=$L $D/t_$1 > $D/$1.ours 2>/dev/null || { bad=1; echo "$1: failed with ours"; }
	if cmp -s $D/$1.apple $D/$1.ours; then echo "$1: same"; else bad=1; echo "$1: DIFFERENT"; diff $D/$1.apple $D/$1.ours | head; fi
}

spi() { # program module link-name sources-folder arguments...: built against our module
	p=$1; n=$2; link=$3; S=$4; shift 4
	rm -rf $D/module; mkdir -p $D/module
	xcrun swiftc -suppress-warnings -target $TARGET -emit-module -emit-module-path $D/module/$n.swiftmodule \
		-enable-library-evolution -parse-as-library -module-name $n -module-link-name $link -I "$S" "$S"/*.swift || exit 1
	xcrun swiftc -suppress-warnings -target $TARGET -I $D/module -I "$S" "$T/$p.swift" -o $D/t_$p "$@" || exit 1
	compare $p
}

for t in uttype os osmessages additions; do
	xcrun swiftc -suppress-warnings -target $TARGET "$T/$t.swift" -o $D/t_$t || exit 1
	compare $t
done

# XPC in one process: the public interface (anonymous listeners), then what only the module built here declares
xcrun swiftc -suppress-warnings -target $TARGET "$T/xpcvalues.swift" -o $D/t_xpcvalues || exit 1
compare xpcvalues
spi xpcspi XPC swiftXPC "$O/xpc"
spi uttypespi UniformTypeIdentifiers swiftUniformTypeIdentifiers "$O/uttype"
# the module's own C functions are inside the library, a client does not need them
spi osspi os swiftos "$O/os"

sh "$T/xpc.sh" "$L" > $D/xpc.log; cat $D/xpc.log
[ "$(grep -c ' SAME$' $D/xpc.log)" = 4 ] || bad=1
exit $bad
