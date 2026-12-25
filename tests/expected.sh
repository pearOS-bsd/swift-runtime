#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# On a Mac: build the test programs against the SDK and record what they print with Apple's libraries.
#   sh tests/expected.sh OUT        OUT/NAME and OUT/NAME.apple.txt
# uttype, os, foundation and xpc import Foundation: under darwinator they run with Apple's shared cache only (tests/cache.sh).
R=$(cd "$(dirname "$0")" && pwd); O=$1; mkdir -p "$O"
for t in core async regex dispatch darwin observation uttype os foundation stringregex parallel system; do
	case $t in async|parallel) f=-parse-as-library ;; regex|stringregex) f=-enable-bare-slash-regex ;; *) f= ;; esac
	xcrun swiftc -O $f -suppress-warnings -module-name "t_$t" -target x86_64-apple-macosx26.0 "$R/$t.swift" -o "$O/$t" && "$O/$t" > "$O/$t.apple.txt" 2>/dev/null || { echo "$t failed on the Mac" >&2; exit 1; }
	echo "$t: $(wc -l < "$O/$t.apple.txt" | tr -d ' ') lines"
done
# the XPC program is a launchd service and its client: built here, run by tests/xpc.sh (on the Mac)
xcrun swiftc -O -suppress-warnings -target x86_64-apple-macosx26.0 "$R/xpc.swift" -o "$O/xpc" || exit 1
