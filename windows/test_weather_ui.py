"""Weather style integration: overrides, cached frames and nonblocking refresh."""
import os
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch

from PySide6.QtGui import QPixmap
from PySide6.QtWidgets import QApplication, QWidget

import yecatz
from test_weather_outfit import cached, snapshot, stamp


class WeatherPet(yecatz.Pet):
    def __init__(self):
        QWidget.__init__(self)
        self.settings = {"weather_city": "上海"}
        self.weather_cache = cached()
        self.weather_style = {}
        self.weather_background = QPixmap()
        self.weather_busy = False
        self.reading_mode = False
        self.secret_stage = 3
        self.transfer = SimpleNamespace(state="idle")
        self.croc = SimpleNamespace(state="idle")
        self.thread = Mock()
        self.refresh_wardrobe()

    def paintEvent(self, event):
        pass


class WeatherUITests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.clock = patch.object(yecatz.weather_outfit.time, "time", return_value=stamp("2026-12-02T04:00"))
        self.clock.start()
        self.addCleanup(self.clock.stop)
        self.pet = WeatherPet()

    def test_manual_none_wins_and_auto_restores_weather_choice(self):
        self.pet.weather_cache = cached(snapshot(temperature=5))
        self.pet.apply_weather_look()
        self.assertEqual(self.pet.wardrobe_value("neck"), "scarf-charcoal")
        with patch.object(yecatz, "save_settings"):
            self.pet.set_wardrobe("neck", "none")
            self.assertEqual(self.pet.wardrobe_value("neck"), "none")
            self.pet.set_wardrobe("neck", "auto")
        self.assertNotIn("wardrobe_neck", self.pet.settings)
        self.assertEqual(self.pet.wardrobe_value("neck"), "scarf-charcoal")

    def test_secret_outfit_hides_automatic_clothes_but_keeps_background(self):
        self.pet.apply_weather_look()
        self.assertEqual(self.pet.wardrobe_value("coat"), "waistcoat")
        self.assertFalse(self.pet.weather_background.isNull())
        self.pet.settings["secret_outfit"] = True
        self.pet.refresh_wardrobe()
        self.assertEqual(self.pet.wardrobe_value("coat"), "none")
        self.assertFalse(self.pet.weather_background.isNull())

    def test_toggle_removes_overlay_without_erasing_manual_outfit(self):
        self.pet.settings["wardrobe_coat"] = "tails"
        self.pet.apply_weather_look()
        with patch.object(yecatz, "save_settings"):
            self.pet.toggle_weather_outfit(False)
        self.assertEqual(self.pet.weather_style, {})
        self.assertTrue(self.pet.weather_background.isNull())
        self.assertEqual(self.pet.wardrobe_value("coat"), "tails")
        self.pet.thread.assert_not_called()

    def test_changing_city_removes_previous_background_and_queues_worker(self):
        self.pet.apply_weather_look()
        self.pet.settings["weather_city"] = "北京"
        self.pet.check_weather()
        self.assertEqual(self.pet.weather_style, {})
        self.assertTrue(self.pet.weather_background.isNull())
        self.assertTrue(self.pet.weather_busy)
        self.pet.thread.assert_called_once()
        self.assertEqual(self.pet.thread.call_args.args[1], "北京")

    def test_same_day_check_reuses_cache_without_worker_or_recompositing(self):
        self.pet.apply_weather_look()
        with patch.object(self.pet, "refresh_wardrobe") as refresh:
            self.pet.check_weather()
        refresh.assert_not_called()
        self.pet.thread.assert_not_called()

    def test_late_response_from_previous_city_is_never_applied(self):
        self.pet.settings["weather_city"] = "北京"
        self.pet.weather_busy = True
        self.pet.finish_weather(cached(), "上海")
        self.assertEqual(self.pet.weather_style, {})
        self.assertTrue(self.pet.weather_background.isNull())
        self.assertEqual(self.pet.thread.call_args.args[1], "北京")


if __name__ == "__main__":
    unittest.main()
