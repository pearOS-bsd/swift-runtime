import Darwin

errno = 0
let f = fopen("/no/such/file", "r")
print(f == nil, errno == ENOENT, POSIXErrorCode(rawValue: ENOENT) == .ENOENT, MachErrorCode(rawValue: 0) != nil)
var x: Double = 1
x = cos(0) + sin(0) + exp(0) + log(1) + log2(8) + log10(100) + exp2(3) + rint(2.4) + nearbyint(2.6)
print(x, M_PI, M_SQRT2, Float.ulpOfOne == FLT_EPSILON, DBL_MAX == .greatestFiniteMagnitude)
var now = timeval()
gettimeofday(&now, nil)
print(now.tv_sec > 0, SIG_DFL == nil)
fputs("line\n", stdout)
print(open("/dev/null", O_RDONLY) >= 0, MAP_FAILED != nil)
var buffer = [CChar](repeating: 0, count: 16)
_ = buffer.withUnsafeMutableBufferPointer { b in withVaList([42]) { vsnprintf(b.baseAddress, 16, "%d", $0) } }
print(String(cString: buffer))
