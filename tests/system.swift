// SPDX-License-Identifier: BSD-2-Clause
// The Darwin family from Swift: files, processes, pipes, signals, threads, mmap, math.  Printed lines must equal Apple's.
import Darwin

let path = "/tmp/swift-system-test.\(getpid())"
let fd = open(path, O_CREAT | O_TRUNC | O_RDWR, 0o640)
print(fd >= 0, write(fd, "hello darwin\n", 13), lseek(fd, 0, SEEK_SET), fsync(fd))
var st = stat()
print(fstat(fd, &st), st.st_size, st.st_mode & S_IFMT == S_IFREG, st.st_mode & 0o777, st.st_nlink)
let map = mmap(nil, 13, PROT_READ, MAP_PRIVATE, fd, 0)!
print(map != MAP_FAILED, String(cString: map.assumingMemoryBound(to: CChar.self)).dropLast(), munmap(map, 13))
var sfs = statfs()
print(statfs("/tmp", &sfs), sfs.f_bsize > 0, access(path, R_OK), fcntl(fd, F_GETFL) & O_ACCMODE, fcntl(fd, F_FULLFSYNC))
print(chmod(path, 0o600), truncate(path, 5), stat(path, &st), st.st_size, rename(path, path + ".2"), unlink(path + ".2"), close(fd))
print(open("/no/such", O_RDONLY), errno == ENOENT, String(cString: strerror(errno)))
mkdir("/tmp/sd.\(getpid())", 0o700)
_ = creat("/tmp/sd.\(getpid())/one", 0o600)
if let d = opendir("/tmp/sd.\(getpid())") {
    var names: [String] = []
    while let e = readdir(d) { names.append(withUnsafeBytes(of: e.pointee.d_name) { String(cString: $0.baseAddress!.assumingMemoryBound(to: CChar.self)) }) }
    closedir(d); print(names.sorted())
}
unlink("/tmp/sd.\(getpid())/one"); print(rmdir("/tmp/sd.\(getpid())"))

var fds: [Int32] = [0, 0]
print(pipe(&fds))
var actions = posix_spawn_file_actions_t(bitPattern: 0)
posix_spawn_file_actions_init(&actions)
posix_spawn_file_actions_adddup2(&actions, fds[1], 1)
var pid = pid_t()
let me = CommandLine.arguments[0]
if CommandLine.arguments.count > 1 { print("child", CommandLine.arguments[1], getenv("PEAR").map { String(cString: $0) } ?? "-"); exit(3) }
var argv: [UnsafeMutablePointer<CChar>?] = [strdup(me), strdup("arg"), nil]
var envp: [UnsafeMutablePointer<CChar>?] = [strdup("PEAR=yes"), nil]
// the runner may need libraries inserted: the child gets the same
if let insert = getenv("DYLD_INSERT_LIBRARIES") { envp.insert(strdup("DYLD_INSERT_LIBRARIES=" + String(cString: insert)), at: 0) }
fflush(stdout)
print(posix_spawn(&pid, me, &actions, nil, &argv, &envp))
close(fds[1])
var buf = [UInt8](repeating: 0, count: 64)
var out: [UInt8] = []
while case let n = read(fds[0], &buf, 64), n > 0 { out += buf[0..<n] }
var status: Int32 = 0
print(waitpid(pid, &status, 0) == pid, (status >> 8) & 0xff, String(decoding: out, as: UTF8.self).split(separator: "\n"))

signal(SIGUSR1, SIG_IGN); print(raise(SIGUSR1))
signal(SIGUSR2, { n in _ = write(1, "got\n", 4) }); fflush(stdout); raise(SIGUSR2)
var set = sigset_t(); sigemptyset(&set); sigaddset(&set, SIGINT); print(sigismember(&set, SIGINT), sigismember(&set, SIGHUP))

var mutex = pthread_mutex_t(); pthread_mutex_init(&mutex, nil)
print(pthread_mutex_lock(&mutex), pthread_mutex_unlock(&mutex), pthread_main_np())
var lock = os_unfair_lock(); os_unfair_lock_lock(&lock); os_unfair_lock_unlock(&lock)
let sem = sem_open("/pear.\(getpid())", O_CREAT, 0o600, 1)
print(sem != SEM_FAILED, sem_wait(sem), sem_post(sem), sem_close(sem), sem_unlink("/pear.\(getpid())"))

var uts = utsname(); uname(&uts)
print(withUnsafeBytes(of: uts.sysname) { String(cString: $0.baseAddress!.assumingMemoryBound(to: CChar.self)) })
var ncpu: Int32 = 0, size = 4
print(sysctlbyname("hw.ncpu", &ncpu, &size, nil, 0), ncpu > 0, sysconf(_SC_PAGESIZE), getpagesize(), getuid() == geteuid())
var tb = mach_timebase_info_data_t(); mach_timebase_info(&tb)
let a = mach_absolute_time(); usleep(2000); print(tb.numer, tb.denom, mach_absolute_time() > a, mach_task_self_ != 0)
var t = time_t(0); var parts = Darwin.tm(); gmtime_r(&t, &parts); var s = [CChar](repeating: 0, count: 64)
strftime(&s, 64, "%Y-%m-%d %H:%M:%S %a", &parts); print(String(cString: s))
// gamma and Bessel functions are not exactly rounded in any libm: eight digits.  The sign of a NaN means nothing.
func r<T>(_ v: T) -> Double where T: BinaryFloatingPoint {
    let d = Double(v)
    if d.isNaN { return .nan }
    if d == 0 || !d.isFinite { return d }
    let scale = pow(10, 7 - floor(log10(abs(d))))
    return (d * scale).rounded() / scale
}
for x in [0.5, 1.5, 2.0, -3.25, 1e-10, 100.0] {
    let l: (Double, Int) = lgamma(x)
    print(sin(x), r(tan(x)),acos(x), tanh(x), expm1(x), log1p(x), cbrt(x), r(tgamma(x)), r(l.0),l.1, erf(x), pow(x, 2.5), fmod(x, 0.7), frexp(x), modf(x), remquo(x, 0.7).0, remquo(x, 0.7).1 % 8)  // C promises only three bits of the quotient
    print(sinf(Float(x)), sqrtf(Float(x)), atan2f(Float(x), 2), ilogb(x), ldexp(x, 3), nextafter(x, 0), r(j0(x)), r(y1(x)))
}
var bytes = [UInt8](repeating: 0, count: 32); arc4random_buf(&bytes, 32); print(bytes.contains { $0 != 0 }, arc4random_uniform(1), isatty(99))
