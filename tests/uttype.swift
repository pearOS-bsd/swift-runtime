import Foundation
import UniformTypeIdentifiers

for t in [UTType.plainText, .png, .folder, .application, .swiftSource, .pdf] {
	print(t.identifier, t.preferredFilenameExtension ?? "-", t.preferredMIMEType ?? "-", t.conforms(to: .data), t.isDeclared, t.isPublic)
}
print(UTType(filenameExtension: "jpg")!.identifier, UTType(mimeType: "text/html")!.identifier, UTType("public.zip-archive")! == .zip)
print(UTType("no.such.type") == nil, UTType(filenameExtension: "zzqq")!.isDynamic)
print(UTType.png.supertypes.map { $0.identifier }.sorted())
print(UTType.types(tag: "txt", tagClass: .filenameExtension, conformingTo: nil).map { $0.identifier }.sorted())
print(UTType.json.tags[.filenameExtension] ?? [], UTType.jpeg.isSubtype(of: .image), UTType.image.isSupertype(of: .png))
print(URL(fileURLWithPath: "/tmp/a").appendingPathExtension(for: .png).path)
print(URL(fileURLWithPath: "/tmp").appendingPathComponent("b", conformingTo: .plainText).path)
let data = try JSONEncoder().encode(UTType.html)
// Apple also writes a "constantIndex" for its core types, so only the decoded value is compared
print(try JSONDecoder().decode(UTType.self, from: data))
let asReference = UTType.gif as UTTypeReference
print(asReference.identifier, (asReference as UTType) == .gif)
