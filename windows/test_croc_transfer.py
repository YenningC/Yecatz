"""File publication and real croc relay tests; no user documents are accessed."""
import hashlib
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import time
import unittest

from croc_transfer import (find_croc, process_arguments, process_environment,
                           publish_received, regular_file, send_completed,
                           transfer_error, valid_code)


class CrocFilesTests(unittest.TestCase):
    def test_ascii_eight_digit_codes_preserve_leading_zero(self):
        self.assertTrue(valid_code("00001234"))
        for value in ["1234567", "123456789", "１２３４５６７８", "12ab5678", "12345678\n"]:
            self.assertFalse(valid_code(value))

    def test_paths_are_separate_arguments_and_code_is_not_in_argv(self):
        path = Path("/tmp/测试 $(no command) hello.txt")
        args = process_arguments(source=path)
        self.assertEqual(args[-2:], ["--", str(path.absolute())])
        env = process_environment("00001234", Path("/tmp/test-config"))
        self.assertEqual(env["CROC_SECRET"], "00001234")
        self.assertNotIn("00001234", " ".join(args))

    def test_publication_rejects_directories_symlinks_and_multiple_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp); staging = root / "stage"; staging.mkdir()
            (staging / "folder").mkdir()
            with self.assertRaises(ValueError):
                publish_received(staging, root)
            (staging / "folder").rmdir()
            try:
                (staging / "link").symlink_to(root / "outside")
            except OSError as error:
                if os.name != "nt" or getattr(error, "winerror", None) != 1314:
                    raise
                # Standard Windows accounts may not have symbolic-link privileges.
                # Continue testing the directory and multiple-file cases below.
            else:
                self.assertFalse(regular_file(staging / "link"))
                with self.assertRaises(ValueError):
                    publish_received(staging, root)
                (staging / "link").unlink()
            (staging / "one").touch(); (staging / "two").touch()
            with self.assertRaises(ValueError):
                publish_received(staging, root)

    def test_publish_without_overwrite(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp); staging = root / "stage"; staging.mkdir()
            (root / "测试 hello.txt").write_bytes(b"keep me")
            (staging / "测试 hello.txt").write_bytes(b"new synthetic content")
            with self.assertRaises(FileExistsError):
                publish_received(staging, root)
            self.assertEqual((root / "测试 hello.txt").read_bytes(), b"keep me")
            (root / "测试 hello.txt").unlink()
            final = publish_received(staging, root)
            self.assertEqual(final.read_bytes(), b"new synthetic content")

    def test_usage_exit_zero_is_not_success(self):
        self.assertFalse(send_completed("To send, set CROC_SECRET..."))
        self.assertFalse(send_completed(""))
        self.assertTrue(send_completed("file.txt 100% |████| (1/1 kB)"))
        self.assertIn("版本不兼容", transfer_error("flag provided but not defined: -new"))
        self.assertIn("连不上", transfer_error("dial tcp: network unreachable"))


@unittest.skipUnless(os.environ.get("YECATZ_TEST_CROC_RELAY") == "1", "opt in to synthetic local-relay integration")
class CrocRelayTests(unittest.TestCase):
    def test_chinese_name_leading_zero_and_zero_byte_files(self):
        croc = find_croc()
        self.assertIsNotNone(croc)
        sockets = []
        for _ in range(5):
            sock = socket.socket(); sock.bind(("127.0.0.1", 0)); sockets.append(sock)
        ports = [s.getsockname()[1] for s in sockets]
        for sock in sockets:
            sock.close()
        with tempfile.TemporaryDirectory(prefix="yecatz-relay-test-") as tmp:
            root = Path(tmp)
            with (root / "relay.log").open("wb") as log:
                relay = subprocess.Popen([croc, "relay", "--host", "127.0.0.1", "--ports", ",".join(map(str, ports))],
                                         stdin=subprocess.DEVNULL, stdout=log, stderr=log)
                try:
                    deadline = time.monotonic() + 8
                    while True:
                        try:
                            with socket.create_connection(("127.0.0.1", ports[0]), timeout=.2): break
                        except OSError:
                            if time.monotonic() > deadline: self.fail("local relay did not start")
                            time.sleep(.05)
                    for index, content in enumerate([b"Synthetic file only.\n" * 8192, b""]):
                        src = root / f"src{index}"; src.mkdir()
                        dst = root / f"dst{index}"; dst.mkdir()
                        stage = dst / ".stage"; stage.mkdir()
                        path = src / "测试 hello $(not executed).txt"; path.write_bytes(content)
                        code = f"0000123{index}"
                        address = f"127.0.0.1:{ports[0]}"
                        with (root / "sender.log").open("wb") as sendlog, (root / "receiver.log").open("wb") as recvlog:
                            sender = subprocess.Popen([croc] + process_arguments(source=path, relay=address),
                                env=process_environment(code, root / f"sc{index}"), cwd=src,
                                stdin=subprocess.DEVNULL, stdout=sendlog, stderr=sendlog)
                            receiver = None
                            try:
                                time.sleep(.2)
                                receiver = subprocess.Popen([croc] + process_arguments(relay=address),
                                    env=process_environment(code, root / f"rc{index}"), cwd=stage,
                                    stdin=subprocess.DEVNULL, stdout=recvlog, stderr=recvlog)
                                self.assertEqual(receiver.wait(timeout=30), 0)
                                self.assertEqual(sender.wait(timeout=10), 0)
                                log_text = (root / "sender.log").read_text().replace(code, "[CODE]")
                                self.assertTrue(send_completed(log_text, empty_file=not content), f"size={len(content)}: {log_text}")
                                saved = publish_received(stage, dst)
                                self.assertEqual(hashlib.sha256(saved.read_bytes()).digest(), hashlib.sha256(content).digest())
                            finally:
                                for process in [sender, receiver]:
                                    if process is not None and process.poll() is None:
                                        process.kill(); process.wait()
                finally:
                    relay.kill(); relay.wait()


if __name__ == "__main__":
    unittest.main()
