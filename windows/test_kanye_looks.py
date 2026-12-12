"""Outfit selection and rendering through the pet's ordinary wardrobe entry points."""
import os
import unittest
from unittest.mock import Mock, patch

from PySide6.QtCore import Qt
from PySide6.QtGui import QImage, QPainter
from PySide6.QtWidgets import QApplication

import yecatz
from test_weather_ui import WeatherPet


class KanyeLooksTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.pet = WeatherPet()
        self.pet.tick = 0
        self.pet.weather_style = {"neck": "scarf-charcoal", "pin": "frost"}
        save = patch.object(yecatz, "save_settings")
        self.save_settings = save.start()
        self.addCleanup(save.stop)
        self.addCleanup(self.pet.close)

    def test_series_roundtrip_and_ordinary_item_selection(self):
        pet = self.pet
        pet.settings.update(wardrobe_tie="gold", wardrobe_mask="walker", wardrobe_coat="waistcoat")
        original = dict(pet.settings)
        self.assertEqual(len(yecatz.COLLECTIONS["Kanye 系列"]), 12)
        self.assertEqual({look["id"] for look in yecatz.COLLECTIONS["A$AP Rocky 系列"]},
                         {"rocky-babushka", "rocky-quilt", "rocky-kilt", "rocky-pink", "rocky-denim", "rocky-rollers"})
        self.assertEqual(len(yecatz.COLLECTIONS["The Weeknd 系列"]), 16)
        self.assertEqual(len(yecatz.COLLECTIONS["Prince 系列"]), 7)
        self.assertEqual({look["id"] for look in yecatz.COLLECTIONS["夜行系列"]},
                         {"night-trench", "night-varsity", "night-knit", "night-flight", "night-velvet"})
        all_ids = [look["id"] for looks in yecatz.COLLECTIONS.values() for look in looks]
        self.assertEqual(len(set(all_ids)), len(all_ids))
        for key in yecatz.LOOKS:
            with self.subTest(look=key):
                for sprite in ("cat", "cat-blink", "cat-entry"):
                    path = yecatz.ASSETS / "Wardrobe" / f"{sprite}-clothes-{key}.png"
                    self.assertTrue(path.is_file(), path)
                pet.set_wardrobe("series", key)
                self.assertEqual(pet.wardrobe_value("coat"), key)
                self.assertEqual(pet.wardrobe_value("gloves"), yecatz.LOOKS[key].get("gloves", "none"))
                self.assertEqual(pet.wardrobe_value("mask"), "jewel" if key == "ye-yeezus" else "none")
                self.assertEqual(pet.wardrobe_value("tie"), "original")
                self.assertEqual(pet.wardrobe_value("neck"), "none")
                self.assertFalse(any(frame.isNull() for frame in pet.current_look_frames()))
        pet.set_wardrobe("series", None)
        self.assertEqual({k: pet.settings[k] for k in original}, original)
        self.assertEqual(pet.wardrobe_value("mask"), "walker")
        self.assertEqual(pet.wardrobe_value("neck"), "scarf-charcoal")
        pet.set_wardrobe("series", "ye-glow")
        pet.set_wardrobe("neck", "bow-ivory")
        self.assertIsNone(pet.series)
        self.assertEqual(pet.wardrobe_value("neck"), "bow-ivory")

    def test_night_collection_dresses_each_pose_without_covering_the_face(self):
        def poses():
            cat, blink, entry, _ = self.pet.current_look_frames()
            yield cat.scaled(180, 220).toImage()
            yield blink.scaled(180, 220).toImage()
            walk = entry.scaled(720, 220).toImage()
            for cell in range(4):
                yield walk.copy(cell * 180, 0, 180, 220)

        original = list(poses())
        for look in yecatz.COLLECTIONS["夜行系列"]:
            self.pet.set_wardrobe("series", look["id"])
            for pose, image in enumerate(poses()):
                with self.subTest(look=look["id"], pose=pose):
                    self.assertEqual(image.copy(0, 0, 180, 105), original[pose].copy(0, 0, 180, 105))
                    self.assertNotEqual(image.copy(0, 118, 180, 50), original[pose].copy(0, 118, 180, 50))

    def test_switch_between_collections_then_restore_daily_outfit(self):
        pet = self.pet
        pet.set_wardrobe("neck", "scarf-wine")
        pet.set_wardrobe("series", "wk-gold")
        self.assertEqual(pet.wardrobe_value("gloves"), "glove-gold")
        pet.set_wardrobe("series", "pr-purple")
        self.assertEqual(pet.wardrobe_value("gloves"), "none")
        pet.set_wardrobe("series", "rocky-babushka")
        self.assertEqual(pet.settings["wardrobe_series"], "rocky-babushka")
        pet.set_wardrobe("series", None)
        self.assertEqual(pet.wardrobe_value("neck"), "scarf-wine")

    def test_cached_phase_reaches_walk_blink_and_gesture(self):
        pet = self.pet
        pet.set_wardrobe("series", "ye-glow")
        first = pet.current_look_frames()
        self.assertEqual([(p.width(), p.height()) for p in first], [(180,220),(180,220),(720,220),(180,220)])
        self.assertEqual(len(pet.look_frames), 4)
        def gesture():
            target = QImage(220, 265, QImage.Format.Format_ARGB32_Premultiplied)
            target.fill(Qt.GlobalColor.transparent)
            painter = QPainter(target)
            try:
                painter.translate(0,265)
                painter.scale(1,-1)
                pet.action = "wave"
                pet.draw_action(painter, 9)
            finally:
                painter.end()
            return target
        first_gesture = gesture()
        pet.tick = 3
        self.assertIs(first, pet.current_look_frames())
        pet.tick = 4
        for a,b in zip(first,pet.current_look_frames()):
            self.assertNotEqual(a.toImage(),b.toImage())
        self.assertNotEqual(first_gesture, gesture())
        pet.tick = 16
        self.assertIs(first, pet.current_look_frames())

    def test_reading_uses_reading_glasses_and_preserves_glove_lights(self):
        pet = self.pet
        pet.reading_mode = True
        pet.set_wardrobe("series", "ye-stronger")
        self.assertFalse(pet.look_frames)
        pet.set_wardrobe("series", "ye-glow")
        self.assertEqual(len(pet.look_frames), 4)
        a = pet.look_frames[0][0].toImage()
        b = pet.look_frames[2][0].toImage()
        self.assertEqual(a.copy(0,0,180,110),b.copy(0,0,180,110))
        self.assertNotEqual(a.copy(25,150,130,35),b.copy(25,150,130,35))

    def test_series_temporarily_covers_a_favorite_outfit(self):
        pet = self.pet
        pet.settings["secret_outfit"] = True
        pet.refresh_wardrobe()
        favorite = pet.cat.toImage()
        pet.set_wardrobe("series", "ye-runaway")
        self.assertTrue(pet.settings["secret_outfit"])
        self.assertFalse(pet.wearing_secret)
        self.assertNotEqual(pet.cat.toImage(), favorite)
        pet.set_wardrobe("series", None)
        self.assertTrue(pet.wearing_secret)
        self.assertEqual(pet.cat.toImage(), favorite)
        pet.set_wardrobe("series", "ye-met")
        pet.set_wardrobe("tie", "red")
        self.assertFalse(pet.wearing_secret)
        self.assertFalse(pet.settings["secret_outfit"])
        self.assertIsNone(pet.series)

    def test_chat_costume_replaces_the_series(self):
        pet = self.pet
        pet.set_wardrobe("series", "ye-met")
        pet.chat_generation = 0
        pet.api_busy = False
        pet.context = []
        pet.say = Mock()
        pet.show_chat_dialog = Mock()
        pet.send_chat("你最喜欢什么装束？")
        self.assertIsNone(pet.series)
        self.assertNotIn("wardrobe_series", pet.settings)
        self.assertTrue(pet.settings["secret_outfit"])
        self.assertFalse(pet.look_frames)

    def test_transfer_blocks_clothing_changes(self):
        pet = self.pet
        pet.set_wardrobe("series", "ye-runaway")
        pet.croc.state = "ready"
        pet.set_wardrobe("series", None)
        pet.set_wardrobe("tie", "red")
        self.assertEqual(pet.series["id"], "ye-runaway")
        self.assertNotIn("wardrobe_tie", pet.settings)


if __name__ == "__main__":
    unittest.main()
