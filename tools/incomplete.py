# SPDX-License-Identifier: BSD-2-Clause
# incomplete.py LIBDIR IMPORTS OUT: see incomplete.sh.  IMPORTS is `dyld_info -imports -all_dyld_cache`.
import collections
import os
import re
import subprocess
import sys

libdir, imports, out = sys.argv[1:]
ours = {}
for f in os.listdir(libdir):
    if f.endswith('.dylib'):
        r = subprocess.run(['dyld_info', '-exports', os.path.join(libdir, f)], capture_output=True, text=True, check=True)
        ours[f[:-6]] = set(re.findall(r'\s(_\S+)', r.stdout))
# libswiftDarwin re-exports the others of its family
for n in ('_Builtin_float', '_DarwinFoundation1', '_DarwinFoundation2', '_DarwinFoundation3'):
    ours['libswiftDarwin'] |= ours.get('libswift' + n, set())

missing = collections.defaultdict(lambda: collections.defaultdict(set))
image = ''
for line in open(imports):
    if not line.startswith(' '):
        image = line.split(' [')[0].rstrip(':\n')
        continue
    m = re.match(r'\s+(?:0x\S+\s+)?(_\S+).*\(from (libswift[^)]*)\)', line)
    if not m or 'weak' in line:
        continue
    name, lib = m.groups()
    # an image that one of ours replaces does not count
    if image.startswith('/usr/lib/swift/') and os.path.basename(image)[:-6] in ours:
        continue
    if lib in ours and name not in ours[lib]:
        missing[lib][name].add(image)

with open(os.path.join(out, 'swift-incomplete.txt'), 'w') as f:
    for lib in sorted(missing):
        f.write(lib + '.dylib\n')
with open(os.path.join(out, 'swift-incomplete.tsv'), 'w') as f:
    for lib in sorted(missing):
        for name, images in sorted(missing[lib].items()):
            f.write('%s\t%s\t%d\t%s\n' % (lib, name, len(images), sorted(images)[0]))
for lib in sorted(missing):
    print('%s: %d names missing that cache images import' % (lib, len(missing[lib])))
