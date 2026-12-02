import Foundation
import Darwin

/// Eight-digit file delivery using the upstream croc executable.
/// All callbacks and public methods run on the main actor.
@MainActor
final class CrocTransfer {
    enum State: String { case idle, ready, sending, receiving }
    private(set) var state: State = .idle
    private(set) var code = ""
    private(set) var lastDiagnostic = ""
    var acceptsFiles: Bool { state == .ready }
    var onState: ((State) -> Void)?
    var onNotice: ((String) -> Void)?
    var onCode: ((String) -> Void)?
    var onReceived: ((URL) -> Void)?

    private final class Job {
        let id = UUID()
        let process = Process()
        let config: URL
        let staging: URL?
        let destination: URL?
        let sending: Bool
        let emptySource: Bool
        let output = Pipe()
        let diagnostic = Diagnostic()
        init(config: URL, staging: URL?, destination: URL?, sending: Bool, emptySource: Bool) {
            self.config = config; self.staging = staging
            self.destination = destination; self.sending = sending; self.emptySource = emptySource
        }
        func cleanup() {
            try? FileManager.default.removeItem(at: config)
            if let staging { try? FileManager.default.removeItem(at: staging) }
        }
    }
    private final class Diagnostic: @unchecked Sendable {
        private let lock = NSLock()
        private var data = Data()
        func append(_ chunk: Data) {
            lock.lock(); defer { lock.unlock() }
            data.append(chunk)
            if data.count > 8192 { data = data.suffix(8192) }
        }
        func redacted(code: String) -> String {
            lock.lock(); defer { lock.unlock() }
            return String(decoding: data, as: UTF8.self).replacingOccurrences(of: code, with: "[CODE]")
        }
    }
    private var current: UUID?
    private var jobs: [UUID: Job] = [:]
    private let executable: URL?
    private let relay: String?

    init(executable: URL? = nil, relay: String? = nil) {
        self.executable = executable
        self.relay = relay ?? ProcessInfo.processInfo.environment["YECATZ_CROC_RELAY"]
    }

    static func validCode(_ value: String) -> Bool {
        value.utf8.count == 8 && value.utf8.allSatisfy { $0 >= 48 && $0 <= 57 }
    }

    static func regularFile(_ url: URL) -> Bool {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let type = attributes[.type] as? FileAttributeType else { return false }
        return type == .typeRegular
    }

    static func findExecutable(explicit: URL? = nil) -> URL? {
        let env = ProcessInfo.processInfo.environment
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        var candidates: [String?] = [explicit?.path, env["YECATZ_CROC_PATH"],
                          Bundle.main.resourceURL?.appendingPathComponent("croc").path,
                          root.appendingPathComponent("vendor/croc/macos-arm64/croc").path,
                          root.appendingPathComponent("vendor/croc/macos-x64/croc").path]
        candidates += (env["PATH"] ?? "").split(separator: ":").map { String($0) + "/croc" }
        candidates += ["/opt/homebrew/bin/croc", "/usr/local/bin/croc",
                       FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".local/bin/croc").path,
                       FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("go/bin/croc").path]
        return candidates.compactMap { $0 }.first {
            FileManager.default.isExecutableFile(atPath: $0) && regularFile(URL(fileURLWithPath: $0).resolvingSymlinksInPath())
        }.map { URL(fileURLWithPath: $0).resolvingSymlinksInPath() }
    }

    private func setState(_ next: State) { state = next; onState?(next) }
    private func available() -> URL? {
        let found = Self.findExecutable(explicit: executable)
        if found == nil { onNotice?("没有找到传文件组件 croc。请安装完整版本，或安装 croc 后重试。") }
        return found
    }

    func prepareToSend() {
        guard state == .idle, available() != nil else { return }
        code = ""; setState(.ready)
        onNotice?("把一个文件放进纸箱，我来送。")
    }

    func send(_ url: URL) {
        guard state == .ready else { return }
        guard url.isFileURL, Self.regularFile(url) else {
            onNotice?("这次只寄一个普通文件。文件夹可以先压缩。")
            return
        }
        guard let executable = available() else { setState(.idle); return }
        let code = String(format: "%08u", UInt32.random(in: 0..<100_000_000))
        start(executable: executable, code: code, source: url.standardizedFileURL, destination: nil)
    }

    func receive(code: String, to directory: URL) {
        guard state == .idle else { return }
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.validCode(code) else { onNotice?("连接码是 8 位数字。"); return }
        let directory = directory.resolvingSymlinksInPath().standardizedFileURL
        var isDirectory: ObjCBool = false
        guard directory.isFileURL, FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            onNotice?("请先选择一个保存文件夹。"); return
        }
        guard let executable = available() else { return }
        start(executable: executable, code: code, source: nil, destination: directory)
    }

    static func arguments(source: URL?, relay: String?) -> [String] {
        var args = ["--yes", "--ignore-stdin", "--disable-clipboard", "--local=false", "--overwrite=false", "--ask=false"]
        if let relay, !relay.isEmpty { args += ["--relay", relay, "--relay6", ""] }
        if let source { args += ["send", "--no-local", "--", source.path] }
        return args
    }

    static func sendCompleted(_ diagnostic: String, emptyFile: Bool = false) -> Bool {
        diagnostic.range(of: #"100%\s*\|"#, options: .regularExpression) != nil ||
        (emptyFile && diagnostic.contains("Sending '") && diagnostic.contains(" (0 B)"))
    }

    static func transferError(_ diagnostic: String) -> String {
        let text = diagnostic.lowercased()
        if ["flag provided but not defined", "unknown flag", "invalid flag", "need to set the environmental variable"].contains(where: text.contains) {
            return "传文件组件版本不兼容，请重新安装完整版本。"
        }
        if ["code is too short", "incorrect password", "pake", "authentication failed"].contains(where: text.contains) {
            return "连接码没有对上。核对 8 位数字后重试。"
        }
        if ["connect", "dial tcp", "no such host", "network", "timeout", "relay"].contains(where: text.contains) {
            return "暂时连不上中转。检查联网状态，或换个网络重试。"
        }
        return "没传成功。检查对方连接码、联网状态，或换个网络重试。"
    }

    private func start(executable: URL, code: String, source: URL?, destination: URL?) {
        let manager = FileManager.default
        let config = manager.temporaryDirectory.appendingPathComponent("yecatz-croc-config-" + UUID().uuidString, isDirectory: true)
        let staging = destination?.appendingPathComponent(".yecatz-incoming-" + UUID().uuidString, isDirectory: true)
        do {
            try manager.createDirectory(at: config, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            if let staging { try manager.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700]) }
        } catch {
            try? manager.removeItem(at: config)
            setState(.idle); onNotice?("无法准备保存位置，请检查文件夹权限。"); return
        }
        let emptySource = source.flatMap { try? manager.attributesOfItem(atPath: $0.path)[.size] as? NSNumber }?.int64Value == 0
        let job = Job(config: config, staging: staging, destination: destination, sending: source != nil, emptySource: emptySource)
        let process = job.process
        process.executableURL = executable
        process.arguments = Self.arguments(source: source, relay: relay)
        process.currentDirectoryURL = staging ?? source?.deletingLastPathComponent()
        var environment = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("CROC_") }
        environment["CROC_SECRET"] = code
        environment["CROC_CONFIG_DIR"] = config.path
        environment["XDG_CONFIG_HOME"] = config.path
        environment["CROC_NO_UPDATE_CHECK"] = "1"
        environment["NO_COLOR"] = "1"
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = job.output
        process.standardError = job.output
        job.output.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil }
            else { job.diagnostic.append(data) }
        }
        current = job.id; jobs[job.id] = job
        self.code = job.sending ? code : ""; lastDiagnostic = ""
        setState(job.sending ? .sending : .receiving)
        process.terminationHandler = { [weak self] _ in
            Task { @MainActor in
                guard let self else { job.cleanup(); return }
                self.finished(job, code: code)
            }
        }
        do {
            try process.run()
        } catch {
            process.terminationHandler = nil
            job.output.fileHandleForReading.readabilityHandler = nil
            jobs[job.id] = nil; current = nil; job.cleanup()
            self.code = ""; setState(.idle)
            onNotice?("传文件组件无法启动，请重新安装完整版本。")
            return
        }
        let jobID = job.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 30 * 60) { [weak self] in
            guard let self, self.current == jobID else { return }
            self.cancel(); self.onNotice?("等待太久了。重新寄一次吧。")
        }
        if job.sending { onCode?(code) }
    }

    /// Both entries are on the chosen destination volume. link() is atomic and
    /// fails with EEXIST rather than silently replacing a user's existing file.
    static func publishReceived(staging: URL, to destination: URL) throws -> URL {
        let files = try FileManager.default.contentsOfDirectory(at: staging, includingPropertiesForKeys: nil)
        guard files.count == 1, let file = files.first, regularFile(file),
              !file.lastPathComponent.contains("\\") else {
            throw NSError(domain: "YecatzTransfer", code: 1, userInfo: [NSLocalizedDescriptionKey: "这次只接收一个普通文件。文件夹和链接不支持。"])
        }
        let target = destination.appendingPathComponent(file.lastPathComponent)
        guard Darwin.link(file.path, target.path) == 0 else {
            let message = errno == EEXIST ? "保存位置已有同名文件，请换一个文件夹后重新接收。" : "文件已传来，但保存失败。请换个文件夹重试。"
            throw NSError(domain: "YecatzTransfer", code: Int(errno), userInfo: [NSLocalizedDescriptionKey: message])
        }
        try? FileManager.default.removeItem(at: file)
        return target
    }

    private func finished(_ job: Job, code: String) {
        job.process.terminationHandler = nil
        job.output.fileHandleForReading.readabilityHandler = nil
        job.diagnostic.append(job.output.fileHandleForReading.readDataToEndOfFile())
        jobs[job.id] = nil
        defer { job.cleanup() }
        guard current == job.id else { return }
        let diagnostic = job.diagnostic.redacted(code: code)
        lastDiagnostic = diagnostic
        var message = Self.transferError(diagnostic)
        if job.process.terminationReason == .exit && job.process.terminationStatus == 0 {
            if job.sending && Self.sendCompleted(diagnostic, emptyFile: job.emptySource) { message = "送到了。"; lastDiagnostic = "" }
            else if let staging = job.staging, let destination = job.destination {
                do {
                    let saved = try Self.publishReceived(staging: staging, to: destination)
                    message = "收到了：" + saved.lastPathComponent
                    lastDiagnostic = ""
                    onReceived?(saved)
                } catch { message = error.localizedDescription }
            }
        }
        current = nil; self.code = ""; setState(.idle); onNotice?(message)
    }

    func cancel() {
        let job = current.flatMap { jobs[$0] }
        current = nil; code = ""; setState(.idle)
        guard let job, job.process.isRunning else { return }
        job.process.terminate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, self.jobs[job.id] != nil, job.process.isRunning else { return }
            Darwin.kill(job.process.processIdentifier, SIGKILL)
        }
    }

    func shutdown() {
        cancel()
        for job in jobs.values {
            if job.process.isRunning {
                Darwin.kill(job.process.processIdentifier, SIGKILL)
                job.process.waitUntilExit()
            }
            job.process.terminationHandler = nil
            job.output.fileHandleForReading.readabilityHandler = nil
            job.cleanup()
        }
        jobs.removeAll()
    }
}
