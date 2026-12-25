#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# macOS: the archive the image build installs (iso/tools/swift-runtime.sh).
#   sh tools/package.sh WORK OUT      WORK of build.sh; OUT/swift-runtime-x86_64.tar.gz
# Inside: usr/lib/swift/*.dylib, usr/share/pearos/swift-incomplete.txt (tools/incomplete.sh), licences.
set -e
R=$(cd "$(dirname "$0")/.." && pwd); W=$(cd "$1" && pwd); mkdir -p "$2"; O=$(cd "$2" && pwd)
T=$W/package
mkdir -p "$T/usr/lib/swift" "$T/usr/share/pearos" "$T/usr/local/share/licenses/swift-runtime"
cp "$W"/root/usr/lib/swift/*.dylib "$T/usr/lib/swift/"
sh "$R/tools/incomplete.sh" "$T/usr/lib/swift" "$T/usr/share/pearos"
cp "$R/LICENSE" "$R/NOTICE" "$R/PROVENANCE.md" "$R/upstream/swift/LICENSE.txt" "$T/usr/local/share/licenses/swift-runtime/"
COPYFILE_DISABLE=1 tar -C "$T" -czf "$O/swift-runtime-x86_64.tar.gz" usr
ls -l "$O/swift-runtime-x86_64.tar.gz"
