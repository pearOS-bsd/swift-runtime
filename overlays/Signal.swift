// SPDX-License-Identifier: BSD-2-Clause
// libswift_DarwinFoundation3: the signal handler constants; fork is there only to be refused.
@_exported import _DarwinFoundation3
import _DarwinFoundation3._signal
@_exported import _DarwinFoundation3.pthread
import _DarwinFoundation3.unistd

public var SIG_DFL: sig_t? { nil }
public var SIG_IGN: sig_t { unsafeBitCast(1, to: sig_t.self) }
public var SIG_ERR: sig_t { unsafeBitCast(-1, to: sig_t.self) }
public var SIG_HOLD: sig_t { unsafeBitCast(5, to: sig_t.self) }

@available(*, unavailable, message: "Please use threads or posix_spawn*()")
public func fork() -> Int32 { fatalError() }

@available(*, unavailable, message: "Please use threads or posix_spawn*()")
public func vfork() -> Int32 { fatalError() }
