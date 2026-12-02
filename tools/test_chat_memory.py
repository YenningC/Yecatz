"""Run the production ChatMemory implementation against isolated temporary files.

The enum is extracted from Chat.swift so these tests need Foundation only, not a
running AppKit window or a real user profile/API. Run on macOS with Python 3.
"""
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


HARNESS = r'''
@main struct MemoryTests {
    static func main() throws {
        let name = CommandLine.arguments[1]
        let root = URL(fileURLWithPath: CommandLine.arguments[2])
        let support = root.appendingPathComponent("support/memory.md")
        let legacy = root.appendingPathComponent("memory.md")
        let manager = FileManager.default
        try manager.createDirectory(at: support.deletingLastPathComponent(), withIntermediateDirectories: true)
        switch name {
        case "utf16":
            for (bom, encoding) in [([UInt8(0xff), 0xfe], String.Encoding.utf16LittleEndian),
                                    ([UInt8(0xfe), 0xff], String.Encoding.utf16BigEndian)] {
                let original = Data(bom) + "这是原来的记忆。".data(using: encoding)!
                try original.write(to: support)
                let loaded = ChatMemory.load(projectURL: legacy, supportURL: support)
                assert(loaded.text == "这是原来的记忆。")
                assert(try Data(contentsOf: support) == original)
                let snapshot = ChatMemory.snapshot(at: support)!
                assert(ChatMemory.save("新增的记忆。", to: support, matching: snapshot))
                assert(try Data(contentsOf: support) == Data(bom) + "新增的记忆。".data(using: encoding)!)
                assert(ChatMemory.read(at: support) == "新增的记忆。")
            }
        case "invalid":
            let original = Data([0xff, 0x00, 0xfe, 0x81])
            try original.write(to: support)
            let loaded = ChatMemory.load(projectURL: legacy, supportURL: support)
            assert(loaded.text == ChatMemory.template)
            assert(ChatMemory.snapshot(at: support) == nil)
            assert(!ChatMemory.save("自动更新不应覆盖这个文件", to: support))
            assert(try Data(contentsOf: support) == original)
        case "unreadable":
            try manager.createDirectory(at: support, withIntermediateDirectories: false)
            let loaded = ChatMemory.load(projectURL: legacy, supportURL: support)
            assert(loaded.text == ChatMemory.template)
            assert(!ChatMemory.save("不可覆盖目录", to: support))
            var directory: ObjCBool = false
            assert(manager.fileExists(atPath: support.path, isDirectory: &directory) && directory.boolValue)
        case "migration":
            for original in [Data([0xff, 0xfe]) + "旧版记忆".data(using: .utf16LittleEndian)!,
                             Data([0xff, 0x00, 0xfe, 0x81])] {
                try? manager.removeItem(at: support)
                try original.write(to: legacy)
                let loaded = ChatMemory.load(projectURL: legacy, supportURL: support)
                assert(loaded.url == support)
                assert(try Data(contentsOf: support) == original)
                assert(try Data(contentsOf: legacy) == original)
            }
            assert(!ChatMemory.save("不能覆盖迁入的未知编码", to: support))
        case "preference":
            try Data("较新的记忆".utf8).write(to: support)
            try Data("过时的旁文件".utf8).write(to: legacy)
            assert(ChatMemory.load(projectURL: legacy, supportURL: support).text == "较新的记忆")
            try Data().write(to: support)
            assert(ChatMemory.load(projectURL: legacy, supportURL: support).text == ChatMemory.template)
            assert(try Data(contentsOf: support).isEmpty)
        case "stale":
            try Data("请求开始时的记忆".utf8).write(to: support)
            let beforeAPI = ChatMemory.snapshot(at: support)!
            let changed = Data("用户在等待时改了文件".utf8)
            try changed.write(to: support)
            assert(!ChatMemory.save("过时的模型回复", to: support, matching: beforeAPI))
            assert(try Data(contentsOf: support) == changed)
            try manager.removeItem(at: support)
            assert(!ChatMemory.save("不能重建用户刚删除的记忆", to: support, matching: beforeAPI))
            assert(!manager.fileExists(atPath: support.path))
            try Data([0xff, 0x80]).write(to: support)
            assert(!ChatMemory.save("不能覆盖编码已变的文件", to: support, matching: beforeAPI))
        case "fresh":
            let loaded = ChatMemory.load(projectURL: legacy, supportURL: support)
            assert(loaded.text == ChatMemory.template && loaded.url == support)
            assert(ChatMemory.read(at: support) == ChatMemory.template)
            let current = ChatMemory.snapshot(at: support)!
            assert(ChatMemory.save("正常自动更新", to: support, matching: current))
            assert(ChatMemory.read(at: support) == "正常自动更新")
        default: fatalError("Unknown scenario")
        }
    }
}
'''


@unittest.skipUnless(sys.platform == "darwin", "requires the macOS Swift toolchain")
class ChatMemoryTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.directory = tempfile.TemporaryDirectory(prefix="yecatz-memory-tests-")
        cls.addClassCleanup(cls.directory.cleanup)
        root = Path(cls.directory.name)
        production = (Path(__file__).resolve().parents[1] / "macos" / "Chat.swift").read_text()
        memory = production.split("enum ChatMemory {", 1)[1].split("// MARK: - API client", 1)[0]
        source = root / "MemoryTests.swift"
        # Assertions are nonthrowing autoclosures; read errors must fail the test.
        source.write_text("import Foundation\nenum ChatMemory {" + memory + HARNESS.replace("assert(try ", "assert(try! "))
        cls.executable = root / "memory-tests"
        compiler = ["xcrun", "swiftc", "-swift-version", "5", "-parse-as-library"]
        if os.environ.get("SDKROOT"):
            compiler += ["-sdk", os.environ["SDKROOT"]]
        subprocess.run(compiler + [str(source), "-o", str(cls.executable)], check=True)

    def scenario(self, name):
        with tempfile.TemporaryDirectory(prefix="yecatz-memory-fixture-") as directory:
            subprocess.run([str(self.executable), name, directory], check=True)

    def test_utf16_decodes_and_keeps_encoding_on_update(self): self.scenario("utf16")
    def test_unknown_encoding_is_preserved_on_load_and_write(self): self.scenario("invalid")
    def test_read_error_does_not_replace_existing_path(self): self.scenario("unreadable")
    def test_legacy_migration_preserves_all_bytes_and_original(self): self.scenario("migration")
    def test_stable_memory_and_user_empty_file_win_over_legacy(self): self.scenario("preference")
    def test_stale_api_reply_cannot_overwrite_edit_delete_or_decode_failure(self): self.scenario("stale")
    def test_new_memory_can_be_created_and_normally_updated(self): self.scenario("fresh")


if __name__ == "__main__":
    unittest.main()
