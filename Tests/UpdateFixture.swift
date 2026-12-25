import CryptoKit
import Foundation

// A distinct bundle identifier, a throwaway signing key and a loopback URL keep
// the integration test independent of production preferences and signing keys.
let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let plist = root.appendingPathComponent("Test.app/Contents/Info.plist")
let id = "local.perde.tests.updater." + UUID().uuidString
let feed = root.appendingPathComponent("fixture.xml")
let info = NSMutableDictionary(contentsOf: plist)!
let signer = Curve25519.Signing.PrivateKey()
info["SUPublicEDKey"] = signer.publicKey.rawRepresentation.base64EncodedString()
info["CFBundleIdentifier"] = id
info["SUFeedURL"] = CommandLine.arguments[2]
info["CFBundleVersion"] = "1"
info["CFBundleShortVersionString"] = "1.0"
let source = try String(contentsOfFile: "Dagitim/appcast.xml", encoding: .utf8)
let body = source.components(separatedBy: "<!-- sparkle-signatures:")[0]
    .replacingOccurrences(of: "local.perde.video", with: id)
    .replacingOccurrences(of: "https://raw.githubusercontent.com/", with: "https://example.invalid/")
let bytes = Data(body.utf8)
let signature = try signer.signature(for: bytes).base64EncodedString()
let signed = body + "<!-- sparkle-signatures:\nedSignature: \(signature)\nlength: \(bytes.count)\n-->"
try signed.write(to: feed, atomically: true, encoding: .utf8)
try info.write(to: plist)
