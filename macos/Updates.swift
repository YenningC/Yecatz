import Foundation
import CryptoKit
import Darwin

struct ReleaseVersion: Comparable {
    let components: [Int]

    init?(_ value: String) {
        var text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasSuffix("_M") { text = String(text.dropLast(2)) }
        if text.hasPrefix("v") || text.hasPrefix("V") { text.removeFirst() }
        let pieces = text.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(pieces.count),
              pieces.allSatisfy({ !$0.isEmpty && $0.allSatisfy({ $0 >= "0" && $0 <= "9" }) }),
              pieces.allSatisfy({ Int($0) != nil }) else { return nil }
        components = pieces.map { Int($0)! }
    }

    static func macTag(_ value: String) -> Self? {
        guard value.hasSuffix("_M"), let version = Self(value), version.components.count == 3 else { return nil }
        return version
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        for index in 0..<max(lhs.components.count, rhs.components.count) {
            let left = index < lhs.components.count ? lhs.components[index] : 0
            let right = index < rhs.components.count ? rhs.components[index] : 0
            if left != right { return left < right }
        }
        return false
    }

    static func == (lhs: Self, rhs: Self) -> Bool { !(lhs < rhs) && !(rhs < lhs) }
}

struct GitHubUpdateChecker {
    struct Asset: Decodable {
        let name: String
        let browser_download_url: URL
        let size: Int64
        let digest: String?
        let id: Int64?
        let url: URL?

        init(name: String, browser_download_url: URL, size: Int64, digest: String?, id: Int64? = nil, url: URL? = nil) {
            self.name = name; self.browser_download_url = browser_download_url
            self.size = size; self.digest = digest; self.id = id; self.url = url
        }
    }

    struct Release: Decodable {
        let tag_name: String
        let html_url: URL
        let draft: Bool
        let prerelease: Bool
        let assets: [Asset]
    }

    struct Update {
        let release: Release
        let asset: Asset
        let apiDownloadURL: URL?
    }

    enum Result {
        case update(Update)
        case current
        case noCompatibleRelease(latest: String?)
    }

    enum Failure: LocalizedError {
        case unavailable, invalidRelease, rateLimited
        var errorDescription: String? {
            switch self {
            case .unavailable: return "无法连接 GitHub 更新服务，请稍后重试。"
            case .invalidRelease: return "发布信息或当前版本号无效。"
            case .rateLimited: return "GitHub 请求次数已达上限，请稍后重试。"
            }
        }
    }

    #if arch(arm64)
    static let assetName = "Yecatz-macOS-arm64.zip"
    static let architecture = "arm64"
    #else
    static let assetName = "Yecatz-macOS-x64.zip"
    static let architecture = "x86_64"
    #endif

    let owner: String
    let repository: String
    var session = URLSession.shared

    func candidate(_ release: Release) -> Update? {
        guard !release.draft, !release.prerelease,
              ReleaseVersion.macTag(release.tag_name) != nil,
              release.html_url.scheme == "https", release.html_url.host?.lowercased() == "github.com",
              release.html_url.path.lowercased() == "/\(owner)/\(repository)/releases/tag/\(release.tag_name)".lowercased() else { return nil }
        let name = Self.assetName
        guard let asset = release.assets.first(where: { $0.name == name }),
              asset.size > 0, asset.size <= 512 * 1024 * 1024,
              asset.browser_download_url.scheme == "https",
              asset.browser_download_url.host?.lowercased() == "github.com",
              asset.browser_download_url.path.lowercased() == "/\(owner)/\(repository)/releases/download/\(release.tag_name)/\(name)".lowercased() else { return nil }
        var apiURL: URL?
        if let id = asset.id, id > 0, let url = asset.url,
           url.scheme == "https", url.host?.lowercased() == "api.github.com",
           url.user == nil, url.password == nil, url.port == nil, url.query == nil, url.fragment == nil,
           url.path.lowercased() == "/repos/\(owner)/\(repository)/releases/assets/\(id)".lowercased() {
            apiURL = url
        }
        return Update(release: release, asset: asset, apiDownloadURL: apiURL)
    }

    func check(current: String) async throws -> Result {
        guard let installed = ReleaseVersion(current) else { throw Failure.invalidRelease }
        var page = 1
        var best: Update?
        var latest: String?
        while true {
            var components = URLComponents(string: "https://api.github.com")!
            components.path = "/repos/\(owner)/\(repository)/releases"
            components.queryItems = [URLQueryItem(name: "per_page", value: "100"), URLQueryItem(name: "page", value: String(page))]
            var request = URLRequest(url: components.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("Yecatz/\(current)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw Failure.unavailable }
            if response.statusCode == 403 || response.statusCode == 429 { throw Failure.rateLimited }
            guard response.statusCode == 200 else { throw Failure.unavailable }
            let releases = try JSONDecoder().decode([Release].self, from: data)
            for release in releases {
                if !release.draft && !release.prerelease, let v = ReleaseVersion.macTag(release.tag_name),
                   latest == nil || v > ReleaseVersion.macTag(latest!)! { latest = release.tag_name }
                guard let update = candidate(release), let version = ReleaseVersion.macTag(release.tag_name), version > installed else { continue }
                if best == nil || version > ReleaseVersion.macTag(best!.release.tag_name)! { best = update }
            }
            if releases.count < 100 { break }
            page += 1
            guard page <= 50 else { throw Failure.unavailable }
        }
        if let best { return .update(best) }
        guard let latest, ReleaseVersion.macTag(latest)! <= installed else { return .noCompatibleRelease(latest: latest) }
        return .current
    }
}

enum MacUpdateInstaller {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    private struct Transaction: Codable {
        let target: String
        let version: String
        let token: String
    }

    // A separate process retains the old app until its replacement acknowledges launch.
    // Process arguments carry paths without interpolating them into shell source.
    private static let helper = #"""
    #!/bin/sh
    set -u
    target=$1
    stage=$2
    old_pid=$3
    token=$4
    swap="$stage/yecatz-update-swap"
    replacement="$stage/unpacked/Yecatz.app"
    new_pid=
    old_exited=0
    old_identity=
    replacement_identity=
    success=0

    finish() {
        if [ "$success" -eq 0 ] && [ -n "$old_identity" ] &&
            [ "$(/usr/bin/stat -f '%d:%i' "$replacement" 2>/dev/null)" = "$old_identity" ]; then
            if [ -n "$new_pid" ]; then
                kill "$new_pid" 2>/dev/null || true
                attempts=0
                while kill -0 "$new_pid" 2>/dev/null && [ "$attempts" -lt 10 ]; do
                    sleep 1
                    attempts=$((attempts + 1))
                done
                if kill -0 "$new_pid" 2>/dev/null; then
                    kill -9 "$new_pid" 2>/dev/null || true
                fi
            fi
            if [ "$(/usr/bin/stat -f '%d:%i' "$target" 2>/dev/null)" = "$replacement_identity" ] &&
                "$swap" "$target" "$replacement" >> "$stage/launch.log" 2>&1; then
                /bin/mv "$replacement" "$stage/failed.app" || true
                printf '%s\n' '新版未能完成启动，已恢复旧版本。更新文件保留在此目录供排查。' > "$stage/failure.txt"
                /usr/bin/open -n "$target" --args --yecatz-update-error "$stage" </dev/null
            else
                printf '%s\n' '无法自动恢复旧版本。旧应用保存在此目录的 unpacked/Yecatz.app。' > "$stage/failure.txt"
            fi
        elif [ "$success" -eq 0 ] && [ "$old_exited" -eq 1 ] && [ -d "$target" ]; then
            printf '%s\n' '无法替换当前应用，已重新打开旧版本。请检查应用目录权限后重试。' > "$stage/failure.txt"
            /usr/bin/open -n "$target" --args --yecatz-update-error "$stage" </dev/null
        fi
    }
    trap finish EXIT
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "$token" > "$stage/helper-ready" || exit 1
    attempts=0
    while kill -0 "$old_pid" 2>/dev/null; do
        attempts=$((attempts + 1))
        if [ "$attempts" -ge 60 ]; then
            printf '%s\n' '旧版进程未能退出，已取消安装。' > "$stage/failure.txt"
            exit 1
        fi
        sleep 1
    done
    old_exited=1
    old_identity=$(/usr/bin/stat -f '%d:%i' "$target") || exit 1
    replacement_identity=$(/usr/bin/stat -f '%d:%i' "$replacement") || exit 1
    # The staged slot holds the original bundle after a successful exchange.
    "$swap" "$target" "$replacement" >> "$stage/launch.log" 2>&1 || exit 1
    "$target/Contents/MacOS/Yecatz" --yecatz-update-ready "$stage" --yecatz-update-token "$token" </dev/null >> "$stage/launch.log" 2>&1 &
    new_pid=$!
    attempts=0
    while kill -0 "$new_pid" 2>/dev/null && [ "$attempts" -lt 90 ]; do
        if [ -f "$stage/ready" ] && [ "$(/bin/cat "$stage/ready")" = "$token" ]; then
            sleep 2
            kill -0 "$new_pid" 2>/dev/null || break
            success=1
            /bin/rm -rf "$stage"
            exit 0
        fi
        attempts=$((attempts + 1))
        sleep 1
    done
    exit 1
    """#

    private static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0, let text = String(data: output, encoding: .utf8) else {
            throw Failure(message: "更新包验证失败，当前应用已保留。")
        }
        return text
    }

    private static func acquireLock(_ lock: URL) throws -> FileHandle {
        let fd = Darwin.open(lock.path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { throw Failure(message: "无法打开更新锁，请检查应用目录权限。") }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            let busy = errno == EWOULDBLOCK
            Darwin.close(fd)
            throw Failure(message: busy ? "已有更新任务正在运行。请等待它完成后重试。" : "无法锁定更新目录。")
        }
        return FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    }

    // The asset API is a second official route to the same release bytes. Some
    // networks cannot reach github.com/download reliably but can reach this API.
    static func downloadPackage(
        _ update: GitHubUpdateChecker.Update,
        fetch: (URLRequest) async throws -> (URL, URLResponse) = { try await URLSession.shared.download(for: $0) }
    ) async throws -> URL {
        let routes = [update.apiDownloadURL, update.asset.browser_download_url].compactMap { $0 }
        var lastError: Error = Failure(message: "更新包下载失败，请重试。")
        for url in routes {
            var temporary: URL?
            do {
                var request = URLRequest(url: url, timeoutInterval: 120)
                request.setValue("Yecatz-Updater", forHTTPHeaderField: "User-Agent")
                let isAPI = url == update.apiDownloadURL
                if isAPI { request.setValue("application/octet-stream", forHTTPHeaderField: "Accept") }
                let (file, response) = try await fetch(request)
                temporary = file
                guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                      let finalURL = http.url, finalURL.scheme == "https",
                      (["github.com", "release-assets.githubusercontent.com", "objects.githubusercontent.com"].contains(finalURL.host?.lowercased() ?? "")
                       || (isAPI && finalURL == url && http.mimeType?.lowercased() == "application/octet-stream")),
                      http.mimeType?.lowercased() != "application/json",
                      let size = try FileManager.default.attributesOfItem(atPath: file.path)[.size] as? NSNumber,
                      size.int64Value == update.asset.size else {
                    throw Failure(message: "更新包下载不完整，请重试。")
                }
                if let digest = update.asset.digest {
                    let handle = try FileHandle(forReadingFrom: file)
                    defer { try? handle.close() }
                    var hash = SHA256()
                    while let chunk = try handle.read(upToCount: 1024 * 1024), !chunk.isEmpty { hash.update(data: chunk) }
                    let actual = "sha256:" + hash.finalize().map { String(format: "%02x", $0) }.joined()
                    guard digest.lowercased() == actual else { throw Failure(message: "更新包校验值不匹配，请重试。") }
                }
                return file
            } catch {
                if let temporary { try? FileManager.default.removeItem(at: temporary) }
                lastError = error
            }
        }
        throw lastError
    }

    static func validateReplacement(_ replacement: URL, tag: String, expectedIdentifier: String) throws -> String {
        guard let bundle = Bundle(url: replacement), bundle.bundleIdentifier == expectedIdentifier,
              bundle.object(forInfoDictionaryKey: "CFBundleExecutable") as? String == "Yecatz",
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              ReleaseVersion(version) == ReleaseVersion.macTag(tag),
              FileManager.default.isExecutableFile(atPath: replacement.appendingPathComponent("Contents/MacOS/Yecatz").path) else {
            throw Failure(message: "更新包的应用标识或版本与发布标签不一致。")
        }
        _ = try run("/usr/bin/lipo", [replacement.appendingPathComponent("Contents/MacOS/Yecatz").path,
                                      "-verify_arch", GitHubUpdateChecker.architecture])
        _ = try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", replacement.path])
        return version
    }

    static func install(_ update: GitHubUpdateChecker.Update) async throws {
        let manager = FileManager.default
        let target = Bundle.main.bundleURL.standardizedFileURL
        let parent = target.deletingLastPathComponent()
        guard target.pathExtension == "app", target.resolvingSymlinksInPath() == target,
              !target.path.contains("/AppTranslocation/"), manager.isWritableFile(atPath: parent.path) else {
            throw Failure(message: "请先将 Yecatz.app 移到可写的应用目录，再运行更新。")
        }
        let stage = parent.appendingPathComponent(".Yecatz-update-\(UUID().uuidString)", isDirectory: true)
        let lock = try acquireLock(parent.appendingPathComponent(".\(target.lastPathComponent).update-lockfile"))
        defer { try? lock.close() }
        var handedOff = false
        defer {
            if !handedOff { try? manager.removeItem(at: stage) }
        }
        try manager.createDirectory(at: stage, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let temporary = try await downloadPackage(update)
        defer { try? manager.removeItem(at: temporary) }
        let archive = stage.appendingPathComponent("release.zip")
        try manager.moveItem(at: temporary, to: archive)
        try UpdateZip.validate(try Data(contentsOf: archive, options: .mappedIfSafe))
        let members = try run("/usr/bin/unzip", ["-Z1", archive.path]).split(separator: "\n", omittingEmptySubsequences: true)
        guard !members.isEmpty, members.count < 100_000,
              members.allSatisfy({ member in
                  let path = String(member)
                  let parts = path.split(separator: "/", omittingEmptySubsequences: false)
                  return !path.contains("\\") && !path.contains("\r") && !parts.contains("..") && !parts.contains(".")
                      && (parts.first == "Yecatz.app" || parts.first == "__MACOSX")
              }) else { throw Failure(message: "更新包包含无效路径。") }
        let listing = try run("/usr/bin/unzip", ["-Z", "-l", archive.path])
        guard !listing.split(separator: "\n").contains(where: { $0.hasPrefix("l") }) else {
            throw Failure(message: "更新包包含不受支持的符号链接。")
        }
        let unpacked = stage.appendingPathComponent("unpacked", isDirectory: true)
        try manager.createDirectory(at: unpacked, withIntermediateDirectories: false)
        _ = try run("/usr/bin/ditto", ["-x", "-k", archive.path, unpacked.path])
        let replacement = unpacked.appendingPathComponent("Yecatz.app", isDirectory: true)
        guard let identifier = Bundle.main.bundleIdentifier else { throw Failure(message: "当前应用标识无效。") }
        let version = try validateReplacement(replacement, tag: update.release.tag_name, expectedIdentifier: identifier)
        let token = UUID().uuidString
        try backupUserData(target: target, token: token)
        let transaction = Transaction(target: target.path, version: version, token: token)
        try JSONEncoder().encode(transaction).write(to: stage.appendingPathComponent("transaction.json"), options: .atomic)
        guard let swap = Bundle.main.url(forResource: "yecatz-update-swap", withExtension: nil),
              manager.isExecutableFile(atPath: swap.path) else {
            throw Failure(message: "应用缺少更新工具，请从 GitHub 手动安装完整发行包。")
        }
        try manager.copyItem(at: swap, to: stage.appendingPathComponent("yecatz-update-swap"))
        let script = stage.appendingPathComponent("install.sh")
        try helper.write(to: script, atomically: true, encoding: .utf8)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [script.path, target.path, stage.path, String(ProcessInfo.processInfo.processIdentifier), token]
        // The installer inherits the lock descriptor. Closing the app or installer releases it.
        process.standardInput = lock
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        defer {
            if !handedOff && process.isRunning {
                process.terminate()
                process.waitUntilExit()
            }
        }
        var helperReady = false
        for _ in 0..<50 {
            let marker = try? String(contentsOf: stage.appendingPathComponent("helper-ready"), encoding: .utf8)
            if process.isRunning && marker?.trimmingCharacters(in: .whitespacesAndNewlines) == token {
                helperReady = true
                break
            }
            if !process.isRunning { break }
            try await Task.sleep(nanoseconds: 100_000_000)
        }
        guard helperReady else {
            throw Failure(message: "无法启动更新安装程序，当前应用已保留。")
        }
        handedOff = true
    }

    static func backupUserData(target: URL, token: String, supportDirectory: URL? = nil) throws {
        let fm = FileManager.default
        let support = supportDirectory ?? fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Yecatz")
        let backup = support.appendingPathComponent("UpdateBackups/\(token)")
        try fm.createDirectory(at: backup, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        for item in try fm.contentsOfDirectory(at: support, includingPropertiesForKeys: [.isSymbolicLinkKey]) {
            guard !["UpdateBackups", "Updates"].contains(item.lastPathComponent) else { continue }
            guard !(try item.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink ?? false) else { continue }
            try fm.copyItem(at: item, to: backup.appendingPathComponent(item.lastPathComponent))
        }
        // Legacy versions may keep memory beside the app. Preserve it without replacing
        // a newer user-owned memory file in Application Support.
        let adjacent = target.deletingLastPathComponent().appendingPathComponent("memory.md")
        if fm.fileExists(atPath: adjacent.path) {
            try fm.copyItem(at: adjacent, to: backup.appendingPathComponent("adjacent-memory.md"))
            let stable = support.appendingPathComponent("memory.md")
            if !fm.fileExists(atPath: stable.path) { try fm.copyItem(at: adjacent, to: stable) }
        }
        if let identifier = Bundle.main.bundleIdentifier, let prefs = UserDefaults.standard.persistentDomain(forName: identifier) {
            try PropertyListSerialization.data(fromPropertyList: prefs, format: .xml, options: 0)
                .write(to: backup.appendingPathComponent("preferences.plist"), options: .atomic)
        }
        // The app identifier/Keychain service stays unchanged, so credentials are reused,
        // never exported to a plaintext migration file.
    }

    private static func launchTransaction(_ flag: String) -> (URL, Transaction)? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        let stage = URL(fileURLWithPath: arguments[index + 1]).standardizedFileURL
        let target = Bundle.main.bundleURL.standardizedFileURL
        let name = stage.lastPathComponent
        guard stage.deletingLastPathComponent() == target.deletingLastPathComponent(),
              name.hasPrefix(".Yecatz-update-"), UUID(uuidString: String(name.dropFirst(".Yecatz-update-".count))) != nil,
              stage.resolvingSymlinksInPath() == stage,
              let data = try? Data(contentsOf: stage.appendingPathComponent("transaction.json")),
              let transaction = try? JSONDecoder().decode(Transaction.self, from: data), transaction.target == target.path else { return nil }
        return (stage, transaction)
    }

    static func acknowledgeLaunch() {
        guard let (stage, transaction) = launchTransaction("--yecatz-update-ready"),
              let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              ReleaseVersion(version) == ReleaseVersion(transaction.version),
              let index = ProcessInfo.processInfo.arguments.firstIndex(of: "--yecatz-update-token"),
              index + 1 < ProcessInfo.processInfo.arguments.count,
              ProcessInfo.processInfo.arguments[index + 1] == transaction.token else { return }
        try? transaction.token.write(to: stage.appendingPathComponent("ready"), atomically: true, encoding: .utf8)
    }

    static func launchFailure() -> String? {
        guard let (stage, _) = launchTransaction("--yecatz-update-error") else { return nil }
        return try? String(contentsOf: stage.appendingPathComponent("failure.txt"), encoding: .utf8)
    }
}

// ZIP validation is performed before ditto sees any path. No symlinks, ZIP64, encrypted
// members, duplicate destinations, traversal paths or archive bombs are accepted.
enum UpdateZip {
    static func validate(_ data: Data) throws {
        func fail() -> MacUpdateInstaller.Failure { .init(message: "更新压缩包结构异常，已取消安装。") }
        func u16(_ i: Int) -> Int { Int(data[i]) | Int(data[i+1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i+2) << 16 }
        guard data.count >= 22 else { throw fail() }
        let minimum = max(0, data.count - 65_557)
        guard let end = stride(from: data.count - 22, through: minimum, by: -1).first(where: { u32($0) == 0x06054b50 && $0 + 22 + u16($0+20) == data.count }) else { throw fail() }
        let count = u16(end+10), offset = u32(end+16), length = u32(end+12)
        guard u16(end+4) == 0, u16(end+6) == 0, u16(end+8) == count, count > 0, count < 20_000,
              offset >= 0, offset + length <= end else { throw fail() }
        var cursor = offset, total: Int64 = 0, seen = Set<String>()
        for _ in 0..<count {
            guard cursor + 46 <= end, u32(cursor) == 0x02014b50 else { throw fail() }
            let flags = u16(cursor+8), method = u16(cursor+10), size = u32(cursor+24)
            let n = u16(cursor+28), extra = u16(cursor+30), comment = u16(cursor+32), local = u32(cursor+42)
            guard cursor + 46 + n + extra + comment <= end, local + 30 <= offset,
                  flags & 1 == 0, [0,8].contains(method), u32(local) == 0x04034b50,
                  [0, 0x8000, 0x4000].contains((u32(cursor+38) >> 16) & 0xf000),
                  u32(cursor+24) != 0xffffffff, u32(cursor+20) != 0xffffffff,
                  let name = String(data: data[(cursor+46)..<(cursor+46+n)], encoding: .utf8),
                  !name.hasPrefix("/"), !name.contains("\\"), !name.contains(":"), !name.contains("\0"),
                  !name.split(separator: "/", omittingEmptySubsequences: false).dropLast(name.hasSuffix("/") ? 1 : 0).contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }),
                  seen.insert(name.precomposedStringWithCanonicalMapping.lowercased()).inserted,
                  u16(local+26) == n, u16(local+6) == flags, u16(local+8) == method,
                  local + 30 + n + u16(local+28) + u32(cursor+20) <= offset,
                  data[(local+30)..<(local+30+n)] == data[(cursor+46)..<(cursor+46+n)] else { throw fail() }
            total += Int64(size)
            guard total <= 2_147_483_648 else { throw fail() }
            cursor += 46 + n + extra + comment
        }
        guard cursor == offset + length else { throw fail() }
    }
}
