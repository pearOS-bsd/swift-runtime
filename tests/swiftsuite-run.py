#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
"""Run the products of tests/swiftsuite.py with OUR libraries on FreeBSD under darwinator and compare with macOS.

As root:  python3 tests/swiftsuite-run.py ROOT LIBS SUITE [name-filter]
  ROOT   the tree of libsystem/tools/full.sh with our CoreFoundation and ICU (as for tests/run.sh)
  LIBS   the dylibs of build.sh
  SUITE  the OUT folder of tests/swiftsuite.py (bin/ and expected/)
  INSERT (environment) as in tests/run.sh
Results: SUITE/ours/NAME and a summary; exit status 1 when a test differs from macOS.  A test that needs a framework which
ROOT does not hold (Foundation, CoreGraphics, AppKit) is counted apart and is no failure.
"""
import collections, concurrent.futures as cf, os, re, shutil, signal, subprocess, sys

# tests whose lines come in an order, or with numbers (times, addresses, seeds), that differ from run to run on macOS too:
# the same lines with the numbers masked and the same status count as the same
UNORDERED = re.compile(r'^test_Concurrency_|HashingRandomization$|_Reflection$|freestanding-check-size2$')
# differences with a known cause outside the Swift libraries
KNOWN = {'test_stdlib_ManagedBuffer': "CoreFoundation: [NSArray new] is not Apple's immortal empty array"}

ROOT, LIBS, SUITE = map(os.path.abspath, sys.argv[1:4])
FILTER = sys.argv[4] if len(sys.argv) > 4 else ''
if subprocess.check_output(['sysctl', '-n', 'kern.darwinator.use_cache', 'kern.darwinator.dyld']).split() != [b'0', b'1']:
    sys.exit('INVALID: needs kern.darwinator.dyld=1 use_cache=0 (set them on a machine of your own)')
os.makedirs(ROOT + '/usr/lib/swift', exist_ok=True)
for d in ('/tmp/st', '/dev'):
    os.makedirs(ROOT + d, exist_ok=True)
os.makedirs(SUITE + '/ours', exist_ok=True)
for f in os.listdir(LIBS):
    if f.endswith('.dylib'):
        shutil.copy(f'{LIBS}/{f}', f'{ROOT}/usr/lib/swift/{f}')
if not os.path.ismount(ROOT + '/dev'):
    subprocess.check_call(['mount', '-t', 'devfs', 'devfs', ROOT + '/dev'])

def normalize(data):
    "StdlibUnittest programs: the verdict of every test.  Others: the output without addresses and process ids."
    text = data.decode(errors='replace')
    lines = text.rstrip('\n').split('\n')
    status = lines[-1]
    verdicts = [l for l in lines if re.match(r'\[ +(OK|FAIL|UXPASS|XFAIL|SKIP) +\]', l)]
    if verdicts:
        return sorted(verdicts) + [status]
    return [re.sub(r'0x[0-9a-fA-F]{6,}', '0xADDR', l) for l in lines]

def test(name):
    exe = f'{ROOT}/tmp/st/{name}'
    shutil.copy(f'{SUITE}/bin/{name}', exe)
    os.chmod(exe, 0o755)
    env = {'PATH': '/usr/bin:/bin', 'HOME': '/tmp', 'TMPDIR': '/tmp/',
           'DYLD_INSERT_LIBRARIES': os.environ.get('INSERT', ''), 'DYLD_PRINT_TO_FILE': f'/tmp/st/{name}.dyld'}
    with open(f'{SUITE}/ours/{name}.err', 'wb') as err:
        p = subprocess.Popen(['/usr/sbin/chroot', ROOT, f'/tmp/st/{name}'], stdout=subprocess.PIPE, stderr=err, env=env,
                             start_new_session=True)
        try:
            out, _ = p.communicate(timeout=2700 if os.path.exists(f'{SUITE}/expected/{name}.long') else 180)
            status = p.returncode
        except subprocess.TimeoutExpired:
            os.killpg(p.pid, signal.SIGKILL)
            out, _ = p.communicate()
            status = 'timeout'
    out += f'\nstatus {status}\n'.encode()
    with open(f'{SUITE}/ours/{name}', 'wb') as f:
        f.write(out)
    os.unlink(exe)
    with open(f'{SUITE}/expected/{name}', 'rb') as f:
        want = f.read()
    a, b = normalize(want), normalize(out)
    if a != b:
        with open(f'{SUITE}/ours/{name}.err', errors='replace') as f:
            if re.search(r'Library not loaded: /System/Library/Frameworks/', f.read()):
                return name, None, 0
        if UNORDERED.search(name):
            mask = lambda t: collections.Counter(re.sub(r'[$-]?[0-9a-f]*\d[0-9a-f.e-]*', 'N', l) for l in t)
            if mask(a) == mask(b):
                a = b
    return name, a == b, sum(1 for l in a if l not in b)

def show(name):
    "the start of both outputs, so that a CI log tells what differed"
    for side in ('expected', 'ours'):
        with open(f'{SUITE}/{side}/{name}', errors='replace') as f:
            lines = f.read().splitlines()
        print(f'  {side}: ' + ' | '.join(lines[:4] + (['...'] + lines[-3:] if len(lines) > 7 else lines[4:]))[:600], flush=True)

names = sorted(n for n in os.listdir(SUITE + '/bin') if FILTER in n and os.path.exists(f'{SUITE}/expected/{n}'))
bad = []
absent = known = 0
with cf.ThreadPoolExecutor(int(os.environ.get('JOBS', 2))) as ex:
    for name, same, n in ex.map(test, names):
        if same is None:
            absent += 1
        elif not same and name in KNOWN:
            known += 1
            print(f'{name}: known difference ({KNOWN[name]})', flush=True)
        elif not same:
            bad.append(name)
            print(f'{name}: differs from macOS ({n} lines of macOS missing)', flush=True)
            show(name)
ran = len(names) - absent
print(f'{ran - known - len(bad)} of {ran} the same as macOS, {known} known differences, {len(bad)} others; '
      f'{absent} need a framework that is not in the root')
sys.exit(1 if bad else 0)
