# swift-runtime

The Swift libraries of `/usr/lib/swift` for pearOS: x86_64 macOS Mach-O files with Apple's install names and ABI, built from the
Swift project's sources (Apache-2.0 with the Runtime Library Exception).

    sh build.sh [WORK]                         # on macOS with the Command Line Tools of Swift 6.3; result: WORK/root/usr/lib/swift
    sh tools/exports.sh WORK/root/usr/lib/swift # export names against Apple's (dyld_info reads Apple's from the Mac's cache)
    sh tests/overlays.sh WORK/root/usr/lib/swift   # on the Mac: uttype, os and XPC programs, Apple's libraries against ours
    sh tests/expected.sh OUT                   # on the Mac: the test programs and what they print with Apple's libraries
    sh tools/package.sh WORK OUT               # on the Mac: the archive the image build installs (release swift-6.3.3)
    sh tests/freebsd.sh BUILT DEPS WORK [CACHE] # on a FreeBSD machine of your own: the CI job, with CACHE also with Apple's cache
    python3 tests/swiftsuite.py upstream/swift OUT            # on the Mac: the executable tests of Swift's own suite
    python3 tests/swiftsuite-run.py ROOT LIBS OUT             # on FreeBSD: the same products with our libraries

`build.sh` fetches the sources at pinned commits (`PROVENANCE.md`).  Core, Concurrency, StringProcessing and
Synchronization use the CMake projects of Swift's own `Runtimes/` folder; the Dispatch and ObjectiveC overlays come from
Apple's open source (libdispatch, objc4) and the CoreFoundation overlay from the Swift 5.3 sources, the last published (changes
of ours: `overlays/`, `cmake/`).  The `Darwin` family is cut as
Apple cuts it today, `_Builtin_float` and `Observation` come from the 6.3.3 sources.

`os`, `UniformTypeIdentifiers` and `XPC` have no published source.  Ours are written from the export names of Apple's libraries
and from what Apple's do when run (`overlays/`); no Apple file is in this repository.

## State (2026-12-30, Swift 6.3.3, against macOS 26.7.2)

| library | Apple's export names | ours of them | imported and missing (17 desktop programs, 5 applications) |
|---|---|---|---|
| libswiftCore | 14899 | 14899 | 0 |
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

The last 192 names of the core library were Apple's pre-specializations and a few `@usableFromInline` helpers
(`overlays/core/`).  `libswiftRemoteMirror` has its whole C interface (49 `swift_reflection_*` names); the other names Apple's
exports are internal C++ symbols.

## Tests
* Six programs built on the Mac (standard library, concurrency, regex, Dispatch, Darwin, Observation) print under darwinator,
  with our libraries and no Apple file, the same lines as on macOS.  The root needs our CoreFoundation and ICU (`tests/run.sh`).
* `stringregex`, `parallel` and `system` (Unicode and regex behaviour; actors, task groups, atomics and Observation under
  load; files, processes, signals and libm from Swift) print the same under darwinator as on macOS.  Gamma, Bessel and tan
  are compared to eight digits: our libm and Apple's differ in the last bits.
* Swift's own suite (`tests/swiftsuite.py`, weekly CI `suite.yml`; test/stdlib, test/Concurrency/Runtime,
  test/StringProcessing/Runtime, validation-test/stdlib of swift-6.3.3): 533 programs build on the Mac; 108 do not (they
  need Swift's Foundation, several source files or compiler internals).  Under darwinator, without Foundation, CoreGraphics
  and AppKit in the root, all programs that start behave as on macOS but one: `ManagedBuffer.isKnownUniquelyReferenced`,
  because `[NSArray new]` of our CoreFoundation is not Apple's immortal empty array.  About 45 programs need one of those
  three frameworks and were not compared.  The suite found one bug below the libraries: darwinator's psynch condition
  variables woke waiters that no signal was for (fixed; `darwinator/tests/c/cvbarrier.c`).  Programs whose output depends
  on the order in which tasks finish may differ from run to run.
* `uttype` and `os` print the same on macOS with our library as with Apple's.  So do `osmessages` (the format string and
  argument buffer of every interpolation, signposts, `OSAllocatedUnfairLock`, work groups), `osspi` (metrics, type layouts)
  and `uttypespi` (the underscored members and the coding), the last two built against the modules here.
* XPC: a launchd service and its client exchange Codable values and endpoints of anonymous listeners; all four pairs of
  Apple's library and ours print the same.  `xpcvalues` (the public interface) and `xpcspi` (exports outside it) print the
  same with either library, as does `additions` (Darwin, ObjectiveC and Dispatch names).
* FreeBSD with Apple's shared cache (`tests/cache.sh`): the six programs, `uttype`, `os` and `foundation` (Foundation,
  Combine, SwiftUI values) print with our libraries what they print with Apple's.  `plutil` and `dddiagnose` of the Mac too.
* `swift-inspect` of the Mac, with our `libswiftRemoteMirror`, on FreeBSD with Apple's cache (2026-12-30, by hand, private VM):
  all six `dump-*` commands exit 0 on another process; `dump-concurrency` prints the same lines as on macOS (addresses aside),
  `dump-conformance-cache` the same conformances.  It needed darwinator a2f8746.  Darwinator's `task_suspend` does not stop
  the threads, so a busy target can change while it is read.
* Booted image (boot logic of `iso`, 2026-12-25, private VM from the 2026-12-19 root, not an ISO): with
  `wsbsd_swift="own"` every Mach process maps our files from `/usr/lib/swift`; with `"mac"` none does; the desktop,
  Calculator, Weather and our Clock run in both.  Apple's Clock (Catalyst) fails with either runtime, not because of
  Swift: UIKitMacHelper asserts "_mainSceneIdentifier should have been set by now!" (see `iso` notes).
* XPC under darwinator: all four pairs print the Mac's 18 lines (the test's `launchd` must be the bootstrap one).

## In the image
`iso/tools/swift-runtime.sh` installs the release archive into `/usr/lib/swift` on amd64; the `wsbsd_macdeps` boot task puts that folder in
`DYLD_LIBRARY_PATH`; `pearos.conf` `wsbsd_swift="mac"` removes our files from the boot and the cache's copies are used.
The arm64 image skips the x86_64 archive at build time.

What cannot coexist with the shared cache:
* A file of `/usr/lib/swift` alone does not replace the cache's copy: dyld looks at the disk first only when a `DYLD_` path
  variable is set in the process.
* A library that lacks a name which a cache image imports must not replace Apple's (dyld sets the use to `0xBAD4007`).
  `tools/incomplete.sh` lists such libraries at packaging time and the image keeps them aside; today the list is empty.
* Any other file at a cache path (the ELF stand-ins of the frameworks) must move away, as `hide_elf` does.

## Open
* `libswiftos` metrics: `libsystem`'s metrics take Apple's arguments now (checked on macOS and, in C, on FreeBSD); the Swift
  programs have not been run there.  `os_workgroup_*` resolve from our libdispatch through libSystem (FreeBSD), but
  `os_workgroup_max_parallel_threads` answers 0: darwinator does not implement `bsdthread_ctl`'s parallelism query.
* As Apple's: `%s` in `os_log` and `os_signpost` takes a Swift `String` (an `NSString`), never a C string, and mask
  annotations in such a format string are not recorded.
* `libswiftXPC`: peer requirements are passed to libxpc and have no test with signed peers; `XPCListener` rejects a peer by
  cancelling its connection.
* `libswiftUniformTypeIdentifiers`: the framework built by the `SDK` repository (`build-uttype.sh`) has the underscored
  members; `tests/uttype.swift` prints the same on it as on Apple's (macOS), `tests/uttypespi.swift` differs in a few
  translated kind strings.  Not yet run on FreeBSD.
* `libswiftCore` links CoreFoundation normally, where Apple delay-initialises it: with a delayed one a program that only retains
  Blocks crashes, because nothing has given the Block classes their methods.
* `UniformTypeIdentifiers` overlay needs Swift `Foundation` (`URL`, `URLResourceValues`), as Apple's does.
* No ISO has been built with them yet; arm64 not built; the other libraries of `/usr/lib/swift` that programs of the
  sample do not import are not built (CompatibilitySpan, CreateML, IdentityLookup, MetricKit, Network, ShazamKit,
  SoundAnalysis, Virtualization).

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
