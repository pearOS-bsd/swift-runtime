#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# Compare the export names of our Swift libraries with Apple's, on a Mac (dyld_info reads Apple's from the shared cache).
#   sh tools/exports.sh OURLIBDIR [OUTDIR]
# Prints a table: library, Apple's names, how many of them we export, percent, names only we export.
# OUTDIR keeps the missing and extra lists (they stay local: they are never committed).
O=$1; W=${2:-/tmp/swift-exports}; mkdir -p "$W"
names() { xcrun dyld_info -exports "$1" 2>/dev/null | awk '$1 ~ /^0x/ { print $2 } $1 == "[re-export]" { print $2 }' | LC_ALL=C sort -u; }
printf '%-36s %8s %8s %6s %7s\n' library apple ours-of percent extra
for f in "$O"/*.dylib; do
	n=${f##*/}
	names /usr/lib/swift/$n > "$W/$n.apple"; names "$f" > "$W/$n.ours"
	LC_ALL=C comm -23 "$W/$n.apple" "$W/$n.ours" > "$W/$n.missing"; LC_ALL=C comm -13 "$W/$n.apple" "$W/$n.ours" > "$W/$n.extra"
	a=$(grep -c . "$W/$n.apple"); m=$(grep -c . "$W/$n.missing"); x=$(grep -c . "$W/$n.extra")
	printf '%-36s %8d %8d %5s%% %7d\n' "$n" "$a" $((a - m)) "$(awk -v a=$a -v m=$m 'BEGIN { if (a) printf "%.1f", 100 * (a - m) / a; else printf "-" }')" "$x"
done
