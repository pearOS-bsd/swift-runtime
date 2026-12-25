#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# On a Mac: build the test programs against the SDK and record what they print with Apple's libraries.
#   sh tests/expected.sh OUT        OUT/NAME and OUT/NAME.apple.txt
R=$(cd "$(dirname "$0")" && pwd); O=$1; mkdir -p "$O"
for t in core async regex dispatch darwin observation; do
	case $t in async) f=-parse-as-library ;; observation) f= ;; regex) f=-enable-bare-slash-regex ;; *) f= ;; esac
	xcrun swiftc -O $f -target x86_64-apple-macosx26.0 "$R/$t.swift" -o "$O/$t" && "$O/$t" > "$O/$t.apple.txt" || { echo "$t failed on the Mac" >&2; exit 1; }
	echo "$t: $(wc -l < "$O/$t.apple.txt" | tr -d ' ') lines"
done
