#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
"""Build the executable tests of the Swift project's own suite on macOS and record what they do with Apple's libraries.

On the Mac:  python3 tests/swiftsuite.py SWIFTSRC OUT [name-filter]
  SWIFTSRC  a checkout of swiftlang/swift at the release build.sh uses (upstream/swift after a build)
  OUT       OUT/bin/NAME, OUT/expected/NAME (output, last line "status N"), OUT/build/NAME.log
"""
import concurrent.futures as cf, os, re, shlex, subprocess, sys

S = os.path.abspath(sys.argv[1]); O = os.path.abspath(sys.argv[2]); FILTER = sys.argv[3] if len(sys.argv) > 3 else ''
P = S + '/stdlib/private'
TARGET = 'x86_64-apple-macosx26.0'
SDK = subprocess.check_output(['xcrun', '--show-sdk-path'], text=True).strip()
SWIFTC = ['xcrun', 'swiftc', '-target', TARGET, '-sdk', SDK, '-module-cache-path', O + '/modules']
# the runtime headers need the build's generated CMakeConfig.h
CONFIG = os.environ.get('SWIFT_CONFIG_INCLUDE', O + '/../work/b/core/include')
DIRS = ['test/stdlib', 'test/Concurrency/Runtime', 'test/StringProcessing/Runtime', 'validation-test/stdlib']
for d in ('bin', 'expected', 'build', 'lib', 'gen'):
    os.makedirs(O + '/' + d, exist_ok=True)

def run(cmd, log, **kw):
    with open(log, 'a') as f:
        f.write('$ ' + ' '.join(map(shlex.quote, cmd)) + '\n'); f.flush()
        return subprocess.run(cmd, stdout=f, stderr=f, **kw).returncode

def gyb(src, out, log):
    return run(['python3', S + '/utils/gyb', '-DCMAKE_SIZEOF_VOID_P=8', '-o', out, src], log)

MODULES = ['SwiftPrivate', 'SwiftPrivateThreadExtras', 'SwiftPrivateLibcExtras', 'StdlibUnittest',
           'StdlibCollectionUnittest', 'StdlibUnicodeUnittest', 'RuntimeUnittest']

# The unittest modules import Foundation for three small things.  Swift's Foundation is not one of the runtime's
# libraries, so a copy does them without it: the pool from ObjectiveC, a fixed temporary folder and system version.
WITHOUT_FOUNDATION = [
    (r'(?m)^(internal )?import Foundation$', r'\1import ObjectiveC'),
    (r'NSTemporaryDirectory\(\) as NSString', '"/tmp/"'),
    (r'return NSDictionary\(contentsOfFile: "/System/Library/CoreServices/SystemVersion.plist"\)\?\[propertyName\] as\? String',
     'return propertyName == "ProductVersion" ? "26.0" : nil'),
]

def without_foundation(src, name):
    text = new = open(src).read()
    for pattern, repl in WITHOUT_FOUNDATION:
        new = re.sub(pattern, repl, new)
    if name == 'StdlibCoreExtras.swift':
        new = new.replace('#if _runtime(_ObjC)', '#if false  // the Foundation branches')
    if new == text:
        return src
    out = f'{O}/gen/{name}'
    with open(out, 'w') as f:
        f.write(new)
    return out

def build_module(m):
    lib = f'{O}/lib/lib{m}.a'
    if os.path.exists(lib):
        return True
    log = f'{O}/build/{m}.log'; open(log, 'w').close()
    d = f'{P}/{m}'; swift = []; objs = []
    for f in sorted(os.listdir(d), key=lambda n: (n != m + '.swift', n)):
        src = f'{d}/{f}'
        if f.endswith('.swift.gyb'):
            out = f'{O}/gen/{f[:-4]}'
            if gyb(src, out, log):
                return False
            swift.append(out)
        elif f.endswith('.swift'):
            swift.append(without_foundation(src, f))
        elif f.endswith(('.c', '.cpp')):
            obj = f'{O}/lib/{m}-{f}.o'
            cc = ['xcrun', 'clang' if f.endswith('.c') else 'clang++', '-c', '-O', '-target', TARGET, '-isysroot', SDK,
                  '-I', S + '/stdlib/include', '-I', S + '/include', '-I', CONFIG, '-I', S + '/stdlib/public/SwiftShims', '-o', obj, src]
            if f.endswith('.cpp'):
                cc.insert(2, '-std=c++17')
            if run(cc, log):
                return False
            objs.append(obj)
    flags = ['-Xfrontend', '-disable-objc-attr-requires-foundation-module', '-enable-experimental-feature', 'Lifetimes',
             '-DSWIFT_ENABLE_REFLECTION']
    if m == 'SwiftPrivate':
        flags = ['-parse-stdlib', '-Xfrontend', '-disable-access-control']
    if m == 'SwiftPrivateLibcExtras':
        flags += ['-D', 'SWIFT_STDLIB_HAS_ENVIRON', '-D', 'SWIFT_STDLIB_HAS_COMMANDLINE']
    obj = f'{O}/lib/{m}.o'
    if run(SWIFTC + flags + ['-O', '-wmo', '-parse-as-library', '-module-name', m, '-I', O + '/lib', '-emit-module',
                             '-emit-module-path', f'{O}/lib/{m}.swiftmodule', '-emit-object', '-o', obj] + swift, log):
        return False
    return run(['xcrun', 'ar', 'rcs', lib, obj] + objs, log) == 0

def lit_lines(text):
    "the RUN lines, continuations joined"
    out = []; cur = ''
    for l in text.splitlines():
        m = re.match(r'\s*//\s*RUN:\s*(.*)', l)
        if not m:
            continue
        cur += m.group(1)
        if cur.endswith('\\'):
            cur = cur[:-1]
        else:
            out.append(cur); cur = ''
    return out

SUBST = {'%target-swift-5.1-abi-triple': TARGET, '%target-swift-5.7-abi-triple': TARGET,
         '%target-swift-6.0-abi-triple': TARGET, '%target-swift-6.1-abi-triple': TARGET,
         '%target-swift-6.2-abi-triple': TARGET, '%target-swift-5.8-abi-triple': TARGET,
         '%target-swift-5.9-abi-triple': TARGET, '%target-future-triple': TARGET,
         '%target-next-stable-abi-triple': TARGET, '%target-stable-abi-triple': TARGET,
         '%S': None, '%s': None}

def test_flags(path, lines):
    "compile flags of the first RUN line that builds an executable, or None"
    for l in lines:
        flags = []; unittest = False
        m = re.search(r'%target-run(-simple|-stdlib)-swift(?:\(((?:[^()]|\([^()]*\))*)\))?', l)
        if m:
            flags = shlex.split(m.group(2) or '')
            if m.group(1) == '-stdlib':
                flags += ['-Xfrontend', '-disable-access-control']
        elif '%target-build-swift' in l:
            words = shlex.split(l.split('%target-build-swift', 1)[1].split('&&')[0].split(';')[0])
            skip = False
            for w in words:
                if skip:
                    skip = False
                elif w == '-o':
                    skip = True
                elif w == '%s' or w == '%t' or w.startswith('%t/') or w.endswith('.o'):
                    continue
                else:
                    flags.append(w)
        else:
            continue
        out = []
        for f in flags:
            f = f.replace('%S', os.path.dirname(path))
            for k, v in SUBST.items():
                if v:
                    f = f.replace(k, v)
            if f in ('%import-libdispatch', '%target-rtti-flags', '%swift_test_driver_opts'):
                continue
            if '%' in f:
                return None
            out.append(f)
        return out
    return None

def test(path):
    name = os.path.relpath(path, S).replace('/', '_').replace('.swift', '').replace('.gyb', '')
    text = open(path, errors='replace').read()
    flags = test_flags(path, lit_lines(text))
    if flags is None:
        return None
    log = f'{O}/build/{name}.log'; open(log, 'w').close()
    src = path
    if path.endswith('.gyb'):
        src = f'{O}/gen/{name}.swift'
        if gyb(path, src, log):
            return (name, 'gyb failed')
    exe = f'{O}/bin/{name}'
    cmd = SWIFTC + ['-swift-version', '5', '-module-name', 'a', '-I', O + '/lib', '-L', O + '/lib', '-lc++', '-o', exe]
    cmd += [f'-l{m}' for m in reversed(MODULES) if os.path.exists(f'{O}/lib/lib{m}.a')]
    if re.search(r'^\s*@main\b', text, re.M) and '-parse-as-library' not in flags:
        cmd.append('-parse-as-library')
    cmd += flags + [src]
    if not os.path.exists(exe) and (run(cmd, log, timeout=900) or not os.path.exists(exe)):
        return (name, 'build failed')
    # Swift's long tests (lit: REQUIRES: long_test) need minutes (UnicodeLongTest: 500 s on a laptop); cut short there is nothing to compare
    limit = 1800 if re.search(r'REQUIRES:\s*long_test', text) else 120
    if limit > 120:
        open(f'{O}/expected/{name}.long', 'w').close()
    try:
        p = subprocess.run([exe], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=limit, cwd=O)
        out, st = p.stdout, p.returncode
    except subprocess.TimeoutExpired as e:
        out, st = e.stdout or b'', 'timeout'
    with open(f'{O}/expected/{name}', 'wb') as f:
        f.write(out + f'\nstatus {st}\n'.encode())
    return (name, f'status {st}')

def guarded(path):
    "a test whose product cannot run here (a library, an object file) or that hangs the compiler counts as not built"
    try:
        return test(path)
    except (OSError, subprocess.TimeoutExpired, ValueError):
        return (os.path.relpath(path, S), 'build failed')

for m in MODULES:
    print(m, 'built' if build_module(m) else 'FAILED', flush=True)
files = []
for d in DIRS:
    for root, _, names in os.walk(f'{S}/{d}'):
        files += [f'{root}/{n}' for n in names if n.endswith(('.swift', '.swift.gyb')) and FILTER in n]
done = {}
with cf.ThreadPoolExecutor(int(os.environ.get('JOBS', 4))) as ex:
    for r in ex.map(guarded, sorted(files)):
        if r:
            done[r[0]] = r[1]
            print(r[0], r[1], flush=True)
with open(f'{O}/results.txt', 'w') as f:
    f.writelines(f'{k} {v}\n' for k, v in sorted(done.items()))
import collections
print(collections.Counter(done.values()))
