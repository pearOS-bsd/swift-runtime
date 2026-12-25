# swift-runtime

The Swift libraries of `/usr/lib/swift` for pearOS: x86_64 macOS Mach-O files with Apple's install names and ABI, built from the
Swift project's sources (Apache-2.0 with the Runtime Library Exception).

    sh build.sh [WORK]                         # on macOS with the Command Line Tools of Swift 6.3; result: WORK/root/usr/lib/swift
    sh tools/exports.sh WORK/root/usr/lib/swift # export names against Apple's (dyld_info reads Apple's from the Mac's cache)
    sh tests/overlays.sh WORK/root/usr/lib/swift   # on the Mac: uttype, os and XPC programs, Apple's libraries against ours
    sh tests/expected.sh OUT                   # on the Mac: the test programs and what they print with Apple's libraries
    sh tests/run.sh ROOT LIBS OUT              # on FreeBSD under darwinator (use_cache=0): the same programs with our libraries

`build.sh` fetches the sources at pinned commits (`PROVENANCE.md`).  Core, Concurrency, StringProcessing and
Synchronization use the CMake projects of Swift's own `Runtimes/` folder; the Dispatch and ObjectiveC overlays come from
Apple's open source (libdispatch, objc4) and the CoreFoundation overlay from the Swift 5.3 sources, the last published (changes
of ours: `overlays/`, `cmake/`).  The `Darwin` family is cut as
Apple cuts it today, `_Builtin_float` and `Observation` come from the 6.3.3 sources.

`os`, `UniformTypeIdentifiers` and `XPC` have no published source.  Ours are written from the export names of Apple's libraries
and from what Apple's do when run (`overlays/`); no Apple file is in this repository.

## State (2026-12-25, Swift 6.3.3, against macOS 26.7.2)

| library | Apple's export names | ours of them | imported and missing (17 desktop programs, 5 applications) |
|---|---|---|---|
| libswiftCore | 14899 | 14707 (98.7 %) | 0 |
| libswiftSwiftOnoneSupport | 1365 | 1365 | 0 |
| libswift_Concurrency | 1318 | 1318, and `swift_task_isCancelledWithFlags` | 0 |
| libswift_StringProcessing, libswift_RegexParser, libswiftRegexBuilder | 3137 | 3137 | 0 |
| libswiftSynchronization | 226 | 226 | 0 |
| libswiftObservation | 50 | 50 | 0 |
| lib\_Builtin_float, libswift_DarwinFoundation2, 3 | 44 | 44 | 0 |
| libswift_DarwinFoundation1 | 131 | 131 | 0 |
| libswiftDarwin | 154 | 154 | 0 |
| libswiftCoreFoundation | 154 | 154 | 0 |
| libswiftDispatch | 743 | 743 | 0 |
| libswiftObjectiveC | 81 | 81 | 0 |
| libswiftUniformTypeIdentifiers | 627 | 627 | 0 |
| libswiftXPC | 537 | 537 | 0 |
| libswiftos | 744 | 744 | 0 |

## Tests
* Six programs built on the Mac (standard library, concurrency, regex, Dispatch, Darwin, Observation) print under darwinator,
  with our libraries and no Apple file, the same lines as on macOS.  The root needs our CoreFoundation and ICU (`tests/run.sh`).
* `uttype` and `os` print the same on macOS with our library as with Apple's.  So do `osmessages` (the format string and
  argument buffer of every interpolation, signposts, `OSAllocatedUnfairLock`, work groups), `osspi` (metrics, type layouts)
  and `uttypespi` (the underscored members and the coding), the last two built against the modules here.
* XPC: a launchd service and its client exchange Codable values and endpoints of anonymous listeners; all four pairs of
  Apple's library and ours print the same.  `xpcvalues` (the public interface) and `xpcspi` (exports outside it) print the
  same with either library, as does `additions` (Darwin, ObjectiveC and Dispatch names).
* The `os`, `UniformTypeIdentifiers` and `XPC` overlays are **not yet run under darwinator**: they need
  `UniformTypeIdentifiers.framework`, Swift `Foundation` or a launchd job there.

## Open
* `libswiftos` metrics: `libsystem`'s `_os_metric_*_create_impl` and `os_metric_dimensions_add` do not take the arguments
  Apple's library passes (group, label, dimensions, type, level, bins, interval, flags; dimensions, key, value).  They have
  to change there before a program's metrics work on FreeBSD.
* As Apple's: `%s` in `os_log` and `os_signpost` takes a Swift `String` (an `NSString`), never a C string, and mask
  annotations in such a format string are not recorded.
* `libswiftXPC`: peer requirements are passed to libxpc and have no test with signed peers; `XPCListener` rejects a peer by
  cancelling its connection.
* `libswiftUniformTypeIdentifiers`: the underscored members ask the framework's class for methods that our
  `UniformTypeIdentifiers.framework` does not have yet (`_constantIndex`, `_typeWithIdentifier:constantIndex:error:`,
  `_parentTypes` and the others in `overlays/uttype/shim.h`); encoding and decoding a `UTType` needs the first two.
* `libswiftCore` links CoreFoundation normally, where Apple delay-initialises it: with a delayed one a program that only retains
  Blocks crashes, because nothing has given the Block classes their methods.
* `UniformTypeIdentifiers` overlay needs Swift `Foundation` (`URL`, `URLResourceValues`), as Apple's does.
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
