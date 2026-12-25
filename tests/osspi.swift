// SPDX-License-Identifier: BSD-2-Clause
// What the os library exports without listing it in its interface: metrics.
import os

let group = OSMetricGroup(subsystem: "org.pearos.test", category: "metrics", dimensions: ["k": "v", "l": "w"])
var counter = OSMetricCounter(type: Int64.self, group: group, label: "counter", extraDimensions: .empty,
	flags: OSMetricFlags(rawValue: 0))
var gauge = OSMetricGauge(type: Double.self, group: .default, label: "gauge", extraDimensions: ["a": "b"], level: .basic,
	flags: OSMetricFlags(rawValue: 0))
var histogram = OSMetricHistogram(type: UInt64.self, group: group, label: "histogram", extraDimensions: .empty, level: .detail,
	bins: .interval(count: 4, interval: 10), flags: OSMetricFlags(rawValue: 0))
counter.setUnit(to: .bytes)
gauge.setScale(to: .milli)
gauge.setScale(to: .custom(2))
histogram.setUnit(to: .seconds)
histogram.setScale(to: .none)
print(OSMetricDimensions.empty.values.count, OSMetricDimensions(values: [("x", "y")]).values.count)
print(MemoryLayout<OSMetricGroup>.size, MemoryLayout<OSMetricBridge<Int64>>.size, MemoryLayout<OSMetricScale>.size,
	MemoryLayout<OSMetricBinType>.size, MemoryLayout<OSMetricDimensions>.size, MemoryLayout<OSMetricCounter<Double>>.size)
print(MemoryLayout<OSLogInterpolation>.size, MemoryLayout<OSLogMessage>.size, MemoryLayout<OSLogPrivacy>.size,
	MemoryLayout<OSLogIntegerFormatting>.size, MemoryLayout<OSLogFloatFormatting>.size, MemoryLayout<OSLogStringAlignment>.size)
print(MemoryLayout<OSSignpostID>.size, MemoryLayout<Logger>.size, MemoryLayout<OSSignposter>.size,
	MemoryLayout<OSSignpostAnimationBegin>.size, MemoryLayout<OSLogInt32ExtendedFormat>.size, MemoryLayout<OSLogPointerFormat>.size)
print(OSLogPrivacy.mail(.subject), OSLogPrivacy.mail(.attachmentFileName), "done")
