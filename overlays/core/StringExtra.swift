// SPDX-License-Identifier: BSD-2-Clause
// Exports of Apple's libswiftCore that are not in the published sources.  The four properties are declared and written as the
// Swift.swiftinterface of the macOS SDK shows them (they are inlinable, so their bodies are public interface).
// _availabilityNextMajorVersion is the value Apple's library of macOS 26.7.2 returns when called.

extension _StringGuts {
  @inlinable public var _isSmall: Bool { return isSmall }

  @inlinable public var _smallCodeUnits: (UInt64, UInt64) { return asSmall.zeroTerminatedRawCodeUnits }

  @inlinable public var _isLargeZeroTerminatedContiguousUTF8: Bool { return !isSmall && _object.isFastZeroTerminated }

  @inlinable public var _largeContiguousUTF8CodeUnits: UnsafeBufferPointer<UInt8> { return unsafe _object.fastUTF8 }
}

@available(SwiftStdlib 5.1, *)
@usableFromInline
internal let _availabilityNextMajorVersion: (Int, Int, Int) = (11, 0, 0)
