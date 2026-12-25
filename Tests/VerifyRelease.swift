import CryptoKit
import Foundation

// Verify the bytes actually served by GitHub using only the public key embedded in Perde.
let info = NSDictionary(contentsOfFile: "Info.plist")!
let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let key = try Curve25519.Signing.PublicKey(
    rawRepresentation: Data(base64Encoded: info["SUPublicEDKey"] as! String)!)
let xml = try Data(contentsOf: directory.appendingPathComponent("appcast.xml"))
let data = try Data(contentsOf: directory.appendingPathComponent("Perde-Mac.zip"), options: .mappedIfSafe)
let marker = xml.range(of: Data("<!-- sparkle-signatures:".utf8))!.lowerBound
let trailer = String(decoding: xml[marker...], as: UTF8.self)
let signature = trailer.components(separatedBy: "edSignature: ")[1].prefix(while: { !$0.isWhitespace })
guard key.isValidSignature(Data(base64Encoded: String(signature))!, for: xml.prefix(marker)) else {
    fatalError("Invalid feed signature")
}
let doc = try XMLDocument(data: xml)
func read(_ path: String) throws -> String {
    let result = try doc.nodes(forXPath: "/rss/channel/" + path)
    guard result.count == 1, let text = result.first?.stringValue else { throw CocoaError(.fileReadCorruptFile) }
    return text
}
let version = info["CFBundleShortVersionString"] as! String
let url = "https://raw.githubusercontent.com/CagilDisbudak/perde/refs/tags/v\(version)/Dagitim/Perde-Mac.zip"
guard try read("sparkle:bundleIdentifier") == info["CFBundleIdentifier"] as? String,
      try read("item/sparkle:version") == info["CFBundleVersion"] as? String,
      try read("item/sparkle:shortVersionString") == version,
      try read("item/enclosure/@url") == url,
      try read("item/enclosure/@length") == String(data.count),
      let archiveSignature = Data(base64Encoded: try read("item/enclosure/@sparkle:edSignature")),
      key.isValidSignature(archiveSignature, for: data),
      !key.isValidSignature(archiveSignature, for: data.dropLast()) else {
    fatalError("Invalid update")
}
print("PASS Perde \(version), signed feed and archive, truncated package rejected")
