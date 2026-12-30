// SPDX-License-Identifier: BSD-2-Clause
// The one declaration that <dispatch/swift_concurrency_private.h> (Apple open source) takes from <pthread/private.h>, which the
// SDK lacks.  Only the RemoteMirror library sees this folder (cmake/concurrency-extra.cmake).
#include <mach/mach.h>
#ifdef __cplusplus
extern "C"
#endif
mach_port_t _pthread_mach_thread_self_direct(void);
