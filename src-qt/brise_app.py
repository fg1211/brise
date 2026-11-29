"""Qt Quick controller and application entry point for the native Brise client."""

from __future__ import annotations

import base64
import json
import math
import os
import sys
import threading
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Callable

from PySide6.QtCore import (
    QObject,
    QSize,
    QTimer,
    Qt,
    Property,
    Signal,
    Slot,
)
from PySide6.QtGui import QColor, QCursor, QFontDatabase, QGuiApplication, QImage
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickImageProvider, QQuickWindow

import brise_i18n as i18n
import brise_model as model
import brise_weather as weather
import brise_weather_model as weather_model

ROOT = Path(__file__).resolve().parent
MONTHS = {
    "de": ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"],
    "en": ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"],
    "nl": ["januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus", "september", "oktober", "november", "december"],
}
WEEKDAYS = {
    "de": ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"],
    "en": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"],
    "nl": ["maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag", "zondag"],
}
SHORT_WEEKDAYS = {
    "de": ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"],
    "en": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
    "nl": ["ma", "di", "wo", "do", "vr", "za", "zo"],
}
SHORT_MONTHS = {
    "de": ["Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez"],
    "en": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
    "nl": ["jan", "feb", "mrt", "apr", "mei", "jun", "jul", "aug", "sep", "okt", "nov", "dec"],
}
MOON_NAMES = {
    "de": ["Neumond", "Zunehmende Sichel", "Erstes Viertel", "Zunehmender Mond", "Vollmond", "Abnehmender Mond", "Letztes Viertel", "Abnehmende Sichel"],
    "en": ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"],
    "nl": ["Nieuwe maan", "Wassende maan", "Eerste kwartier", "Wassende maan", "Volle maan", "Afnemende maan", "Laatste kwartier", "Afnemende maan"],
}


def _round_temp(value: float) -> int:
    """Match JavaScript Math.round for displayed temperatures."""
    return math.floor(value + 0.5)


def _run_async(
    work: Callable[[], Any], done: Callable[[Any], None], receiver: QObject
) -> None:
    """Run work off the GUI thread and deliver the result on the GUI event loop."""
    def runner() -> None:
        try:
            result = work()
        except Exception as error:  # surfaced in the UI as a status message
            result = error
        # A zero-timer without a context object would never fire in this worker
        # thread (it has no event loop), leaving the UI loading forever.
        QTimer.singleShot(0, receiver, lambda: done(result))

    threading.Thread(target=runner, daemon=True).start()


class RadarImageProvider(QQuickImageProvider):
    """Render the compact radar bytes with the v1 radar colour palette."""

    PALETTE = (
        (8, (102, 191, 255, 44)), (17, (82, 185, 255, 92)),
        (34, (70, 220, 206, 132)), (50, (119, 233, 139, 164)),
        (84, (249, 226, 100, 195)), (125, (255, 168, 76, 218)),
        (209, (255, 91, 88, 235)),
    )
    LAST_COLOR = (232, 84, 201, 244)

    def __init__(self, controller: "Controller") -> None:
        super().__init__(QQuickImageProvider.Image)
        self.controller = controller

    def requestImage(self, image_id: str, size: Any, requested_size: Any) -> QImage:  # noqa: N802 - Qt API name
        parts = str(image_id).split("/")
        try:
            frame_index = int(parts[-1])
        except (ValueError, IndexError):
            frame_index = 0
        payload = self.controller.radar_frame_payload(frame_index)
        if payload:
            width, height, encoded = payload
            try:
                raw = base64.b64decode(encoded)
            except ValueError:
                raw = b""
        else:
            width, height, raw = 1, 1, b""
        if len(raw) < width * height:
            if isinstance(size, QSize):
                size.setWidth(1)
                size.setHeight(1)
            return QImage(1, 1, QImage.Format_ARGB32)

        # requested_size is in physical image pixels. QML sets it to the
        # display size multiplied by Screen.devicePixelRatio, so rendering to
        # that size keeps radar blocks crisp on fractional/HDPI screens.
        out_width, out_height = width, height
        if isinstance(requested_size, QSize) and width > 0 and height > 0:
            max_width = max(1, requested_size.width())
            max_height = max(1, requested_size.height())
            scale = min(max_width / float(width), max_height / float(height))
            out_width = max(1, int(round(width * scale)))
            out_height = max(1, int(round(height * scale)))
        if isinstance(size, QSize):
            size.setWidth(out_width)
            size.setHeight(out_height)

        image = QImage(width, height, QImage.Format_ARGB32)
        image.fill(QColor(0, 0, 0, 0))
        for index, value in enumerate(raw[: width * height]):
            if not value:
                continue
            color = next((entry[1] for entry in self.PALETTE if value < entry[0]), self.LAST_COLOR)
            image.setPixelColor(index % width, index // width, QColor(*color))
        if (out_width, out_height) != (width, height):
            image = image.scaled(out_width, out_height, Qt.IgnoreAspectRatio, Qt.FastTransformation)
        return image


class Controller(QObject):
    weatherChanged = Signal()
    favoritesChanged = Signal()
    searchChanged = Signal()
    radarChanged = Signal()
    germanyChanged = Signal()
    cityChanged = Signal()
    statusChanged = Signal()
    settingsChanged = Signal()
    viewChanged = Signal()
    clockChanged = Signal()
    overlayClosed = Signal()
    allCitiesChanged = Signal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self.settings = model.Settings.load()
        self.cities = model.builtin_cities() + model.load_custom_cities()
        self.favorites: list[str] = model.load_favorites()
        selected = model.load_selected_city()
        self.selected_id = selected if any(city.id == selected for city in self.cities) else "berlin"
        self.weather: dict[str, dict[str, Any]] = {}
        self.search_results: list[dict[str, Any]] = []
        self.radar: dict[str, Any] | None = None
        self.radar_city = ""
        self.radar_frame = 0
        self.germany: list[dict[str, Any]] = []
        self.germany_fetched_at = 0.0
        self.germany_metric = "temp"
        self._radar_lock = threading.Lock()
        self.status = ""
        self._status_timer = QTimer(self)
        self._status_timer.setSingleShot(True)
        self._status_timer.setInterval(3200)
        self._status_timer.timeout.connect(self.clearStatus)
        self.view = "weather"
        self.clock_time = "--:--"
        self.clock_date = ""
        self.smoke_now: datetime | None = None
        self.search_generation = 0
        self.radar_generation = 0
        self.germany_generation = 0
        self.weather_generation: dict[str, int] = {}
        self._weather_epoch = 0

        self._tick_timer = QTimer(self)
        self._tick_timer.setInterval(1000)
        self._tick_timer.timeout.connect(self._update_clock)
        self._tick_timer.start()
        self._update_clock()

        self._radar_timer = QTimer(self)
        self._radar_timer.setInterval(620)
        self._radar_timer.timeout.connect(self._advance_radar)
        self._radar_timer.timeout.connect(self.radarChanged.emit)

        self._refresh_timer = QTimer(self)
        self._refresh_timer.timeout.connect(self._refresh_all_weather)
        self._apply_refresh_timer()

    # ------------------------------------------------------------------ helpers
    def _language(self) -> str:
        return str(self.settings["language"])

    def _tr(self, key: str) -> str:
        return i18n.tr(self._language(), key)

    def _city(self) -> model.City:
        return next((city for city in self.cities if city.id == self.selected_id), self.cities[0])

    def _city_dict(self, city: model.City) -> dict[str, Any]:
        return {
            "id": city.id, "name": city.name, "state": city.state, "country": city.country,
            "lat": city.lat, "lon": city.lon, "custom": city.custom,
        }

    def _set_status(self, value: str, transient: bool = False) -> None:
        if transient and value:
            self._status_timer.start()
        else:
            self._status_timer.stop()
        if self.status != value:
            self.status = value
            self.statusChanged.emit()

    @Slot()
    def clearStatus(self) -> None:
        self._set_status("")

    def _is_day(self) -> bool:
        theme = str(self.settings["theme"])
        if theme == "day":
            return True
        if theme != "system":
            return False
        try:
            return QGuiApplication.styleHints().colorScheme() == Qt.ColorScheme.Light
        except Exception:
            return False

    def _apply_refresh_timer(self) -> None:
        minutes = int(self.settings["refresh_minutes"])
        if minutes <= 0:
            self._refresh_timer.stop()
            return
        self._refresh_timer.start(minutes * 60 * 1000)

    def _update_clock(self) -> None:
        now = self.smoke_now or datetime.now().astimezone()
        new_time = now.strftime("%H:%M")
        language = self._language()
        weekdays = SHORT_WEEKDAYS.get(language, SHORT_WEEKDAYS["de"])
        months = SHORT_MONTHS.get(language, SHORT_MONTHS["de"])
        new_date = f"{weekdays[now.weekday()]}, {now.day:02d}. {months[now.month - 1]}."
        if new_time != self.clock_time:
            self.clock_time = new_time
            self.clockChanged.emit()
        if new_date != self.clock_date:
            self.clock_date = new_date
            self.clockChanged.emit()

    def _advance_radar(self) -> None:
        if not self.radar or len(self.radar.get("frames", [])) < 2:
            return
        self.radar_frame = (self.radar_frame + 1) % len(self.radar["frames"])

    def _invalidate_radar(self) -> None:
        self.radar_generation += 1
        self._radar_timer.stop()
        with self._radar_lock:
            self.radar = None
        self.radar_city = ""
        self.radar_frame = 0
        self.radarChanged.emit()

    def radar_frame_payload(self, index: int) -> tuple[int, int, str] | None:
        with self._radar_lock:
            frames = (self.radar or {}).get("frames", [])
            if not frames:
                return None
            frame = frames[index % len(frames)]
            return int(frame["width"]), int(frame["height"]), str(frame["data"])

    def _begin_weather_load(self, city_id: str) -> tuple[int, int, model.Settings, str]:
        """Start one weather request with an immutable settings snapshot."""
        self.weather_generation[city_id] = self.weather_generation.get(city_id, 0) + 1
        return (self.weather_generation[city_id], self._weather_epoch,
                model.Settings(dict(self.settings.values)), self._language())

    def _weather_load_current(self, city_id: str, generation: int, epoch: int) -> bool:
        return (generation == self.weather_generation.get(city_id)
                and epoch == self._weather_epoch)

    def _broadcast_settings(self) -> None:
        self._weather_epoch += 1
        self.settings.save()
        self.settingsChanged.emit()
        self.cityChanged.emit()
        self.weatherChanged.emit()
        self.favoritesChanged.emit()

    # -------------------------------------------------------------- QML properties
    @Property(str, notify=settingsChanged)
    def language(self) -> str:
        return self._language()

    @Property(str, notify=settingsChanged)
    def themeName(self) -> str:
        return str(self.settings["theme"])

    @Property(str, notify=settingsChanged)
    def accentName(self) -> str:
        return str(self.settings["accent"])

    @Property(bool, notify=settingsChanged)
    def isDay(self) -> bool:
        return self._is_day()

    @Property(bool, notify=settingsChanged)
    def motionEnabled(self) -> bool:
        return bool(self.settings["animations"])

    @Property(str, notify=statusChanged)
    def statusText(self) -> str:
        return self.status

    @Property(str, notify=viewChanged)
    def viewName(self) -> str:
        return self.view

    @Property(str, notify=clockChanged)
    def clockTime(self) -> str:
        return self.clock_time

    @Property(str, notify=clockChanged)
    def clockDate(self) -> str:
        return self.clock_date

    @Property(dict, notify=cityChanged)
    def currentCity(self) -> dict[str, Any]:
        return self._city_dict(self._city())

    @Property(str, notify=cityChanged)
    def providerLabel(self) -> str:
        return "DWD" if self.settings.uses_dwd(self._city()) else "Open-Meteo"

    @Property(dict, notify=weatherChanged)
    def weatherData(self) -> dict[str, Any]:
        return self.weather.get(self.selected_id, {})

    @Property(list, notify=favoritesChanged)
    def favoriteList(self) -> list[dict[str, Any]]:
        result = []
        for city_id in self.favorites:
            city = next((item for item in self.cities if item.id == city_id), None)
            if city is None:
                continue
            entry = self._city_dict(city)
            data = self.weather.get(city_id)
            temperature = data.get("temperature") if data else None
            entry["temperature"] = _round_temp(temperature) if temperature is not None else None
            entry["temperatureText"] = self.formatTemp(temperature)
            entry["icon"] = data.get("icon", "cloudy") if data else "cloudy"
            result.append(entry)
        return result

    @Property(list, notify=favoritesChanged)
    def favoriteIds(self) -> list[str]:
        return list(self.favorites)

    @Property(list, notify=allCitiesChanged)
    def allCities(self) -> list[dict[str, Any]]:
        return [self._city_dict(city) for city in self.cities]

    @Property(list, notify=searchChanged)
    def searchList(self) -> list[dict[str, Any]]:
        return self.search_results

    @Property(dict, notify=radarChanged)
    def radarData(self) -> dict[str, Any]:
        return self.radar or {}

    @Property(int, notify=radarChanged)
    def radarFrame(self) -> int:
        return self.radar_frame

    @Property(bool, notify=radarChanged)
    def radarPlaying(self) -> bool:
        return self._radar_timer.isActive()

    @Property(bool, notify=radarChanged)
    def radarStale(self) -> bool:
        return bool((self.radar or {}).get("stale"))

    @Property(str, notify=radarChanged)
    def radarImageSource(self) -> str:
        stamp = (self.radar or {}).get("fetched_at", 0)
        return f"image://brise/radar/{stamp}/{self.radar_frame}"

    @Property(list, notify=germanyChanged)
    def germanyData(self) -> list[dict[str, Any]]:
        return self.germany

    @Property(str, notify=germanyChanged)
    def germanyMetric(self) -> str:
        return self.germany_metric

    @Property(dict, notify=settingsChanged)
    def settingsMap(self) -> dict[str, Any]:
        return dict(self.settings.values)

    @Property(str, constant=True)
    def appVersion(self) -> str:
        return "2.1.0"

    # ------------------------------------------------------------------- slots
    @Slot(str, result=str)
    def tr(self, key: str) -> str:
        return self._tr(key)

    @Slot(str, str, result=str)
    def conditionText(self, condition: str, icon: str) -> str:
        return i18n.condition(self._language(), condition, icon)

    @Slot(str, result=str)
    def providerName(self, provider: str) -> str:
        return self._tr("German Weather Service (DWD)") if provider == "dwd" else "Open-Meteo"

    @Slot("QVariant", result=str)
    def formatTemp(self, value: Any) -> str:
        if value is None:
            return "–"
        try:
            number = float(value)
        except (TypeError, ValueError):
            return "–"
        fahrenheit = str(self.settings["temp_unit"]).lower() == "f"
        converted = number * 9.0 / 5.0 + 32.0 if fahrenheit else number
        return f"{_round_temp(converted)}°"

    @Slot("QVariant", result=str)
    def formatPrecip(self, value: Any) -> str:
        if value is None:
            return "–"
        try:
            number = float(value)
        except (TypeError, ValueError):
            return "–"
        inches = str(self.settings["precip_unit"]).lower() == "in"
        converted = number / 25.4 if inches else number
        decimals = 2 if inches else 0 if converted >= 10 else 1
        return f"{converted:.{decimals}f} {'in' if inches else 'mm'}"

    @Slot("QVariant", result=str)
    def formatWind(self, value: Any) -> str:
        if value is None:
            return "–"
        try:
            number = float(value)
        except (TypeError, ValueError):
            return "–"
        unit = str(self.settings["wind_unit"]).lower()
        converted = number / 3.6 if unit == "ms" else number * 0.621371 if unit == "mph" else number
        suffix = "m/s" if unit == "ms" else "mph" if unit == "mph" else "km/h"
        return f"{converted:.0f} {suffix}"

    @Slot("QVariant", result=str)
    def formatVisibility(self, value: Any) -> str:
        if value is None:
            return "–"
        try:
            number = float(value)
        except (TypeError, ValueError):
            return "–"
        if number >= 1000:
            return f"{number / 1000:.1f} km"
        return f"{_round_temp(number)} m"

    @Slot("QVariant", result=str)
    def formatDuration(self, value: Any) -> str:
        try:
            minutes = int(float(value or 0))
        except (TypeError, ValueError):
            minutes = 0
        if minutes < 60:
            return f"{minutes} Min."
        return f"{minutes // 60} Std. {minutes % 60} Min."

    @Slot("QVariant", result=str)
    def shortTime(self, value: Any) -> str:
        text = str(value or "")
        return text[11:16] if len(text) >= 16 and text[10] in "T " else ""

    @Slot("QVariant", result=str)
    def shortDate(self, value: Any) -> str:
        text = str(value or "")
        if len(text) < 10:
            return ""
        try:
            return f"{int(text[8:10])}.{int(text[5:7])}."
        except ValueError:
            return ""

    @Slot("QVariant", result=str)
    def longDate(self, value: Any) -> str:
        text = str(value or "")
        if len(text) < 10:
            return ""
        try:
            parsed = datetime.fromisoformat(text[:10])
        except ValueError:
            return ""
        language = self._language()
        return f"{WEEKDAYS[language][parsed.weekday()]}, {parsed.day}. {MONTHS[language][parsed.month - 1]} {parsed.year}"

    @Slot("QVariant", bool, result=str)
    def weekdayName(self, value: Any, short: bool) -> str:
        text = str(value or "")
        if len(text) < 10:
            return ""
        try:
            parsed = datetime.fromisoformat(text[:10])
        except ValueError:
            return ""
        name = WEEKDAYS[self._language()][parsed.weekday()]
        return name[:2] + "." if short else name

    @Slot("QVariant", result=str)
    def cardinal(self, value: Any) -> str:
        try:
            degrees = float(value or 0)
        except (TypeError, ValueError):
            degrees = 0
        names = ["N", "NNO", "NO", "ONO", "O", "OSO", "SO", "SSO", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        return names[int(((degrees % 360) + 11.25) // 22.5) % 16]

    @Slot("QVariant", result=int)
    def beaufort(self, value: Any) -> int:
        try:
            kmh = float(value or 0)
        except (TypeError, ValueError):
            kmh = 0
        limits = [1, 5, 11, 19, 28, 38, 49, 61, 74, 88, 102, 117]
        return next((index for index, limit in enumerate(limits) if kmh < limit), 12)

    @Slot("QVariant", object, result=float)
    def daylightProgress(self, sunrise: Any, sunset: Any) -> float:
        try:
            start = datetime.fromisoformat(str(sunrise)[:19])
            end = datetime.fromisoformat(str(sunset)[:19])
            now = datetime.now(start.tzinfo or None)
            total = (end - start).total_seconds()
            if total <= 0:
                return 0.0
            return max(0.0, min(100.0, (now - start).total_seconds() / total * 100.0))
        except (ValueError, TypeError):
            return 0.0

    @Slot(result=dict)
    def moonInfo(self) -> dict[str, Any]:
        now = datetime.now(timezone.utc)
        age_days = (now - datetime(2000, 1, 6, 18, 14, tzinfo=timezone.utc)).total_seconds() / 86400.0
        phase = (age_days % 29.530588853) / 29.530588853
        illumination = (1.0 - math.cos(2.0 * math.pi * phase)) / 2.0
        waxing = phase < 0.5
        index = min(7, int(phase * 8))
        return {
            "illumination": round(illumination * 100), "waxing": waxing,
            "age": round(age_days % 29.530588853),
            "name": MOON_NAMES[self._language()][index],
            "detail": self._tr("Zunehmend") if waxing else self._tr("Abnehmend"),
        }

    @Slot(str, result=str)
    def alertLabel(self, severity: str) -> str:
        return {"extreme": self._tr("Extrem"), "severe": self._tr("Schwer"),
                "moderate": self._tr("Mäßig"), "minor": self._tr("Leicht")}.get(severity.lower(), self._tr("Hinweis"))

    @Slot("QVariant", result=str)
    def alertExpiry(self, value: Any) -> str:
        text = str(value or "")
        if len(text) < 16:
            return self._tr("aktuell aktiv")
        return f"{self._tr('bis')} {self.shortTime(text)}"

    @Slot(str)
    def setView(self, value: str) -> None:
        if self.view != value:
            self.view = value
            self.viewChanged.emit()
        if value == "radar":
            self.loadRadar()
        if value == "germany":
            self.loadGermany()

    @Slot(str)
    def selectCity(self, city_id: str) -> None:
        if not any(city.id == city_id for city in self.cities):
            return
        self.selected_id = city_id
        model.save_selected_city(city_id)
        self.cityChanged.emit()
        self.favoritesChanged.emit()
        self.weatherChanged.emit()
        self._invalidate_radar()
        if self.view == "radar":
            self.loadRadar()
        if city_id not in self.weather:
            self.loadWeather(False)

    @Slot(str)
    def addFavorite(self, city_id: str) -> None:
        if city_id in self.favorites or not any(city.id == city_id for city in self.cities):
            return
        self.favorites.append(city_id)
        model.save_favorites(self.favorites)
        self.favoritesChanged.emit()
        city = next(item for item in self.cities if item.id == city_id)
        self._prefetch_city_weather(city)

    @Slot(str)
    def removeFavorite(self, city_id: str) -> None:
        if city_id not in self.favorites:
            return
        self.favorites.remove(city_id)
        model.save_favorites(self.favorites)
        self.favoritesChanged.emit()

    @Slot(str)
    def toggleFavorite(self, city_id: str) -> None:
        self.removeFavorite(city_id) if city_id in self.favorites else self.addFavorite(city_id)

    @Slot(str)
    def addCity(self, encoded: str) -> None:
        try:
            city = model.City.from_dict(json.loads(encoded))
        except (ValueError, TypeError):
            return
        if not city.id or any(item.id == city.id for item in self.cities):
            self.selectCity(city.id)
            return
        self.cities.append(city)
        model.save_custom_cities([item for item in self.cities if item.custom])
        self.allCitiesChanged.emit()
        self.selectCity(city.id)

    @Slot(str)
    def search(self, query: str) -> None:
        self.search_generation += 1
        generation = self.search_generation
        self.search_results = []
        self.searchChanged.emit()

        def done(result: Any) -> None:
            if generation != self.search_generation:
                return
            if isinstance(result, Exception):
                self._set_status(self._tr("Suche nicht erreichbar"), True)
                return
            self.search_results = [self._city_dict(city) for city in result]
            self.searchChanged.emit()

        _run_async(lambda: weather.search_places(query, self._language()), done, self)

    def _apply_weather_result(
        self, result: Any, city: model.City, now: Any = None, silent: bool = False,
        settings: model.Settings | None = None, language: str | None = None,
    ) -> None:
        """Convert a fetched bundle into the exact old v1 view model."""
        settings = settings if settings is not None else self.settings
        language = language if language is not None else self._language()
        bundle = weather.as_v1_bundle(result if isinstance(result, dict) else {}, city)
        built = weather_model.build_model(
            bundle,
            self._city_dict(city),
            dict(settings.values),
            language,
            now,
        )
        current = built.get("current") or {}
        built["city_id"] = bundle.get("city_id") or city.id
        built["temperature"] = current.get("temp_c")
        built["icon"] = current.get("icon") or "cloudy"
        self.weather[city.id] = built
        if not silent:
            self._set_status("")
        self.weatherChanged.emit()
        self.favoritesChanged.emit()

    @Slot(bool)
    def loadWeather(self, force: bool) -> None:
        city = self._city()
        generation, epoch, settings, language = self._begin_weather_load(city.id)
        self._set_status(self._tr("Wetter lädt"), True)

        def done(result: Any) -> None:
            if not self._weather_load_current(city.id, generation, epoch):
                return
            if isinstance(result, Exception):
                self._set_status(f"{self._tr('Wetter nicht erreichbar')}: {result}")
                return
            self._apply_weather_result(
                result, city, silent=self.selected_id != city.id,
                settings=settings, language=language,
            )

        _run_async(lambda: weather.fetch_weather(city, settings, force), done, self)

    @Slot()
    def loadRadar(self) -> None:
        city = self._city()
        if not self.settings.uses_dwd(city):
            self._invalidate_radar()
            self._set_status(
                self._tr("Der Regenradar kommt vom DWD und ist nur für Orte in Deutschland verfügbar."),
                True,
            )
            return
        self._radar_timer.stop()
        self.radar_generation += 1
        generation = self.radar_generation

        def done(result: Any) -> None:
            if generation != self.radar_generation or self.selected_id != city.id:
                return
            if isinstance(result, Exception):
                self._set_status(str(result))
                return
            with self._radar_lock:
                self.radar = result
            self.radar_city = city.id
            self.radar_frame = 0
            self.radarChanged.emit()
            self._radar_timer.start()

        if self.radar is not None and self.radar_city == city.id:
            if not self._radar_timer.isActive():
                self._radar_timer.start()
            return
        _run_async(lambda: weather.fetch_radar(city, False), done, self)

    @Slot()
    def toggleRadarPlayback(self) -> None:
        if self._radar_timer.isActive():
            self._radar_timer.stop()
        elif self.radar:
            self._radar_timer.start()
        self.radarChanged.emit()

    @Slot()
    def stopRadarPlayback(self) -> None:
        self._radar_timer.stop()
        self.radarChanged.emit()

    @Slot(bool)
    def setRadarPlaying(self, value: bool) -> None:
        if value and self.radar:
            self._radar_timer.start()
        else:
            self._radar_timer.stop()
        self.radarChanged.emit()

    @Slot(int)
    def setRadarFrame(self, value: int) -> None:
        frames = (self.radar or {}).get("frames", [])
        if not frames:
            return
        self.radar_frame = max(0, min(value, len(frames) - 1))
        self.radarChanged.emit()

    @Slot()
    def loadGermany(self) -> None:
        if self.germany and time.time() - self.germany_fetched_at < 480:
            return
        self.germany_generation += 1
        generation = self.germany_generation

        def done(result: Any) -> None:
            if generation != self.germany_generation:
                return
            if isinstance(result, Exception):
                self._set_status(str(result))
                return
            self.germany = result
            self.germany_fetched_at = time.time()
            self.germanyChanged.emit()

        _run_async(lambda: weather.fetch_germany(model.germany_cities()), done, self)

    @Slot(str)
    def setGermanyMetric(self, metric: str) -> None:
        if metric not in ("temp", "wind", "sun"):
            return
        if self.germany_metric != metric:
            self.germany_metric = metric
            self.germanyChanged.emit()

    @Slot(str, "QVariant")
    def setSetting(self, key: str, value: Any) -> None:
        if key == "city_provider":
            try:
                city_id, provider = str(value).split(":", 1)
            except ValueError:
                return
            if provider not in ("dwd", "open-meteo"):
                return
            overrides = dict(self.settings["city_providers"])
            overrides[city_id] = provider
            self.settings["city_providers"] = overrides
        elif key == "refresh_minutes":
            self.settings["refresh_minutes"] = int(value) if str(value).isdigit() else 10
        elif key in ("animations", "acceleration", "vsync"):
            self.settings[key] = str(value).lower() in ("true", "1", "yes")
        elif key in self.settings.values:
            self.settings[key] = value
        self._apply_refresh_timer()
        self._broadcast_settings()
        if key not in ("theme", "accent", "animations", "acceleration", "vsync"):
            self.loadWeather(True)

    @Slot()
    def resetSettings(self) -> None:
        self.settings = model.Settings()
        self._apply_refresh_timer()
        self._broadcast_settings()
        self._set_status(self._tr("Einstellungen zurückgesetzt."), True)
        self.loadWeather(True)

    @Slot()
    def clearSearch(self) -> None:
        self.search_generation += 1
        self.search_results = []
        self.searchChanged.emit()

    @Slot()
    def closeOverlay(self) -> None:
        self.overlayClosed.emit()

    # ------------------------------------------------------- favorite prefetching
    def _prefetch_city_weather(self, city: model.City, force: bool = False) -> None:
        """Show cached data immediately, then refresh without blocking the UI."""
        if city.id == self.selected_id:
            return
        if city.id in self.weather and not force:
            return
        generation, epoch, settings, language = self._begin_weather_load(city.id)
        if not force:
            cached = weather.cached_weather(city, settings)
            if cached is not None:
                self._apply_weather_result(
                    cached, city, silent=True, settings=settings, language=language,
                )

        def done(result: Any) -> None:
            if not self._weather_load_current(city.id, generation, epoch):
                return
            if not isinstance(result, Exception):
                self._apply_weather_result(
                    result, city, silent=True, settings=settings, language=language,
                )

        _run_async(lambda: weather.fetch_weather(city, settings, force), done, self)

    def _prefetch_favorite_weather(self) -> None:
        for city_id in self.favorites:
            city = next((item for item in self.cities if item.id == city_id), None)
            if city is not None:
                self._prefetch_city_weather(city)

    def _refresh_all_weather(self) -> None:
        self.loadWeather(True)
        for city_id in self.favorites:
            city = next((item for item in self.cities if item.id == city_id), None)
            if city is not None and city.id != self.selected_id:
                self._prefetch_city_weather(city, True)

    # ------------------------------------------------------------- initialization
    def initialize(self) -> None:
        self._set_status("")
        if os.environ.get("BRISE_SMOKE_V1"):
            self.selected_id = "berlin"
            self.settings.values["theme"] = "night"
            self.cityChanged.emit()
            self.settingsChanged.emit()
            city = self._city()
            cached = Path.home() / ".cache" / "de.brise.wetter" / "weather" / f"{city.id}.json"
            try:
                bundle = json.loads(cached.read_text(encoding="utf-8"))
                observed = datetime(2026, 11, 28, 23, 17,
                                    tzinfo=timezone(timedelta(hours=1)))
                bundle["fetched_at"] = 1795623760
                self.smoke_now = observed
                self._tick_timer.stop()
                self._update_clock()
                self._apply_weather_result(bundle, city, observed)
                return
            except (OSError, ValueError) as error:
                self._set_status(f"{self._tr('Wetter nicht erreichbar')}: {error}")
        self.loadWeather(False)
        self._prefetch_favorite_weather()


def place_window(window: Any) -> None:
    screens = QGuiApplication.screens()
    if not screens:
        return
    wanted = os.environ.get("BRISE_MONITOR")
    target = next((screen for screen in screens if screen.name() == wanted), None) if wanted else None
    if target is None:
        cursor = QCursor.pos()
        target = next((screen for screen in screens if screen.geometry().contains(cursor)), None)
    if target is None:
        target = QGuiApplication.primaryScreen() or screens[0]
    try:
        window.setScreen(target)
    except Exception:
        pass
    area = target.availableGeometry()
    width = min(1440, max(640, area.width() - 48))
    height = min(900, max(480, area.height() - 80))
    window.setWidth(width)
    window.setHeight(height)
    window.setX(area.x() + (area.width() - width) // 2)
    window.setY(area.y() + (area.height() - height) // 2)


def main() -> int:
    smoke = "--smoke" in sys.argv
    if smoke:
        os.environ["QT_QPA_PLATFORM"] = "offscreen"
    elif os.environ.get("XDG_SESSION_TYPE") == "wayland" or os.environ.get("WAYLAND_DISPLAY"):
        os.environ.setdefault("QT_QPA_PLATFORM", "wayland")
    # Keep fractional scaling exact on X11/Wayland instead of rounding 1.25/1.5
    # to whole numbers. Must be set before QGuiApplication is constructed.
    os.environ.setdefault("QT_ENABLE_HIGHDPI_SCALING", "1")
    os.environ.setdefault("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
    if hasattr(QGuiApplication, "setHighDpiScaleFactorRoundingPolicy"):
        QGuiApplication.setHighDpiScaleFactorRoundingPolicy(
            Qt.HighDpiScaleFactorRoundingPolicy.PassThrough
        )
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Brise")
    app.setOrganizationName("brise")
    if hasattr(app, "setDesktopFileName"):
        app.setDesktopFileName("brise")
    font_dir = ROOT / "assets" / "fonts"
    for font in sorted(font_dir.glob("*")):
        QFontDatabase.addApplicationFont(font.as_posix())

    # Qt's distance-field text renderer looks soft on fractional DPI scales.
    # Native rendering uses the platform font engine (FreeType/fontconfig on
    # Linux) and keeps small labels crisp. Set globally before QML is loaded.
    if hasattr(QQuickWindow, "setTextRenderType"):
        QQuickWindow.setTextRenderType(QQuickWindow.TextRenderType.NativeTextRendering)

    controller = Controller()
    engine = QQmlApplicationEngine()
    engine.addImageProvider("brise", RadarImageProvider(controller))

    def object_created(obj: QObject, _url: Any) -> None:
        if smoke:
            if hasattr(obj, "setWidth"):
                obj.setWidth(int(os.environ.get("BRISE_SMOKE_WIDTH", "1440")))
                obj.setHeight(int(os.environ.get("BRISE_SMOKE_HEIGHT", "900")))
            return
        if hasattr(obj, "setScreen") and hasattr(obj, "setWidth"):
            place_window(obj)

    engine.objectCreated.connect(object_created)
    engine.warnings.connect(lambda errors: [print(f"QML: {error.toString()}", file=sys.stderr) for error in errors])
    engine.rootContext().setContextProperty("brise", controller)
    qml_path = ROOT / "qml" / "main.qml"
    engine.load(qml_path.as_posix())
    if not engine.rootObjects():
        print(f"Could not load {qml_path}", file=sys.stderr)
        return 1
    controller.initialize()
    if smoke and os.environ.get("BRISE_SMOKE_VIEW"):
        controller.setView(os.environ["BRISE_SMOKE_VIEW"])
    if smoke:
        def capture() -> None:
            root = engine.rootObjects()[0]
            target = os.environ.get("BRISE_SMOKE_IMAGE", "/tmp/opencode/brise-smoke.png")
            image = root.grabWindow()
            image.save(target)
            print(f"Smoke image: {target} ({image.width()}x{image.height()})")
            app.quit()

        QTimer.singleShot(int(os.environ.get("BRISE_SMOKE_MS", "2500")), capture)
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
