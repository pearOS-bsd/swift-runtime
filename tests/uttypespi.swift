// SPDX-License-Identifier: BSD-2-Clause
// The underscored members of UniformTypeIdentifiers and its coding.
import Foundation
import UniformTypeIdentifiers

func json<T: Encodable>(_ value: T) -> String {
	let e = JSONEncoder()
	e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
	do { return String(decoding: try e.encode(value), as: UTF8.self) } catch { return "error \(error)" }
}

func plist<T: Encodable>(_ value: T) -> String {
	let e = PropertyListEncoder()
	e.outputFormat = .xml
	do {
		let s = String(decoding: try e.encode(value), as: UTF8.self)
		return s.components(separatedBy: "<plist version=\"1.0\">").last!.replacingOccurrences(of: "\n", with: "")
			.replacingOccurrences(of: "\t", with: "")
	} catch { return "error \(error)" }
}

func decode<T: Decodable & CustomStringConvertible>(_ type: T.Type, _ s: String) -> String {
	do { return try JSONDecoder().decode(type, from: Data(s.utf8)).description } catch { return "error \(error)" }
}

struct Box: Codable { var type: UTType; var tag: UTTagClass }

let other = UTType("com.apple.mail.email")!
for t in [UTType.png, .data, .item, other, UTType(filenameExtension: "qqqzz")!] {
	print(json(t), json(Box(type: t, tag: .mimeType)))
	print(plist(t), plist([t]))
}
print(json(UTTagClass.mimeType), plist(UTTagClass.mimeType))
for s in [#"{"identifier":"public.png"}"#, #""public.png""#, #"{"identifier":"public.png","constantIndex":0}"#,
		#"{"identifier":"public.png","constantIndex":99999}"#, #"{"identifier":"com.example.nothing"}"#, "{}"] {
	print(s, "->", decode(UTType.self, s))
}

for t in [UTType.png, .folder, .application, .html, other] {
	print(t.identifier, t._isCoreType, t._isExported, t._isImported, t._isWildcard)
	print(" ", t._parentTypes.map { $0.identifier }, t._childTypes.map { $0.identifier }.sorted().prefix(8))
	print(" ", t._subtypes.count, t._kindString ?? "-", t._kindString(using: ["fr"]) ?? "-", t._localizedDescription(using: ["de"]) ?? "-")
	print(" ", t._kindStringDictionary.count, t._localizedDescriptionDictionary.count, t.referenceAccessoryURL?.path ?? "-")
	print(" ", t._preferredHFSTypeCode ?? 0, t._hfsTypeCodes, t._enclosureColor as Any, t._preferredEnclosureColor as Any, t._enclosureColors)
}
print(UTType(_identifier: "public.png", allowUndeclared: false)?.identifier ?? "-",
	UTType(_identifier: "com.example.nothing", allowUndeclared: false)?.identifier ?? "-",
	UTType(_identifier: "com.example.nothing", allowUndeclared: true)?.identifier ?? "-")
print(UTType(_hfsTypeCode: 0x50444620, conformingTo: .data)?.identifier ?? "-")
print(UTType(_rawBluetoothProductID: 0x200e, rawVendorID: 0x4c)?.identifier ?? "-")
print(UTType(_exportedAs: "com.example.exported", from: .main, conformingTo: .data).identifier,
	UTType(_importedAs: "com.example.imported", from: .main, conformingTo: nil).identifier)
let file = URL(fileURLWithPath: "/tmp/swoverlays.txt")
try "x".write(to: file, atomically: true, encoding: .utf8)
print(try UTType(_ofItemAt: file).identifier)
do { print(try UTType(_forPromiseFileAt: file).identifier) } catch { print("promise", (error as NSError).code) }
do { _ = try UTType(_ofItemAt: URL(fileURLWithPath: "/nothing/here")) } catch { print("missing", (error as NSError).code) }
print(UTType._types(identifiers: ["public.png", "public.jpeg", "no.such"]).map { "\($0.key)=\($0.value.identifier)" }.sorted())
print(UTType._namedConstants_UTCoreTypes.map { $0.identifier })
print(UTType._namedConstants_UTCoreTypesPriv.map { $0.identifier })

var seen = 0
UTType._enumerateAllDeclaredTypes { _, stop in seen += 1; stop = seen == 5 }
print("enumerated", seen)
struct Stop: Error {}
do { try UTType._enumerateAllDeclaredTypes { _, _ in throw Stop() } } catch { print("thrown", error) }

for color in [UTHardwareColor.rgb(1, 2, 3), .indexed(4)] {
	print(json(color), color)
	print(try JSONDecoder().decode(UTHardwareColor.self, from: JSONEncoder().encode(color)) == color)
	print(UTType(_deviceModelCode: "MacBookPro18,3", enclosureColor: color)?.identifier ?? "-")
}
print(UTType(_deviceModelCode: "MacBookPro18,3", enclosureColor: nil)?.identifier ?? "-",
	UTHardwareColor.currentEnclosureColor as Any)
