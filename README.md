# swift-runtime

The Swift libraries of `/usr/lib/swift` for pearOS: x86_64 macOS Mach-O files with Apple's install names and ABI, built from the
Swift project's sources (Apache-2.0 with the Runtime Library Exception).

    sh build.sh [WORK]                         # on macOS with the Command Line Tools of Swift 6.3; result: WORK/root/usr/lib/swift
    sh tools/exports.sh WORK/root/usr/lib/swift # export names against Apple's (dyld_info reads Apple's from the Mac's cache)
    sh tests/expected.sh OUT                   # on the Mac: the test programs and what they print with Apple's libraries
    sh tests/run.sh ROOT LIBS OUT              # on FreeBSD under darwinator (use_cache=0): the same programs with our libraries

`build.sh` fetches the sources at pinned commits (`upstream/PROVENANCE.md`).  Core, Concurrency, StringProcessing and
Synchronization use the CMake projects of Swift's own `Runtimes/` folder; the Dispatch, ObjectiveC and CoreFoundation overlays
are built from the Swift 5.3 sources, the last published (changes of ours: `patches/`).

## State (2026-12-25, Swift 6.3.3, against macOS 26.7.2)

| library | Apple's export names | ours of them |
|---|---|---|
| libswiftCore | 14899 | 14707 (98.7 %; the rest are generic specialisations and 10 other names) |
| libswiftSwiftOnoneSupport | 1365 | 1365 |
| libswift_Concurrency | 1318 | 1318 |
| libswift_StringProcessing | 373 | 373 |
| libswift_RegexParser | 2557 | 2557 |
| libswiftRegexBuilder | 207 | 207 |
| libswiftSynchronization | 226 | 226 |
| libswiftDispatch | 743 | 677 (91.1 %) |
| libswiftObjectiveC | 81 | 57 (70.4 %) |
| libswiftCoreFoundation | 154 | 19 (12.3 %) |

Four programs built on the Mac (standard library, concurrency, regex, Dispatch) print the same lines under darwinator with our
libraries and no Apple file as on macOS.  The Dispatch one needs our CoreFoundation inserted (see `tests/run.sh`).

## Open
* `libswiftCore` does not load CoreFoundation and Foundation as Apple's does; a Swift program that passes Blocks around needs
  CoreFoundation in the process.
* `libswiftCoreFoundation`: most names are `CGFloat`'s; our build of it exports other names (and many more) than Apple's.
* Not built yet, imported by the desktop or the sample applications: `libswiftDarwin` and `_DarwinFoundation1-3`,
  `_Builtin_float`, `os`, `UniformTypeIdentifiers`, `XPC`, `Observation`.  `os`, `UniformTypeIdentifiers` and `XPC` overlays have
  no published source.
* Not part of the image; arm64 not built.

## What applications import
Names imported from `libswift*` by 17 programs of the macOS desktop and by 5 third-party or large applications (2026-12-25):

| library | desktop | sample applications |
|---|---|---|
| libswiftCore | 1378 | 1426 |
| libswift_Concurrency | 128 | 148 |
| libswiftDispatch | 93 | 63 |
| libswiftUniformTypeIdentifiers | 48 | 57 |
| libswiftXPC | 46 | 1 |
| libswiftos | 43 | 9 |
| libswift_StringProcessing | 13 | 31 |
| libswiftCoreFoundation | 13 | 12 |
| libswiftObservation | 9 | 16 |
| libswiftObjectiveC | 9 | 16 |

Our code: BSD-2-Clause (`LICENSE`).  The built libraries are under the Swift project's licence.
