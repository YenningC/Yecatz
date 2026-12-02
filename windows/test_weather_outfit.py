"""Weather routing, local dates and offline outfits without any network requests."""
from datetime import datetime, timezone
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock

import weather_outfit as weather


def stamp(text):
    return datetime.fromisoformat(text).replace(tzinfo=timezone.utc).timestamp()


def snapshot(**changes):
    result = {"city": "上海", "latitude": 31.2, "longitude": 121.5, "temperature": 12,
              "code": 0, "timezone": "Asia/Shanghai", "utc_offset_seconds": 28800, "is_day": 1,
              "observed_at": stamp("2026-12-02T04:00"), "fetched_at": stamp("2026-12-02T04:00"),
              "sun": [{"date": "2026-12-02", "rise": stamp("2026-12-01T22:00"), "set": stamp("2026-12-02T09:00")} ]}
    result.update(changes)
    return result


def cached(data=None, **changes):
    data = snapshot() if data is None else data
    result = {"version": 1, "query": "上海", "attempted_at": data["fetched_at"], "weather": data, "failed": False}
    result.update(changes)
    return result


class WeatherTests(unittest.TestCase):
    def test_success_is_reused_only_for_same_location_local_day(self):
        data = cached()
        self.assertFalse(weather.needs_refresh(data, " 上海 ", stamp("2026-12-02T15:59")))
        self.assertTrue(weather.needs_refresh(data, "上海", stamp("2026-12-02T16:01")))
        self.assertIsNone(weather.available_weather(data, "北京", stamp("2026-12-02T05:00")))
        self.assertTrue(weather.needs_refresh(data, "北京", stamp("2026-12-02T05:00")))

    def test_failed_fetch_retries_after_one_hour_and_cache_expires_at_48_hours(self):
        now = stamp("2026-12-03T04:00")
        data = cached(attempted_at=now, failed=True)
        self.assertFalse(weather.needs_refresh(data, "上海", now + 3599))
        self.assertTrue(weather.needs_refresh(data, "上海", now + 3600))
        self.assertIsNotNone(weather.available_weather(data, "上海", now + 86400))
        self.assertIsNone(weather.available_weather(data, "上海", now + 86401))

    def test_daylight_follows_local_sunrise_and_sunset_not_old_is_day(self):
        data = snapshot()
        self.assertEqual(weather.outfit(data, stamp("2026-12-02T04:00"))["backdrop"], "sun")
        self.assertEqual(weather.outfit(data, stamp("2026-12-02T10:00"))["backdrop"], "moon")
        data["sun"] = []
        self.assertEqual(weather.outfit(data, stamp("2026-12-02T10:00"))["backdrop"], "sun")

    def test_wmo_and_southern_hemisphere_rules(self):
        now = stamp("2026-12-02T04:00")
        self.assertEqual(weather.outfit(snapshot(), now)["pin"], "frost")
        self.assertEqual(weather.outfit(snapshot(latitude=-33.9), now)["pin"], "lemon")
        for code, backdrop, pin in ((95,"storm","drop"),(73,"snow","frost"),(86,"snow","frost"),
                                     (61,"rain","drop"),(81,"rain","drop"),(45,"fog","frost"),(3,"cloud","frost")):
            with self.subTest(code=code):
                result = weather.outfit(snapshot(code=code), now)
                self.assertEqual((result["backdrop"], result["pin"]), (backdrop, pin))
        self.assertEqual(weather.outfit(snapshot(temperature=8), now)["neck"], "scarf-charcoal")
        self.assertEqual(weather.outfit(snapshot(temperature=16), now)["coat"], "waistcoat")
        self.assertNotIn("coat", weather.outfit(snapshot(temperature=17), now))

    def test_dst_uses_location_timezone(self):
        data = snapshot(timezone="America/New_York", utc_offset_seconds=-18000)
        self.assertEqual(weather.location_time(data, stamp("2026-07-01T04:30")).hour, 0)
        self.assertEqual(weather.location_time(data, stamp("2026-12-01T04:30")).hour, 23)

    def test_failure_preserves_valid_snapshot_but_not_previous_city(self):
        now = stamp("2026-12-03T04:00")
        fetch = Mock(side_effect=OSError("offline"))
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "weather-cache.json"
            result = weather.refresh_cache(path, "上海", fetch, cached(), now)
            self.assertTrue(result["failed"])
            self.assertEqual(weather.available_weather(result, "上海", now)["city"], "上海")
            self.assertEqual(weather.read_cache(path), result)
            changed = weather.refresh_cache(path, "北京", fetch, result, now)
            self.assertIsNone(weather.available_weather(changed, "北京", now))

    def test_auto_location_asks_only_for_city_coordinates_and_keeps_no_ip(self):
        now = stamp("2026-12-02T04:00")
        fetch = Mock(side_effect=[
            {"success":True,"city":"上海","latitude":31.2,"longitude":121.5,"ip":"discard-me"},
            {"current":{"time":now,"temperature_2m":12,"weather_code":0,"is_day":1},
             "timezone":"Asia/Shanghai","utc_offset_seconds":28800,
             "daily":{"time":[stamp("2026-12-01T16:00")],"sunrise":[stamp("2026-12-01T22:00")],"sunset":[stamp("2026-12-02T09:00")]}}
        ])
        result = weather.fetch_weather("", fetch, now=now)
        self.assertEqual(fetch.call_args_list[0].args[0], "https://ipwho.is/?fields=success,city,latitude,longitude")
        self.assertNotIn("discard-me", json.dumps(result))
        self.assertEqual(result["sun"][0]["date"], "2026-12-02")
        self.assertIn("timeformat=unixtime", fetch.call_args_list[1].args[0])

    def test_malformed_weather_never_selects_assets(self):
        self.assertEqual(weather.outfit(snapshot(temperature=float("nan"))), {})
        self.assertEqual(weather.outfit(snapshot(code=True)), {})
        self.assertIsNone(weather.available_weather(cached(snapshot(fetched_at="today")), "上海"))


if __name__ == "__main__":
    unittest.main()
