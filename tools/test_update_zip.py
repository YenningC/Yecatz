"""Validate ZIP metadata before the macOS installer extracts any release files."""
import os
from pathlib import Path
import stat
import struct
import subprocess
import sys
import tempfile
import unittest
import zipfile


@unittest.skipUnless(sys.platform == "darwin", "requires the macOS Swift toolchain")
class MacArchiveTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory(prefix="yecatz-zip-tests-")
        cls.addClassCleanup(cls.temp.cleanup)
        cls.root = Path(cls.temp.name)
        cls.validator = cls.root / "validate"
        source = cls.root / "Validator.swift"
        source.write_text('''import Foundation
@main struct Validator {
    static func main() {
        do { try UpdateZip.validate(Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))) }
        catch { exit(1) }
    }
}
''')
        compiler = ["xcrun", "swiftc", "-swift-version", "5", "-parse-as-library"]
        if os.environ.get("SDKROOT"):
            compiler += ["-sdk", os.environ["SDKROOT"]]
        subprocess.run(compiler + [str(Path(__file__).resolve().parents[1] / "macos" / "Updates.swift"),
                                  str(source), "-o", str(cls.validator)], check=True)

    def archive(self, entries):
        archive = self.root / "fixture.zip"
        with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as package:
            for entry in entries:
                package.writestr(entry, b"Yecatz fixture")
        return archive

    def validate(self, archive, accepted):
        result = subprocess.run([str(self.validator), str(archive)], capture_output=True)
        self.assertEqual(result.returncode == 0, accepted, result.stderr.decode())

    def test_normal_archive(self):
        self.validate(self.archive(["Yecatz.app/Contents/MacOS/Yecatz"]), True)

    def test_rejects_paths_that_escape_or_alias(self):
        for name in ("../file", "/tmp/file", "Yecatz.app/../file", "Yecatz.app/./file",
                     "Yecatz.app//file", "Yecatz.app\\file", "Yecatz.app/file:stream"):
            with self.subTest(name=name):
                self.validate(self.archive([name]), False)

    def test_rejects_case_and_unicode_aliases(self):
        for entries in (["Yecatz.app/file", "Yecatz.app/FILE"],
                        ["Yecatz.app/caf\u00e9", "Yecatz.app/cafe\u0301"]):
            self.validate(self.archive(entries), False)

    def test_rejects_links_and_special_files(self):
        for mode in (stat.S_IFLNK, stat.S_IFIFO, stat.S_IFCHR):
            info = zipfile.ZipInfo("Yecatz.app/link")
            info.create_system = 3
            info.external_attr = (mode | 0o777) << 16
            self.validate(self.archive([info]), False)

    def test_rejects_local_and_central_name_disagreement(self):
        archive = self.archive(["Yecatz.app/safe"])
        data = bytearray(archive.read_bytes())
        data[30] = ord("X")
        archive.write_bytes(data)
        self.validate(archive, False)

    def test_rejects_zip_bomb_sizes_truncation_and_encryption(self):
        for field, value in ((24, 0xFFFFFFFE), (20, 0xFFFFFFFF), (8, 1)):
            archive = self.archive(["Yecatz.app/file"])
            data = bytearray(archive.read_bytes())
            central = data.index(b"PK\x01\x02")
            struct.pack_into("<H" if field == 8 else "<I", data, central + field, value)
            archive.write_bytes(data)
            self.validate(archive, False)
        archive.write_bytes(b"PK")
        self.validate(archive, False)


if __name__ == "__main__":
    unittest.main()
