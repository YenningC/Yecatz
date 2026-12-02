import Foundation

@main
struct CrocControllerTests {
    @MainActor
    static func waitUntil(_ predicate: () -> Bool) async throws {
        for _ in 0..<400 {
            if predicate() { return }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        fatalError("Timed out waiting for croc controller")
    }

    @MainActor
    static func main() async throws {
        precondition(CommandLine.arguments.count == 3, "binary and localhost relay required")
        let executable = URL(fileURLWithPath: CommandLine.arguments[1])
        let relay = CommandLine.arguments[2]
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("yecatz-controller-test-" + UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: root) }
        let sourceDir = root.appendingPathComponent("source")
        let destination = root.appendingPathComponent("received")
        try fm.createDirectory(at: sourceDir, withIntermediateDirectories: false)
        try fm.createDirectory(at: destination, withIntermediateDirectories: false)
        let source = sourceDir.appendingPathComponent("测试 hello $(not executed).txt")
        let content = Data(String(repeating: "Synthetic content only.\n", count: 8192).utf8)
        try content.write(to: source)

        precondition(CrocTransfer.validCode("00001234"))
        precondition(!CrocTransfer.validCode("１２３４５６７８"))
        let sender = CrocTransfer(executable: executable, relay: relay)
        let receiver = CrocTransfer(executable: executable, relay: relay)
        var messages = [String]()
        var delivered: URL?
        var generatedCode = ""
        sender.onNotice = { messages.append($0) }
        receiver.onNotice = { messages.append($0) }
        receiver.onReceived = { delivered = $0 }
        sender.onCode = { code in
            precondition(CrocTransfer.validCode(code))
            generatedCode = code
            receiver.receive(code: code, to: destination)
        }
        sender.prepareToSend()
        sender.send(sourceDir)
        precondition(sender.state == .ready, "directories must stay rejected")
        sender.send(source)
        try await waitUntil { sender.state == .idle && receiver.state == .idle }
        precondition(delivered != nil, "receiver did not publish a file")
        let receivedData = try Data(contentsOf: delivered!)
        precondition(receivedData == content)
        precondition(messages.contains("送到了。"), "sender must observe a real completion")
        precondition(sender.lastDiagnostic.isEmpty && receiver.lastDiagnostic.isEmpty)
        let initialContents = try fm.contentsOfDirectory(atPath: destination.path)
        precondition(initialContents.count == 1)

        // A program returning success without a transfer must never say delivered.
        let fake = CrocTransfer(executable: URL(fileURLWithPath: "/usr/bin/true"))
        var fakeMessages = [String]()
        fake.onNotice = { fakeMessages.append($0) }
        fake.prepareToSend(); fake.send(source)
        try await waitUntil { fake.state == .idle }
        precondition(!fakeMessages.contains("送到了。"))
        fake.receive(code: "00001234", to: destination)
        try await waitUntil { fake.state == .idle }
        let finalContents = try fm.contentsOfDirectory(atPath: destination.path)
        precondition(finalContents.count == 1, "failed receive must remove staging")

        // Cancellation must terminate the waiting child and not publish anything.
        sender.onCode = nil
        sender.prepareToSend(); sender.send(source)
        precondition(sender.state == .sending)
        sender.cancel()
        precondition(sender.state == .idle && sender.code.isEmpty)
        sender.shutdown(); receiver.shutdown(); fake.shutdown()
        precondition(!sender.lastDiagnostic.contains(generatedCode))

        let staging = root.appendingPathComponent("staging")
        try fm.createDirectory(at: staging, withIntermediateDirectories: false)
        try Data("do not replace".utf8).write(to: staging.appendingPathComponent(source.lastPathComponent))
        do {
            _ = try CrocTransfer.publishReceived(staging: staging, to: destination)
            fatalError("existing file replaced")
        } catch { }
        let unchanged = try Data(contentsOf: delivered!)
        precondition(unchanged == content)
        print("Swift croc controller: real relay delivery, directory rejection, false-success rejection, receive cleanup, cancellation and no-overwrite passed.")
    }
}
