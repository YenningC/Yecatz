// Run with macos/Updates.swift. The caller supplies a ZIP and its freshly extracted app.
import Foundation

@main struct VerifyMacRelease {
    static func main() throws {
        let args = CommandLine.arguments
        guard args.count == 4 else {
            throw MacUpdateInstaller.Failure(message: "Expected archive, extracted app path and platform release tag")
        }
        try UpdateZip.validate(Data(contentsOf: URL(fileURLWithPath: args[1]), options: .mappedIfSafe))
        let version = try MacUpdateInstaller.validateReplacement(URL(fileURLWithPath: args[2]), tag: args[3], expectedIdentifier: "local.suitcat.desktoppet")
        print("Validated package, architecture, signature and version", version)
    }
}
