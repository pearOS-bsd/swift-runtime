// SPDX-License-Identifier: BSD-2-Clause
// The Dispatch overlay (libswiftDispatch) on top of libdispatch.
import Darwin
import Dispatch

let q = DispatchQueue(label: "org.pearos.test.serial", qos: .userInitiated)
let g = DispatchGroup()
var sum = 0
for i in 1...100 { q.async(group: g) { sum += i } }
g.wait()
print("group", sum)
let c = DispatchQueue(label: "org.pearos.test.concurrent", attributes: .concurrent)
let s = DispatchSemaphore(value: 0)
let item = DispatchWorkItem { print("work item on", String(cString: __dispatch_queue_get_label(nil))); s.signal() }
c.async(execute: item)
print(s.wait(timeout: .now() + .seconds(5)) == .success)
q.asyncAfter(deadline: .now() + .milliseconds(30)) { print("after"); s.signal() }
s.wait()
print(q.sync { sum * 2 }, q.label)
let t = DispatchSource.makeTimerSource(queue: q)
var ticks = 0
t.schedule(deadline: .now(), repeating: .milliseconds(10))
t.setEventHandler { ticks += 1; if ticks == 3 { t.cancel(); s.signal() } }
t.resume()
s.wait()
print("ticks", ticks)
DispatchQueue.concurrentPerform(iterations: 8) { _ in }
let d = [UInt8]("pear".utf8).withUnsafeBytes { DispatchData(bytes: $0) }
print(d.count, Array(d), DispatchTimeInterval.seconds(2) == .milliseconds(2000))
DispatchQueue.global().async { DispatchQueue.main.async { print("main queue"); exit(0) } }
dispatchMain()
