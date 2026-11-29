"""Open-data weather backend: DWD/Bright Sky for Germany, Open-Meteo worldwide."""

from __future__ import annotations

import base64
import json
import math
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
import zlib
from datetime import date as date_type, datetime, timedelta, timezone
from math import acos, asin, cos, degrees, radians, sin, tan
from pathlib import Path
from typing import Any
from zoneinfo import ZoneInfo

from brise_model import City, Settings, config_dir

BRIGHT_SKY = "https://api.brightsky.dev"
OPEN_METEO = "https://api.open-meteo.com/v1/forecast"
GEOCODING = "https://geocoding-api.open-meteo.com/v1/search"
USER_AGENT = "Brise/2.0 (native Qt weather client)"


def cache_dir() -> Path:
    path = config_dir() / "cache"
    path.mkdir(parents=True, exist_ok=True)
    return path


def cache_key(value: str) -> str:
    hashed = 0xCBF29CE484222325
    for byte in value.strip().lower().encode("utf-8"):
        hashed ^= byte
        hashed = (hashed * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return f"{hashed:016x}"


def _read_cache(name: str) -> Any:
    path = cache_dir() / f"{name}.json"
    try:
        with path.open(encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return None


def _write_cache(name: str, value: Any) -> None:
    path = cache_dir() / f"{name}.json"
    tmp = path.with_suffix(".json.tmp")
    try:
        with tmp.open("w", encoding="utf-8") as handle:
            json.dump(value, handle, separators=(",", ":"))
        tmp.replace(path)
    except OSError:
        pass


def get_json(url: str, query: dict[str, Any]) -> dict[str, Any]:
    full = f"{url}?{urllib.parse.urlencode(query)}"
    request = urllib.request.Request(full, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=28) as response:
        if response.status != 200:
            raise RuntimeError(f"Schnittstelle antwortet mit {response.status}")
        return json.loads(response.read().decode("utf-8"))


def number(value: Any) -> float | None:
    try:
        result = float(value)
    except (TypeError, ValueError):
        return None
    return result if math.isfinite(result) else None


def text(value: Any) -> str:
    return value if isinstance(value, str) else ""


def text_array(value: Any) -> list[str]:
    return [text(item) for item in value] if isinstance(value, list) else []


def open_meteo_condition(code: int, is_day: bool) -> tuple[str, str]:
    icon = {0: "clear-day" if is_day else "clear-night", 1: "partly-cloudy-day" if is_day else "partly-cloudy-night",
            2: "partly-cloudy-day" if is_day else "partly-cloudy-night", 3: "cloudy", 45: "fog", 48: "fog",
            51: "rain", 53: "rain", 55: "rain", 61: "rain", 63: "rain", 65: "rain", 80: "rain", 81: "rain", 82: "rain",
            56: "sleet", 57: "sleet", 66: "sleet", 67: "sleet", 71: "snow", 73: "snow", 75: "snow", 77: "snow",
            85: "snow", 86: "snow", 95: "thunderstorm", 96: "thunderstorm", 99: "thunderstorm"}.get(code, "cloudy")
    condition = {0: "clear", 1: "partly-cloudy", 2: "partly-cloudy", 3: "cloudy", 45: "fog", 48: "fog",
                 51: "rain", 53: "rain", 55: "rain", 61: "rain", 63: "rain", 65: "rain", 80: "rain", 81: "rain", 82: "rain",
                 56: "sleet", 57: "sleet", 66: "sleet", 67: "sleet", 71: "snow", 73: "snow", 75: "snow", 77: "snow",
                 85: "snow", 86: "snow", 95: "thunderstorm", 96: "thunderstorm", 99: "thunderstorm"}.get(code, "cloudy")
    return icon, condition


def sun_times(lat: float, lon: float, day: str, tz_name: str = "Europe/Berlin") -> tuple[str, str]:
    """Return local sunrise/sunset timestamps with the NOAA solar equations."""
    try:
        parsed = date_type.fromisoformat(day[:10])
        zone = ZoneInfo(tz_name)
    except (ValueError, KeyError):
        return "", ""
    day_of_year = parsed.timetuple().tm_yday
    gamma = 2.0 * 3.141592653589793 / 365.0 * (day_of_year - 1)
    eqtime = 229.18 * (
        0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma)
        - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma)
    )
    decl = (
        0.006918 - 0.399912 * cos(gamma) + 0.070257 * sin(gamma)
        - 0.006758 * cos(2 * gamma) + 0.000907 * sin(2 * gamma)
        - 0.002697 * cos(3 * gamma) + 0.00148 * sin(3 * gamma)
    )
    lat_rad = radians(lat)
    cos_zenith = cos(radians(90.833))
    cosine = cos_zenith / (cos(lat_rad) * cos(decl)) - tan(lat_rad) * tan(decl)
    if cosine < -1:
        return "", ""
    if cosine > 1:
        cosine = 1
    offset = degrees(acos(cosine))
    sunrise_minutes = 720 - 4 * (lon + offset) - eqtime
    sunset_minutes = 720 - 4 * (lon - offset) - eqtime
    local_noon = datetime.combine(parsed, datetime.min.time(), tzinfo=timezone.utc).astimezone(zone)
    midnight_utc = datetime(parsed.year, parsed.month, parsed.day, tzinfo=timezone.utc)
    local_midnight = midnight_utc.astimezone(zone)
    offset_hours = (local_midnight - midnight_utc).total_seconds() / 3600.0
    values = []
    for minutes in (sunrise_minutes, sunset_minutes):
        adjusted = minutes + offset_hours * 60.0
        day_offset = int(adjusted // 1440)
        minute_of_day = int(adjusted % 1440)
        local = datetime.combine(parsed, datetime.min.time(), tzinfo=zone) + timedelta(days=day_offset, minutes=minute_of_day)
        values.append(local.strftime("%Y-%m-%dT%H:%M:%S"))
    return values[0], values[1]


def apparent_temperature(temperature: float, wind: float | None, humidity: float | None) -> float:
    wind = wind or 0.0
    if temperature <= 10.0 and wind > 4.8:
        velocity = wind ** 0.16
        return 13.12 + 0.6215 * temperature - 11.37 * velocity + 0.3965 * temperature * velocity
    if temperature >= 27.0:
        return temperature + 0.33 * (humidity or 50.0) - 4.0
    return temperature


def _base_weather(city: City) -> dict[str, Any]:
    return {
        "city_id": city.id, "provider": "", "station": "", "observed_at": "",
        "temperature": 0.0, "feels_like": None, "humidity": None, "wind_speed": None,
        "wind_gust": None, "wind_dir": None, "pressure": None, "visibility": None,
        "precipitation": None, "dew_point": None, "cloud_cover": None,
        "sunshine_minutes": None, "night": False, "icon": "cloudy", "condition": "cloudy",
        "hours": [], "days": [], "alerts": [], "fetched_at": int(time.time()), "stale": False,
    }


def parse_bright_sky(current: dict[str, Any], hourly: dict[str, Any], city: City) -> dict[str, Any]:
    now = current.get("weather") if isinstance(current.get("weather"), dict) else {}
    records = hourly.get("weather") if isinstance(hourly.get("weather"), list) else []
    hours: list[dict[str, Any]] = []
    days: list[dict[str, Any]] = []
    for record in records:
        if not isinstance(record, dict):
            continue
        timestamp = text(record.get("timestamp"))
        if not timestamp:
            continue
        temperature = number(record.get("temperature"))
        icon = text(record.get("icon"))
        condition = text(record.get("condition"))
        hours.append({
            "timestamp": timestamp, "temperature": temperature, "icon": icon, "condition": condition,
            "precipitation": number(record.get("precipitation")) or 0.0,
            "probability": number(record.get("precipitation_probability")),
        })
        date = timestamp[:10]
        day = next((item for item in days if item["date"] == date), None)
        probability = number(record.get("precipitation_probability")) or 0.0
        if day is None:
            sunrise, sunset = sun_times(city.lat, city.lon, date)
            day = {"date": date, "high": temperature, "low": temperature, "icon": icon,
                   "condition": condition, "precipitation": 0.0, "probability": probability,
                   "sunrise": sunrise, "sunset": sunset}
            days.append(day)
        else:
            if temperature is not None:
                day["high"] = temperature if day["high"] is None else max(day["high"], temperature)
                day["low"] = temperature if day["low"] is None else min(day["low"], temperature)
            day["probability"] = max(day.get("probability", 0.0), probability)
        day["precipitation"] += number(record.get("precipitation")) or 0.0
    data = _base_weather(city)
    sources = current.get("sources")
    station = sources[0].get("station_name") if isinstance(sources, list) and sources and isinstance(sources[0], dict) else None
    icon = text(now.get("icon"))
    current_temp = number(now.get("temperature"))
    data.update({
        "provider": "dwd", "station": station or "DWD-Station", "observed_at": text(now.get("timestamp")),
        "temperature": current_temp,
        "feels_like": apparent_temperature(current_temp, number(now.get("wind_speed_10")),
                                           number(now.get("relative_humidity"))) if current_temp is not None else None,
        "humidity": number(now.get("relative_humidity")),
        "wind_speed": number(now.get("wind_speed_10")), "wind_gust": number(now.get("wind_gust_speed_10")),
        "wind_dir": number(now.get("wind_direction_10")), "pressure": number(now.get("pressure_msl")),
        "visibility": number(now.get("visibility")), "precipitation": number(now.get("precipitation_60")),
        "dew_point": number(now.get("dew_point")), "cloud_cover": number(now.get("cloud_cover")),
        "sunshine_minutes": number(now.get("sunshine_60")), "night": "night" in icon,
        "icon": icon, "condition": text(now.get("condition")) or "cloudy",
        "hours": hours, "days": days[:8],
    })
    return data


def parse_open_meteo(response: dict[str, Any], city: City) -> dict[str, Any]:
    current = response.get("current") if isinstance(response.get("current"), dict) else {}
    hourly_raw = response.get("hourly") if isinstance(response.get("hourly"), dict) else {}
    daily_raw = response.get("daily") if isinstance(response.get("daily"), dict) else {}
    code = int(number(current.get("weather_code")) or 3)
    is_day = int(number(current.get("is_day")) or 1) != 0
    icon, condition = open_meteo_condition(code, is_day)

    times = text_array(hourly_raw.get("time"))
    hours: list[dict[str, Any]] = []
    for index, timestamp in enumerate(times):
        def hourly_at(key: str, idx: int = index) -> Any:
            values = hourly_raw.get(key)
            return values[idx] if isinstance(values, list) and idx < len(values) else None
        temperature = number(hourly_at("temperature_2m"))
        if temperature is None:
            continue
        hour_code = int(number(hourly_at("weather_code")) or 3)
        hour_day = int(number(hourly_at("is_day")) or 1) != 0
        hour_icon, hour_condition = open_meteo_condition(hour_code, hour_day)
        hours.append({"timestamp": timestamp, "temperature": temperature, "icon": hour_icon,
                      "condition": hour_condition, "precipitation": number(hourly_at("precipitation")) or 0.0,
                      "probability": number(hourly_at("precipitation_probability"))})

    dates = text_array(daily_raw.get("time"))
    days: list[dict[str, Any]] = []
    for index, date in enumerate(dates):
        def daily_at(key: str, idx: int = index) -> Any:
            values = daily_raw.get(key)
            return values[idx] if isinstance(values, list) and idx < len(values) else None
        high = number(daily_at("temperature_2m_max"))
        if high is None:
            continue
        day_code = int(number(daily_at("weather_code")) or 3)
        day_icon, day_condition = open_meteo_condition(day_code, True)
        days.append({"date": date, "high": high, "low": number(daily_at("temperature_2m_min")) or high,
                     "icon": day_icon, "condition": day_condition,
                     "precipitation": number(daily_at("precipitation_sum")) or 0.0,
                     "probability": number(daily_at("precipitation_probability_max")) or 0.0,
                     "sunrise": text(daily_at("sunrise")), "sunset": text(daily_at("sunset"))})

    data = _base_weather(city)
    # Open-Meteo reports sunshine_duration per day, not in the current block.
    sunshine = None
    sunshine_values = daily_raw.get("sunshine_duration")
    current_date = text(current.get("time"))[:10]
    if current_date and isinstance(sunshine_values, list):
        for index, date in enumerate(dates):
            if date == current_date and index < len(sunshine_values):
                sunshine = number(sunshine_values[index])
                break
    if sunshine is None:
        sunshine = number(current.get("sunshine_duration"))
    data.update({
        "provider": "open-meteo", "station": "Open-Meteo", "observed_at": text(current.get("time")),
        "temperature": number(current.get("temperature_2m")),
        "feels_like": number(current.get("apparent_temperature")),
        "humidity": number(current.get("relative_humidity_2m")),
        "wind_speed": number(current.get("wind_speed_10m")), "wind_gust": number(current.get("wind_gusts_10m")),
        "wind_dir": number(current.get("wind_direction_10m")), "pressure": number(current.get("pressure_msl")),
        "visibility": number(current.get("visibility")), "precipitation": number(current.get("precipitation")),
        "dew_point": number(current.get("dew_point_2m")), "cloud_cover": number(current.get("cloud_cover")),
        "sunshine_minutes": sunshine / 60.0 if sunshine is not None else None,
        "night": not is_day, "icon": icon, "condition": condition, "hours": hours, "days": days,
        "timezone": text(response.get("timezone")) or "Europe/Berlin",
    })
    return data


def alerts_for(city: City) -> tuple[list[dict[str, str]], bool]:
    """Return alerts and whether the alert source could be queried successfully."""
    if city.country.upper() != "DE":
        return [], True
    try:
        now = datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")
        payload = get_json(f"{BRIGHT_SKY}/alerts", {"lat": city.lat, "lon": city.lon, "tz": "Europe/Berlin", "date": now})
    except Exception:
        return [], False
    result = []
    for alert in payload.get("alerts", []) if isinstance(payload.get("alerts"), list) else []:
        if not isinstance(alert, dict):
            continue
        expires = text(alert.get("expires"))
        try:
            expiry = datetime.fromisoformat(expires.replace("Z", "+00:00")).timestamp()
        except ValueError:
            continue
        if expiry <= time.time():
            continue
        result.append({"event": text(alert.get("event")), "headline": text(alert.get("headline")),
                       "severity": text(alert.get("severity")), "expires": expires})
    return result, True


def as_v1_bundle(data: dict[str, Any], city: City | None = None) -> dict[str, Any]:
    """Return a v1-shaped weather bundle while keeping native compatibility keys.

    The Qt view consumes the same pre-formatted model as the old HTML client.
    Live fetching still produces the compact native structure, so normalise it
    into the v1 cache shape before the model builder sees it.
    """
    if not isinstance(data, dict):
        data = {}
    bundle = dict(data)
    if isinstance(bundle.get("current"), dict) and isinstance(bundle.get("hourly"), list):
        if city is not None and not bundle.get("city_id"):
            bundle["city_id"] = city.id
        bundle.setdefault("current_sources", [])
        bundle.setdefault("alerts_available", True)
        bundle.setdefault("timezone", "Europe/Berlin")
        return bundle

    station = text(bundle.get("station")) or "Wetterstation"
    bundle["current"] = {
        "timestamp": text(bundle.get("observed_at")),
        "temperature": number(bundle.get("temperature")),
        "relative_humidity": number(bundle.get("humidity")),
        "wind_speed_10": number(bundle.get("wind_speed")),
        "wind_gust_speed_10": number(bundle.get("wind_gust")),
        "wind_direction_10": number(bundle.get("wind_dir")),
        "wind_gust_direction_10": number(bundle.get("wind_dir")),
        "pressure_msl": number(bundle.get("pressure")),
        "visibility": number(bundle.get("visibility")),
        "cloud_cover": number(bundle.get("cloud_cover")),
        "dew_point": number(bundle.get("dew_point")),
        "precipitation_60": number(bundle.get("precipitation")),
        "sunshine_60": number(bundle.get("sunshine_minutes")),
        "solar_60": None,
        "icon": text(bundle.get("icon")) or "cloudy",
        "condition": text(bundle.get("condition")) or "dry",
        "source_id": 1,
        "fallback_source_ids": {},
    }
    hours: list[dict[str, Any]] = []
    for record in bundle.get("hours") if isinstance(bundle.get("hours"), list) else []:
        if not isinstance(record, dict) or not text(record.get("timestamp")):
            continue
        hours.append({
            "timestamp": text(record.get("timestamp")),
            "temperature": number(record.get("temperature")),
            "icon": text(record.get("icon")) or "cloudy",
            "condition": text(record.get("condition")) or "dry",
            "precipitation": number(record.get("precipitation")) or 0.0,
            "precipitation_probability": number(record.get("probability")),
            "precipitation_probability_6h": None,
            "relative_humidity": None,
            "wind_speed": None,
            "wind_direction": None,
            "wind_gust_speed": None,
            "cloud_cover": None,
            "dew_point": None,
            "pressure_msl": None,
            "visibility": None,
            "sunshine": None,
            "solar": None,
            "fallback_source_ids": {},
        })
    bundle["hourly"] = hours

    alerts: list[dict[str, Any]] = []
    for alert in bundle.get("alerts") if isinstance(bundle.get("alerts"), list) else []:
        if not isinstance(alert, dict):
            continue
        alerts.append({
            "event_de": text(alert.get("event")) or "Wetterereignis",
            "event_en": text(alert.get("event")),
            "headline_de": text(alert.get("headline")) or "Amtliche DWD-Warnung",
            "headline_en": text(alert.get("headline")),
            "description_de": text(alert.get("description")),
            "description_en": text(alert.get("description")),
            "instruction_de": text(alert.get("instruction")),
            "instruction_en": text(alert.get("instruction")),
            "severity": text(alert.get("severity")) or "minor",
            "status": text(alert.get("status")) or "actual",
            "onset": text(alert.get("onset") or alert.get("effective")),
            "expires": text(alert.get("expires")),
        })
    bundle["alerts"] = alerts
    bundle["current_sources"] = [{
        "id": 1,
        "station_name": station,
        "observation_type": "native",
        "distance": 0,
    }]
    bundle["alerts_available"] = bundle.get("alerts_available") is not False
    bundle["timezone"] = text(bundle.get("timezone")) or "Europe/Berlin"
    if city is not None and not bundle.get("city_id"):
        bundle["city_id"] = city.id
    return bundle


def cached_weather(city: City, settings: Settings) -> dict[str, Any] | None:
    """Return the last stored bundle for a city without touching the network."""
    provider = "dwd" if settings.uses_dwd(city) else "om"
    cached = _read_cache(f"weather_{cache_key(city.id)}_{provider}")
    if not isinstance(cached, dict):
        return None
    return as_v1_bundle(cached, city)


def fetch_weather(city: City, settings: Settings, force: bool = False) -> dict[str, Any]:
    provider = "dwd" if settings.uses_dwd(city) else "om"
    key = f"weather_{cache_key(city.id)}_{provider}"
    cached = _read_cache(key)
    if not force and isinstance(cached, dict):
        age = time.time() - float(cached.get("fetched_at", 0) or 0)
        if 0 <= age < 600:
            return as_v1_bundle(cached, city)
    try:
        if settings.uses_dwd(city):
            now = datetime.now(timezone.utc)
            params = {"lat": city.lat, "lon": city.lon, "tz": "Europe/Berlin", "units": "dwd", "max_dist": "50000"}
            current = get_json(f"{BRIGHT_SKY}/current_weather", params)
            hourly = get_json(f"{BRIGHT_SKY}/weather", {
                "date": (now - timedelta(hours=30)).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
                "last_date": (now + timedelta(days=8)).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
                "lat": city.lat, "lon": city.lon, "tz": "Europe/Berlin", "units": "dwd",
            })
            data = parse_bright_sky(current, hourly, city)
        else:
            response = get_json(OPEN_METEO, {
                "latitude": city.lat, "longitude": city.lon,
                "current": "temperature_2m,relative_humidity_2m,apparent_temperature,dew_point_2m,precipitation,weather_code,cloud_cover,pressure_msl,visibility,wind_speed_10m,wind_direction_10m,wind_gusts_10m,is_day",
                "hourly": "temperature_2m,precipitation,precipitation_probability,weather_code,is_day",
                "daily": "temperature_2m_max,temperature_2m_min,weather_code,precipitation_sum,precipitation_probability_max,sunrise,sunset,sunshine_duration",
                "timezone": "auto", "forecast_days": 8, "past_days": 2,
                "wind_speed_unit": "kmh", "precipitation_unit": "mm",
            })
            data = parse_open_meteo(response, city)
        alerts, alerts_available = alerts_for(city)
        data["alerts"] = alerts
        data["alerts_available"] = alerts_available
        data = as_v1_bundle(data, city)
        _write_cache(key, data)
        return data
    except Exception as error:
        if isinstance(cached, dict):
            cached = as_v1_bundle(cached, city)
            cached["stale"] = True
            return cached
        raise RuntimeError(str(error)) from error


def fetch_germany(cities: list[City]) -> list[dict[str, Any]]:
    """Fetch compact current observations for the Germany overview."""
    params = {"tz": "Europe/Berlin", "units": "dwd", "max_dist": "50000"}

    def one(city: City) -> dict[str, Any]:
        try:
            payload = get_json(f"{BRIGHT_SKY}/current_weather", {**params, "lat": city.lat, "lon": city.lon})
            current = payload.get("weather") if isinstance(payload.get("weather"), dict) else {}
            return {
                "id": city.id, "name": city.name, "state": city.state,
                "lat": city.lat, "lon": city.lon,
                "temperature": number(current.get("temperature")),
                "wind": number(current.get("wind_speed_10")),
                "sunshine": number(current.get("sunshine_60")),
                "icon": text(current.get("icon")) or "cloudy",
                "condition": text(current.get("condition")),
            }
        except Exception:
            return {
                "id": city.id, "name": city.name, "state": city.state,
                "lat": city.lat, "lon": city.lon,
                "temperature": None, "wind": None, "sunshine": None,
                "icon": "cloudy", "condition": "",
            }

    with ThreadPoolExecutor(max_workers=6) as pool:
        return list(pool.map(one, cities))


def search_places(query: str, language: str) -> list[City]:
    if len(query.strip()) < 2:
        return []
    payload = get_json(GEOCODING, {"name": query.strip(), "count": 12, "language": language})
    cities: list[City] = []
    for result in payload.get("results", []) if isinstance(payload.get("results"), list) else []:
        if not isinstance(result, dict):
            continue
        lat, lon = number(result.get("latitude")), number(result.get("longitude"))
        name = text(result.get("name"))
        if lat is None or lon is None or not name:
            continue
        country = (text(result.get("country_code")) or "DE").upper()
        identifier = result.get("id")
        city_id = f"ort-{int(identifier)}" if isinstance(identifier, int) else f"ort-{cache_key(f'{name}-{lat}-{lon}')}"
        state = text(result.get("admin1")) or text(result.get("country"))
        cities.append(City(city_id, name, state, lat, lon, country, True))
    return cities


def decode_radar_frame(encoded: str, width: int, height: int, step: int) -> tuple[int, int, str] | None:
    try:
        compressed = base64.b64decode(encoded)
        raw = zlib.decompress(compressed)
    except (ValueError, zlib.error):
        return None
    expected = width * height * 2
    if len(raw) < expected:
        return None
    raw = raw[:expected]
    out_width = (width + step - 1) // step
    out_height = (height + step - 1) // step
    sums = [0] * (out_width * out_height)
    counts = [0] * (out_width * out_height)
    for y in range(height):
        row = y * width
        out_row = (y // step) * out_width
        for x in range(width):
            index = (row + x) * 2
            value = raw[index] | (raw[index + 1] << 8)
            if value == 0:
                continue
            slot = out_row + x // step
            sums[slot] += value
            counts[slot] += 1
    out = bytes(min(sum_value // count, 255) if count else 0 for sum_value, count in zip(sums, counts))
    return out_width, out_height, base64.b64encode(out).decode("ascii")


def fetch_radar(city: City, force: bool = False) -> dict[str, Any]:
    key = f"radar_{cache_key(f'{city.lat:.4f}')}_{cache_key(f'{city.lon:.4f}')}"
    cached = _read_cache(key)
    if not force and isinstance(cached, dict):
        age = time.time() - cached.get("fetched_at", 0)
        if 0 <= age < 240:
            return cached
    now = datetime.now(timezone.utc)
    try:
        payload = get_json(f"{BRIGHT_SKY}/radar", {
            "lat": city.lat, "lon": city.lon, "distance": 120000,
            "date": (now - timedelta(minutes=65)).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
            "last_date": (now + timedelta(minutes=95)).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
            "format": "compressed", "tz": "Europe/Berlin",
        })
    except Exception as error:
        if isinstance(cached, dict):
            cached["stale"] = True
            return cached
        raise RuntimeError(str(error)) from error
    bbox = payload.get("bbox")
    if not isinstance(bbox, list) or len(bbox) != 4:
        raise RuntimeError("Radar-Antwort ohne Box.")
    top, left, bottom, right = [int(item) for item in bbox]
    full_width, full_height = right - left + 1, bottom - top + 1
    if full_width <= 0 or full_height <= 0 or full_width > 900 or full_height > 900:
        raise RuntimeError("Ungültige Radar-Auflösung.")
    step = max(1, math.ceil(max(full_width, full_height) / 180))
    records = payload.get("radar") if isinstance(payload.get("radar"), list) else []
    frames: list[dict[str, Any]] = []
    for record in records[-31:]:
        if not isinstance(record, dict):
            continue
        encoded = text(record.get("precipitation_5"))
        if not encoded:
            continue
        decoded = decode_radar_frame(encoded, full_width, full_height, step)
        if decoded:
            width, height, data = decoded
            frames.append({"timestamp": text(record.get("timestamp")), "width": width, "height": height, "data": data})
    if not frames:
        if isinstance(cached, dict):
            cached["stale"] = True
            return cached
        raise RuntimeError("Keine Radardaten verfügbar.")
    data = {"frames": frames, "distance": 120000, "fetched_at": int(time.time()), "stale": False}
    _write_cache(key, data)
    return data
