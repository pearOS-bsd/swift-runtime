// The additions to the Darwin, ObjectiveC, Dispatch and CoreFoundation overlays: the same lines with either library.
import Darwin
import Foundation
import ObjectiveC

setvbuf(stdout, nil, _IONBF, 0)
var t = audit_token_t()
t.val = (1, 2, 3, 4, 5, 6, 7, 8)
var u = t
u.val.7 = 9
let json = String(data: try! JSONEncoder().encode(t), encoding: .utf8)!
print(json, try! JSONDecoder().decode(audit_token_t.self, from: Data(json.utf8)) == t, t == u, t.hashValue == t.hashValue)
print(INVALID_AUDIT_TOKEN_VALUE, KERNEL_AUDIT_TOKEN_VALUE)
print(POSIXErrorCode.EOPNOTSUPP.rawValue, POSIXErrorCode(rawValue: 102)! == .EOPNOTSUPP, POSIXErrorCode.ENOTSUP.rawValue)

class Base: NSObject {}
class PearOne: Base {}
class PearTwo: Base {}
print(objc_enumerateClasses(subclassing: Base.self).map { "\($0)" }.sorted())
print(objc_enumerateClasses(matchingNamePrefix: "additions.PearT").map { "\($0)" })

for v in [0, 1, 2, 4, 7, 8, 16, 32, 48, 0xf0000000] as [UInt] {
	print(DispatchSource.MemoryPressureEvent(rawValue: v).description, terminator: "; ")
}
print()
print(DispatchSerialQueue.Attributes.initiallyInactive.rawValue, DispatchConcurrentQueue.Attributes.initiallyInactive.rawValue)
let serial = DispatchSerialQueue(label: "serial", attributes: .initiallyInactive)
serial.activate()
print(serial.label, serial.isIsolatingCurrentContext() as Any, serial.sync { serial.isIsolatingCurrentContext() as Any })
let concurrent = DispatchConcurrentQueue(label: "concurrent", qos: .utility)
print(concurrent.label, concurrent.qos.qosClass == .utility, concurrent.asyncAndWait { 7 })
let loop = DispatchWorkloop(label: "loop", autoreleaseFrequency: .never)
let done = DispatchSemaphore(value: 0)
loop.async { print(loop.label); done.signal() }
done.wait()

actor Worker {
	let queue = DispatchSerialQueue(label: "worker")
	nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }
	func name() -> String {
		dispatchPrecondition(condition: .onQueue(queue))
		return "on the queue"
	}
}
let preferred = DispatchQueue(label: "preferred")
Task {
	print(await Worker().name())
	await withTaskExecutorPreference(preferred) { dispatchPrecondition(condition: .onQueue(preferred)) }
	print("preferred executor")
	exit(0)
}
dispatchMain()
