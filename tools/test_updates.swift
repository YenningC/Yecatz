// Run on macOS with the repository's supported Swift toolchain.
// xcrun swiftc -swift-version 5 -parse-as-library macos/Updates.swift tools/test_updates.swift -o /tmp/yecatz-update-tests
// /tmp/yecatz-update-tests
import Foundation
import CryptoKit

private final class ReleasesProtocol: URLProtocol {
    static var pages: [[GitHubUpdateChecker.Release]] = []
    static var requestedPages: [Int] = []
    static var statusCode = 200
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
        let page = Int(query.first(where: { $0.name == "page" })!.value!)!
        Self.requestedPages.append(page)
        let releases = Self.pages[page - 1].map { release -> [String: Any] in
            ["tag_name": release.tag_name, "html_url": release.html_url.absoluteString,
             "draft": release.draft, "prerelease": release.prerelease,
             "assets": release.assets.map { asset -> [String: Any] in
                 ["name": asset.name, "browser_download_url": asset.browser_download_url.absoluteString,
                  "size": asset.size]
             }]
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: Self.statusCode, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: releases))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main
private struct UpdateTests {
    static func release(_ tag: String, prerelease: Bool = false, draft: Bool = false,
                        assetName: String = GitHubUpdateChecker.assetName) -> GitHubUpdateChecker.Release {
        let base = "https://github.com/YenningC/Yecatz/releases"
        return .init(tag_name: tag, html_url: URL(string: "\(base)/tag/\(tag)")!, draft: draft,
                     prerelease: prerelease, assets: [.init(name: assetName,
                        browser_download_url: URL(string: "\(base)/download/\(tag)/\(assetName)")!, size: 1024, digest: nil)])
    }

    static func downloadChecks() async throws {
        let payload = Data("verified update bytes".utf8)
        let digest = "sha256:" + SHA256.hash(data: payload).map { String(format: "%02x", $0) }.joined()
        let direct = URL(string: "https://github.com/YenningC/Yecatz/releases/download/2.0.0_M/\(GitHubUpdateChecker.assetName)")!
        let api = URL(string: "https://api.github.com/repos/YenningC/Yecatz/releases/assets/42")!
        let asset = GitHubUpdateChecker.Asset(name: GitHubUpdateChecker.assetName, browser_download_url: direct,
                                             size: Int64(payload.count), digest: digest, id: 42, url: api)
        let release = GitHubUpdateChecker.Release(tag_name: "2.0.0_M",
            html_url: URL(string: "https://github.com/YenningC/Yecatz/releases/tag/2.0.0_M")!, draft: false, prerelease: false, assets: [asset])
        let checker = GitHubUpdateChecker(owner: "YenningC", repository: "Yecatz")
        let update = checker.candidate(release)!
        assert(update.apiDownloadURL == api)
        let decoded = try JSONDecoder().decode(GitHubUpdateChecker.Asset.self, from: JSONSerialization.data(withJSONObject:
            ["name": asset.name, "browser_download_url": direct.absoluteString, "size": payload.count,
             "digest": digest, "id": 42, "url": api.absoluteString]))
        assert(decoded.id == 42 && decoded.url == api)
        for badURL in ["https://api.github.com/repos/Other/Yecatz/releases/assets/42",
                       "https://api.github.com/repos/YenningC/Yecatz/releases/assets/43",
                       "https://evil.example/repos/YenningC/Yecatz/releases/assets/42"] {
            let bad = GitHubUpdateChecker.Asset(name: asset.name, browser_download_url: direct, size: asset.size,
                                                digest: digest, id: 42, url: URL(string: badURL)!)
            let candidate = GitHubUpdateChecker.Release(tag_name: release.tag_name, html_url: release.html_url,
                                                        draft: false, prerelease: false, assets: [bad])
            assert(checker.candidate(candidate)?.apiDownloadURL == nil)
        }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("yecatz-download-test-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        for scenario in ["success", "network", "json", "size", "digest", "unsafe"] {
            var requests: [URLRequest] = []
            let file = try await MacUpdateInstaller.downloadPackage(update) { request in
                requests.append(request)
                let isAPI = request.url == api
                if isAPI && scenario == "network" { throw URLError(.timedOut) }
                var body = payload
                if isAPI && scenario == "size" { body.append(1) }
                if isAPI && scenario == "digest" { body = Data(repeating: 120, count: payload.count) }
                let file = directory.appendingPathComponent(UUID().uuidString)
                try body.write(to: file)
                var url = URL(string: "https://release-assets.githubusercontent.com/package")!
                var mime = "application/octet-stream"
                if isAPI && scenario == "json" { url = api; mime = "application/json" }
                if isAPI && scenario == "unsafe" { url = URL(string: "https://evil.example/package")! }
                return (file, HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": mime])!)
            }
            assert((try! Data(contentsOf: file)) == payload)
            assert(requests[0].url == api && requests[0].value(forHTTPHeaderField: "Accept") == "application/octet-stream")
            assert(requests.count == (scenario == "success" ? 1 : 2))
            if requests.count == 2 { assert(requests[1].url == direct) }
            try FileManager.default.removeItem(at: file)
            assert((try! FileManager.default.contentsOfDirectory(atPath: directory.path)).isEmpty)
        }
    }

    static func main() async throws {
        try await downloadChecks()
        assert(ReleaseVersion("0.1.2") == ReleaseVersion("0.1.2_M"))
        assert(ReleaseVersion("1.10.0")! > ReleaseVersion("1.2.9")!)
        assert(ReleaseVersion("1") == ReleaseVersion("1.0.0"))
        assert(ReleaseVersion.macTag("v1.2.3_M") != nil)
        for invalid in ["1.2.3_W", "1.2.3", "1.2_M", "1.2.3-beta_M", "1.2.3_M+test", "1.2.٣_M"] {
            assert(ReleaseVersion.macTag(invalid) == nil, invalid)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ReleasesProtocol.self]
        let checker = GitHubUpdateChecker(owner: "YenningC", repository: "Yecatz", session: URLSession(configuration: configuration))
        assert(checker.candidate(release("1.0.0_M")) != nil)
        assert(checker.candidate(release("1.0.0_W")) == nil)
        assert(checker.candidate(release("1.0.0_M", prerelease: true)) == nil)
        assert(checker.candidate(release("1.0.0_M", draft: true)) == nil)
        assert(checker.candidate(release("1.0.0_M", assetName: "Yecatz-Windows-x64.zip")) == nil)
        ReleasesProtocol.pages = [Array(repeating: release("9.0.0_W"), count: 100),
                                 [release("1.2.0_M"), release("1.10.0_M"), release("2.0.0_M", draft: true)]]
        guard case .update(let update) = try await checker.check(current: "0.1.2") else { fatalError("Missing update") }
        assert(update.release.tag_name == "1.10.0_M")
        assert(ReleasesProtocol.requestedPages == [1, 2])
        ReleasesProtocol.pages = [[release("1.0.0_M"), release("1.1.0_W")]]
        guard case .current = try await checker.check(current: "1.0.0_M") else { fatalError("Incorrect platform or equal-version update") }
        ReleasesProtocol.pages = [[]]
        guard case .noCompatibleRelease(latest: nil) = try await checker.check(current: "0.1.2") else { fatalError("Empty releases must not claim current") }
        ReleasesProtocol.pages = [[release("2.0.0_M", assetName: "Yecatz-Windows-x64.zip")]]
        guard case .noCompatibleRelease(latest: "2.0.0_M") = try await checker.check(current: "0.1.2") else { fatalError("Missing platform asset") }
        ReleasesProtocol.statusCode = 403
        do { _ = try await checker.check(current: "0.1.2"); fatalError("Expected rate limit") }
        catch GitHubUpdateChecker.Failure.rateLimited {}
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("yecatz-data-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let support = root.appendingPathComponent("support")
        let target = root.appendingPathComponent("Yecatz.app")
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        try "legacy memory".write(to: root.appendingPathComponent("memory.md"), atomically: true, encoding: .utf8)
        try MacUpdateInstaller.backupUserData(target: target, token: "first", supportDirectory: support)
        assert((try! String(contentsOf: support.appendingPathComponent("memory.md"), encoding: .utf8)) == "legacy memory")
        try "newer memory".write(to: support.appendingPathComponent("memory.md"), atomically: true, encoding: .utf8)
        try MacUpdateInstaller.backupUserData(target: target, token: "second", supportDirectory: support)
        assert((try! String(contentsOf: support.appendingPathComponent("memory.md"), encoding: .utf8)) == "newer memory")
        assert((try! String(contentsOf: support.appendingPathComponent("UpdateBackups/second/memory.md"), encoding: .utf8)) == "newer memory")
        assert((try! String(contentsOf: support.appendingPathComponent("UpdateBackups/second/adjacent-memory.md"), encoding: .utf8)) == "legacy memory")
        assert(!FileManager.default.fileExists(atPath: support.appendingPathComponent("UpdateBackups/second/UpdateBackups").path))
        print("macOS version, platform, asset, pagination, data migration and comparison regressions passed")
    }
}
