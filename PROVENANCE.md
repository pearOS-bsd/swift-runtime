# Provenance

Nothing below is committed: `build.sh` fetches it into `upstream/` and refuses a different commit.  Nothing in a checkout is modified (changes of ours are made to copies), except that
`Runtimes/Resync.cmake` of the Swift project copies its own standard library sources inside its checkout.

| folder | origin | tag | commit | what is used | licence |
|---|---|---|---|---|---|
| `swift` | github.com/swiftlang/swift | swift-6.3.3-RELEASE | 064859e41d68596f486c5d724401cb370f260409 | standard library, runtime, Concurrency, Synchronization, the `Runtimes/` CMake projects | Apache-2.0 with Runtime Library Exception |
| `swift-experimental-string-processing` | github.com/swiftlang/swift-experimental-string-processing | swift-6.3.3-RELEASE | efe8986824694c53fd5e94a4c634f20b3682baeb | `_RegexParser`, `_StringProcessing`, `RegexBuilder` | Apache-2.0 with Runtime Library Exception |
| `swift-5.3` | github.com/swiftlang/swift | swift-5.3.3-RELEASE | a51d2fefc70a41cf765853739c5037c182bdaad9 | `stdlib/public/Darwin/{CoreFoundation,CoreGraphics/CGFloat}`, their shim headers, and `stdlib/public/Platform/{Platform,TiocConstants,POSIXError,MachError}.swift`: the last published Darwin overlays | Apache-2.0 with Runtime Library Exception |
| `libdispatch` | github.com/apple-oss-distributions/libdispatch | libdispatch-1542.100.32 | 701f4d1a24ae9c6863901bbbb22624b7d1b87321 | `src/swift/`: the current Dispatch overlay; `xcodeconfig/libdispatch-swiftoverlay.aliases` | Apache-2.0 (with Runtime Library Exception in the Swift files) |
| `objc4` | github.com/apple-oss-distributions/objc4 | objc4-951.7 | ebfe77e64331034c867285a95d3ac205203291d5 | `ObjectiveC/ObjectiveC.swift`: the current ObjectiveC overlay; one struct of `runtime/objc-internal.h` | APSL 2.0 |

Changes `build.sh` makes to copies in its work folder: `CGFloat.swift` imports CoreFoundation instead of CoreGraphics (which
imports CoreFoundation) and its type and extensions are marked as originally defined in CoreGraphics; `overlays/darwin_split.py`
cuts `Platform.swift` as Apple now splits the Darwin module; `POSIXError.swift` gets the case `_EOPNOTSUPP_UNIX2003` and the property
`EOPNOTSUPP`.  The private declarations Apple's Dispatch and ObjectiveC overlays import are ours or cut at build time
(`overlays/private/`).

Everything in `overlays/` and `cmake/` is ours (BSD-2-Clause).  `overlays/core/` adds to libswiftCore what Apple's exports and the
sources do not: the declarations follow the `Swift.swiftinterface` of the macOS SDK (no file of it is copied), one C call was
decompiled from Apple's library.  The `os`, `XPC` and `UniformTypeIdentifiers` overlays were written
from the export names of Apple's libraries, the public API they describe, and observation of what Apple's libraries do on macOS
26.7.2: the XPC `Codable` message layout from the dictionaries a launchd service received (`tests/xpc.swift` checks it against
Apple's both ways), the behaviour of `XPCDictionary`, `XPCArray`, sessions, listeners and error messages from the programs
`tests/xpcvalues.swift` and `tests/xpcspi.swift` run with Apple's library, the UniformTypeIdentifiers constants from the identifiers printed by a program linked to Apple's library.  The `os` overlay
declares what Apple's public interface declares, with the same attributes (that is the ABI), in code written here.  The design
of the interpolation types is that of the published prototype `stdlib/private/OSLog` of the Swift project (Apache-2.0 with
Runtime Library Exception); the inlinable bodies, which are part of the ABI, do step by step what the interface shows Apple's
to do.  What the interface does not show (metrics, the C entry points and the argument buffer, hardware colours, coding) comes from
disassembling Apple's libraries and from running them (`tests/osmessages.swift`, `tests/osspi.swift`, `tests/uttypespi.swift`).
The treatment of `%s` and `%m` in the argument encoder follows what the published overlay of Swift 5.0
(`stdlib/public/SDK/os/format.m`, Apache-2.0) did and Apple's library still does; no code of it is copied.

No file of Apple's is in this repository.  The Mac's SDK and libraries are used at build and test time only.
