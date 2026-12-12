"""Exercise real Qt drag events without starting the desktop pet."""
import os
import tempfile
import threading
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch

from PySide6.QtCore import QMimeData, QPoint, QPointF, Qt, QUrl
from PySide6.QtGui import QDragEnterEvent, QDragMoveEvent, QDropEvent, QImage, QPainter
from PySide6.QtWidgets import QApplication, QWidget

import yecatz


class DragTestPet(yecatz.Pet):
    def __init__(self):
        QWidget.__init__(self)
        self.transfer = SimpleNamespace(state="idle", send_file=Mock())
        self.croc = SimpleNamespace(state="idle", accepts_files=False, send=Mock())
        self.reading_mode = False
        self.tick = 0
        self.phase = ""
        self.phase_until = 0
        self.bubble = ""

    def say(self, text):
        self.bubble = text


class DropTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.pet = DragTestPet()
        self.source = self.file_url("报告 final.pdf")
        self.mime = QMimeData()
        self.mime.setUrls([self.source])
        patcher = patch.object(yecatz, "QFile")
        self.qfile = patcher.start()
        self.addCleanup(patcher.stop)

    @staticmethod
    def file_url(name):
        return QUrl.fromLocalFile(str(Path(tempfile.gettempdir()) / name))

    def event(self, event_type=QDropEvent, *, actions=Qt.DropAction.CopyAction, position=(60, 60)):
        point = QPointF(*position) if event_type is QDropEvent else QPoint(*position)
        return event_type(point, actions, self.mime, Qt.MouseButton.LeftButton,
                          Qt.KeyboardModifier.ShiftModifier)

    @staticmethod
    def recycled_file():
        file = Mock()
        file.moveToTrash.return_value = True
        file.fileName.return_value = str(Path(tempfile.gettempdir()) / "trash" / "recycled-file")
        return file

    @staticmethod
    def denied_file():
        file = Mock()
        file.moveToTrash.return_value = False
        file.errorString.return_value = "拒绝访问"
        return file

    def test_drop_passes_qt_path_and_accepts_copy(self):
        file = self.recycled_file()
        self.qfile.return_value = file
        event = self.event(actions=Qt.DropAction.CopyAction | Qt.DropAction.MoveAction)
        self.assertEqual(event.proposedAction(), Qt.DropAction.MoveAction)

        self.pet.dropEvent(event)

        self.qfile.assert_called_once_with(self.source.toLocalFile())
        file.moveToTrash.assert_called_once_with()
        self.assertTrue(event.isAccepted())
        self.assertEqual(event.dropAction(), Qt.DropAction.CopyAction)
        self.assertEqual(self.pet.phase, "trash")
        self.assertIn("已移入回收站 1 个", self.pet.bubble)

    def test_move_only_drag_is_rejected_at_every_stage(self):
        for event_type, handler in ((QDragEnterEvent, self.pet.dragEnterEvent),
                                    (QDragMoveEvent, self.pet.dragMoveEvent),
                                    (QDropEvent, self.pet.dropEvent)):
            with self.subTest(event=event_type.__name__):
                event = self.event(event_type, actions=Qt.DropAction.MoveAction)
                handler(event)
                self.assertFalse(event.isAccepted())
        self.qfile.assert_not_called()

    def test_partial_failure_reports_successes_and_failure_details(self):
        self.mime.setUrls([self.source, self.file_url("locked.txt"), self.file_url("third.txt")])
        self.qfile.side_effect = [self.recycled_file(), self.denied_file(), self.recycled_file()]
        event = self.event()

        self.pet.dropEvent(event)

        self.assertEqual(self.qfile.call_count, 3)
        self.assertTrue(event.isAccepted())
        self.assertEqual(event.dropAction(), Qt.DropAction.CopyAction)
        self.assertEqual(self.pet.phase, "trash")
        self.assertIn("已移入回收站 2 个", self.pet.bubble)
        self.assertIn("失败 1 个", self.pet.bubble)
        self.assertIn("locked.txt", self.pet.bubble)
        self.assertIn("拒绝访问", self.pet.bubble)

    def test_all_failures_leave_drop_ignored_and_report_reason(self):
        self.qfile.return_value = self.denied_file()
        event = self.event()

        self.pet.dropEvent(event)

        self.assertFalse(event.isAccepted())
        self.assertEqual(self.pet.phase, "")
        self.assertIn("报告 final.pdf", self.pet.bubble)
        self.assertIn("拒绝访问", self.pet.bubble)

    def test_missing_trash_destination_is_not_success(self):
        file = self.recycled_file()
        file.fileName.return_value = ""
        self.qfile.return_value = file
        event = self.event()

        self.pet.dropEvent(event)

        self.assertFalse(event.isAccepted())
        self.assertEqual(self.pet.phase, "")
        self.assertIn("报告 final.pdf", self.pet.bubble)

    def test_malformed_and_mixed_file_urls_are_rejected(self):
        nul_url = QUrl.fromEncoded(bytes(self.source.toEncoded()) + b"%00")
        for urls in ([QUrl("file:")], [QUrl("file:relative.txt")], [nul_url],
                     [self.source, QUrl("https://example.invalid/report.txt")]):
            with self.subTest(urls=urls):
                self.mime.setUrls(urls)
                event = self.event()
                self.pet.dropEvent(event)
                self.assertFalse(event.isAccepted())
        self.qfile.assert_not_called()

    def test_reading_drop_routes_to_summary(self):
        self.pet.reading_mode = True
        event = self.event()
        with patch.object(self.pet, "summarize_file") as summarize:
            self.pet.dropEvent(event)

        self.assertTrue(event.isAccepted())
        summarize.assert_called_once_with(self.source.toLocalFile())
        self.qfile.assert_not_called()

    def test_croc_ready_routes_only_box_drop_and_never_recycles(self):
        self.pet.croc.state = "ready"
        self.pet.croc.accepts_files = True
        self.pet.reading_mode = True
        outside = self.event(position=(40, 40))
        inside = self.event(position=(105, 185))
        self.pet.dropEvent(outside)
        self.pet.dropEvent(inside)
        self.assertFalse(outside.isAccepted())
        self.assertTrue(inside.isAccepted())
        self.pet.croc.send.assert_called_once_with(self.source.toLocalFile())
        self.qfile.assert_not_called()

    def test_inflight_croc_transfer_rejects_all_drops(self):
        for state in ("sending", "receiving"):
            with self.subTest(state=state):
                self.pet.croc.state = state
                event = self.event(position=(105, 185))
                self.pet.dropEvent(event)
                self.assertFalse(event.isAccepted())
        self.pet.croc.send.assert_not_called()
        self.qfile.assert_not_called()

    def test_connected_transfer_only_accepts_drop_in_box(self):
        self.pet.transfer.state = "connected"
        enter = self.event(QDragEnterEvent)
        outside_box = self.event()
        inside_box = self.event(position=(105, 185))

        self.pet.dragEnterEvent(enter)
        self.pet.dropEvent(outside_box)
        self.pet.dropEvent(inside_box)

        self.assertTrue(enter.isAccepted())
        self.assertFalse(outside_box.isAccepted())
        self.assertTrue(inside_box.isAccepted())
        self.pet.transfer.send_file.assert_called_once_with(self.source.toLocalFile())
        self.qfile.assert_not_called()


class UpdateBridgeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.pet = DragTestPet()
        self.pet.update_installing = False
        self.pet.update_prompt_open = False
        self.pet.update_lock = threading.Lock()
        self.pet.signals = SimpleNamespace(reply=Mock(), update=Mock(), update_prepared=Mock())

    def test_matching_release_is_delivered_on_ui_signal(self):
        release = {"tag_name": "v9.0.0_W"}
        with patch.object(yecatz.updates, "check_update", return_value=release):
            self.pet.check_update()
        self.pet.signals.update.emit.assert_called_once_with(release)
        self.assertFalse(self.pet.update_lock.locked())

    def test_manual_check_preserves_actionable_release_error(self):
        message = "暂时没有适用于 Windows 的发布包。"
        with patch.object(yecatz.updates, "check_update", side_effect=ValueError(message)):
            self.pet.check_update(manual=True)
        self.pet.signals.reply.emit.assert_called_once_with(message)
        self.assertFalse(self.pet.update_lock.locked())

    def test_active_install_rejects_second_check(self):
        self.pet.update_installing = True
        with patch.object(yecatz.updates, "check_update") as check:
            self.pet.check_update(manual=True)
        check.assert_not_called()
        self.pet.signals.reply.emit.assert_called_once()

    def test_source_run_opens_release_without_mutating_installation(self):
        release = {"tag_name": "v9.0.0_W", "html_url": "https://github.com/YenningC/Yecatz/releases/tag/v9.0.0_W"}
        with patch.object(yecatz.sys, "frozen", False, create=True), \
                patch.object(yecatz.QMessageBox, "question", return_value=yecatz.QMessageBox.StandardButton.Yes), \
                patch.object(yecatz.webbrowser, "open") as open_page, \
                patch.object(self.pet, "thread") as start_worker:
            self.pet.show_update(release)
        open_page.assert_called_once_with(release["html_url"])
        start_worker.assert_not_called()
        self.assertFalse(self.pet.update_prompt_open)

    def test_failed_download_keeps_application_running(self):
        self.pet.update_installing = True
        with patch.object(yecatz.QMessageBox, "warning"), patch.object(yecatz.QApplication, "quit") as quit_app:
            self.pet.finish_update("下载未完成")
        quit_app.assert_not_called()
        self.assertFalse(self.pet.update_installing)

    def test_download_blocks_all_new_transfer_entries(self):
        self.pet.update_installing = True
        with patch.object(yecatz.QInputDialog, "getText") as prompt, \
                patch.object(yecatz.CrocTransfer, "prepare_to_send") as prepare:
            for method in (self.pet.prepare_croc, self.pet.receive_croc,
                           self.pet.host_transfer, self.pet.join_transfer):
                method()
        prompt.assert_not_called()
        prepare.assert_not_called()

    def test_active_transfer_prevents_install_even_after_confirmation(self):
        self.pet.croc.state = "sending"
        release = {"tag_name": "9.0.0_W"}
        with patch.object(yecatz.sys, "frozen", True, create=True), \
                patch.object(yecatz.QMessageBox, "question", return_value=yecatz.QMessageBox.StandardButton.Yes), \
                patch.object(self.pet, "thread") as worker:
            self.pet.show_update(release)
        worker.assert_not_called()
        self.assertFalse(self.pet.update_installing)


class DisplayTestPet(DragTestPet):
    def paintEvent(self, event):
        pass


class DisplayTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def test_surface_refresh_preserves_size_and_position(self):
        pet = DisplayTestPet()
        pet.drag_start = None
        pet.entering = False
        pet.setFixedSize(220, 265)
        pet.move(80, 60)
        pet.show()
        position = pet.pos()
        pet.refresh_display_surface()
        self.assertEqual(pet.pos(), position)
        self.assertEqual((pet.width(), pet.height()), (220, 265))
        self.assertFalse(pet.refreshing_display)
        pet.hide()


class InteractionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.pet = DragTestPet()
        self.pet.settings = {}
        self.pet.secret_stage = 3
        self.pet.refresh_wardrobe()

    def render_frame(self, action, frame):
        self.pet.action = action
        image = QImage(220, 265, QImage.Format.Format_ARGB32_Premultiplied)
        image.fill(Qt.GlobalColor.transparent)
        painter = QPainter(image)
        painter.translate(0, 265)
        painter.scale(1, -1)
        self.pet.draw_action(painter, frame)
        painter.end()
        return image

    def test_animations_return_to_original_pose_and_render_every_frame(self):
        neutral = self.render_frame("wave", 0)
        for action, count in dict(yecatz.ACTION_FRAMES, trash=34).items():
            with self.subTest(action=action):
                frames = [self.render_frame(action, frame) for frame in range(count)]
                self.assertEqual(frames[0], neutral)
                self.assertEqual(frames[-1], neutral)
                self.assertTrue(any(image != neutral for image in frames[1:-1]))

    def test_offers_pause_and_hug_keeps_the_original_pose(self):
        neutral = self.render_frame("wave", 0)
        for action in ("wave", "flower", "note"):
            with self.subTest(action=action):
                held = self.render_frame(action, 15)
                self.assertNotEqual(held, neutral)
                self.assertEqual(held, self.render_frame(action, 18))
        for frame in range(yecatz.ACTION_FRAMES["hug"]):
            # The floating hearts and bubbles stay outside the face and resting arms.
            self.assertEqual(self.render_frame("hug", frame).copy(62, 50, 96, 205),
                             neutral.copy(62, 50, 96, 205))

    def test_transfer_mode_blocks_click_animation(self):
        self.pet.action = None
        self.pet.croc.state = "ready"
        self.pet.start_interaction("coffee")
        self.assertIsNone(self.pet.action)


if __name__ == "__main__":
    unittest.main()
