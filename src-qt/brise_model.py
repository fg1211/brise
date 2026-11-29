"""Persistent models and built-in place data for the native Brise client."""

from __future__ import annotations

import json
import math
import os
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any, Iterable


def config_dir() -> Path:
    base = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    directory = base / "brise" / "v2"
    directory.mkdir(parents=True, exist_ok=True)
    return directory


def _load_json(name: str, default: Any) -> Any:
    path = config_dir() / name
    try:
        with path.open(encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return default


def _save_json(name: str, value: Any) -> None:
    path = config_dir() / name
    tmp = path.with_suffix(".json.tmp")
    try:
        with tmp.open("w", encoding="utf-8") as handle:
            json.dump(value, handle, ensure_ascii=False, indent=2)
        os.replace(tmp, path)
    except OSError:
        pass


@dataclass
class City:
    id: str
    name: str
    state: str
    lat: float
    lon: float
    country: str = "DE"
    custom: bool = False

    @classmethod
    def from_dict(cls, data: dict[str, Any]) -> "City":
        return cls(
            id=str(data.get("id", "")),
            name=str(data.get("name", "")),
            state=str(data.get("state", "")),
            lat=float(data.get("lat", 0) or 0),
            lon=float(data.get("lon", 0) or 0),
            country=str(data.get("country", "DE") or "DE").upper(),
            custom=bool(data.get("custom", False)),
        )

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)


_BUILTIN = [
    ("berlin", "Berlin", "Berlin", 52.52, 13.405),
    ("hamburg", "Hamburg", "Hamburg", 53.5511, 9.9937),
    ("muenchen", "München", "Bayern", 48.1351, 11.582),
    ("koeln", "Köln", "Nordrhein-Westfalen", 50.9375, 6.9603),
    ("frankfurt", "Frankfurt", "Hessen", 50.1109, 8.6821),
    ("stuttgart", "Stuttgart", "Baden-Württemberg", 48.7758, 9.1829),
    ("duesseldorf", "Düsseldorf", "Nordrhein-Westfalen", 51.2277, 6.7735),
    ("leipzig", "Leipzig", "Sachsen", 51.3397, 12.3731),
    ("dortmund", "Dortmund", "Nordrhein-Westfalen", 51.5136, 7.4653),
    ("bremen", "Bremen", "Bremen", 53.0793, 8.8017),
    ("dresden", "Dresden", "Sachsen", 51.0504, 13.7373),
    ("hannover", "Hannover", "Niedersachsen", 52.3759, 9.732),
    ("nuernberg", "Nürnberg", "Bayern", 49.4521, 11.0767),
    ("rostock", "Rostock", "Mecklenburg-Vorpommern", 54.0924, 12.0991),
    ("kiel", "Kiel", "Schleswig-Holstein", 54.3233, 10.1228),
    ("magdeburg", "Magdeburg", "Sachsen-Anhalt", 52.1205, 11.6276),
    ("erfurt", "Erfurt", "Thüringen", 50.9848, 11.0299),
    ("saarbruecken", "Saarbrücken", "Saarland", 49.2402, 6.9969),
    ("freiburg", "Freiburg", "Baden-Württemberg", 47.999, 7.8421),
    ("mainz", "Mainz", "Rheinland-Pfalz", 49.9929, 8.2473),
    ("muenster", "Münster", "Nordrhein-Westfalen", 51.9607, 7.6261),
    ("essen", "Essen", "Nordrhein-Westfalen", 51.4556, 7.0116),
    ("duisburg", "Duisburg", "Nordrhein-Westfalen", 51.4344, 6.7623),
    ("bochum", "Bochum", "Nordrhein-Westfalen", 51.4818, 7.2162),
    ("wuppertal", "Wuppertal", "Nordrhein-Westfalen", 51.2562, 7.1508),
    ("bielefeld", "Bielefeld", "Nordrhein-Westfalen", 52.0302, 8.5325),
    ("bonn", "Bonn", "Nordrhein-Westfalen", 50.7374, 7.0982),
    ("mannheim", "Mannheim", "Baden-Württemberg", 49.4875, 8.466),
    ("karlsruhe", "Karlsruhe", "Baden-Württemberg", 49.0069, 8.4037),
    ("augsburg", "Augsburg", "Bayern", 48.3705, 10.8978),
    ("wiesbaden", "Wiesbaden", "Hessen", 50.0782, 8.2398),
    ("moenchengladbach", "Mönchengladbach", "Nordrhein-Westfalen", 51.1805, 6.4428),
    ("gelsenkirchen", "Gelsenkirchen", "Nordrhein-Westfalen", 51.5177, 7.0857),
    ("aachen", "Aachen", "Nordrhein-Westfalen", 50.7753, 6.0839),
    ("braunschweig", "Braunschweig", "Niedersachsen", 52.2689, 10.5268),
    ("chemnitz", "Chemnitz", "Sachsen", 50.8278, 12.9214),
    ("halle", "Halle (Saale)", "Sachsen-Anhalt", 51.4969, 11.9688),
    ("krefeld", "Krefeld", "Nordrhein-Westfalen", 51.3388, 6.5853),
    ("luebeck", "Lübeck", "Schleswig-Holstein", 53.8655, 10.6866),
    ("oberhausen", "Oberhausen", "Nordrhein-Westfalen", 51.4963, 6.8516),
    ("kassel", "Kassel", "Hessen", 51.3127, 9.4797),
    ("hagen", "Hagen", "Nordrhein-Westfalen", 51.3671, 7.4633),
    ("potsdam", "Potsdam", "Brandenburg", 52.3906, 13.0645),
    ("hamm", "Hamm", "Nordrhein-Westfalen", 51.6739, 7.815),
    ("ludwigshafen", "Ludwigshafen", "Rheinland-Pfalz", 49.4774, 8.4452),
    ("oldenburg", "Oldenburg", "Niedersachsen", 53.1435, 8.2146),
    ("osnabrueck", "Osnabrück", "Niedersachsen", 52.2799, 8.0472),
    ("leverkusen", "Leverkusen", "Nordrhein-Westfalen", 51.0459, 7.0192),
    ("heidelberg", "Heidelberg", "Baden-Württemberg", 49.3988, 8.6724),
    ("darmstadt", "Darmstadt", "Hessen", 49.8728, 8.6512),
    ("regensburg", "Regensburg", "Bayern", 49.0134, 12.1016),
    ("wuerzburg", "Würzburg", "Bayern", 49.7913, 9.9534),
    ("ulm", "Ulm", "Baden-Württemberg", 48.4011, 9.9876),
    ("heilbronn", "Heilbronn", "Baden-Württemberg", 49.1427, 9.2109),
    ("pforzheim", "Pforzheim", "Baden-Württemberg", 48.8922, 8.6946),
    ("wolfsburg", "Wolfsburg", "Niedersachsen", 52.4227, 10.7865),
    ("goettingen", "Göttingen", "Niedersachsen", 51.5413, 9.9158),
    ("reutlingen", "Reutlingen", "Baden-Württemberg", 48.4919, 9.2043),
    ("koblenz", "Koblenz", "Rheinland-Pfalz", 50.3569, 7.589),
    ("flensburg", "Flensburg", "Schleswig-Holstein", 54.7937, 9.4469),
    ("trier", "Trier", "Rheinland-Pfalz", 49.75, 6.6333),
    ("jena", "Jena", "Thüringen", 50.9271, 11.5892),
    ("cottbus", "Cottbus", "Brandenburg", 51.7563, 14.3329),
    ("schwerin", "Schwerin", "Mecklenburg-Vorpommern", 53.6355, 11.4012),
    ("goerlitz", "Görlitz", "Sachsen", 51.1526, 14.9885),
    ("konstanz", "Konstanz", "Baden-Württemberg", 47.6779, 9.1732),
    ("garmisch", "Garmisch-Partenkirchen", "Bayern", 47.4917, 11.0955),
    ("westerland", "Sylt (Westerland)", "Schleswig-Holstein", 54.9079, 8.3033),
    ("berchtesgaden", "Berchtesgaden", "Bayern", 47.6325, 13.001),
    ("norderney", "Norderney", "Niedersachsen", 53.7086, 7.1544),
    ("zugspitze", "Zugspitze", "Bayern", 47.4211, 10.9853),
]


def builtin_cities() -> list[City]:
    return [City(id, name, state, lat, lon) for id, name, state, lat, lon in _BUILTIN]


def germany_cities() -> list[City]:
    wanted = set(GERMANY_CITY_IDS)
    return [city for city in builtin_cities() if city.id in wanted]


DEFAULT_SETTINGS = {
    "theme": "system",
    "accent": "mint",
    "language": "de",
    "country": "DE",
    "provider": "dwd",
    "temp_unit": "c",
    "wind_unit": "kmh",
    "precip_unit": "mm",
    "refresh_minutes": 10,
    "animations": True,
    "acceleration": True,
    "vsync": True,
    "city_providers": {},
}

GERMANY_CITY_IDS = [
    "berlin", "hamburg", "muenchen", "koeln", "frankfurt", "stuttgart",
    "duesseldorf", "leipzig", "dortmund", "bremen", "dresden", "hannover",
    "nuernberg", "rostock", "kiel", "magdeburg", "erfurt", "saarbruecken",
    "freiburg", "mainz", "muenster",
]


class Settings:
    def __init__(self, values: dict[str, Any] | None = None) -> None:
        self.values = dict(DEFAULT_SETTINGS)
        if isinstance(values, dict):
            for key in DEFAULT_SETTINGS:
                if key in values:
                    self.values[key] = values[key]
        self._normalize()

    @classmethod
    def load(cls) -> "Settings":
        values = _load_json("settings.json", {})
        legacy_theme = str(values.get("theme", "")).lower()
        if legacy_theme == "light":
            values["theme"] = "day"
        elif legacy_theme == "dark":
            values["theme"] = "night"
        return cls(values)

    def _normalize(self) -> None:
        if self.values.get("theme") not in ("system", "night", "day", "dusk", "ocean", "forest"):
            self.values["theme"] = "system"
        if self.values.get("accent") not in ("mint", "sky", "violet", "amber", "coral", "slate"):
            self.values["accent"] = "mint"
        if self.values.get("language") not in ("de", "en", "nl"):
            self.values["language"] = "de"
        country = str(self.values.get("country", "DE")).strip().upper()
        self.values["country"] = country if country == "ALL" or (len(country) == 2 and country.isalpha()) else "DE"
        if self.values.get("temp_unit") not in ("c", "f"):
            self.values["temp_unit"] = "c"
        if self.values.get("wind_unit") not in ("kmh", "ms", "mph"):
            self.values["wind_unit"] = "kmh"
        if self.values.get("precip_unit") not in ("mm", "in"):
            self.values["precip_unit"] = "mm"
        try:
            minutes = int(self.values.get("refresh_minutes", 10))
        except (TypeError, ValueError):
            minutes = 10
        self.values["refresh_minutes"] = minutes if minutes in (0, 5, 10, 15, 30) else 10
        for key in ("animations", "acceleration", "vsync"):
            self.values[key] = bool(self.values.get(key, True))
        provider = str(self.values.get("provider", "dwd")).lower()
        if provider not in ("dwd", "open-meteo"):
            provider = "dwd"
        if self.values["country"] == "DE":
            self.values["provider"] = provider
        else:
            self.values["provider"] = "open-meteo"
        overrides = self.values.get("city_providers")
        if isinstance(overrides, dict):
            self.values["city_providers"] = {
                str(key): "dwd" if str(value).lower() == "dwd" else "open-meteo"
                for key, value in overrides.items()
            }
        else:
            self.values["city_providers"] = {}

    def save(self) -> None:
        _save_json("settings.json", self.values)

    def uses_dwd(self, city: City) -> bool:
        override = self.values["city_providers"].get(city.id)
        provider = override or self.values["provider"]
        return city.country.upper() == "DE" and provider == "dwd"

    def __getitem__(self, key: str) -> Any:
        return self.values[key]

    def __setitem__(self, key: str, value: Any) -> None:
        self.values[key] = value
        self._normalize()


DEFAULT_FAVORITES = ["berlin", "hamburg", "muenchen", "koeln"]


def load_favorites() -> list[str]:
    data = _load_json("favorites.json", None)
    if not isinstance(data, list):
        return list(DEFAULT_FAVORITES)
    known = {city.id for city in builtin_cities()}
    known.update(str(item.get("id", "")) for item in _load_json("cities.json", [])
                 if isinstance(item, dict))
    return list(dict.fromkeys(str(item) for item in data
                              if isinstance(item, str) and item in known))


def save_favorites(ids: Iterable[str]) -> None:
    _save_json("favorites.json", list(ids))


def load_custom_cities() -> list[City]:
    data = _load_json("cities.json", [])
    if not isinstance(data, list):
        return []
    cities: list[City] = []
    for raw in data:
        if not isinstance(raw, dict):
            continue
        try:
            city = City.from_dict(raw)
        except (TypeError, ValueError):
            continue
        if (
            city.id.startswith("ort-")
            and city.name.strip()
            and math.isfinite(city.lat)
            and math.isfinite(city.lon)
            and -90 <= city.lat <= 90
            and -180 <= city.lon <= 180
            and len(city.country) == 2
        ):
            city.custom = True
            cities.append(city)
    return cities


def save_custom_cities(cities: Iterable[City]) -> None:
    _save_json("cities.json", [city.to_dict() for city in cities])


def load_selected_city() -> str:
    return str(_load_json("city.json", "") or "")


def save_selected_city(city_id: str) -> None:
    _save_json("city.json", city_id)
