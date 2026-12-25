# SPDX-License-Identifier: BSD-2-Clause
# Apple's libswiftCore brings CoreFoundation, Foundation and the ObjectiveC overlay into every Swift process, initialised on first use.
# CoreFoundation is what gives Blocks their Objective-C methods.  Foundation and the overlay are weak here: a root without them still runs.
target_link_options(swiftCore PRIVATE
  "SHELL:-Xlinker -delay_framework -Xlinker CoreFoundation"
  "SHELL:-Xlinker -weak_framework -Xlinker Foundation -Xlinker -upward_framework -Xlinker Foundation"
  "SHELL:-Xlinker -weak_library -Xlinker ${CMAKE_OSX_SYSROOT}/usr/lib/swift/libswiftObjectiveC.tbd -Xlinker -upward_library -Xlinker ${CMAKE_OSX_SYSROOT}/usr/lib/swift/libswiftObjectiveC.tbd")
