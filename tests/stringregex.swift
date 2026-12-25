// SPDX-License-Identifier: BSD-2-Clause
// Broad String, Unicode, collection and regex behaviour: printed lines must equal Apple's.
import RegexBuilder

let text = "Pear OS 26.11 — café, naïve, ǅ, 👨‍👩‍👧‍👦 🇷🇴 é"
print(text.count, text.unicodeScalars.count, text.utf16.count, text.utf8.count)
print(text.uppercased(), text.lowercased())
print("é" == "e\u{301}", "ß".uppercased(), "İ".lowercased().unicodeScalars.count)
for c in "a1 _é½Ⅻ\n🙂" {
    print(c.isLetter, c.isNumber, c.isWhitespace, c.isPunctuation, c.isSymbol, c.isHexDigit, c.wholeNumberValue ?? -1,
          c.unicodeScalars.first!.properties.generalCategory, c.unicodeScalars.first!.properties.name ?? "-",
          c.unicodeScalars.first!.properties.isEmoji)
}
print(["zeta", "Alpha", "éclair", "alpha", "Zeta", "e"].sorted())
print(String(255, radix: 16, uppercase: true), Int("-0x1f") as Int?, Int("7fff", radix: 16)!, Double("1e-3")!, Double("nan")!, Float("inf")!)
print(1.0 / 3, Float(1.0 / 3), 1e300 * 1e10, -0.0, 1e21, 123456789.123456789, UInt64.max, Int128.min, UInt128.max)
print(String(reflecting: "q\"uote\n"), String(describing: [1.5: "x"]), [Optional(1), nil], (1, "a", 2.0))
print("abcdef".dropFirst(2).prefix(3), "a,b,,c".split(separator: ",", omittingEmptySubsequences: false))
print("Hello".hasPrefix("He"), "Hello".hasSuffix("lo"), String("Hello".reversed()), "ab".padding)
extension String { var padding: String { String(repeating: "*", count: 3) + self } }

// regex: run-time and literal
let patterns = [#"(\d+)\.(\d+)"#, #"[[:alpha:]]+"#, #"\p{Emoji_Presentation}"#, #"(?i)pear|apple"#, #"\b\w{4}\b"#,
                #"(?<k>\w)\k<k>"#, #"a{2,3}+b?"#, #"(?=OS)OS"#, #"(?!x)c.é"#, #"\X"#, #"[^a-z\s]{3,}?"#, #"^Pear.*é$"#]
for p in patterns {
    do {
        let r = try Regex(p)
        print(p, text.matches(of: r).prefix(8).map { m in (0..<m.output.count).map { m.output[$0].substring.map(String.init) ?? "nil" }.joined(separator: "|") })
    } catch { print(p, "error", error) }
}
for bad in ["(", "[a-", "a**{", #"\k<none>"#, "(?<n>a)(?<n>b)"] {
    do { _ = try Regex(bad); print(bad, "accepted") } catch { print(bad, "error:", error) }
}
let builder = Regex {
    Capture { OneOrMore(.digit) } transform: { Int($0)! }
    "."
    TryCapture { Repeat(.digit, 1...3) } transform: { Int($0) }
    ZeroOrMore(.whitespace)
    Optionally { ChoiceOf { "—"; "-" } }
    Lookahead { One(.any) }
}
if let m = text.firstMatch(of: builder) { print(m.0, m.1 + m.2) }
let ref = Reference<Substring>()
if let m = "k=v;x=y".firstMatch(of: Regex { Capture(as: ref) { OneOrMore(.word) }; "="; OneOrMore(CharacterClass.anyOf("vy")) }) { print(m[ref]) }
print("k=v;x=y".split(separator: /;/), "aaa".replacing(/a/, with: "b", maxReplacements: 2),text.trimmingPrefix(/Pear\s+/).prefix(6))
print("abc".wholeMatch(of: /a.c/) != nil, "abc".prefixMatch(of: /b/) == nil, "ABC".contains(/abc/.ignoresCase()))
print("a\r\nb".firstMatch(of: /a.b/) != nil, "e\u{301}".wholeMatch(of: /./.matchingSemantics(.unicodeScalar)) == nil)

// collections and hashing-independent results
var d: [String: Int] = [:]
for w in "the pear the apple the fig".split(separator: " ") { d[String(w), default: 0] += 1 }
print(d.sorted { ($0.value, $0.key) > ($1.value, $1.key) }.map { "\($0.key)=\($0.value)" })
let s: Set = [5, 3, 9, 1]; print(s.sorted(), s.isSubset(of: 0..<10), s.intersection([3, 4]).sorted())
print(Array(stride(from: 0.0, through: 1.0, by: 0.25)), (1...10).lazy.filter { $0 % 2 == 0 }.map { $0 * $0 }.reduce(0, +))
print(Array(zip(1..., "abc")).map { "\($0.0)\($0.1)" }, [[1], [2, 3]].flatMap { $0 }.reversed().map { $0 })
var big = Array(0..<200_000); var g: UInt64 = 7
for i in stride(from: big.count - 1, to: 0, by: -1) { g = g &* 6364136223846793005 &+ 1; big.swapAt(i, Int(g >> 33) % (i + 1)) }
big.sort(); print(big.first!, big.last!, big.count, Dictionary(grouping: big, by: { $0 % 3 }).mapValues(\.count).sorted { $0.key < $1.key }.map(\.value))
let mirror = Mirror(reflecting: (x: 1, y: "two")); print(mirror.children.map { "\($0.label!):\($0.value)" })
struct P: CustomStringConvertible, Hashable { var a = 1; var description: String { "P\(a)" } }
class C { var v = [P()]; weak var me: C? }
dump(C()); print(type(of: P()), P.self, String(describing: C.self), MemoryLayout<P>.stride, _typeName(C.self, qualified: true))
