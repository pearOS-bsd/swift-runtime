// SPDX-License-Identifier: BSD-2-Clause
// Metrics (not in the public interface): counters, gauges and histograms on the os_metric objects of libsystem_trace.
@_implementationOnly import PearOSShims

public enum OSMetricUnit {
	case none
	case bytes
	case seconds
}

public enum OSMetricScale {
	case pico
	case nano
	case micro
	case milli
	case kilo
	case mega
	case giga
	case tera
	case none
	case custom(Int8)
}

public enum OSMetricType {
	case counter
	case gauge
	case histogram
}

@usableFromInline
internal enum OSMetricOperation {
	case add
	case subtract
	case set
	case reset
}

public enum OSMetricStatisticalLevel {
	case none
	case basic
	case detail
}

public enum OSMetricBinType {
	@available(*, unavailable)
	case logarithmic(base: UInt8)
	case interval(count: UInt8, interval: UInt32)
}

public struct OSMetricFlags: OptionSet {
	public let rawValue: UInt8
	public init(rawValue: UInt8) { self.rawValue = rawValue }
}

public struct OSMetricDimensions: ExpressibleByDictionaryLiteral {
	public let values: [(String, String)]

	public static let empty = OSMetricDimensions(values: [])

	public init(values: [(String, String)]) { self.values = values }
	public init(dictionaryLiteral elements: (String, String)...) { values = elements }

	// an os_metric_dimensions object for the pairs, retained; nil when there are none
	internal func create() -> UnsafeMutableRawPointer? {
		if values.isEmpty {
			return nil
		}
		let object = pear_metric_dimensions_create(UInt8(values.count))
		if let object = object {
			for (key, value) in values {
				pear_metric_dimensions_add(object, key, value)
			}
		}
		return object
	}
}

public struct OSMetricGroup {
	internal let subsystem: String
	internal let category: String
	internal let dimensions: OSMetricDimensions

	public static let `default` = OSMetricGroup()

	public init() {
		subsystem = ""
		category = ""
		dimensions = .empty
	}

	public init(subsystem: String, category: String, dimensions: OSMetricDimensions) {
		self.subsystem = subsystem
		self.category = category
		self.dimensions = dimensions
	}
}

public struct OSMetricBridge<Value> {
	internal let metric: AnyObject?

	internal init(kind: Int32, group: OSMetricGroup, label: String, dimensions: OSMetricDimensions, type: OSMetricType,
			level: OSMetricStatisticalLevel, bins: UInt8, interval: UInt32, flags: UInt8) {
		let groupDimensions = group.dimensions.create()
		let groupObject = pear_metric_group_create(group.subsystem, group.category, groupDimensions)
		pear_metric_release(groupDimensions)
		let own = dimensions.create()
		let typeValue: UInt8
		switch type {
		case .counter: typeValue = 0
		case .gauge: typeValue = 1
		case .histogram: typeValue = 2
		}
		let levelValue: UInt8
		switch level {
		case .none: levelValue = 0
		case .basic: levelValue = 1
		case .detail: levelValue = 2
		}
		let object = pear_metric_create(kind, groupObject, label, own, typeValue, levelValue, bins, interval, flags)
		pear_metric_release(own)
		pear_metric_release(groupObject)
		metric = object.map { Unmanaged<AnyObject>.fromOpaque($0).takeRetainedValue() }
	}

	internal var pointer: UnsafeMutableRawPointer? { metric.map { Unmanaged.passUnretained($0).toOpaque() } }


	public init(group: OSMetricGroup, label: String, dimensions: OSMetricDimensions, type: OSMetricType,
			level: OSMetricStatisticalLevel, bins: UInt8, interval: UInt32, flags: UInt8) where Value == Int64 {
		self.init(kind: 0, group: group, label: label, dimensions: dimensions, type: type, level: level, bins: bins,
			interval: interval, flags: flags)
	}
	@usableFromInline internal func emit(_ operation: OSMetricOperation, _ value: Int64, _ dso: UnsafeRawPointer) where Value == Int64 {
		guard let pointer = pointer else { return }
		pear_metric_int64_op(pointer, code(operation), value, dso)
	}

	public init(group: OSMetricGroup, label: String, dimensions: OSMetricDimensions, type: OSMetricType,
			level: OSMetricStatisticalLevel, bins: UInt8, interval: UInt32, flags: UInt8) where Value == UInt64 {
		self.init(kind: 1, group: group, label: label, dimensions: dimensions, type: type, level: level, bins: bins,
			interval: interval, flags: flags)
	}
	@usableFromInline internal func emit(_ operation: OSMetricOperation, _ value: UInt64, _ dso: UnsafeRawPointer) where Value == UInt64 {
		guard let pointer = pointer else { return }
		pear_metric_uint64_op(pointer, code(operation), value, dso)
	}

	public init(group: OSMetricGroup, label: String, dimensions: OSMetricDimensions, type: OSMetricType,
			level: OSMetricStatisticalLevel, bins: UInt8, interval: UInt32, flags: UInt8) where Value == Double {
		self.init(kind: 2, group: group, label: label, dimensions: dimensions, type: type, level: level, bins: bins,
			interval: interval, flags: flags)
	}
	@usableFromInline internal func emit(_ operation: OSMetricOperation, _ value: Double, _ dso: UnsafeRawPointer) where Value == Double {
		guard let pointer = pointer else { return }
		pear_metric_double_op(pointer, code(operation), value, dso)
	}

	public mutating func setUnit(to unit: OSMetricUnit) {
		guard let pointer = pointer else { return }
		let value: UInt8
		switch unit {
		case .none: value = 0
		case .bytes: value = 2
		case .seconds: value = 1
		}
		pear_metric_set_unit(pointer, value)
	}

	public mutating func setScale(to scale: OSMetricScale) {
		guard let pointer = pointer else { return }
		let power: Int8
		switch scale {
		case .pico: power = -12
		case .nano: power = -9
		case .micro: power = -6
		case .milli: power = -3
		case .kilo: power = 3
		case .mega: power = 6
		case .giga: power = 9
		case .tera: power = 12
		case .none: power = 0
		case .custom(let value): power = value
		}
		pear_metric_set_scale(pointer, power)
	}
}

// add, subtract and set are 0, 1 and 2; a reset sets the value
private func code(_ operation: OSMetricOperation) -> UInt8 {
	switch operation {
	case .add: return 0
	case .subtract: return 1
	default: return 2
	}
}

public struct OSMetricCounter<Value> {
	public var bridge: OSMetricBridge<Value>

	public init(type: Int64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			flags: OSMetricFlags) where Value == Int64 {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .counter, level: .none, bins: 0,
			interval: 0, flags: flags.rawValue)
	}

	public init(type: UInt64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			flags: OSMetricFlags) where Value == UInt64 {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .counter, level: .none, bins: 0,
			interval: 0, flags: flags.rawValue)
	}

	public init(type: Double.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			flags: OSMetricFlags) where Value == Double {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .counter, level: .none, bins: 0,
			interval: 0, flags: flags.rawValue)
	}
	public mutating func setUnit(to unit: OSMetricUnit) { bridge.setUnit(to: unit) }
	public mutating func setScale(to scale: OSMetricScale) { bridge.setScale(to: scale) }
}

public struct OSMetricGauge<Value> {
	public var bridge: OSMetricBridge<Value>

	public init(type: Int64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, flags: OSMetricFlags) where Value == Int64 {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .gauge, level: level, bins: 0,
			interval: 0, flags: flags.rawValue)
	}

	public init(type: UInt64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, flags: OSMetricFlags) where Value == UInt64 {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .gauge, level: level, bins: 0,
			interval: 0, flags: flags.rawValue)
	}

	public init(type: Double.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, flags: OSMetricFlags) where Value == Double {
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .gauge, level: level, bins: 0,
			interval: 0, flags: flags.rawValue)
	}
	public mutating func setUnit(to unit: OSMetricUnit) { bridge.setUnit(to: unit) }
	public mutating func setScale(to scale: OSMetricScale) { bridge.setScale(to: scale) }
}

public struct OSMetricHistogram<Value> {
	public var bridge: OSMetricBridge<Value>

	public init(type: Int64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, bins binType: OSMetricBinType, flags: OSMetricFlags) where Value == Int64 {
		var count: UInt8 = 0
		var width: UInt32 = 0
		if case .interval(let c, let w) = binType {
			(count, width) = (c, w)
		}
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .histogram, level: level,
			bins: count, interval: width, flags: flags.rawValue)
	}

	public init(type: UInt64.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, bins binType: OSMetricBinType, flags: OSMetricFlags) where Value == UInt64 {
		var count: UInt8 = 0
		var width: UInt32 = 0
		if case .interval(let c, let w) = binType {
			(count, width) = (c, w)
		}
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .histogram, level: level,
			bins: count, interval: width, flags: flags.rawValue)
	}

	public init(type: Double.Type, group: OSMetricGroup, label: String, extraDimensions: OSMetricDimensions,
			level: OSMetricStatisticalLevel, bins binType: OSMetricBinType, flags: OSMetricFlags) where Value == Double {
		var count: UInt8 = 0
		var width: UInt32 = 0
		if case .interval(let c, let w) = binType {
			(count, width) = (c, w)
		}
		bridge = OSMetricBridge(group: group, label: label, dimensions: extraDimensions, type: .histogram, level: level,
			bins: count, interval: width, flags: flags.rawValue)
	}
	public mutating func setUnit(to unit: OSMetricUnit) { bridge.setUnit(to: unit) }
	public mutating func setScale(to scale: OSMetricScale) { bridge.setScale(to: scale) }
}
