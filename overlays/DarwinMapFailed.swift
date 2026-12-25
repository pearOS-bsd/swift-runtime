// SPDX-License-Identifier: BSD-2-Clause
// What Apple's libswiftDarwin has beside the portable Platform sources.
@_exported import Darwin
@_exported import _Builtin_float
@_exported import _DarwinFoundation1
@_exported import _DarwinFoundation2
@_exported import _DarwinFoundation3

public let MAP_FAILED: UnsafeMutableRawPointer! = UnsafeMutableRawPointer(bitPattern: -1)
