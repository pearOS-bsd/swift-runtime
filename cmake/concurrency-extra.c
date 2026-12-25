/* SPDX-License-Identifier: BSD-2-Clause */
/* swift_task_isCancelledWithFlags: Swift 6.4's task.isCancelled calls it (swift main, stdlib/public/Concurrency/Task.cpp).
   Flag 1 asks to ignore cancellation shields and scopes, which this runtime does not have: both answers are the task's. */
#include <stdbool.h>
#include <stdint.h>

__attribute__((swiftcall)) bool swift_task_isCancelled(void *task);

__attribute__((swiftcall, visibility("default"))) bool swift_task_isCancelledWithFlags(void *task, uint64_t flags) {
	(void)flags;
	return swift_task_isCancelled(task);
}
