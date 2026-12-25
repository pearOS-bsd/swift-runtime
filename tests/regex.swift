// SPDX-License-Identifier: BSD-2-Clause
// Regex literals and String processing (libswift_StringProcessing, libswift_RegexParser).
let line = "2026-12-25 pear: 42 apples, 7 kiwis"
if let m = line.firstMatch(of: /(\d{4})-(\d\d)-(\d\d)/) { print(m.1, m.2, m.3) }
print(line.matches(of: /\d+ [a-z]+/).map { String($0.0) })
print(line.replacing(/\s+/, with: "_"))
print(try! Regex("p(?<tail>ea)r").firstMatch(in: line)!["tail"]!.substring!)
print(line.split(separator: ", "), line.contains(/kiwi/), line.ranges(of: "a").count)
