// SPDX-License-Identifier: BSD-2-Clause
// errno and the Double functions libswift_DarwinFoundation1 exports under Swift names.
// (A double argument and result travel in the same register in both calling conventions.)

public var errno: Int32 {
	get { __error().pointee }
	set { __error().pointee = newValue }
}

@_silgen_name("cos") private func c_cos(_ x: Double) -> Double
public func cos(_ x: Double) -> Double { c_cos(x) }
@_silgen_name("sin") private func c_sin(_ x: Double) -> Double
public func sin(_ x: Double) -> Double { c_sin(x) }
@_silgen_name("exp") private func c_exp(_ x: Double) -> Double
public func exp(_ x: Double) -> Double { c_exp(x) }
@_silgen_name("log") private func c_log(_ x: Double) -> Double
public func log(_ x: Double) -> Double { c_log(x) }
@_silgen_name("exp2") private func c_exp2(_ x: Double) -> Double
public func exp2(_ x: Double) -> Double { c_exp2(x) }
@_silgen_name("log2") private func c_log2(_ x: Double) -> Double
public func log2(_ x: Double) -> Double { c_log2(x) }
@_silgen_name("log10") private func c_log10(_ x: Double) -> Double
public func log10(_ x: Double) -> Double { c_log10(x) }
@_silgen_name("rint") private func c_rint(_ x: Double) -> Double
public func rint(_ x: Double) -> Double { c_rint(x) }
@_silgen_name("nearbyint") private func c_nearbyint(_ x: Double) -> Double
public func nearbyint(_ x: Double) -> Double { c_nearbyint(x) }

public let M_PI = Double.pi
public let M_PI_2 = Double.pi / 2
public let M_PI_4 = Double.pi / 4
public let M_SQRT2 = 2.squareRoot()
public let M_SQRT1_2 = 0.5.squareRoot()
