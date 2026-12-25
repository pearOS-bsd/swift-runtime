# SPDX-License-Identifier: BSD-2-Clause
# Apple's libswiftCore brings CoreFoundation, Foundation and the ObjectiveC overlay into every Swift process.
# CoreFoundation is what gives Blocks their Objective-C methods.  Apple delay-initialises it; here it is a plain dependency, because
# a delayed one is not initialised until code calls into it, and a program that only retains Blocks then crashes (tests/dispatch).
# Foundation and the overlay are weak: a root without them still runs.
target_link_options(swiftCore PRIVATE
  "SHELL:-Xlinker -framework -Xlinker CoreFoundation"
  "SHELL:-Xlinker -weak_framework -Xlinker Foundation -Xlinker -upward_framework -Xlinker Foundation"
  "SHELL:-Xlinker -weak_library -Xlinker ${CMAKE_OSX_SYSROOT}/usr/lib/swift/libswiftObjectiveC.tbd -Xlinker -upward_library -Xlinker ${CMAKE_OSX_SYSROOT}/usr/lib/swift/libswiftObjectiveC.tbd")
