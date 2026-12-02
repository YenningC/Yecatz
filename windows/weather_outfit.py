"""Daily weather outfits from Open-Meteo, with city-only IP lookup and bounded caching."""
from datetime import datetime, timezone, timedelta
import json
import math
from pathlib import Path
import time
from urllib.parse import urlencode
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

MAX_CACHE_AGE = 48 * 60 * 60
RETRY_DELAY = 60 * 60


def query_key(city):
    return city.strip().casefold()


def _number(value, low, high):
    return type(value) in (int, float) and math.isfinite(value) and low <= value <= high


def location_time(weather, timestamp=None):
    timestamp = time.time() if timestamp is None else timestamp
    try:
        zone = ZoneInfo(weather.get("timezone", "UTC"))
    except (ZoneInfoNotFoundError, ValueError, TypeError):
        offset = weather.get("utc_offset_seconds", 0)
        zone = timezone(timedelta(seconds=offset if _number(offset, -50400, 50400) else 0))
    return datetime.fromtimestamp(timestamp, zone)


def read_cache(path):
    try:
        result = json.loads(Path(path).read_text(encoding="utf-8"))
        return result if isinstance(result, dict) and result.get("version") == 1 else {}
    except (OSError, ValueError, TypeError):
        return {}


def _valid_weather(weather):
    return (isinstance(weather, dict) and isinstance(weather.get("city"), str)
            and _number(weather.get("latitude"), -90, 90)
            and _number(weather.get("longitude"), -180, 180)
            and _number(weather.get("temperature"), -100, 65)
            and type(weather.get("code")) is int and 0 <= weather["code"] <= 99
            and _number(weather.get("fetched_at"), 0, 100_000_000_000)
            and _number(weather.get("observed_at"), 0, 100_000_000_000)
            and isinstance(weather.get("timezone"), str)
            and _number(weather.get("utc_offset_seconds"), -50400, 50400)
            and type(weather.get("is_day")) is int and weather["is_day"] in (0, 1)
            and isinstance(weather.get("sun"), list))


def available_weather(cache, city, now=None):
    now = time.time() if now is None else now
    weather = cache.get("weather")
    if cache.get("query") != query_key(city) or not _valid_weather(weather):
        return None
    age = now - weather["fetched_at"]
    return weather if 0 <= age <= MAX_CACHE_AGE else None


def needs_refresh(cache, city, now=None):
    now = time.time() if now is None else now
    if cache.get("query") != query_key(city):
        return True
    weather = available_weather(cache, city, now)
    if weather and not cache.get("failed", False):
        if location_time(weather, now).date() == location_time(weather, weather["fetched_at"]).date():
            return False
    attempted = cache.get("attempted_at", 0)
    return not (cache.get("failed", False) and _number(attempted, 0, 100_000_000_000)
                and 0 <= now - attempted < RETRY_DELAY)


def fetch_weather(city, get_json, previous=None, now=None):
    now = time.time() if now is None else now
    city = city.strip()
    if city:
        if _valid_weather(previous):
            place = {key: previous[key] for key in ("city", "latitude", "longitude")}
        else:
            response = get_json("https://geocoding-api.open-meteo.com/v1/search?" + urlencode({"name": city, "count": 1, "language": "zh"}))
            places = response.get("results", []) if isinstance(response, dict) else []
            if not places:
                raise ValueError("没有找到这个城市。")
            place = {"city": places[0].get("name", city), "latitude": places[0].get("latitude"), "longitude": places[0].get("longitude")}
    else:
        response = get_json("https://ipwho.is/?fields=success,city,latitude,longitude")
        if not isinstance(response, dict) or response.get("success") is not True:
            raise ValueError("暂时无法确认城市。")
        place = {key: response.get(key) for key in ("city", "latitude", "longitude")}
    if (not isinstance(place.get("city"), str) or not place["city"]
            or not _number(place.get("latitude"), -90, 90) or not _number(place.get("longitude"), -180, 180)):
        raise ValueError("城市位置无效。")
    query = urlencode({"latitude": place["latitude"], "longitude": place["longitude"],
                       "current": "temperature_2m,weather_code,is_day", "daily": "sunrise,sunset",
                       "timezone": "auto", "timeformat": "unixtime", "forecast_days": 3})
    response = get_json("https://api.open-meteo.com/v1/forecast?" + query)
    current = response.get("current", {})
    daily = response.get("daily", {})
    weather = dict(place, temperature=current.get("temperature_2m"), code=current.get("weather_code"),
                   is_day=current.get("is_day"), observed_at=current.get("time"), fetched_at=now,
                   timezone=response.get("timezone"), utc_offset_seconds=response.get("utc_offset_seconds"), sun=[])
    if not _valid_weather(weather):
        raise ValueError("天气数据不完整。")
    for day, sunrise, sunset in zip(daily.get("time", []), daily.get("sunrise", []), daily.get("sunset", [])):
        if (_number(day, 0, 100_000_000_000) and _number(sunrise, 0, 100_000_000_000)
                and _number(sunset, 0, 100_000_000_000) and sunrise < sunset):
            weather["sun"].append({"date": location_time(weather, day).date().isoformat(), "rise": sunrise, "set": sunset})
    return weather


def refresh_cache(path, city, get_json, previous=None, now=None):
    now = time.time() if now is None else now
    previous = read_cache(path) if previous is None else previous
    old = previous.get("weather") if previous.get("query") == query_key(city) else None
    result = {"version": 1, "query": query_key(city), "attempted_at": now, "weather": old, "failed": False}
    try:
        result["weather"] = fetch_weather(city, get_json, old, now)
    except (OSError, ValueError, TypeError, KeyError, IndexError, AttributeError, OverflowError):
        result["failed"] = True
    try:
        path = Path(path)
        path.parent.mkdir(parents=True, exist_ok=True)
        temporary = path.with_suffix(".tmp")
        temporary.write_text(json.dumps(result, ensure_ascii=False, allow_nan=False), encoding="utf-8")
        temporary.replace(path)
    except (OSError, ValueError, TypeError):
        pass
    return result


def outfit(weather, now=None):
    """Return only known asset keys; manual wardrobe choices are resolved by the UI."""
    if not _valid_weather(weather):
        return {}
    now = time.time() if now is None else now
    local = location_time(weather, now)
    month = ((local.month + 5) % 12) + 1 if weather["latitude"] < 0 else local.month
    season = "leaf" if 3 <= month <= 5 else "lemon" if 6 <= month <= 8 else "maple" if 9 <= month <= 11 else "frost"
    code = weather["code"]
    daytime = bool(weather["is_day"])
    for sun in weather["sun"]:
        if (isinstance(sun, dict) and sun.get("date") == local.date().isoformat()
                and _number(sun.get("rise"), 0, 100_000_000_000) and _number(sun.get("set"), 0, 100_000_000_000)):
            daytime = sun["rise"] <= now < sun["set"]
            break
    if code >= 95:
        background, pin = "storm", "drop"
    elif 71 <= code <= 77 or code in (85, 86):
        background, pin = "snow", "frost"
    elif 51 <= code <= 67 or 80 <= code <= 82:
        background, pin = "rain", "drop"
    elif code in (45, 48):
        background, pin = "fog", season
    elif code in (2, 3):
        background, pin = "cloud", season
    else:
        background, pin = "sun" if daytime else "moon", season
    result = {"backdrop": background, "pin": pin}
    if weather["temperature"] <= 8:
        result["neck"] = "scarf-charcoal"
    elif weather["temperature"] <= 16:
        result["coat"] = "waistcoat"
    return result
