"""Standalone port of the Brise v1.1.0 JavaScript weather model.

The module turns a v1 cache bundle (as written by the old web client) into a
completely JSON/Qt-safe dictionary that can be consumed directly by a native
QML view.  All dates/times in the returned structure are ISO strings in the
bundle timezone (``Europe/Berlin`` by default), all labels are the German
strings produced by the old ``Intl`` based formatters.

Only :func:`build_model` is required by the QML bridge, but the individual
formatting helpers from ``ui/js/weather.js`` are exposed as well (camelCase
names mirror the JavaScript originals, snake_case aliases are available too).
"""

from __future__ import annotations

import math
from datetime import date as date_type
from datetime import datetime, timedelta, timezone
from typing import Any, Mapping
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

try:
    from brise_i18n import tr as _i18n_tr
except Exception:
    _i18n_tr = None

__all__ = [
    "build_model",
    "DEFAULT_SETTINGS",
    "TIME_ZONE",
    "formatTime", "format_time",
    "formatWeekday", "format_weekday",
    "formatDateLong", "format_date_long",
    "formatDateShort", "format_date_short",
    "formatTitleDate", "format_title_date",
    "formatRelative", "format_relative",
    "formatDuration", "format_duration",
    "formatDurationShort", "format_duration_short",
    "formatTemp", "format_temp",
    "formatTempExact", "format_temp_exact",
    "tempValue", "temp_value",
    "formatWind", "format_wind",
    "windValue", "wind_value",
    "windLabel", "wind_label",
    "formatPrecip", "format_precip",
    "precipitationValue", "precipitation_value",
    "precipitationLabel", "precipitation_label",
    "formatVisibility", "format_visibility",
    "visibilityValue", "visibility_value",
    "cardinalDirection", "cardinal_direction",
    "cardinalLong", "cardinal_long",
    "beaufort",
    "feelsLikeCelsius", "feels_like_celsius",
    "solarTimes", "solar_times",
    "sunProgress", "sun_progress",
    "moonInfo", "moon_info",
    "pressureTrend", "pressure_trend",
    "dominantIcon", "dominant_icon",
    "dominantDailyIcon", "dominant_daily_icon",
    "iconLabel", "icon_label",
    "iconFamily", "icon_family",
    "isNightIcon", "is_night_icon",
    "normalizeDailyIcon", "normalize_daily_icon",
    "iconForCondition", "icon_for_condition",
    "toDate", "to_date",
    "localParts", "local_parts",
    "localDayKey", "local_day_key",
    "dayKeyDate", "day_key_date",
    "escapeHTML", "escape_html",
    "formatPressure", "format_pressure",
    "formatVisibilityLine", "format_visibility_line",
    "formatAlertExpiry", "format_alert_expiry",
    "formatAlertPeriod", "format_alert_period",
    "instantHourLabel", "instant_hour_label",
    "formatUpdated", "format_updated",
    "metricBarWidth", "metric_bar_width",
    "formatHourKey", "format_hour_key",
    "weatherSummaryText", "weather_summary_text",
    "setWeatherLocale", "set_weather_locale",
    "setWeatherTimeZone", "set_weather_time_zone",
]

TIME_ZONE = "Europe/Berlin"

DEFAULT_SETTINGS: dict[str, Any] = {
    "theme": "night",
    "accent": "mint",
    "temp_unit": "c",
    "wind_unit": "kmh",
    "precip_unit": "mm",
    "provider": "dwd",
    "country": "DE",
    "language": "de",
}

ICON_LABELS = {
    "de": {
        "clear-day": "Klar",
        "clear-night": "Klar",
        "partly-cloudy-day": "Leicht bewölkt",
        "partly-cloudy-night": "Leicht bewölkt",
        "cloudy": "Bewölkt",
        "fog": "Nebel",
        "wind": "Windig",
        "rain": "Regen",
        "sleet": "Schneeregen",
        "snow": "Schnee",
        "hail": "Hagel",
        "thunderstorm": "Gewitter",
    },
    "en": {
        "clear-day": "Clear",
        "clear-night": "Clear",
        "partly-cloudy-day": "Partly cloudy",
        "partly-cloudy-night": "Partly cloudy",
        "cloudy": "Cloudy",
        "fog": "Fog",
        "wind": "Windy",
        "rain": "Rain",
        "sleet": "Sleet",
        "snow": "Snow",
        "hail": "Hail",
        "thunderstorm": "Thunderstorm",
    },
    "nl": {
        "clear-day": "Helder",
        "clear-night": "Helder",
        "partly-cloudy-day": "Licht bewolkt",
        "partly-cloudy-night": "Licht bewolkt",
        "cloudy": "Bewolkt",
        "fog": "Mist",
        "wind": "Winderig",
        "rain": "Regen",
        "sleet": "Sneeuwregen",
        "snow": "Sneeuw",
        "hail": "Hagel",
        "thunderstorm": "Onweer",
    },
}

CONDITION_LABELS = {
    "de": {
        "dry": "Trocken",
        "fog": "Nebel",
        "rain": "Regen",
        "sleet": "Schneeregen",
        "snow": "Schnee",
        "hail": "Hagel",
        "thunderstorm": "Gewitter",
    },
    "en": {
        "dry": "Dry",
        "fog": "Fog",
        "rain": "Rain",
        "sleet": "Sleet",
        "snow": "Snow",
        "hail": "Hail",
        "thunderstorm": "Thunderstorm",
    },
    "nl": {
        "dry": "Droog",
        "fog": "Mist",
        "rain": "Regen",
        "sleet": "Sneeuwregen",
        "snow": "Sneeuw",
        "hail": "Hagel",
        "thunderstorm": "Onweer",
    },
}

LOCALE_TAGS = {"de": "de-DE", "en": "en-GB", "nl": "nl-NL"}

# Intl de-DE weekday/month names (long values are used by formatDateLong).
_WEEKDAYS = {
    "de": ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"],
    "en": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"],
    "nl": ["maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag", "zondag"],
}
_WEEKDAYS_SHORT = {
    "de": ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"],
    "en": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
    "nl": ["ma", "di", "wo", "do", "vr", "za", "zo"],
}
_MONTHS = {
    "de": ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August",
           "September", "Oktober", "November", "Dezember"],
    "en": ["January", "February", "March", "April", "May", "June", "July", "August",
           "September", "October", "November", "December"],
    "nl": ["januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus",
           "september", "oktober", "november", "december"],
}
_MONTHS_SHORT = {
    "de": ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"],
    "en": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
    "nl": ["jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep", "okt", "nov", "dec"],
}

_ACTIVE_LOCALE = "de"
_ACTIVE_TZ = TIME_ZONE

_STRINGS = {
    "de": {
        "now": "JETZT",
        "dry": "trocken",
        "no_chart_data": "Noch keine Verlaufsdaten verfügbar.",
        "up_to_rain": "bis {count} % Regen",
        "direction_unknown": "Richtung unbekannt",
        "today": "Heute",
        "tomorrow": "Morgen",
        "now_short": "Jetzt",
        "rain_likely_from": "Ab {time} Uhr wird Regen wahrscheinlich.",
        "dry_12h": "In den nächsten 12 Stunden bleibt es voraussichtlich trocken.",
        "weather_warning": "Wetterwarnung",
        "official_dwd_warning": "Amtliche DWD-Warnung",
        "weather_event": "Wetterereignis",
        "weather_station": "Wetterstation",
        "before_sunrise": "Vor Sonnenaufgang",
        "after_sunset": "Sonne ist untergegangen",
        "day_percent": "{percent} % des Tages",
        "waxing": "zunehmend",
        "waning": "abnehmend",
        "days_old": "{count} Tage alt",
        "illuminated": "{percent} % beleuchtet",
        "rain_prob_rises": "Ab {time} Uhr steigt die Regenwahrscheinlichkeit.",
        "dry_next_hours": "Die nächsten Stunden bleiben voraussichtlich trocken.",
        "tip_warning_title": "Amtliche Warnung beachten",
        "tip_warning_text": "{event}: {headline}. Prüfe die DWD-Hinweise für deine Region.",
        "tip_thunder_title": "Gewitter im Anmarsch",
        "tip_thunder_text": "Halte dich von offenen Flächen und hohen Bäumen fern. Lose Gegenstände auf Balkon und Terrasse sichern.",
        "tip_cold_title": "Warm durch den Tag",
        "tip_frosty": "Es ist frostig.",
        "tip_snow_possible": "Schnee und Schneeregen sind möglich.",
        "tip_cold_suffix": " Eine warme Schicht, Handschuhe und feste Schuhe machen den Weg angenehmer.",
        "tip_wind_title": "Der Wind legt zu",
        "tip_wind_text": "Mit kräftigen Böen rechnen. Fahrradanhänger, Schirme und alles Leichte lieber gut sichern.",
        "tip_rain_title": "Regenjacke einpacken",
        "tip_rain_busy": "Heute kommt einiges zusammen.",
        "tip_rain_light": "Für den Weg reicht meist ein leichter Schutz.",
        "tip_warm_title": "Sommerlich warm",
        "tip_warm_text": "Trinke genug Wasser und such dir für die Mittagsstunden ein schattiges Plätzchen. Die Abendluft wird angenehmer.",
        "tip_clear_morning": "Der Morgen bleibt klar",
        "tip_clear_golden": "Die goldene Stunde wartet",
        "tip_clear_sky": "Kaum Wolken am Himmel. ",
        "tip_golden_text": "Rund um {time} Uhr taucht die Sonne alles in warmes Licht.",
        "tip_evening_walk": "Ein guter Abend für einen langen Spaziergang.",
        "tip_grey_title": "Grau, aber trocken",
        "tip_grey_text": "Dichte Wolken, aber kaum Regen in Sicht. Die Luft bleibt ruhig — ein guter Moment für eine Runde draußen.",
        "tip_calm_title": "Ein ruhiger Tag",
        "tip_rain_later": "Später kann etwas Regen dazukommen.",
        "tip_dry_hours": "Für die nächsten Stunden ist kaum Regen unterwegs.",
        "offline_data": "Offline-Daten",
        "updated": "Aktualisiert {value}",
        "hero_dry": "Voraussichtlich trocken — ruhiges Wetter in Sicht.",
        "daylight": "Tageslicht: {value}",
        "since_sunrise": "seit Sonnenaufgang",
        "active_now": "aktuell aktiv",
        "until": "bis {day} {time}",
        "from": "ab {day} {time} Uhr",
        "until_time": "bis {day} {time} Uhr",
        "time_unknown": "Zeitpunkt unbekannt",
        "o_clock": " Uhr",
        "stable": "stabil",
        "rising": "steigend",
        "falling": "fallend",
        "just_now": "gerade eben",
        "in_short": "in Kürze",
        "in_1_hour": "in 1 Stunde",
        "in_hours": "in {count} Stunden",
        "1_min_ago": "vor 1 Minute",
        "mins_ago": "vor {count} Minuten",
        "1_hour_ago": "vor 1 Stunde",
        "hours_ago": "vor {count} Stunden",
        "1_day_ago": "vor 1 Tag",
        "days_ago": "vor {count} Tagen",
        "unknown": "Unbekannt",
    },
    "en": {
        "now": "NOW",
        "dry": "dry",
        "no_chart_data": "No history data available yet.",
        "up_to_rain": "up to {count} % rain",
        "direction_unknown": "Direction unknown",
        "today": "Today",
        "tomorrow": "Tomorrow",
        "now_short": "Now",
        "rain_likely_from": "Rain becomes likely from {time}.",
        "dry_12h": "It is expected to stay dry for the next 12 hours.",
        "weather_warning": "Weather warning",
        "official_dwd_warning": "Official DWD warning",
        "weather_event": "Weather event",
        "weather_station": "Weather station",
        "before_sunrise": "Before sunrise",
        "after_sunset": "The sun has set",
        "day_percent": "{percent} % of the day",
        "waxing": "waxing",
        "waning": "waning",
        "days_old": "{count} days old",
        "illuminated": "{percent} % illuminated",
        "rain_prob_rises": "The chance of rain rises from {time}.",
        "dry_next_hours": "The next few hours are expected to stay dry.",
        "tip_warning_title": "Pay attention to the official warning",
        "tip_warning_text": "{event}: {headline}. Check the DWD advice for your region.",
        "tip_thunder_title": "Thunderstorm on the way",
        "tip_thunder_text": "Stay away from open areas and tall trees. Secure loose objects on the balcony and terrace.",
        "tip_cold_title": "Warm all day",
        "tip_frosty": "It is frosty.",
        "tip_snow_possible": "Snow and sleet are possible.",
        "tip_cold_suffix": " A warm layer, gloves and sturdy shoes make the trip more pleasant.",
        "tip_wind_title": "The wind is picking up",
        "tip_wind_text": "Expect strong gusts. Secure bike trailers, umbrellas and anything light.",
        "tip_rain_title": "Pack a rain jacket",
        "tip_rain_busy": "Quite a bit is adding up today.",
        "tip_rain_light": "A light layer is usually enough for the trip.",
        "tip_warm_title": "Warm and summery",
        "tip_warm_text": "Drink enough water and find a shady spot around midday. The evening air will be more pleasant.",
        "tip_clear_morning": "The morning stays clear",
        "tip_clear_golden": "The golden hour is waiting",
        "tip_clear_sky": "Hardly any clouds in the sky. ",
        "tip_golden_text": "Around {time} the sun bathes everything in warm light.",
        "tip_evening_walk": "A good evening for a long walk.",
        "tip_grey_title": "Grey but dry",
        "tip_grey_text": "Dense clouds but little rain in sight. The air stays calm — a good moment for a stint outside.",
        "tip_calm_title": "A calm day",
        "tip_rain_later": "A little rain may arrive later.",
        "tip_dry_hours": "There is little rain on the way for the next few hours.",
        "offline_data": "Offline data",
        "updated": "Updated {value}",
        "hero_dry": "Expected to stay dry — calm weather ahead.",
        "daylight": "Daylight: {value}",
        "since_sunrise": "since sunrise",
        "active_now": "currently active",
        "until": "until {day} {time}",
        "from": "from {day} at {time}",
        "until_time": "until {day} at {time}",
        "time_unknown": "Time unknown",
        "o_clock": "",
        "stable": "steady",
        "rising": "rising",
        "falling": "falling",
        "just_now": "just now",
        "in_short": "shortly",
        "in_1_hour": "in 1 hour",
        "in_hours": "in {count} hours",
        "1_min_ago": "1 minute ago",
        "mins_ago": "{count} minutes ago",
        "1_hour_ago": "1 hour ago",
        "hours_ago": "{count} hours ago",
        "1_day_ago": "1 day ago",
        "days_ago": "{count} days ago",
        "unknown": "Unknown",
    },
    "nl": {
        "now": "NU",
        "dry": "droog",
        "no_chart_data": "Nog geen verloopgegevens beschikbaar.",
        "up_to_rain": "tot {count} % regen",
        "direction_unknown": "Richting onbekend",
        "today": "Vandaag",
        "tomorrow": "Morgen",
        "now_short": "Nu",
        "rain_likely_from": "Vanaf {time} uur wordt regen waarschijnlijk.",
        "dry_12h": "De komende 12 uur blijft het naar verwachting droog.",
        "weather_warning": "Weerwaarschuwing",
        "official_dwd_warning": "Officiële DWD-waarschuwing",
        "weather_event": "Weergebeurtenis",
        "weather_station": "Weerstation",
        "before_sunrise": "Voor zonsopkomst",
        "after_sunset": "De zon is ondergegaan",
        "day_percent": "{percent} % van de dag",
        "waxing": "wassend",
        "waning": "afnemend",
        "days_old": "{count} dagen oud",
        "illuminated": "{percent} % verlicht",
        "rain_prob_rises": "Vanaf {time} uur stijgt de regenkans.",
        "dry_next_hours": "De komende uren blijven naar verwachting droog.",
        "tip_warning_title": "Let op de officiële waarschuwing",
        "tip_warning_text": "{event}: {headline}. Check de DWD-tips voor jouw regio.",
        "tip_thunder_title": "Onweer onderweg",
        "tip_thunder_text": "Blijf weg van open plekken en hoge bomen. Zet losse spullen op balkon en terras vast.",
        "tip_cold_title": "Warm door de dag",
        "tip_frosty": "Het is ijzig.",
        "tip_snow_possible": "Sneeuw en sneeuwregen zijn mogelijk.",
        "tip_cold_suffix": " Een warme laag, handschoenen en stevige schoenen maken de weg aangenamer.",
        "tip_wind_title": "De wind neemt toe",
        "tip_wind_text": "Reken op krachtige windstoten. Zet fietsaanhangers, parasols en alles wat licht is goed vast.",
        "tip_rain_title": "Neem een regenjas mee",
        "tip_rain_busy": "Vandaag komt er behoorlijk wat bij elkaar.",
        "tip_rain_light": "Een lichte bescherming is meestal genoeg voor onderweg.",
        "tip_warm_title": "Zomers warm",
        "tip_warm_text": "Drink genoeg water en zoek rond het middaguur een schaduwrijk plekje. De avondlucht wordt aangenamer.",
        "tip_clear_morning": "De ochtend blijft helder",
        "tip_clear_golden": "Het gouden uur wacht",
        "tip_clear_sky": "Bijna geen wolken aan de hemel. ",
        "tip_golden_text": "Rond {time} uur zet de zon alles in warm licht.",
        "tip_evening_walk": "Een goede avond voor een lange wandeling.",
        "tip_grey_title": "Grijs maar droog",
        "tip_grey_text": "Dichte wolken, maar weinig regen in zicht. De lucht blijft rustig — een goed moment voor een rondje buiten.",
        "tip_calm_title": "Een rustige dag",
        "tip_rain_later": "Later kan er wat regen bijkomen.",
        "tip_dry_hours": "De komende uren is er nauwelijks regen onderweg.",
        "offline_data": "Offline gegevens",
        "updated": "Bijgewerkt {value}",
        "hero_dry": "Naar verwachting droog — rustig weer in zicht.",
        "daylight": "Daglicht: {value}",
        "since_sunrise": "sinds zonsopkomst",
        "active_now": "nu actief",
        "until": "tot {day} {time}",
        "from": "vanaf {day} om {time}",
        "until_time": "tot {day} om {time}",
        "time_unknown": "Tijd onbekend",
        "o_clock": " uur",
        "stable": "stabiel",
        "rising": "stijgend",
        "falling": "dalend",
        "just_now": "net",
        "in_short": "binnenkort",
        "in_1_hour": "over 1 uur",
        "in_hours": "over {count} uur",
        "1_min_ago": "1 minuut geleden",
        "mins_ago": "{count} minuten geleden",
        "1_hour_ago": "1 uur geleden",
        "hours_ago": "{count} uur geleden",
        "1_day_ago": "1 dag geleden",
        "days_ago": "{count} dagen geleden",
        "unknown": "Onbekend",
    },
}


def _t(key: str, locale: str | None = None, **kwargs: Any) -> str:
    lang = _locale(locale)
    text = _STRINGS.get(lang, _STRINGS["de"]).get(key)
    if text is None:
        text = _STRINGS["de"].get(key, key)
    if kwargs:
        try:
            return text.format(**kwargs)
        except Exception:
            return text
    return text


def _localized_alert_text(raw: Any, key: str, locale: str | None = None, fallback: str = "") -> str:
    """Prefer the alert text in the active language before the German source."""
    order = ("de", "en") if _locale(locale) == "de" else ("en", "de")
    for lang in order:
        value = _text(raw.get(f"{key}_{lang}")) if isinstance(raw, Mapping) else ""
        if value:
            return value
    return fallback


# ---------------------------------------------------------------------------
# low level helpers
# ---------------------------------------------------------------------------

def _text(value: Any, default: str = "") -> str:
    return value if isinstance(value, str) else default


def _dict(value: Any) -> dict[str, Any]:
    return dict(value) if isinstance(value, Mapping) else {}


def _list(value: Any) -> list[Any]:
    return list(value) if isinstance(value, (list, tuple)) else []


def _get(value: Any, key: str, default: Any = None, *aliases: str) -> Any:
    """Read a key from a mapping or from an object (dataclasses included)."""
    if isinstance(value, Mapping):
        for name in (key, *aliases):
            if name in value:
                return value[name]
        return default
    for name in (key, *aliases):
        if hasattr(value, name):
            return getattr(value, name)
    return default


def _finite(value: Any) -> float | None:
    """Equivalent of JS ``typeof v === 'number' && Number.isFinite(v)``."""
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    result = float(value)
    return result if math.isfinite(result) else None


def _number(value: Any, default: float | None = None) -> float | None:
    """Lenient numeric conversion used for configuration/coordinates."""
    if isinstance(value, bool):
        return default
    try:
        result = float(value)
    except (TypeError, ValueError):
        return default
    return result if math.isfinite(result) else default


def _int(value: Any, default: int = 0) -> int:
    number = _number(value)
    return int(number) if number is not None else default


def _safe_copy(value: Any) -> Any:
    """Recursively make a value JSON/Qt-safe."""
    if value is None or isinstance(value, (str, bool, int)):
        return value
    if isinstance(value, float):
        return value if math.isfinite(value) else None
    if isinstance(value, datetime):
        return _iso(value)
    if isinstance(value, date_type):
        return value.isoformat()
    if isinstance(value, Mapping):
        return {str(k): _safe_copy(v) for k, v in value.items()}
    if isinstance(value, (list, tuple, set)):
        return [_safe_copy(v) for v in value]
    if hasattr(value, "__dict__"):
        return {str(k): _safe_copy(v) for k, v in vars(value).items()}
    return str(value)


def _clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def _js_round(value: float) -> int:
    """JavaScript Math.round (ties go towards +infinity)."""
    return math.floor(value + 0.5)


def _to_fixed(value: Any, digits: int = 0) -> str:
    """JavaScript Number.toFixed for the value ranges used by the UI."""
    number = _number(value)
    if number is None:
        return "–"
    factor = 10 ** digits
    scaled = number * factor
    negative = scaled < 0 or (scaled == 0 and math.copysign(1.0, scaled) < 0)
    rounded = math.floor(abs(scaled) + 0.5) / factor
    result = f"{rounded:.{digits}f}"
    if negative and not result.startswith("-"):
        result = "-" + result
    return result


def _js_number(value: Any) -> str:
    """JS template-string representation of a number (no trailing .0)."""
    number = _number(value)
    if number is None:
        return "NaN"
    if number == int(number) and abs(number) < 1e21:
        return str(int(number))
    return repr(number)


def _zone(name: Any = None) -> ZoneInfo:
    candidate = _text(name) or TIME_ZONE
    try:
        return ZoneInfo(candidate)
    except (ZoneInfoNotFoundError, ValueError, KeyError, TypeError):
        try:
            return ZoneInfo(TIME_ZONE)
        except (ZoneInfoNotFoundError, ValueError, KeyError, TypeError):
            return timezone.utc  # type: ignore[return-value]


def _iso(value: datetime | None, tz: ZoneInfo | timezone | None = None) -> str | None:
    if value is None:
        return None
    if tz is not None and value.tzinfo is not None:
        value = value.astimezone(tz)
    return value.isoformat()


def _in_tz(value: datetime, tz: ZoneInfo | timezone) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=tz)
    return value.astimezone(tz)


def _epoch(value: Any) -> float | None:
    return _number(value)


def toDate(value: Any, tz: ZoneInfo | timezone | None = None) -> datetime | None:
    """JS ``toDate``: parse a Date(ish) value, return None when invalid."""
    if isinstance(value, datetime):
        return value if value.tzinfo else value.replace(tzinfo=tz or _zone(_ACTIVE_TZ))
    if value is None or value == "":
        return None
    if isinstance(value, bool):
        return None
    if isinstance(value, (int, float)):
        try:
            return datetime.fromtimestamp(float(value) / 1000.0, tz=timezone.utc)
        except (OverflowError, OSError, ValueError):
            return None
    if not isinstance(value, str):
        return None
    raw = value.strip()
    if not raw:
        return None
    if raw.endswith("Z") or raw.endswith("z"):
        raw = raw[:-1] + "+00:00"
    try:
        parsed = datetime.fromisoformat(raw)
    except ValueError:
        try:
            parsed = datetime.strptime(raw[:19], "%Y-%m-%dT%H:%M:%S")
        except ValueError:
            return None
    target_tz = tz or _zone(_ACTIVE_TZ)
    return parsed.replace(tzinfo=target_tz) if parsed.tzinfo is None else parsed


def _parse_ts(value: Any, tz: ZoneInfo | timezone) -> datetime | None:
    parsed = toDate(value, tz)
    return _in_tz(parsed, tz) if parsed is not None else None


def localParts(date: Any = None, tz: ZoneInfo | timezone | None = None) -> dict[str, str]:
    zone = tz or _zone(_ACTIVE_TZ)
    parsed = toDate(date, zone) or datetime.now(zone)
    value = _in_tz(parsed, zone)
    return {
        "year": f"{value.year:04d}",
        "month": f"{value.month:02d}",
        "day": f"{value.day:02d}",
        "hour": f"{value.hour:02d}",
        "minute": f"{value.minute:02d}",
    }


def localDayKey(value: Any = None, tz: ZoneInfo | timezone | None = None) -> str:
    parts = localParts(value, tz)
    return f"{parts['year']}-{parts['month']}-{parts['day']}"


def dayKeyDate(key: str, tz: ZoneInfo | timezone | None = None) -> datetime:
    """JS ``dayKeyDate`` uses UTC noon of the local day key."""
    try:
        pieces = [int(part) for part in str(key).split("-")]
        return datetime(pieces[0], pieces[1], pieces[2], 12, 12, tzinfo=timezone.utc)
    except (ValueError, IndexError):
        return datetime.now(tz or _zone(_ACTIVE_TZ))


def normalizeWeatherLocale(language: str | None = None) -> str:
    """Map locale tags such as ``en-GB`` onto the supported base languages."""
    candidate = _text(language).lower()
    base = candidate.split("-", 1)[0]
    return base if base in LOCALE_TAGS else "de"


def setWeatherLocale(language: str = "de") -> str:
    global _ACTIVE_LOCALE
    _ACTIVE_LOCALE = normalizeWeatherLocale(language)
    return _ACTIVE_LOCALE


def setWeatherTimeZone(timeZone: Any) -> str:
    global _ACTIVE_TZ
    candidate = _text(timeZone)
    if candidate:
        try:
            ZoneInfo(candidate)
            _ACTIVE_TZ = candidate
        except (ZoneInfoNotFoundError, ValueError, KeyError):
            pass
    return _ACTIVE_TZ


def _locale(locale: str | None = None) -> str:
    return normalizeWeatherLocale(locale) if locale else (_ACTIVE_LOCALE or "de")


# ---------------------------------------------------------------------------
# formatting helpers (ui/js/weather.js + ui/js/app.js)
# ---------------------------------------------------------------------------

def escapeHTML(value: Any = "") -> str:
    return (str(value)
            .replace("&", "&amp;")
            .replace("<", "&lt;")
            .replace(">", "&gt;")
            .replace('"', "&quot;")
            .replace("'", "&#039;"))


def _weekday(index: int, short: bool = False, locale: str | None = None) -> str:
    lang = _locale(locale)
    table = (_WEEKDAYS_SHORT if short else _WEEKDAYS).get(lang, _WEEKDAYS["de"])
    return table[index % 7]


def _month(index: int, short: bool = False, locale: str | None = None) -> str:
    lang = _locale(locale)
    table = (_MONTHS_SHORT if short else _MONTHS).get(lang, _MONTHS["de"])
    return table[(index - 1) % 12]


def formatTime(value: Any = None, tz: ZoneInfo | timezone | None = None,
               locale: str | None = None, withFallback: bool = True) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ))
    if date is None:
        return "–" if withFallback else ""
    zone = tz or _zone(_ACTIVE_TZ)
    moment = _in_tz(date, zone)
    return f"{moment.hour:02d}:{moment.minute:02d}"


def formatWeekday(value: Any = None, short: bool = False,
                  tz: ZoneInfo | timezone | None = None,
                  locale: str | None = None) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ))
    if date is None:
        return "–"
    return _weekday(_in_tz(date, tz or _zone(_ACTIVE_TZ)).weekday(), short, locale)


def formatDateLong(value: Any = None, tz: ZoneInfo | timezone | None = None,
                   locale: str | None = None) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ)) or datetime.now(tz or _zone(_ACTIVE_TZ))
    moment = _in_tz(date, tz or _zone(_ACTIVE_TZ))
    separator = ", " if _locale(locale) == "de" else ", "
    return (f"{_weekday(moment.weekday(), False, locale)}{separator}"
            f"{moment.day}. {_month(moment.month, False, locale)} {moment.year}")


def formatDateShort(value: Any = None, tz: ZoneInfo | timezone | None = None,
                    locale: str | None = None) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ)) or datetime.now(tz or _zone(_ACTIVE_TZ))
    parts = localParts(date, tz or _zone(_ACTIVE_TZ))
    return f"{int(parts['day'])}.{parts['month']}."


def formatTitleDate(value: Any = None, tz: ZoneInfo | timezone | None = None,
                    locale: str | None = None) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ)) or datetime.now(tz or _zone(_ACTIVE_TZ))
    moment = _in_tz(date, tz or _zone(_ACTIVE_TZ))
    text = (f"{_weekday(moment.weekday(), True, locale)}., "
            f"{moment.day:02d}. {_month(moment.month, True, locale)}.")
    return text.replace(".,", ",", 1)


def formatRelative(value: Any = None, now: Any = None,
                   tz: ZoneInfo | timezone | None = None,
                   locale: str | None = None) -> str:
    date = toDate(value, tz or _zone(_ACTIVE_TZ))
    if date is None:
        return _t("just_now", locale)
    reference = toDate(now, tz or _zone(_ACTIVE_TZ)) if now is not None else datetime.now(tz or _zone(_ACTIVE_TZ))
    if reference is None:
        reference = datetime.now(tz or _zone(_ACTIVE_TZ))
    minutes = math.floor((reference.timestamp() - date.timestamp()) / 60.0)
    if minutes < -1:
        ahead = math.ceil(-minutes / 60)
        if ahead <= 1:
            return _t("in_short", locale)
        # Kept for parity with the JS branch (unreachable because ahead <= 1).
        return _t("in_1_hour", locale) if ahead == 1 else _t("in_hours", locale, count=ahead)
    if minutes < 1:
        return _t("just_now", locale)
    if minutes == 1:
        return _t("1_min_ago", locale)
    if minutes < 60:
        return _t("mins_ago", locale, count=minutes)
    hours = math.floor(minutes / 60)
    if hours == 1:
        return _t("1_hour_ago", locale)
    if hours < 24:
        return _t("hours_ago", locale, count=hours)
    days = math.floor(hours / 24)
    return _t("1_day_ago", locale) if days == 1 else _t("days_ago", locale, count=days)


def formatUpdated(value: Any = None, now: Any = None,
                  tz: ZoneInfo | timezone | None = None,
                  locale: str | None = None) -> str:
    return formatRelative(value, now, tz, locale)


def formatDuration(minutes: Any, locale: str | None = None) -> str:
    value = _finite(minutes)
    if value is None:
        return "–"
    full = _js_round(value)
    hours = full // 60
    mins = full % 60
    lang = _locale(locale)
    if hours <= 0:
        if lang == "en":
            return f"{mins} min"
        if lang == "nl":
            return f"{mins} min"
        return f"{mins} Min."
    if lang == "en":
        return f"{hours} h {mins} min"
    if lang == "nl":
        return f"{hours} uur {mins} min"
    return f"{hours} Std. {mins} Min."


def formatDurationShort(minutes: Any, locale: str | None = None) -> str:
    value = _finite(minutes)
    if value is None:
        return "–"
    full = max(0, _js_round(value))
    lang = _locale(locale)
    if lang == "en":
        return f"{full // 60}:{full % 60:02d} h"
    if lang == "nl":
        return f"{full // 60}:{full % 60:02d} uur"
    return f"{full // 60}:{full % 60:02d} Std."


def iconLabel(icon: Any = "", condition: Any = "", locale: str | None = None) -> str:
    lang = _locale(locale)
    name = str(icon or "")
    cond = str(condition or "")
    icons = ICON_LABELS.get(lang, ICON_LABELS["de"])
    conds = CONDITION_LABELS.get(lang, CONDITION_LABELS["de"])
    return icons.get(name) or conds.get(cond) or _t("unknown", lang)


def iconFamily(icon: Any = "") -> str:
    name = str(icon or "")
    if name.startswith("clear"):
        return "clear"
    if name.startswith("partly"):
        return "partly"
    if name in ("rain", "sleet", "snow", "hail", "thunderstorm", "fog", "wind", "cloudy"):
        return name
    return "cloudy"


def isNightIcon(icon: Any = "") -> bool:
    return "night" in str(icon or "")


def normalizeDailyIcon(icon: Any = "") -> str:
    name = str(icon or "")
    return name.replace("-night", "-day") if "night" in name else (name or "cloudy")


def iconForCondition(condition: Any = "dry", cloudCover: Any = 50,
                     night: bool = False) -> str:
    condition = str(condition or "dry")
    if condition in ("rain", "snow", "sleet", "hail", "thunderstorm", "fog"):
        return condition
    cloud = _number(cloudCover, 50)
    if cloud < 22:
        return "clear-night" if night else "clear-day"
    if cloud < 68:
        return "partly-cloudy-night" if night else "partly-cloudy-day"
    return "cloudy"


def tempValue(celsius: Any, unit: str = "c") -> float | None:
    value = _finite(celsius)
    if value is None:
        return None
    return (value * 9) / 5 + 32 if unit == "f" else value


def formatTemp(celsius: Any, unit: str = "c", showUnit: bool = False) -> str:
    value = tempValue(celsius, unit)
    if value is None:
        return "–"
    suffix = ("F" if unit == "f" else "C") if showUnit else ""
    return f"{_js_round(value)}°{suffix}"


def formatTempExact(celsius: Any, unit: str = "c") -> str:
    value = tempValue(celsius, unit)
    return "–" if value is None else f"{_to_fixed(value, 1)}°"


def windValue(kmh: Any, unit: str = "kmh") -> float | None:
    value = _finite(kmh)
    if value is None:
        return None
    if unit == "ms":
        return value / 3.6
    if unit == "mph":
        return value * 0.621371
    return value


def windLabel(unit: str = "kmh") -> str:
    return {"ms": "m/s", "mph": "mph"}.get(unit, "km/h")


def formatWind(kmh: Any, unit: str = "kmh", decimals: int = 0) -> str:
    value = windValue(kmh, unit)
    return "–" if value is None else f"{_to_fixed(value, int(decimals))} {windLabel(unit)}"


def precipitationValue(mm: Any, unit: str = "mm") -> float | None:
    value = _finite(mm)
    if value is None:
        return None
    return value / 25.4 if unit == "in" else value


def precipitationLabel(unit: str = "mm") -> str:
    return "in" if unit == "in" else "mm"


def formatPrecip(mm: Any, unit: str = "mm", decimals: int | None = None) -> str:
    value = _finite(mm)
    if value is None:
        return "–"
    converted = precipitationValue(mm, unit)
    assert converted is not None
    places = int(decimals) if decimals is not None else (2 if unit == "in" else (1 if converted < 10 else 0))
    return f"{_to_fixed(converted, places)} {precipitationLabel(unit)}"


def visibilityValue(meters: Any) -> str | None:
    value = _finite(meters)
    if value is None:
        return None
    if value >= 1000:
        return f"{_to_fixed(value / 1000, 0 if value >= 10000 else 1)} km"
    return f"{_js_round(value)} m"


def formatVisibility(meters: Any) -> str | None:
    return visibilityValue(meters)


def formatVisibilityLine(meters: Any) -> str:
    return visibilityValue(meters) or "–"


_CARDINALS = [
    "N", "NNO", "NO", "ONO", "O", "OSO", "SO", "SSO",
    "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW",
]
_CARDINALS_LONG = {
    "de": [
        "Norden", "Nordnordosten", "Nordosten", "Ostnordosten", "Osten", "Ostsüdosten",
        "Südosten", "Südsüdosten", "Süden", "Südsüdwesten", "Südwesten", "Westsüdwesten",
        "Westen", "Westnordwesten", "Nordwesten", "Nordnordwesten",
    ],
    "en": [
        "North", "North-northeast", "Northeast", "East-northeast", "East", "East-southeast",
        "Southeast", "South-southeast", "South", "South-southwest", "Southwest", "West-southwest",
        "West", "West-northwest", "Northwest", "North-northwest",
    ],
    "nl": [
        "Noorden", "Noordnoordoosten", "Noordoosten", "Oostnoordoosten", "Oosten", "Oostzuidoosten",
        "Zuidoosten", "Zuidzuidoosten", "Zuiden", "Zuidzuidwesten", "Zuidwesten", "Westzuidwesten",
        "Westen", "Westnoordwesten", "Noordwesten", "Noordnoordwesten",
    ],
}


def _cardinal_index(degrees: Any) -> int | None:
    value = _finite(degrees)
    if value is None:
        return None
    normalized = ((value % 360) + 360) % 360
    return _js_round(normalized / 22.5) % 16


def cardinalDirection(degrees: Any) -> str:
    index = _cardinal_index(degrees)
    return "–" if index is None else _CARDINALS[index]


def cardinalLong(degrees: Any, locale: str | None = None) -> str:
    index = _cardinal_index(degrees)
    if index is None:
        return _t("unknown", locale).lower() if _locale(locale) == "de" else _t("unknown", locale)
    lang = _locale(locale)
    return _CARDINALS_LONG.get(lang, _CARDINALS_LONG["de"])[index]


def beaufort(kmh: Any) -> int | None:
    value = _finite(kmh)
    if value is None:
        return None
    limits = [1, 5, 11, 19, 28, 38, 49, 61, 74, 88, 102, 117]
    for index, limit in enumerate(limits):
        if value <= limit:
            return index
    return 12


def feelsLikeCelsius(tempC: Any, humidity: Any = None, windKmh: Any = None) -> float | None:
    temp = _finite(tempC)
    if temp is None:
        return None
    velocity = _finite(windKmh)
    velocity = velocity if velocity is not None else 0.0
    if temp <= 10 and velocity >= 5:
        power = velocity ** 0.16
        return 13.12 + 0.6215 * temp - 11.37 * power + 0.3965 * temp * power
    hum = _finite(humidity)
    if temp >= 26 and hum is not None:
        hum = max(0.0, min(100.0, hum))
        f = (temp * 9) / 5 + 32
        hi = (-42.379 + 2.04901523 * f + 10.14333127 * hum
              - 0.22475541 * f * hum - 0.00683783 * f * f
              - 0.05481717 * hum * hum + 0.00122874 * f * f * hum
              + 0.00085282 * f * hum * hum - 0.00000199 * f * f * hum * hum)
        return ((hi - 32) * 5) / 9
    return temp


# ---------------------------------------------------------------------------
# solar / lunar calculations
# ---------------------------------------------------------------------------

def _solar_times(value: Any, lat: Any, lon: Any,
                 tz: ZoneInfo | timezone | None = None) -> dict[str, Any]:
    """NOAA sun times; returns real datetimes for internal calculations."""
    zone = tz or _zone(_ACTIVE_TZ)
    date = toDate(value, zone) or datetime.now(zone)
    key = localDayKey(date, zone)
    try:
        year, month, day = (int(part) for part in key.split("-"))
        start = datetime(year, month, day, tzinfo=timezone.utc)
    except (ValueError, TypeError):
        start = datetime(date.year, date.month, date.day, tzinfo=timezone.utc)
        year, month, day = start.year, start.month, start.day

    day_of_year = (start - datetime(year, 1, 1, tzinfo=timezone.utc)).days + 1
    days_in_year = (datetime(year + 1, 1, 1, tzinfo=timezone.utc)
                    - datetime(year, 1, 1, tzinfo=timezone.utc)).total_seconds() / 86400.0
    rad = math.pi / 180.0
    gamma = (2 * math.pi / days_in_year) * (day_of_year - 0.5)
    eq_time = 229.18 * (
        0.000075 + 0.001868 * math.cos(gamma) - 0.032077 * math.sin(gamma)
        - 0.014615 * math.cos(2 * gamma) - 0.040849 * math.sin(2 * gamma)
    )
    declination = (
        0.006918 - 0.399912 * math.cos(gamma) + 0.070257 * math.sin(gamma)
        - 0.006758 * math.cos(2 * gamma) + 0.000907 * math.sin(2 * gamma)
        - 0.002697 * math.cos(3 * gamma) + 0.00148 * math.sin(3 * gamma)
    )
    latitude = _number(lat, 0.0) * rad
    longitude = _number(lon, 0.0)
    denominator = math.cos(latitude) * math.cos(declination)
    if denominator == 0:
        cos_hour_angle = 2.0
    else:
        cos_hour_angle = (math.cos(90.833 * rad) / denominator
                          - math.tan(latitude) * math.tan(declination))
    if cos_hour_angle > 1:
        return {"sunrise": None, "sunset": None, "solarNoon": None,
                "dayMinutes": 0, "polarNight": True, "polarDay": False}
    if cos_hour_angle < -1:
        return {"sunrise": None, "sunset": None, "solarNoon": None,
                "dayMinutes": 1440, "polarNight": False, "polarDay": True}

    hour_angle = math.degrees(math.acos(cos_hour_angle))
    noon_minutes = 720 - 4 * longitude - eq_time
    sunrise = start + timedelta(minutes=noon_minutes - 4 * hour_angle)
    sunset = start + timedelta(minutes=noon_minutes + 4 * hour_angle)
    noon = start + timedelta(minutes=noon_minutes)
    return {
        "sunrise": sunrise,
        "sunset": sunset,
        "solarNoon": noon,
        "dayMinutes": max(0.0, (sunset - sunrise).total_seconds() / 60.0),
        "polarNight": False,
        "polarDay": False,
    }


def solarTimes(value: Any, lat: Any, lon: Any,
               tz: ZoneInfo | timezone | None = None) -> dict[str, Any]:
    """JSON-safe variant of JS ``solarTimes`` (ISO strings instead of Dates)."""
    zone = tz or _zone(_ACTIVE_TZ)
    result = _solar_times(value, lat, lon, zone)
    return {
        "sunrise": _iso(result["sunrise"]),
        "sunset": _iso(result["sunset"]),
        "solarNoon": _iso(result["solarNoon"]),
        "dayMinutes": result["dayMinutes"],
        "polarNight": result["polarNight"],
        "polarDay": result["polarDay"],
    }


def _sun_progress(now: datetime, sunrise: datetime | None,
                  sunset: datetime | None) -> float:
    if sunrise is None or sunset is None:
        return 0.0
    total = (sunset - sunrise).total_seconds()
    if total <= 0:
        return 0.0
    return _clamp((now - sunrise).total_seconds() / total, 0.0, 1.0)


def sunProgress(now: Any, sunrise: Any, sunset: Any,
                tz: ZoneInfo | timezone | None = None) -> float:
    zone = tz or _zone(_ACTIVE_TZ)
    reference = _parse_ts(now, zone) if now is not None else datetime.now(zone)
    rise = _parse_ts(sunrise, zone)
    setting = _parse_ts(sunset, zone)
    return _sun_progress(reference, rise, setting)


def _moon_info(value: datetime, locale: str | None = None) -> dict[str, Any]:
    known_new_moon = datetime(2000, 1, 6, 18, 14, tzinfo=timezone.utc)
    cycle = 29.530588853
    days = (value - known_new_moon).total_seconds() / 86400.0
    age = ((days % cycle) + cycle) % cycle
    fraction = age / cycle
    illumination = (1 - math.cos(2 * math.pi * fraction)) / 2
    lang = _locale(locale)
    name = {"de": "Neumond", "en": "New moon", "nl": "Nieuwe maan"}.get(lang, "Neumond")
    if 0.03 <= fraction < 0.22:
        name = {"de": "Zunehmende Sichel", "en": "Waxing crescent", "nl": "Wassende sikkel"}.get(lang, name)
    elif 0.22 <= fraction < 0.28:
        name = {"de": "Zunehmender Halbmond", "en": "Waxing half moon", "nl": "Wassende halve maan"}.get(lang, name)
    elif 0.28 <= fraction < 0.47:
        name = {"de": "Zunehmender Mond", "en": "Waxing moon", "nl": "Wassende maan"}.get(lang, name)
    elif 0.47 <= fraction < 0.53:
        name = {"de": "Vollmond", "en": "Full moon", "nl": "Volle maan"}.get(lang, name)
    elif 0.53 <= fraction < 0.72:
        name = {"de": "Abnehmender Mond", "en": "Waning moon", "nl": "Afnemende maan"}.get(lang, name)
    elif 0.72 <= fraction < 0.78:
        name = {"de": "Abnehmender Halbmond", "en": "Waning half moon", "nl": "Afnemende halve maan"}.get(lang, name)
    elif 0.78 <= fraction < 0.97:
        name = {"de": "Abnehmende Sichel", "en": "Waning crescent", "nl": "Afnemende sikkel"}.get(lang, name)
    return {
        "age": age,
        "fraction": fraction,
        "illumination": illumination,
        "percent": _js_round(illumination * 100),
        "name": name,
        "waxing": fraction < 0.5,
    }


def moonInfo(value: Any = None, tz: ZoneInfo | timezone | None = None,
             locale: str | None = None) -> dict[str, Any]:
    zone = tz or _zone(_ACTIVE_TZ)
    reference = _parse_ts(value, zone) if value is not None else datetime.now(zone)
    return _moon_info(reference, locale)


# ---------------------------------------------------------------------------
# model logic (ui/js/weather.js helpers)
# ---------------------------------------------------------------------------

def _hour_dt(hour: Mapping[str, Any], tz: ZoneInfo | timezone) -> datetime | None:
    return _parse_ts(hour.get("timestamp"), tz)


def _pressure_trend(hours: list[dict[str, Any]], hour_dts: list[datetime],
                    current: Mapping[str, Any], now: datetime,
                    locale: str | None = None) -> dict[str, Any]:
    reference = _finite(current.get("pressure_msl"))
    if reference is None:
        reference = next((_finite(h.get("pressure_msl")) for h in hours
                          if _finite(h.get("pressure_msl")) is not None), None)
    if reference is None:
        return {"label": _t("stable", locale), "delta": 0}
    target = now - timedelta(hours=3) + timedelta(minutes=30)
    prior = None
    for hour, moment in zip(hours, hour_dts):
        if moment <= target:
            prior = hour
    older = _finite(prior.get("pressure_msl")) if prior else None
    if older is None:
        return {"label": _t("stable", locale), "delta": 0}
    delta = reference - older
    if delta > 0.7:
        return {"label": _t("rising", locale), "delta": delta}
    if delta < -0.7:
        return {"label": _t("falling", locale), "delta": delta}
    return {"label": _t("stable", locale), "delta": delta}


def pressureTrend(hourly: Any, current: Any = None,
                  now: Any = None, locale: str | None = None) -> dict[str, Any]:
    tz = _zone(_ACTIVE_TZ)
    reference = datetime.now(tz) if now is None else (_parse_ts(now, tz) or datetime.now(tz))
    hours = _list(hourly)
    dts = [_hour_dt(h, tz) or reference for h in hours if isinstance(h, Mapping)]
    clean = [h for h in hours if isinstance(h, Mapping)]
    return _pressure_trend(clean, dts, _dict(current), reference, locale)


def dominantIcon(hours: Any) -> str:
    """JS ``dominantIcon`` (hour.icon / hour.condition / hour.isDaytime)."""
    all_hours = [h for h in _list(hours) if isinstance(h, Mapping) and h.get("icon")]
    if not all_hours:
        return "cloudy"
    if any(h.get("icon") == "thunderstorm" or h.get("condition") == "thunderstorm"
           for h in all_hours):
        return "thunderstorm"
    snow_count = sum(1 for h in all_hours if h.get("icon") == "snow")
    rain_count = sum(1 for h in all_hours if h.get("icon") in ("rain", "sleet", "hail"))
    rain_total = sum((_finite(h.get("precip")) or 0.0) for h in all_hours)
    if snow_count >= 2:
        return "snow"
    daytime_count = sum(1 for h in all_hours if h.get("isDaytime"))
    if rain_total >= 1.1 or rain_count >= max(3, daytime_count * 0.35):
        return "rain"
    daytime = [h for h in all_hours if h.get("isDaytime")]
    pool = daytime if len(daytime) >= 3 else all_hours
    counts: dict[str, int] = {}
    for hour in pool:
        key = normalizeDailyIcon(hour.get("icon", ""))
        counts[key] = counts.get(key, 0) + 1
    severity = ["thunderstorm", "snow", "sleet", "rain", "fog", "cloudy",
                "partly-cloudy-day", "clear-day"]
    ranked = sorted(counts.items(), key=lambda item: (-item[1],
                    severity.index(item[0]) if item[0] in severity else 999))
    return ranked[0][0] if ranked else "cloudy"


def dominantDailyIcon(hours: Any) -> str:
    """Same as ``dominantIcon`` for snake_case hour dictionaries."""
    converted = []
    for hour in _list(hours):
        if not isinstance(hour, Mapping):
            continue
        converted.append({
            "icon": hour.get("icon", ""),
            "condition": hour.get("condition", ""),
            "precip": hour.get("precip", 0),
            "isDaytime": hour.get("is_daytime", False),
        })
    return dominantIcon(converted)


def formatPressure(value: Any) -> str:
    number = _finite(value)
    return "–" if number is None else str(_js_round(number))


def metricBarWidth(value: Any, maxValue: Any = 100) -> str:
    number = _number(value)
    maximum = _number(maxValue, 100) or 100
    return f"{_to_fixed(_clamp((number or 0) / maximum * 100, 0, 100), 1)}%"


def formatAlertExpiry(alert: Any, locale: str | None = None) -> str:
    expires = _get(alert, "expires")
    date = toDate(expires)
    if date is None:
        return _t("active_now", locale)
    return _t("until", locale, day=formatWeekday(date, True, locale=locale), time=formatTime(date))


def formatAlertPeriod(alert: Any, locale: str | None = None) -> str:
    parts = []
    onset = toDate(_get(alert, "onset"))
    expires = toDate(_get(alert, "expires"))
    lang = _locale(locale)
    if onset is not None:
        parts.append(_t("from", lang, day=formatWeekday(onset, True, locale=lang), time=formatTime(onset)))
    if expires is not None:
        parts.append(_t("until_time", lang, day=formatWeekday(expires, True, locale=lang), time=formatTime(expires)))
    return " · ".join(parts) if parts else _t("time_unknown", lang)


def instantHourLabel(value: Any, tz: ZoneInfo | timezone | None = None) -> str:
    zone = tz or _zone(_ACTIVE_TZ)
    date = _parse_ts(value, zone)
    if date is None:
        return "–"
    return f"{formatWeekday(date, True, zone)}, {formatDateShort(date, zone)} · {formatTime(date, zone)}"


def formatHourKey(hour: Any, tz: ZoneInfo | timezone | None = None) -> str:
    return formatTime(_get(hour, "timestamp"), tz)


def weatherSummaryText(model: Any, settings: Any = None, locale: str | None = None) -> str:
    unit = _get(settings, "temp_unit", "c", "tempUnit")
    temp = formatTemp(_get(_get(model, "current", {}), "temp_c", None, "tempC"), unit)
    lang = _locale(locale)
    condition = _get(_get(model, "current", {}), "label", "")
    city = _get(_get(model, "city", {}), "name", "")
    if lang == "en":
        return f"{temp} and {condition.lower()} in {city}"
    if lang == "nl":
        return f"{temp} en {condition.lower()} in {city}"
    return f"{temp} und {condition.lower()} in {city}"


# ---------------------------------------------------------------------------
# chart data (ui/js/charts.js renderTrendChart)
# ---------------------------------------------------------------------------

_CHART_WIDTH = 713
_CHART_HEIGHT = 243
_CHART_TOP = 22
_CHART_BOTTOM = 34
_CHART_LEFT = 39
_CHART_RIGHT = 17
_RANGE_COUNTS = {"24h": 25, "48h": 49, "7d": None}


def _chart_empty(range_key: str, now_x: float = float(_CHART_LEFT),
                locale: str | None = None) -> dict[str, Any]:
    return {
        "width": _CHART_WIDTH,
        "height": _CHART_HEIGHT,
        "top": _CHART_TOP,
        "bottom": _CHART_BOTTOM,
        "left": _CHART_LEFT,
        "right": _CHART_RIGHT,
        "domain_min": 0,
        "domain_max": 1,
        "points": [],
        "smooth_controls": [],
        "night_rects": [],
        "grid": [],
        "bars": [],
        "x_ticks": [],
        "now_x": now_x,
        "now_label": _t("now", locale),
        "now_label_x": _clamp(now_x, _CHART_LEFT + 20, _CHART_WIDTH - _CHART_RIGHT - 20),
        "baseline": _CHART_TOP + (_CHART_HEIGHT - _CHART_TOP - _CHART_BOTTOM),
        "max_prob": 0,
        "hint_text": _t("dry", locale),
        "line_path": "",
        "area_path": "",
        "empty": True,
        "empty_text": _t("no_chart_data", locale),
    }


def _range_data(hours: list[dict[str, Any]], dts: list[datetime],
                range_key: str, now: datetime) -> list[tuple[dict[str, Any], datetime]]:
    future = [(hour, moment) for hour, moment in zip(hours, dts)
              if moment >= now - timedelta(minutes=45)]
    if range_key == "7d":
        end = now + timedelta(days=7)
        filtered = [pair for pair in future if pair[1] <= end]
        if len(filtered) <= 80:
            return filtered
        stride = math.ceil(len(filtered) / 60)
        return [pair for index, pair in enumerate(filtered)
                if index == 0 or index == len(filtered) - 1 or index % stride == 0]
    count = _RANGE_COUNTS.get(range_key) or 25
    return future[:count]


def _chart_x_ticks(data: list[tuple[dict[str, Any], datetime]],
                   range_key: str, tz: ZoneInfo | timezone,
                   locale: str) -> list[dict[str, Any]]:
    ticks: list[dict[str, Any]] = []
    if not data:
        return ticks
    if range_key == "7d":
        for hour, moment in data:
            if hour.get("hour_number") == 12:
                ticks.append({
                    "date": _iso(moment, tz),
                    "label": f"{formatWeekday(moment, True, tz, locale)} {formatDateShort(moment, tz, locale)}",
                })
        if len(ticks) > 9:
            return ticks[::2]
        return ticks
    first = data[0][1]
    last = data[-1][1]
    candidate = _in_tz(first, tz).replace(minute=0, second=0, microsecond=0)
    berlin_hour = int(formatTime(candidate, tz, locale).split(":")[0] or 0)
    candidate += timedelta(hours=(6 - berlin_hour % 6) % 6)
    while candidate <= last:
        ticks.append({"date": _iso(candidate, tz), "label": formatTime(candidate, tz, locale)})
        candidate += timedelta(hours=6)
    return ticks


def _chart_night_intervals(data: list[tuple[dict[str, Any], datetime]],
                           lat: Any, lon: Any, tz: ZoneInfo | timezone) -> list[dict[str, Any]]:
    if not data:
        return []
    start = data[0][1]
    end = data[-1][1]
    start_key = localDayKey(start - timedelta(days=1), tz)
    try:
        year, month, day = (int(part) for part in start_key.split("-"))
        base_date = datetime(year, month, day, 12, tzinfo=timezone.utc)
    except (ValueError, TypeError):
        return []
    intervals: list[dict[str, Any]] = []
    for offset in range(-1, 9):
        date = base_date + timedelta(days=offset)
        key = localDayKey(date, tz)
        next_key_date = dayKeyDate(key) + timedelta(days=1)
        sun = _solar_times(date, lat, lon, tz)
        next_sun = _solar_times(next_key_date, lat, lon, tz)
        if not sun["sunset"] or not next_sun["sunrise"]:
            continue
        from_dt = max(start, sun["sunset"])
        to_dt = min(end, next_sun["sunrise"])
        if from_dt < to_dt:
            intervals.append({"from": from_dt, "to": to_dt})
    return intervals


def _build_chart(range_key: str, hours: list[dict[str, Any]],
                 hour_dts: list[datetime], city: Mapping[str, Any],
                 settings: Mapping[str, Any], now: datetime,
                 tz: ZoneInfo | timezone, locale: str) -> dict[str, Any]:
    data = _range_data(hours, hour_dts, range_key, now)
    if len(data) < 2:
        return _chart_empty(range_key, locale=locale)

    plot_width = _CHART_WIDTH - _CHART_LEFT - _CHART_RIGHT
    plot_height = _CHART_HEIGHT - _CHART_TOP - _CHART_BOTTOM
    baseline = _CHART_TOP + plot_height
    start = data[0][1]
    end = data[-1][1]
    span_ms = max(1.0, (end - start).total_seconds() * 1000.0)

    def x_for(moment: datetime) -> float:
        return _CHART_LEFT + ((moment - start).total_seconds() * 1000.0 / span_ms) * plot_width

    unit = str(settings.get("temp_unit", "c"))
    precip_unit = str(settings.get("precip_unit", "mm"))
    values = [value for hour, _ in data
              if (value := tempValue(hour.get("temp_c"), unit)) is not None]
    if values:
        minimum = min(values)
        maximum = max(values)
        padding = max(1.2, (maximum - minimum) * 0.2)
        domain_min = math.floor(minimum - padding)
        domain_max = math.ceil(maximum + padding)
    else:
        domain_min, domain_max = 0, 1
    domain_span = max(1e-12, domain_max - domain_min)

    def y_for(temp_c: Any) -> float:
        value = tempValue(temp_c, unit)
        if value is None:
            value = domain_min
        return _CHART_TOP + (1 - (value - domain_min) / domain_span) * plot_height

    points: list[dict[str, Any]] = []
    for index, (hour, moment) in enumerate(data):
        temp_c = hour.get("temp_c")
        prob = _finite(hour.get("prob"))
        points.append({
            "x": x_for(moment),
            "y": y_for(temp_c),
            "temp": formatTemp(temp_c, unit),
            "temp_c": temp_c,
            "temp_value": tempValue(temp_c, unit),
            "time": hour.get("time", ""),
            "label": hour.get("label", ""),
            "icon": hour.get("icon", "cloudy"),
            "prob": prob,
            "prob_text": hour.get("prob_text", "–"),
            "precip": hour.get("precip", 0),
            "index": index,
            "cp1x": None, "cp1y": None, "cp2x": None, "cp2y": None,
        })

    tension = 0.16
    controls: list[dict[str, Any]] = []
    for index in range(len(points) - 1):
        prev = points[index - 1] if index > 0 else points[index]
        current = points[index]
        following = points[index + 1]
        after = points[index + 2] if index + 2 < len(points) else following
        control = {
            "index": index,
            "from": index,
            "to": index + 1,
            "cp1x": current["x"] + (following["x"] - prev["x"]) * tension,
            "cp1y": current["y"] + (following["y"] - prev["y"]) * tension,
            "cp2x": following["x"] - (after["x"] - current["x"]) * tension,
            "cp2y": following["y"] - (after["y"] - current["y"]) * tension,
        }
        current.update({key: control[key] for key in ("cp1x", "cp1y", "cp2x", "cp2y")})
        controls.append(control)

    line_path = f"M {_js_number(points[0]['x'])} {_js_number(points[0]['y'])}"
    for control in controls:
        following = points[control["to"]]
        line_path += (
            f" C {_to_fixed(control['cp1x'], 2)} {_to_fixed(control['cp1y'], 2)},"
            f" {_to_fixed(control['cp2x'], 2)} {_to_fixed(control['cp2y'], 2)},"
            f" {_to_fixed(following['x'], 2)} {_to_fixed(following['y'], 2)}"
        )
    area_path = (f"{line_path} L {_to_fixed(points[-1]['x'], 2)} {_to_fixed(baseline, 2)}"
                 f" L {_to_fixed(points[0]['x'], 2)} {_to_fixed(baseline, 2)} Z")

    night_rects: list[dict[str, Any]] = []
    for interval in _chart_night_intervals(data, _get(city, "lat", 0), _get(city, "lon", 0), tz):
        x = x_for(interval["from"])
        x2 = x_for(interval["to"])
        night_rects.append({
            "x": round(x, 1),
            "width": round(max(0.0, x2 - x), 1),
            "x2": round(x2, 1),
            "from": _iso(interval["from"], tz),
            "to": _iso(interval["to"], tz),
        })

    grid: list[dict[str, Any]] = []
    for index in range(5):
        ratio = index / 4
        y = _CHART_TOP + ratio * plot_height
        value = domain_max - ratio * (domain_max - domain_min)
        grid.append({"y": round(y, 1), "label": f"{_js_round(value)}°", "value": value})

    bars: list[dict[str, Any]] = []
    bar_width = max(2.0, min(7.0, plot_width / len(data) - 2))
    for hour, moment in data:
        prob = _finite(hour.get("prob"))
        if prob is None or prob <= 3:
            continue
        height = 5 + (prob / 100) ** 0.8 * 36
        bars.append({
            "x": round(x_for(moment) - bar_width / 2, 1),
            "y": round(baseline - height, 1),
            "width": round(bar_width, 1),
            "height": round(height, 1),
            "opacity": round(0.24 + prob / 160, 2),
            "prob": prob,
        })

    x_ticks_raw = _chart_x_ticks(data, range_key, tz, locale)
    x_ticks = [{"x": round(x_for(_parse_ts(tick["date"], tz) or start), 1),
                "label": tick["label"], "date": tick["date"]} for tick in x_ticks_raw]

    now_x = x_for(max(start, now))
    max_prob = max((_finite(hour.get("prob")) or 0.0) for hour, _ in data)
    return {
        "width": _CHART_WIDTH,
        "height": _CHART_HEIGHT,
        "top": _CHART_TOP,
        "bottom": _CHART_BOTTOM,
        "left": _CHART_LEFT,
        "right": _CHART_RIGHT,
        "domain_min": domain_min,
        "domain_max": domain_max,
        "points": points,
        "smooth_controls": controls,
        "night_rects": night_rects,
        "grid": grid,
        "bars": bars,
        "x_ticks": x_ticks,
        "now_x": now_x,
        "now_label": _t("now", locale),
        "now_label_x": _clamp(now_x, _CHART_LEFT + 20, _CHART_WIDTH - _CHART_RIGHT - 20),
        "baseline": baseline,
        "max_prob": max_prob,
        "hint_text": _t("up_to_rain", locale, count=_js_number(max_prob)) if max_prob > 0 else _t("dry", locale),
        "line_path": line_path,
        "area_path": area_path,
        "empty": False,
        "empty_text": "",
    }


# ---------------------------------------------------------------------------
# build_model
# ---------------------------------------------------------------------------

def build_model(bundle: dict[str, Any], city: dict[str, Any],
                settings: dict[str, Any], language: str = "de",
                now: datetime | None = None) -> dict[str, Any]:
    """Build the complete Qt-safe weather model from a v1 cache bundle."""
    b = _dict(bundle)
    city_data = _safe_copy(city) if isinstance(city, Mapping) else {
        "id": _get(city, "id", ""),
        "name": _get(city, "name", ""),
        "state": _get(city, "state", ""),
        "country": _get(city, "country", ""),
        "lat": _number(_get(city, "lat", 0), 0),
        "lon": _number(_get(city, "lon", 0), 0),
    }
    if not isinstance(city_data, dict):
        city_data = {}
    lat = _number(city_data.get("lat", _get(city, "lat", 0)), 0.0) or 0.0
    lon = _number(city_data.get("lon", _get(city, "lon", 0)), 0.0) or 0.0

    raw_settings = _dict(settings) if isinstance(settings, Mapping) else {
        key: _get(settings, key, default) for key, default in DEFAULT_SETTINGS.items()
    }
    normalized_settings = dict(DEFAULT_SETTINGS)
    for key, value in raw_settings.items():
        normalized_settings[key] = _safe_copy(value)
    for camel, snake in (("tempUnit", "temp_unit"), ("windUnit", "wind_unit"),
                         ("precipUnit", "precip_unit"), ("refreshMinutes", "refresh_minutes")):
        if camel in raw_settings:
            normalized_settings[snake] = normalized_settings.pop(camel)
    for key, allowed in (("temp_unit", ("c", "f")), ("wind_unit", ("kmh", "ms", "mph")),
                         ("precip_unit", ("mm", "in"))):
        if normalized_settings.get(key) not in allowed:
            normalized_settings[key] = DEFAULT_SETTINGS[key]
    settings_data = normalized_settings

    tz_name = _text(b.get("timezone")) or TIME_ZONE
    tz = _zone(tz_name)
    setWeatherTimeZone(tz_name)
    locale = _text(language) or _text(settings_data.get("language")) or "de"
    locale = setWeatherLocale(locale)
    if now is None:
        reference = datetime.now(tz)
    else:
        reference = _in_tz(now, tz)

    sun_now = _solar_times(reference, lat, lon, tz)
    sunrise_now = sun_now["sunrise"]
    sunset_now = sun_now["sunset"]
    night_now = bool(sunrise_now and sunset_now
                     and (reference < sunrise_now or reference >= sunset_now))

    temp_unit = str(settings_data.get("temp_unit", "c"))
    wind_unit = str(settings_data.get("wind_unit", "kmh"))
    precip_unit = str(settings_data.get("precip_unit", "mm"))

    raw_current = _dict(b.get("current"))
    current_timestamp = _parse_ts(raw_current.get("timestamp"), tz) or reference

    # --- hourly records -----------------------------------------------------
    pairs: list[tuple[dict[str, Any], datetime]] = []
    for record in _list(b.get("hourly")):
        if not isinstance(record, Mapping):
            continue
        timestamp = _parse_ts(record.get("timestamp"), tz)
        temp_c = _finite(record.get("temperature"))
        if timestamp is None or temp_c is None:
            continue
        parts = localParts(timestamp, tz)
        hour_number = int(parts["hour"])
        hour_sun = _solar_times(timestamp, lat, lon, tz)
        hour_night = (bool(hour_sun["sunrise"] and hour_sun["sunset"]
                           and (timestamp < hour_sun["sunrise"] or timestamp >= hour_sun["sunset"]))
                      if hour_sun["sunrise"] and hour_sun["sunset"] else night_now)
        icon = _text(record.get("icon")) or iconForCondition(
            record.get("condition"), record.get("cloud_cover"), hour_night)
        condition = _text(record.get("condition")) or "dry"
        prob = _finite(record.get("precipitation_probability"))
        precip = _finite(record.get("precipitation"))
        hour = {
            "timestamp": _iso(timestamp, tz),
            "day_key": localDayKey(timestamp, tz),
            "hour_number": hour_number,
            "is_daytime": not hour_night,
            "temp_c": temp_c,
            "apparent_c": feelsLikeCelsius(temp_c, record.get("relative_humidity"),
                                           record.get("wind_speed")),
            "icon": icon,
            "family": iconFamily(icon),
            "label": iconLabel(icon, condition, locale),
            "condition": condition,
            "precip": precip if precip is not None else 0.0,
            "prob": prob,
            "wind_direction": _finite(record.get("wind_direction")),
            "wind_speed": _finite(record.get("wind_speed")),
            "gust_speed": _finite(record.get("wind_gust_speed")),
            "humidity": _finite(record.get("relative_humidity")),
            "dew_point": _finite(record.get("dew_point")),
            "pressure_msl": _finite(record.get("pressure_msl")),
            "visibility": _finite(record.get("visibility")),
            "cloud_cover": _finite(record.get("cloud_cover")),
            "sunshine": _finite(record.get("sunshine")) or 0.0,
            "solar": _finite(record.get("solar")) or 0.0,
        }
        hour["time"] = formatTime(timestamp, tz, locale)
        hour["temp"] = formatTemp(temp_c, temp_unit)
        hour["prob_text"] = (f"{_js_round(prob)}%" if prob is not None else
                             (formatPrecip(hour["precip"], precip_unit)
                              if hour["precip"] > 0 else "–"))
        hour["is_dry"] = prob is None or prob < 20
        hour["title"] = instantHourLabel(timestamp, tz)
        hour["is_now"] = False
        hour["rail_time"] = hour["time"]
        pairs.append((hour, timestamp))
    pairs.sort(key=lambda pair: pair[1])
    hourly = [hour for hour, _ in pairs]
    hour_dts = [moment for _, moment in pairs]

    # --- current conditions -------------------------------------------------
    current_icon_raw = (_text(raw_current.get("icon")) or iconForCondition(
        raw_current.get("condition"), raw_current.get("cloud_cover"), night_now))
    current_icon = (current_icon_raw.replace("-day", "-night") if night_now
                    else current_icon_raw.replace("-night", "-day"))

    fallback_hour = None
    for hour, moment in pairs:
        if moment <= reference:
            fallback_hour = hour
    if fallback_hour is None and pairs:
        fallback_hour = pairs[0][0]
    nearest_future = next((hour for hour, moment in pairs
                           if moment >= reference - timedelta(minutes=30)), fallback_hour)

    def fallback( record_key: str, hour_key: str) -> float | None:
        value = _finite(raw_current.get(record_key))
        return value if value is not None else (
            _finite(nearest_future.get(hour_key)) if nearest_future else None)

    current_temp = _finite(raw_current.get("temperature"))
    if current_temp is None and nearest_future:
        current_temp = _finite(nearest_future.get("temp_c"))
    current_humidity = fallback("relative_humidity", "humidity")
    current_wind = fallback("wind_speed_10", "wind_speed")
    current_gust = fallback("wind_gust_speed_10", "gust_speed")
    current_direction = fallback("wind_direction_10", "wind_direction")
    current_pressure = fallback("pressure_msl", "pressure_msl")
    current_visibility = fallback("visibility", "visibility")
    current_cloud = fallback("cloud_cover", "cloud_cover")
    current_dew = fallback("dew_point", "dew_point")
    current_prob = _finite(nearest_future.get("prob")) if nearest_future else None
    precip_60 = _finite(raw_current.get("precipitation_60"))
    sunshine_60 = _finite(raw_current.get("sunshine_60"))
    solar_60 = _finite(raw_current.get("solar_60"))

    current: dict[str, Any] = {
        "timestamp": _iso(current_timestamp, tz),
        "temp_c": current_temp,
        "apparent_c": feelsLikeCelsius(current_temp, current_humidity, current_wind),
        "icon": current_icon,
        "icon_raw": current_icon_raw,
        "family": iconFamily(current_icon),
        "condition": _text(raw_current.get("condition"))
                     or (nearest_future.get("condition") if nearest_future else "dry") or "dry",
        "humidity": current_humidity,
        "wind_speed": current_wind,
        "gust_speed": current_gust,
        "wind_direction": current_direction,
        "pressure_msl": current_pressure,
        "visibility": current_visibility,
        "cloud_cover": current_cloud,
        "dew_point": current_dew,
        "prob": current_prob,
        "precip_60": precip_60 if precip_60 is not None else 0.0,
        "sunshine_60": sunshine_60 if sunshine_60 is not None else 0.0,
        "solar_60": solar_60 if solar_60 is not None else 0.0,
        "source_id": raw_current.get("source_id"),
        "night": night_now,
    }
    current["temp"] = formatTemp(current_temp, temp_unit)
    current["apparent"] = formatTemp(current["apparent_c"], temp_unit)
    current["label"] = iconLabel(current_icon_raw, raw_current.get("condition"), locale)
    current["wind_text"] = formatWind(current_wind, wind_unit, 0)
    wind_parts = current["wind_text"].split(" ")
    current["wind_num"] = wind_parts[0]
    current["wind_unit"] = " ".join(wind_parts[1:])
    current["wind_dir"] = (f"{cardinalDirection(current_direction)} · {cardinalLong(current_direction, locale)}"
                           if current_direction is not None else _t("direction_unknown", locale))
    current["beaufort"] = beaufort(current_wind)
    humidity_rounded = _js_round(current_humidity) if current_humidity is not None else None
    cloud_rounded = _js_round(current_cloud) if current_cloud is not None else None
    current["humidity_text"] = "–" if humidity_rounded is None else f"{humidity_rounded} %"
    current["cloud_text"] = "–" if cloud_rounded is None else f"{cloud_rounded} %"
    current["pressure_text"] = formatPressure(current_pressure)
    current["visibility_text"] = formatVisibilityLine(current_visibility)
    current["dew_point_text"] = formatTemp(current_dew, temp_unit)
    current["gust_text"] = formatWind(current_gust, wind_unit, 0) if current_gust is not None else "–"

    # --- daily summaries ----------------------------------------------------
    today_key = localDayKey(reference, tz)
    daily: list[dict[str, Any]] = []
    try:
        base_year, base_month, base_day = (int(part) for part in today_key.split("-"))
        base_date = datetime(base_year, base_month, base_day, 12, tzinfo=tz)
    except (ValueError, TypeError):
        base_date = _in_tz(reference, tz).replace(hour=12, minute=0, second=0, microsecond=0)
    week_values: list[float] = []
    for offset in range(7):
        date = base_date + timedelta(days=offset)
        key = localDayKey(date, tz)
        day_hours = [hour for hour in hourly if hour["day_key"] == key]
        if not day_hours:
            continue
        temps = [hour["temp_c"] for hour in day_hours]
        rain_total = sum(hour["precip"] for hour in day_hours)
        probabilities = [hour["prob"] for hour in day_hours if hour["prob"] is not None]
        sunshine = sum(hour["sunshine"] for hour in day_hours)
        gusts = [hour["gust_speed"] for hour in day_hours if hour["gust_speed"] is not None]
        speeds = [hour["wind_speed"] for hour in day_hours if hour["wind_speed"] is not None]
        icon = dominantDailyIcon(day_hours)
        sun_for_day = _solar_times(date, lat, lon, tz)
        high = max(temps) if temps else current_temp
        low = min(temps) if temps else current_temp
        if high is not None:
            converted = tempValue(high, temp_unit)
            if converted is not None:
                week_values.append(converted)
        if low is not None:
            converted = tempValue(low, temp_unit)
            if converted is not None:
                week_values.append(converted)
        prob_max = max(probabilities) if probabilities else None
        if prob_max is not None:
            rain_text = f"{_js_round(prob_max)} %"
        else:
            rain_text = formatPrecip(rain_total, precip_unit) if rain_total > 0 else _t("dry", locale)
        day_length = sun_for_day["dayMinutes"]
        day = {
            "key": key,
            "date": _iso(date, tz),
            "short_date": formatDateShort(date, tz, locale),
            "day_label": (_t("today", locale) if offset == 0 else _t("tomorrow", locale) if offset == 1
                          else formatWeekday(date, True, tz, locale)),
            "weekday": formatWeekday(date, True, tz, locale),
            "high": formatTemp(high, temp_unit),
            "low": formatTemp(low, temp_unit),
            "high_c": high,
            "low_c": low,
            "icon": icon,
            "family": iconFamily(icon),
            "label": iconLabel(icon, day_hours[0].get("condition", ""), locale),
            "precip_sum": rain_total,
            "prob_max": prob_max,
            "rain_text": rain_text,
            "sunshine_minutes": sunshine,
            "sunshine_text": formatDuration(sunshine, locale),
            "max_wind": max(speeds) if speeds else None,
            "max_gust": max(gusts) if gusts else None,
            "sunrise": _iso(sun_for_day["sunrise"], tz),
            "sunset": _iso(sun_for_day["sunset"], tz),
            "sunrise_text": formatTime(sun_for_day["sunrise"], tz, locale),
            "sunset_text": formatTime(sun_for_day["sunset"], tz, locale),
            "day_minutes": day_length,
            "day_length": formatDuration(day_length, locale) if day_length > 0 else "–",
            "is_today": key == today_key,
            "hours": day_hours,
            "date_long": formatDateLong(date, tz, locale),
        }
        daily.append(day)

    week_min = min(week_values) if week_values else 0.0
    week_max = max(week_values) if week_values else 1.0
    week_span = max(1.0, week_max - week_min)
    for day in daily:
        low_value = tempValue(day["low_c"], temp_unit)
        high_value = tempValue(day["high_c"], temp_unit)
        start = _clamp(((low_value or 0) - week_min) / week_span * 100, 0, 100)
        end = _clamp(((high_value or 0) - week_min) / week_span * 100, 0, 100)
        width = max(8.0, end - start)
        day["bar_start"] = round(start, 1)
        day["bar_width"] = round(width, 1)
        day["bar_start_text"] = f"{_to_fixed(start, 1)}%"
        day["bar_width_text"] = f"{_to_fixed(width, 1)}%"

    today = next((day for day in daily if day["is_today"]), daily[0] if daily else None)
    if today:
        current["high"] = today["high"]
        current["low"] = today["low"]
        current["high_c"] = today["high_c"]
        current["low_c"] = today["low_c"]
        current["sunshine_minutes"] = today["sunshine_minutes"]
        current["sunshine_text"] = formatDuration(today["sunshine_minutes"], locale)
        current["day_minutes"] = today["day_minutes"]
        current["day_length"] = today["day_length"]
    else:
        current["high"] = formatTemp(None, temp_unit)
        current["low"] = formatTemp(None, temp_unit)
        current["high_c"] = None
        current["low_c"] = None
        current["sunshine_minutes"] = None
        current["sunshine_text"] = "–"
        current["day_minutes"] = sun_now["dayMinutes"]
        current["day_length"] = formatDuration(sun_now["dayMinutes"], locale) if sun_now["dayMinutes"] > 0 else "–"
    current["observation_text"] = f"{formatTime(current_timestamp, tz, locale)}{_t('o_clock', locale)}"
    current["humidity_percent"] = humidity_rounded
    current["cloud_cover_percent"] = cloud_rounded
    current["wind_num"] = current["wind_num"] or "–"

    # --- hourly rail / windows / rain outlook -------------------------------
    hourly_rail: list[dict[str, Any]] = []
    for index, (hour, moment) in enumerate(pairs):
        if moment < reference - timedelta(minutes=30):
            continue
        if len(hourly_rail) >= 48:
            break
        copy = dict(hour)
        copy["is_now"] = index == 0 or moment >= reference - timedelta(minutes=30) and not hourly_rail
        copy["rail_time"] = _t("now_short", locale) if not hourly_rail else copy["time"]
        hourly_rail.append(copy)
    next_pairs = [(hour, moment) for hour, moment in pairs if moment >= reference]
    next12 = [hour for hour, _ in next_pairs[:12]]
    next24 = [hour for hour, _ in next_pairs[:24]]

    rain_window = next((hour for hour in next12
                        if (hour["prob"] or 0) >= 55 or hour["precip"] > 0.05), None)
    total_rain12 = sum(hour["precip"] for hour in next12)
    high_prob12 = max((hour["prob"] or 0.0) for hour in next12) if next12 else 0.0
    rain_outlook = {
        "starts_at": rain_window["timestamp"] if rain_window else None,
        "start_time": rain_window["time"] if rain_window else "",
        "total12": total_rain12,
        "max_probability": high_prob12,
        "text": (_t("rain_likely_from", locale, time=rain_window["time"]) if rain_window
                 else _t("dry_12h", locale)),
    }

    # --- alerts / station / pressure ---------------------------------------
    severity_ranks = {"extreme": 4, "severe": 3, "moderate": 2, "minor": 1}
    severity_labels = {
        "de": {"extreme": "Extrem", "severe": "Schwer", "moderate": "Mäßig", "minor": "Wetterwarnung"},
        "en": {"extreme": "Extreme", "severe": "Severe", "moderate": "Moderate", "minor": "Weather warning"},
        "nl": {"extreme": "Extreem", "severe": "Ernstig", "moderate": "Gemiddeld", "minor": "Weerwaarschuwing"},
    }
    alerts: list[dict[str, Any]] = []
    for raw in _list(b.get("alerts")):
        if not isinstance(raw, Mapping):
            continue
        status = _text(raw.get("status"))
        if status and status.lower() != "actual":
            continue
        onset = _parse_ts(raw.get("onset"), tz)
        expires = _parse_ts(raw.get("expires"), tz)
        if expires is not None and expires <= reference - timedelta(minutes=5):
            continue
        severity = str(raw.get("severity") or "minor").lower()
        rank = severity_ranks.get(severity, 1)
        alert = _safe_copy(raw)
        sev_labels = severity_labels.get(locale, severity_labels["de"])
        alert.update({
            "onset": _iso(onset, tz),
            "expires": _iso(expires, tz),
            "severity": severity,
            "severity_rank": rank,
            "severity_label": sev_labels.get(severity, sev_labels["minor"]),
            "headline": (_localized_alert_text(raw, "headline", locale)
                         or _t("official_dwd_warning", locale)),
            "description": _localized_alert_text(raw, "description", locale),
            "instruction": _localized_alert_text(raw, "instruction", locale),
            "event": (_localized_alert_text(raw, "event", locale)
                      or _t("weather_event", locale)),
        })
        alert["expiry_text"] = formatAlertExpiry(alert, locale)
        alert["period_text"] = formatAlertPeriod(alert, locale)
        alerts.append(alert)
    alerts.sort(key=lambda alert: (-int(alert["severity_rank"]),
                                   toDate(alert["onset"]).timestamp() if alert["onset"] else 0))

    sources = [source for source in _list(b.get("current_sources")) if isinstance(source, Mapping)]
    station_raw = next((source for source in sources
                        if source.get("id") == raw_current.get("source_id")),
                       sources[0] if sources else None)
    station = _safe_copy(station_raw) if station_raw is not None else None
    station_name = _t("weather_station", locale)
    if station:
        station_name = str(station.get("station_name") or station.get("id") or station_name)

    trend = _pressure_trend(hourly, hour_dts, current, reference, locale)
    pressure = {"value": current_pressure, **trend}
    pressure["text"] = current["pressure_text"]
    current["pressure_trend_label"] = pressure["label"]
    current["pressure_trend_delta"] = pressure["delta"]
    current["station_name"] = station_name

    # --- sun arc + moon -----------------------------------------------------
    progress_raw = _sun_progress(reference, sunrise_now, sunset_now)
    progress_percent = _js_round(progress_raw * 100)
    is_night = progress_percent <= 0 or progress_percent >= 100
    night_span = max(0.0, 86400.0 - (sun_now["dayMinutes"] or 0) * 60.0)
    moon_progress = 0.0
    if sunrise_now and sunset_now and night_span > 0:
        if reference >= sunset_now:
            moon_progress = (reference - sunset_now).total_seconds() / night_span
        elif reference < sunrise_now:
            moon_progress = (night_span - (sunrise_now - reference).total_seconds()) / night_span
        moon_progress = _clamp(moon_progress, 0.0, 1.0)
    moon_angle = math.pi - math.pi * moon_progress
    moon_x = 160 + 116 * math.cos(moon_angle)
    moon_y = 124 - 116 * math.sin(moon_angle)
    sun_angle = math.pi - math.pi * _clamp(progress_percent / 100, 0, 1)
    sun_dot_x = 160 + 116 * math.cos(sun_angle)
    sun_dot_y = 124 - 116 * math.sin(sun_angle)
    sun_path = (f"M 44 124 A 116 116 0 0 1 {_to_fixed(sun_dot_x, 2)} {_to_fixed(sun_dot_y, 2)}"
                if progress_percent > 0 else "")
    if sunrise_now and sunset_now:
        phase = "before" if reference < sunrise_now else "after" if reference >= sunset_now else "day"
    else:
        phase = "day"
    phase_label = {"before": _t("before_sunrise", locale), "after": _t("after_sunset", locale)}.get(
        phase, _t("day_percent", locale, percent=progress_percent))
    sun = {
        "sunrise": _iso(sunrise_now, tz),
        "sunset": _iso(sunset_now, tz),
        "solar_noon": _iso(sun_now["solarNoon"], tz),
        "sunrise_text": formatTime(sunrise_now, tz, locale),
        "sunset_text": formatTime(sunset_now, tz, locale),
        "day_minutes": sun_now["dayMinutes"],
        "day_length": formatDuration(sun_now["dayMinutes"], locale) if sun_now["dayMinutes"] > 0 else "–",
        "progress": progress_raw,
        "progress_percent": progress_percent,
        "phase": phase,
        "phase_label": phase_label,
        "is_night": is_night,
        "moon_progress": moon_progress,
        "moon_x": moon_x,
        "moon_y": moon_y,
        "moon_angle": moon_angle,
        "sun_dot_x": sun_dot_x,
        "sun_dot_y": sun_dot_y,
        "sun_path": sun_path,
        "moon_path": (f"M 44 124 A 116 116 0 0 1 {_to_fixed(moon_x, 2)} {_to_fixed(moon_y, 2)}"
                      if is_night else ""),
        "polar_night": sun_now["polarNight"],
        "polar_day": sun_now["polarDay"],
    }

    moon = _moon_info(reference, locale)
    moon["detail"] = _t("waxing", locale) if moon["waxing"] else _t("waning", locale)
    moon["age_days"] = _js_round(moon["age"])
    moon["detail_line"] = f"{moon['detail']} · {_t('days_old', locale, count=moon['age_days'])}"
    moon["caption"] = _t("illuminated", locale, percent=moon["percent"])

    # --- tip (exact old branch order) --------------------------------------
    next_rain_line = (_t("rain_prob_rises", locale, time=rain_window["time"])
                      if rain_window else _t("dry_next_hours", locale))
    severe_alert = next((alert for alert in alerts if alert["severity_rank"] >= 3), None)
    current_family = current["family"]
    temp_value = current["temp_c"]
    gust_value = current["gust_speed"]
    if severe_alert:
        import re
        cleaned_headline = re.sub(
            r"^(?:Amtliche WARNUNG vor |Official WARNING of |Officiële WAARSCHUWING voor )",
            "", severe_alert["headline"], flags=re.IGNORECASE)
        tip = {
            "title": _t("tip_warning_title", locale),
            "text": _t("tip_warning_text", locale, event=severe_alert["event"], headline=cleaned_headline),
            "icon": "warning",
            "tone": "warning",
        }
    elif (current["condition"] == "thunderstorm"
          or any(hour["icon"] == "thunderstorm" for hour in next12)):
        tip = {
            "title": _t("tip_thunder_title", locale),
            "text": _t("tip_thunder_text", locale),
            "icon": "warning", "tone": "warning",
        }
    elif ((temp_value is not None and temp_value <= 2.5)
          or any(hour["icon"] in ("snow", "sleet") for hour in next12)):
        frost = temp_value is not None and temp_value <= 2.5
        tip = {
            "title": _t("tip_cold_title", locale),
            "text": ((_t("tip_frosty", locale) if frost else _t("tip_snow_possible", locale))
                     + _t("tip_cold_suffix", locale)),
            "icon": "thermometer", "tone": "cool",
        }
    elif ((gust_value is not None and gust_value >= 55)
          or any((hour["gust_speed"] or 0) >= 55 for hour in next12)):
        tip = {
            "title": _t("tip_wind_title", locale),
            "text": _t("tip_wind_text", locale),
            "icon": "wind", "tone": "breeze",
        }
    elif (high_prob12 >= 55 or total_rain12 > 0.3) and rain_window:
        tip = {
            "title": _t("tip_rain_title", locale),
            "text": (f"{next_rain_line} "
                     + (_t("tip_rain_busy", locale) if total_rain12 > 1
                        else _t("tip_rain_light", locale))),
            "icon": "umbrella", "tone": "rain",
        }
    elif temp_value is not None and temp_value >= 28:
        tip = {
            "title": _t("tip_warm_title", locale),
            "text": _t("tip_warm_text", locale),
            "icon": "sun", "tone": "warm",
        }
    elif current_family == "clear" and sunrise_now and sunset_now:
        golden = sunset_now - timedelta(minutes=70)
        tip = {
            "title": _t("tip_clear_morning", locale) if reference < sunrise_now else _t("tip_clear_golden", locale),
            "text": (_t("tip_clear_sky", locale) + (
                _t("tip_golden_text", locale, time=formatTime(golden, tz, locale))
                if reference < sunset_now else _t("tip_evening_walk", locale))),
            "icon": "sparkles", "tone": "clear",
        }
    elif (current["cloud_cover"] or 0) > 85 and not rain_window:
        tip = {
            "title": _t("tip_grey_title", locale),
            "text": _t("tip_grey_text", locale),
            "icon": "cloud", "tone": "neutral",
        }
    else:
        calm_prefix = {
            "de": f"{current['label']} bei {formatTemp(temp_value, temp_unit)}. ",
            "en": f"{current['label']} at {formatTemp(temp_value, temp_unit)}. ",
            "nl": f"{current['label']} bij {formatTemp(temp_value, temp_unit)}. ",
        }.get(locale, f"{current['label']} bei {formatTemp(temp_value, temp_unit)}. ")
        tip = {
            "title": _t("tip_calm_title", locale),
            "text": calm_prefix + (_t("tip_rain_later", locale) if rain_window
                                   else _t("tip_dry_hours", locale)),
            "icon": "sparkles", "tone": "neutral",
        }

    # --- fetched / observed timestamps -------------------------------------
    fetched_epoch = _epoch(b.get("fetched_at"))
    fetched_dt = (datetime.fromtimestamp(fetched_epoch, tz=timezone.utc) if fetched_epoch is not None
                  else datetime.fromtimestamp(reference.timestamp(), tz=timezone.utc))
    fetched_text = formatRelative(fetched_dt, reference, tz, locale)
    fetched_time = formatTime(fetched_dt, tz, locale)
    stale = bool(b.get("stale"))
    updated_label = _t("offline_data", locale) if stale else _t("updated", locale, value=fetched_text)

    charts = {
        "24h": _build_chart("24h", hourly, hour_dts, city_data, settings_data, reference, tz, locale),
        "48h": _build_chart("48h", hourly, hour_dts, city_data, settings_data, reference, tz, locale),
        "7d": _build_chart("7d", hourly, hour_dts, city_data, settings_data, reference, tz, locale),
    }

    # --- aggregate keys consumed by the native QML dashboard ---------------
    observed_date = formatDateLong(current_timestamp, tz, locale)
    rain_start = rain_window is not None
    rain_start_time = rain_window["time"] if rain_window else ""
    hero_outlook = (_t("rain_likely_from", locale, time=rain_start_time) if rain_start
                    else _t("hero_dry", locale))
    sunshine_minutes = today.get("sunshine_minutes") if today else None
    day_minutes = today.get("day_minutes") if today else None
    if (_finite(day_minutes) is not None and day_minutes > 0
            and _finite(sunshine_minutes) is not None):
        sunshine_bar = round(_clamp(sunshine_minutes / day_minutes * 100, 0, 100), 1)
        daylight_caption = _t("daylight", locale, value=formatDuration(day_minutes))
    else:
        sunshine_bar = -1
        daylight_caption = _t("since_sunrise", locale)

    return {
        "city": city_data,
        "current": current,
        "hourly": hourly,
        "hourly_rail": hourly_rail,
        "next24": next24,
        "next12": next12,
        "daily": daily,
        "today": today,
        "sun": sun,
        "night_now": night_now,
        "moon": moon,
        "alerts": alerts,
        "rain_outlook": rain_outlook,
        "pressure": pressure,
        "station": station,
        "station_name": station_name,
        "today_high": current["high"],
        "today_low": current["low"],
        "hero_outlook": hero_outlook,
        "rain_start": rain_start,
        "rain_start_time": rain_start_time,
        "daylight_caption": daylight_caption,
        "sunshine_bar": sunshine_bar,
        "fetched_at": _iso(fetched_dt, tz),
        "fetched_text": fetched_text,
        "fetched_time": fetched_time,
        "updated_label": updated_label,
        "observed_at": _iso(current_timestamp, tz),
        "observed_text": current["observation_text"],
        "observed_date": observed_date,
        "observed_date_text": observed_date,
        "stale": stale,
        "alerts_available": b.get("alerts_available") is not False,
        "tip": tip,
        "settings": settings_data,
        "charts": charts,
        "timezone": tz_name,
    }


# ---------------------------------------------------------------------------
# snake_case aliases
# ---------------------------------------------------------------------------

format_time = formatTime
format_weekday = formatWeekday
format_date_long = formatDateLong
format_date_short = formatDateShort
format_title_date = formatTitleDate
format_relative = formatRelative
format_duration = formatDuration
format_duration_short = formatDurationShort
format_temp = formatTemp
format_temp_exact = formatTempExact
temp_value = tempValue
format_wind = formatWind
wind_value = windValue
wind_label = windLabel
format_precip = formatPrecip
precipitation_value = precipitationValue
precipitation_label = precipitationLabel
format_visibility = formatVisibility
visibility_value = visibilityValue
cardinal_direction = cardinalDirection
cardinal_long = cardinalLong
feels_like_celsius = feelsLikeCelsius
solar_times = solarTimes
sun_progress = sunProgress
moon_info = moonInfo
pressure_trend = pressureTrend
dominant_icon = dominantIcon
dominant_daily_icon = dominantDailyIcon
icon_label = iconLabel
icon_family = iconFamily
is_night_icon = isNightIcon
normalize_daily_icon = normalizeDailyIcon
icon_for_condition = iconForCondition
to_date = toDate
local_parts = localParts
local_day_key = localDayKey
day_key_date = dayKeyDate
escape_html = escapeHTML
format_pressure = formatPressure
format_visibility_line = formatVisibilityLine
format_alert_expiry = formatAlertExpiry
format_alert_period = formatAlertPeriod
instant_hour_label = instantHourLabel
format_updated = formatUpdated
metric_bar_width = metricBarWidth
format_hour_key = formatHourKey
weather_summary_text = weatherSummaryText
set_weather_locale = setWeatherLocale
set_weather_time_zone = setWeatherTimeZone
