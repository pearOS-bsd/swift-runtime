#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# Swift runtime libraries of /usr/lib/swift, x86_64 macOS, from the Swift project's sources with Apple's install names.
# Runs on macOS with the Command Line Tools (or Xcode) of the Swift release named below.
#   sh build.sh [WORK]          result: WORK/root/usr/lib/swift/*.dylib (WORK defaults to ./work)
# The sources are fetched into upstream/ at the commits of PROVENANCE.md and are not committed.
set -e
R=$(cd "$(dirname "$0")" && pwd)
mkdir -p "${1:-$R/work}"; W=$(cd "${1:-$R/work}" && pwd)
U=$R/upstream
TAG=swift-6.3.3-RELEASE
TARGET=26.0

fetch() { # directory repository commit
	[ -d "$U/$1/.git" ] || git -c advice.detachedHead=false clone -q --depth 1 --filter=blob:none -b $TAG https://github.com/$2.git "$U/$1"
	h=$(git -C "$U/$1" rev-parse HEAD)
	[ "$h" = "$3" ] || { echo "$1 is at $h, expected $3" >&2; exit 1; }
}
fetch swift swiftlang/swift 064859e41d68596f486c5d724401cb370f260409
fetch swift-experimental-string-processing swiftlang/swift-experimental-string-processing efe8986824694c53fd5e94a4c634f20b3682baeb
# the Darwin overlays (Dispatch, ObjectiveC, CoreFoundation) were last published in Swift 5.3; their ABI is stable
[ -d "$U/swift-5.3/.git" ] || git -c advice.detachedHead=false clone -q --depth 1 --filter=blob:none --sparse -b swift-5.3.3-RELEASE https://github.com/swiftlang/swift.git "$U/swift-5.3"
git -C "$U/swift-5.3" sparse-checkout set stdlib/public/Darwin stdlib/public/Platform stdlib/public/SwiftShims
h=$(git -C "$U/swift-5.3" rev-parse HEAD)
[ "$h" = a51d2fefc70a41cf765853739c5037c182bdaad9 ] || { echo "swift-5.3 is at $h" >&2; exit 1; }

# the current Dispatch and ObjectiveC overlays are in Apple's open source
apple() { # repository tag commit
	[ -d "$U/$1/.git" ] || git -c advice.detachedHead=false clone -q --depth 1 -b $2 https://github.com/apple-oss-distributions/$1.git "$U/$1" 2>/dev/null
	h=$(git -C "$U/$1" rev-parse HEAD)
	[ "$h" = "$3" ] || { echo "$1 is at $h, expected $3" >&2; exit 1; }
}
apple libdispatch libdispatch-1542.100.32 701f4d1a24ae9c6863901bbbb22624b7d1b87321
apple objc4 objc4-951.7 ebfe77e64331034c867285a95d3ac205203291d5

# CMake 4.1 and newer lay the .swiftmodule out as a directory in another way than the Swift project's Runtimes expect
# ("Swift.swiftmodule/x86_64-apple-macos.swiftinterface: Not a directory"), so an outside CMake is used only below that
if ! cmake --version 2>/dev/null | grep -qE 'version (3\.3[1-9]|4\.0)\.' || ! command -v ninja >/dev/null; then
	[ -x "$W/tools/bin/cmake" ] || { python3 -m venv "$W/tools"; "$W/tools/bin/pip" -q install 'cmake>=3.31,<4.1' ninja; }
	PATH=$W/tools/bin:$PATH
fi
SDKROOT=$(xcrun --show-sdk-path); export SDKROOT
RT=$U/swift/Runtimes
OUT=$W/root/usr/lib/swift
mkdir -p "$OUT"
# OVERLAYS_ONLY=1 builds the Darwin and own overlays alone (they build against the SDK's modules, not our core)
[ -n "$OVERLAYS_ONLY" ] || cmake -P "$RT/Resync.cmake" > "$W/resync.log" 2>&1

# Apple's install names, no run paths into the build folder
names="-DCMAKE_BUILD_WITH_INSTALL_NAME_DIR=ON -DCMAKE_INSTALL_NAME_DIR=/usr/lib/swift -DCMAKE_SKIP_RPATH=ON"
common="-G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=YES -DCMAKE_OSX_DEPLOYMENT_TARGET=$TARGET -DCMAKE_OSX_SYSROOT=$SDKROOT"

step() { # name source arguments...
	n=$1; s=$2; shift 2
	echo "== $n"
	rm -f "$W/b/$n/CMakeCache.txt"
	cmake -B "$W/b/$n" -S "$s" $common $names --toolchain "$RT/Core/cmake/caches/Vendors/Apple/Darwin.toolchain.cmake" "$@" > "$W/$n.log" 2>&1 &&
	cmake --build "$W/b/$n" -j "$(sysctl -n hw.ncpu)" >> "$W/$n.log" 2>&1 ||
		{ grep -m5 -A8 -E 'CMake Error|error:' "$W/$n.log" >&2; exit 1; }
	find "$W/b/$n" -name '*.dylib' -exec cp {} "$OUT/" \;
}

if [ -z "$OVERLAYS_ONLY" ]; then
# -D before -C wins over the cache file
step core "$RT/Core" -DSwiftCore_ENABLE_STRICT_AVAILABILITY=OFF -DSwiftCore_ENABLE_RUNTIME_FUNCTION_COUNTERS=OFF \
	-DSwiftCore_ENABLE_CONCURRENCY=ON -DSwiftCore_ENABLE_REMOTE_MIRROR=ON -DCMAKE_PROJECT_INCLUDE="$R/cmake/concurrency-extra.cmake" -DSwiftCore_VENDOR_MODULE_DIR="$R/cmake" -DSwiftCore_TARGET_VARIANT_DEPLOYMENT_TARGET=$TARGET \
	-C "$RT/Core/cmake/caches/Vendors/Apple/x86_64-MacOSX.cmake"
# the supplemental libraries are projects of their own on top of the core build
sup() { # name project prefix arguments...
	n=$1; s=$2; p=$3; shift 3
	cache=$RT/Supplemental/$s/cmake/caches/Vendors/Apple/x86_64-MacOSX.cmake
	[ -f "$cache" ] && set -- "$@" -C "$cache"
	step "$n" "$RT/Supplemental/$s" "-DSwiftCore_DIR=$W/b/core/cmake/SwiftCore" "-D${p}_INSTALL_NESTED_SUBDIR=OFF" \
		"-D${p}_ENABLE_LIBRARY_EVOLUTION=ON" "-D${p}_TARGET_VARIANT_DEPLOYMENT_TARGET=$TARGET" "$@"
}
sup stringprocessing StringProcessing SwiftStringProcessing
sup synchronization Synchronization SwiftSynchronization
fi
# Darwin overlays: not part of the Runtimes projects, built directly
echo "== overlays"
old=$U/swift-5.3/stdlib/public
OV=$W/b/overlays; mkdir -p "$OV/shims"
for m in CoreFoundation; do
	cp "$old/SwiftShims/${m}OverlayShims.h" "$OV/shims/"
	printf 'module _Swift%sOverlayShims { header "%sOverlayShims.h" }\n' $m $m
done > "$OV/shims/module.modulemap"
gyb() { python3 "$U/swift/utils/gyb" -DCMAKE_SIZEOF_VOID_P=8 --line-directive= "$@"; }
overlay() { # name arguments...
	n=$1; shift
	xcrun swiftc -target x86_64-apple-macosx$TARGET -sdk "$SDKROOT" -O -wmo -enable-library-evolution -parse-as-library -emit-library \
		-I "$OV/shims" -L "$OUT" -module-cache-path "$OV/modules" -module-name $n -module-link-name swift$n \
		-autolink-force-load -Xlinker -install_name -Xlinker /usr/lib/swift/libswift$n.dylib -o "$OUT/libswift$n.dylib" "$@" > "$W/overlay-$n.log" 2>&1 ||
		{ grep -m10 -A4 'error:' "$W/overlay-$n.log" >&2; exit 1; }
}
# The Darwin family.  Every name says Darwin, as before Apple split the module.
gyb -o "$OV/float.swift" "$U/swift/stdlib/public/ClangOverlays/float.swift.gyb"
overlay _Builtin_float "$OV/float.swift" -module-abi-name Darwin
gyb -o "$OV/tgmath.swift" "$U/swift/stdlib/public/Platform/tgmath.swift.gyb"
# POSIXErrorCode and MachErrorCode for Apple are in the 5.3 sources only
{ printf '@_exported import _DarwinFoundation1\nimport _DarwinFoundation1._errno\nimport _DarwinFoundation1._math\n'; sed 's|^\( *\)// FIXME: EOPNOTSUPP has different values.*|\1case _EOPNOTSUPP_UNIX2003 = 102|' "$old/Platform/POSIXError.swift"
  printf 'extension POSIXErrorCode { public static var EOPNOTSUPP: POSIXErrorCode { return ._EOPNOTSUPP_UNIX2003 } }\n'; } > "$OV/POSIXError.swift"
{ cat "$OV/POSIXError.swift" | sed -n 1,3p; cat "$R/overlays/Math64.swift"; } > "$OV/Math64.swift"
overlay _DarwinFoundation1 "$OV/POSIXError.swift" "$OV/tgmath.swift" "$OV/Math64.swift" -module-abi-name Darwin
overlay _DarwinFoundation2 "$R/overlays/Stdio.swift" -module-abi-name Darwin
overlay _DarwinFoundation3 "$R/overlays/Signal.swift" -module-abi-name Darwin
python3 "$R/overlays/darwin_split.py" "$old/Platform/Platform.swift" "$OV/Platform.swift"
overlay Darwin "$OV/Platform.swift" "$old/Platform/TiocConstants.swift" "$R/overlays/DarwinMapFailed.swift" "$old/Platform/MachError.swift" "$R/overlays/DarwinAudit.swift" \
	$(for l in _Builtin_float _DarwinFoundation1 _DarwinFoundation2 _DarwinFoundation3; do echo "-Xlinker -reexport_library -Xlinker $OUT/libswift$l.dylib"; done)

sh "$R/overlays/private/objc.sh" "$U/objc4" "$OV/objc-private"
overlay ObjectiveC "$U/objc4/ObjectiveC/ObjectiveC.swift" -I "$OV/objc-private"
# CGFloat moved from the CoreGraphics overlay into CoreFoundation's in the SDK
python3 "$U/swift/utils/gyb" -DCMAKE_SIZEOF_VOID_P=8 --line-directive= -o "$OV/CGFloat.swift" "$old/Darwin/CoreGraphics/CGFloat.swift.gyb"
sed -i "" "s/^@_exported import CoreGraphics$/@_exported import CoreFoundation/" "$OV/CGFloat.swift"
# Apple's names say CoreGraphics, for the type and for every extension in this file
perl -pi -e 's/^(?=(?:\@frozen\s+)?public struct CGFloat\b|(?:public )?extension\b)/\@available(macOS 10.9, *)\n\@_originallyDefinedIn(module: "CoreGraphics", macOS 26.0)\n/' "$OV/CGFloat.swift"
xcrun clang -target x86_64-apple-macosx$TARGET -isysroot "$SDKROOT" -Os -c "$R/overlays/corefoundation-version.c" -o "$OV/cf-version.o"
overlay CoreFoundation "$OV/cf-version.o" "$old/Darwin/CoreFoundation/CoreFoundation.swift" "$OV/CGFloat.swift" -framework CoreFoundation
D=$U/libdispatch
for f in Dispatch.mm magic-symbols-for-install-name.c; do
	xcrun clang -target x86_64-apple-macosx$TARGET -isysroot "$SDKROOT" -Os -DSWIFT_TARGET_LIBRARY_NAME=swiftDispatch \
		-I "$D/src/swift" -c "$D/src/swift/$f" -o "$OV/$f.o"
done
overlay Dispatch $(for f in Block Data Dispatch IO Private Queue Schedulers+DispatchQueue Source Time; do echo "$D/src/swift/$f.swift"; done) \
	"$OV/Dispatch.mm.o" "$OV/magic-symbols-for-install-name.c.o" -swift-version 5 -I "$D/src/swift/shims" -I "$R/overlays/private/dispatch" \
	-Xcc -I"$R/overlays/private/dispatch" -Xfrontend -experimental-spi-only-imports -Xfrontend -disable-autolink-framework -Xfrontend Combine \
	-Xlinker -weak_framework -Xlinker Combine -Xlinker -alias_list -Xlinker "$D/xcodeconfig/libdispatch-swiftoverlay.aliases"

obs=$U/swift/stdlib/public/Observation/Sources/Observation
xcrun clang++ -target x86_64-apple-macosx$TARGET -isysroot "$SDKROOT" -Os -std=c++17 -fno-rtti -fno-exceptions -I "$U/swift/include" \
	-I "$U/swift/stdlib/include" -I "$U/swift/stdlib/public/SwiftShims" -I "$W/b/core/include" -c "$obs/ThreadLocal.cpp" -o "$OV/ThreadLocal.o"
overlay Observation "$obs"/*.swift "$OV/ThreadLocal.o" -enable-experimental-feature Macros -enable-experimental-feature ExtensionMacros

# os, XPC and UniformTypeIdentifiers have no published source: ours (overlays/), with Apple's exported names
xcrun clang -target x86_64-apple-macosx$TARGET -isysroot "$SDKROOT" -Os -Wall -c "$R/overlays/os/shim.c" -o "$OV/os-shim.o"
overlay os "$R"/overlays/os/*.swift "$OV/os-shim.o" -I "$R/overlays/os"
overlay XPC "$R"/overlays/xpc/*.swift -I "$R/overlays/xpc"
overlay UniformTypeIdentifiers "$R"/overlays/uttype/*.swift -I "$R/overlays/uttype" -framework UniformTypeIdentifiers

echo "done: $(ls "$OUT"/*.dylib | wc -l | tr -d ' ') libraries in $OUT"
