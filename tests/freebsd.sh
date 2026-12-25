#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# The whole FreeBSD side of the CI job, usable on any FreeBSD 14.5 machine of your own (as root; it loads darwinator and sets its sysctls):
#   sh tests/freebsd.sh BUILT DEPS WORK [CACHE]
# BUILT: root/usr/lib/swift (build.sh) and expected/ (tests/expected.sh), both made on the Mac.
# DEPS: folder with darwinator libsystem dyld libdispatch libxpc libcxx libobjc CoreFoundation.   WORK: kept between runs.
# CACHE: folder of a Mac's cache disk (macdeps): with it the programs also run with Apple's dyld shared cache.
# Needs: pkg install git python3 perl5 llvm21, /usr/src/sys (to build darwinator), network.
set -e
R=$(cd "$(dirname "$0")/.." && pwd)
[ $# -ge 3 ] || { sed -n 3,9p "$0"; exit 1; }
B=$(cd "$1" && pwd); D=$(cd "$2" && pwd); mkdir -p "$3"; W=$(cd "$3" && pwd); CACHE=$4
ROOT=$W/root
if ! kldstat -q -m darwinator; then
	(cd "$D/darwinator" && make SYSDIR=/usr/src/sys > "$W/darwinator.log" 2>&1) || { tail -40 "$W/darwinator.log"; exit 1; }
	kldload "$D/darwinator/darwinator.ko"
fi
if [ ! -x "$ROOT/usr/lib/dyld" ]; then
	v=$(/usr/local/llvm21/bin/clang -dumpversion)
	if [ ! -d "$W/llvm" ]; then
		git clone -q --depth 1 --filter=blob:none --sparse -b "llvmorg-$v" https://github.com/llvm/llvm-project "$W/llvm"
		git -C "$W/llvm" sparse-checkout set libcxx/include libcxx/src libcxxabi/include libcxxabi/src libunwind/include libunwind/src libc compiler-rt/include compiler-rt/lib/builtins
	fi
	sh "$D/libsystem/tools/full.sh" "$D/dyld" "$W/oss" "$ROOT" "$D/libdispatch" "$D/libxpc" "$D/libcxx" "$W/llvm" "$D/libobjc" > "$W/full.log" 2>&1 || { tail -60 "$W/full.log"; exit 1; }
fi
# CoreFoundation and ICU of ours: libswiftCore loads CoreFoundation, which finds ICU in the flat namespace
F=$ROOT/System/Library/Frameworks/CoreFoundation.framework/Versions/A
if [ ! -f "$F/CoreFoundation" ]; then
	CC=/usr/local/llvm21/bin/clang python3 "$D/CoreFoundation/tools/build.py" "$W/cf" --apple-branches --work "$W/oss" > "$W/cf.log" 2>&1 || { tail -60 "$W/cf.log"; exit 1; }
	mkdir -p "$F" "$ROOT/usr/share/icu" "$W/icu-dl"
	for f in libicucore-pearos-x86_64.tar.gz icu-data-78.1.tar.gz; do
		fetch -q -o "$W/icu-dl/$f" "https://github.com/pearOS-bsd/thirdparty/releases/download/icu-78.1/$f"
	done
	tar -xzf "$W/icu-dl/libicucore-pearos-x86_64.tar.gz" -C "$ROOT"
	tar -xzf "$W/icu-dl/icu-data-78.1.tar.gz" -C "$W/icu-dl"
	cp "$W/icu-dl"/icu/*.dat "$W/icu-dl"/icu/*.txt "$ROOT/usr/share/icu/"
	cp "$W/cf/CoreFoundation" "$F/"
fi
for f in "$B"/expected/*; do case $f in *.apple.txt) ;; *) chmod +x "$f" ;; esac; done
sysctl kern.darwinator.dyld=1 >/dev/null
bad=0
echo "=== our libraries, no Apple file"
sysctl kern.darwinator.use_cache=0 >/dev/null
INSERT=/usr/lib/libicucore.A.dylib sh "$R/tests/run.sh" "$ROOT" "$B/root/usr/lib/swift" "$B/expected" || bad=1
if [ -n "$CACHE" ]; then
	sh "$R/tests/cache.sh" "$CACHE" "$W/cacheroot" "$B/root/usr/lib/swift" "$B/expected" || bad=1
fi
exit $bad
