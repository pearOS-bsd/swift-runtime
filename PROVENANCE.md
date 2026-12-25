# Provenance

Nothing below is committed: `build.sh` fetches it into `upstream/` and refuses a different commit.  Nothing in a checkout is modified (changes of ours are `patches/`, applied to copies), except that
`Runtimes/Resync.cmake` of the Swift project copies its own standard library sources inside its checkout.

| folder | origin | tag | commit | what is used | licence |
|---|---|---|---|---|---|
| `swift` | github.com/swiftlang/swift | swift-6.3.3-RELEASE | 064859e41d68596f486c5d724401cb370f260409 | standard library, runtime, Concurrency, Synchronization, the `Runtimes/` CMake projects | Apache-2.0 with Runtime Library Exception |
| `swift-experimental-string-processing` | github.com/swiftlang/swift-experimental-string-processing | swift-6.3.3-RELEASE | efe8986824694c53fd5e94a4c634f20b3682baeb | `_RegexParser`, `_StringProcessing`, `RegexBuilder` | Apache-2.0 with Runtime Library Exception |
| `swift-5.3` | github.com/swiftlang/swift | swift-5.3.3-RELEASE | a51d2fefc70a41cf765853739c5037c182bdaad9 | `stdlib/public/Darwin/{Dispatch,ObjectiveC,CoreFoundation,CoreGraphics/CGFloat}` and their shim headers: the last published Darwin overlays | Apache-2.0 with Runtime Library Exception |

`build.sh` changes two lines of the generated `CGFloat.swift` in its work folder: it imports CoreFoundation instead of CoreGraphics
(which imports CoreFoundation) and marks the type as originally defined in CoreGraphics, as Apple's names show.

No file of Apple's is in this repository.  The Mac's SDK and libraries are used at build and test time only.
