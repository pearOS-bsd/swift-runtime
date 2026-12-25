#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
"""Cut from Swift 5.3's Platform.swift what Apple now keeps in other overlay libraries.  darwin_split.py Platform.swift OUT

stdin, stdout, stderr, dprintf and snprintf are in _DarwinFoundation2, the SIG_ constants in _DarwinFoundation3."""
import re, sys

text = open(sys.argv[1]).read()


def drop_blocks(text, marker):
    """remove every top level #if ... #endif block that declares `marker`"""
    res, block, depth = [], [], 0
    for line in text.split("\n"):
        if line.startswith("#if"):
            depth += 1
        if depth:
            block.append(line)
            if line.startswith("#endif"):
                depth -= 1
                if not depth:
                    if not any(re.match(marker, l) for l in block):
                        res += block
                    block = []
        else:
            res.append(line)
    return "\n".join(res)


text = drop_blocks(text, r"public var (stdin|SIG_DFL|errno)\b")
open(sys.argv[2], "w").write(text + "\n")

# the 5.3 shim for environ is not in today's SDK: crt_externs says the same
text = open(sys.argv[2]).read().replace('_swift_stdlib_getEnviron()', '_NSGetEnviron().pointee!').replace('\nimport SwiftShims', '\nimport SwiftShims\nimport Darwin.crt_externs')
open(sys.argv[2], 'w').write(text)
