import ast
import json
from types import SimpleNamespace
import tempfile
import urllib.parse
import unittest
from pathlib import Path
from unittest.mock import patch
import chat_memory


class MemoryTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="yecatz-facts-")
        self.addCleanup(self.directory.cleanup)
        self.path = Path(self.directory.name) / "memory.md"

    def test_shared_fact_cases(self):
        cases = json.loads((Path(__file__).resolve().parents[1] / "tools/memory_fact_cases.json").read_text())
        for case in cases:
            with self.subTest(message=case["message"]):
                value = chat_memory.updated_document("", case["message"])
                facts = [line[2:] for line in value.splitlines() if line.startswith("- ")]
                self.assertEqual(facts, case["facts"])

    def test_no_fact_never_creates_or_rewrites_file(self):
        self.assertEqual(chat_memory.record_user_message(self.path, "今天好累"), "unchanged")
        self.assertFalse(self.path.exists())
        self.path.write_bytes(b"# Handwritten notes\n\nKeep exact spacing.  \n")
        before = self.path.stat().st_mtime_ns
        original = self.path.read_bytes()
        self.assertEqual(chat_memory.record_user_message(self.path, "几点了？"), "unchanged")
        self.assertEqual(self.path.read_bytes(), original)
        self.assertEqual(self.path.stat().st_mtime_ns, before)

    def test_duplicate_does_not_write_and_notes_are_preserved(self):
        notes = "# 手写笔记\n\n不要改这段。  \n"
        self.path.write_text(notes)
        self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士"), "changed")
        self.assertTrue(self.path.read_text().startswith(notes))
        before = self.path.stat().st_mtime_ns
        self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士。"), "unchanged")
        self.assertEqual(self.path.stat().st_mtime_ns, before)

    def test_correction_and_forgetting_only_touch_managed_facts(self):
        notes = "手写：我喜欢爵士\n"
        self.path.write_text(notes)
        chat_memory.record_user_message(self.path, "我喜欢爵士")
        chat_memory.record_user_message(self.path, "我不再喜欢爵士")
        managed = self.path.read_text().split(chat_memory.BEGIN)[1]
        self.assertNotIn("- 我喜欢爵士", managed)
        self.assertIn("- 我不再喜欢爵士", managed)
        chat_memory.record_user_message(self.path, "我现在改成喜欢摇滚")
        self.assertNotIn("- 我不再喜欢爵士", self.path.read_text())
        chat_memory.record_user_message(self.path, "以后叫我小叶")
        chat_memory.record_user_message(self.path, "以后叫我Yecatz")
        self.assertNotIn("- 以后叫我小叶", self.path.read_text())
        self.assertEqual(chat_memory.record_user_message(self.path, "忘记我现在改成喜欢摇滚"), "changed")
        self.assertNotIn("摇滚", self.path.read_text())
        self.assertEqual(chat_memory.record_user_message(self.path, "忘记关于我的记忆"), "changed")
        self.assertTrue(self.path.read_text().startswith(notes))
        self.assertNotIn(chat_memory.BEGIN, self.path.read_text())

    def test_prompt_keeps_new_facts_visible_after_large_handwritten_notes(self):
        self.path.write_text("手写内容" * 2000)
        chat_memory.record_user_message(self.path, "我喜欢爵士")
        context = chat_memory.read_context(self.path)
        self.assertIn("我喜欢爵士", context)
        self.assertLessEqual(len(context), 3000)

    def test_utf16_and_unknown_encoding_are_not_destroyed(self):
        for prefix, encoding in ((b"\xff\xfe", "utf-16-le"), (b"\xfe\xff", "utf-16-be")):
            self.path.write_bytes(prefix + "手写笔记\n".encode(encoding))
            self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士"), "changed")
            self.assertTrue(self.path.read_bytes().startswith(prefix))
            self.assertIn("手写笔记", chat_memory.read_context(self.path))
        original = b"\xff\x00\xfe\x81"
        self.path.write_bytes(original)
        self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士"), "unavailable")
        self.assertEqual(self.path.read_bytes(), original)

    def test_write_failure_and_user_edited_markers_preserve_notes(self):
        self.path.write_text("handwritten")
        with patch.object(chat_memory.os, "replace", side_effect=OSError("disk full")):
            self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士"), "unavailable")
        self.assertEqual(self.path.read_text(), "handwritten")
        self.assertEqual(list(self.path.parent.glob('.memory-*')), [])
        broken = "手工笔记\n" + chat_memory.BEGIN + "\n手动改过的未闭合区块"
        self.path.write_text(broken)
        self.assertEqual(chat_memory.record_user_message(self.path, "我喜欢爵士"), "unchanged")
        self.assertEqual(self.path.read_text(), broken)


class ChatMemoryBridgeTests(unittest.TestCase):
    """Execute the real chat methods without loading a window or real credentials."""
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="yecatz-memory-chat-")
        self.addCleanup(self.directory.cleanup)
        self.memory = Path(self.directory.name) / "memory.md"
        source = Path(__file__).with_name("yecatz.py").read_text()
        tree = ast.parse(source)
        pet = next(node for node in tree.body if isinstance(node, ast.ClassDef) and node.name == "Pet")
        methods = [node for node in pet.body if isinstance(node, ast.FunctionDef) and node.name in ("ask", "read_and_summarize")]
        program = ast.Module(body=[ast.ClassDef(name="ChatHarness", bases=[], keywords=[], body=methods, decorator_list=[])], type_ignores=[])
        self.calls = []
        self.globals = {"Path": Path, "chat_memory": chat_memory, "MEMORY_FILE": self.memory, "SERVICE": "test-only",
                        "PERSONA": "Yecatz", "CAPABILITIES": "", "valid_api_url": lambda value: True,
                        "keyring": SimpleNamespace(get_password=lambda *args: "fake-test-key", errors=SimpleNamespace(KeyringError=RuntimeError)),
                        "urllib": __import__("urllib"), "get_json": lambda *args: {"choices": [{"message": {"content": "测试回复"}}]}}
        exec(compile(ast.fix_missing_locations(program), "yecatz-chat-methods", "exec"), self.globals)
        self.app = self.globals["ChatHarness"]()
        self.app.settings = {"api_url": "https://example.test/v1", "model": "test"}
        self.app.context = []
        self.app.chat_generation = 1
        self.app.signals = SimpleNamespace(api_done=SimpleNamespace(emit=lambda *args: self.calls.append(args)))
        self.app.generate_options = lambda *args: None

    def test_only_successful_user_facts_are_recorded(self):
        self.app.ask("我喜欢爵士", 1)
        self.assertIn("我喜欢爵士", self.memory.read_text())
        self.assertNotIn("测试回复", self.memory.read_text())

    def test_empty_failure_or_stale_response_never_changes_memory(self):
        self.memory.write_text("手写原文")
        for result in ({"choices": [{"message": {"content": ""}}]}, OSError("offline")):
            def respond(*args):
                if isinstance(result, Exception): raise result
                return result
            self.globals["get_json"] = respond
            self.app.ask("我喜欢爵士", 1)
            self.assertEqual(self.memory.read_text(), "手写原文")
        self.globals["get_json"] = lambda *args: {"choices": [{"message": {"content": "回复"}}]}
        self.app.ask("我喜欢爵士", 99)
        self.assertEqual(self.memory.read_text(), "手写原文")

    def test_assistant_and_file_text_do_not_become_user_facts(self):
        self.globals["get_json"] = lambda *args: {"choices": [{"message": {"content": "我喜欢摇滚"}}]}
        self.app.ask("你好", 1)
        self.assertFalse(self.memory.exists())
        document = Path(self.directory.name) / "fixture.txt"
        document.write_text("我喜欢爵士")
        self.app.read_and_summarize(str(document), 1)
        self.assertFalse(self.memory.exists())


if __name__ == '__main__':
    unittest.main()
