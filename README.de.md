<div align="center">

<img src="ui/assets/logo.svg" alt="Brise" width="96">

# Brise

**Wetter, wo du bist — mit echten, kostenlosen Daten.**

Eine native Wetter-App für den Linux-Desktop. Kein API-Key, kein Konto, kein Tracking und keine erfundenen Funktionen.

[🇬🇧 English version](README.md)

![Linux](https://img.shields.io/badge/Linux-x86__64-7d7d7d?style=flat-square&logo=linux&logoColor=white)
![Wayland](https://img.shields.io/badge/Wayland-optimiert-7d7d7d?style=flat-square)
![Qt](https://img.shields.io/badge/Qt-Quick-41cd52?style=flat-square&logo=qt&logoColor=white)
![Lizenz](https://img.shields.io/badge/Lizenz-MIT-4c9118?style=flat-square)

</div>

## Über Brise

Brise zeigt Beobachtungen und Vorhersagen des **Deutschen Wetterdienstes** über die offene Bright-Sky-Schnittstelle – und Wetter für den Rest der Welt von der kostenlosen **Open-Meteo**-API. Für Deutschland kannst du die Quelle selbst wählen. Die Oberfläche ist eine native Qt-Quick-App und sieht der alten Brise-Version 1.1.0 zum Verwechseln ähnlich.

Die Ortsuche ist **weltweit**: Sie findet Städte, Gemeinden und Stadtteile in allen Ländern über die kostenlose Open-Meteo-Geocoding-API – ohne API-Key und ohne Konto. Gefundene Orte werden dauerhaft gespeichert und lassen sich als Favoriten anlegen. Die Oberfläche spricht Deutsch, Englisch und Niederländisch – unabhängig vom Wetter-Land.

## Funktionen

- **Aktuelles Wetter** für jeden Ort: Temperatur, Gefühlt wie, Wind, Niederschlag, Luftfeuchte, Luftdruck und Sichtweite.
- **Stunden- und Tagesvorhersage** mit echten Messwerten und übersichtlichen Diagrammen.
- **Sonne & Mond**: Sonnenstand, Tageslicht und eine grafische Mondphase mit Beleuchtungsgrad; nachts mit Sternenhimmel.
- **Amtliche Warnungen** mit Gültigkeitszeitraum, Schweregrad und Handlungshinweisen (DWD, Deutschland).
- **Regenradar** mit 31 animierten DWD-Radarbildern, Zeitsteuerung und 90-Minuten-Prognose (Deutschland mit DWD).
- **Deutschlandkarte** mit Städtevergleich, Ranking und echten Bundesländergrenzen.
- **Suche & Favoriten**, persistente Einstellungen, Einheiten, fünf Farbwelten (*Mitternacht*, *Tageslicht*, *Abendrot*, *Ozean*, *Nordwald*) und sechs Akzentfarben.
- **Native Oberfläche**: flüssiges Scrollen und ruhige Animationen ohne WebView oder Electron.
- **Grafik-Schalter**: Animationen, Hardwarebeschleunigung und VSync lassen sich in den Einstellungen umschalten.
- **Offline-Fallback**: zuletzt geladene Daten bleiben mit klar gekennzeichnetem Cache-Status nutzbar.
- **Skaliert mit der Arbeitsfläche**: auch als kleines, geteiltes Fenster auf Hyprland bleibt die Oberfläche übersichtlich.
- **Wayland-optimiert**: eigene Fensterdekoration und ein Launcher für Hyprland.

## Installation

### Schnell und ohne sudo

Das Repository enthält ein vorgebautes Linux-Paket in `dist/`:

```bash
git clone https://github.com/fg1211/brise.git
cd brise
dist/install.sh                 # nach ~/.local
```

Das installiert `brise`, `brise-launch`, die Desktop-Datei und die Icons. Danach erscheint Brise **einmal** im Anwendungsmenü und ist direkt startbar:

```bash
brise-launch
```

### Weitere Installationsziele

```bash
dist/install.sh /usr/local             # systemweit (root nötig)
PREFIX=/opt/brise dist/install.sh      # eigener Pfad
```

### Portable Variante

```bash
mkdir brise
tar -xzf dist/brise-2.1.0-x86_64.tar.gz -C brise
cd brise && ./install.sh
```

### Arch Linux

Ein Paketrezept für die neue Version liegt unter [`aur-v2/PKGBUILD`](aur-v2/PKGBUILD). Es ist lokal vorbereitet und noch nicht in den AUR hochgeladen.

### Aus dem Quellcode

Voraussetzungen: Linux x86_64, Python 3 und PySide6 mit Qt Quick.

```bash
python3 src-qt/brise_app.py
```

Wer eine einzelne ausführbare Datei ohne Python-Startskript möchte, baut sie mit `scripts/build-native.sh`. Das Ergebnis liegt als `dist/brise-native` bereit; `dist/install.sh` installiert diese Binary automatisch, wenn sie vorhanden ist.

Für eine geteilte Arbeitsfläche auf dem Monitor unter dem Mauszeiger stattdessen `dist/brise-launch` verwenden.

## Bedienung

| Taste | Aktion |
| --- | --- |
| `Strg` + `K` | Suche nach Orten und Befehlen öffnen |
| `Strg` + `,` | Einstellungen öffnen |
| `Strg` + `R` | Wetterdaten neu laden |
| `1` / `2` / `3` | Wetter / Radar / Deutschlandkarte |
| `Esc` | Dialog schließen |

In den Einstellungen wählst du die Standardregion, die Sprache der Oberfläche (Deutsch, Englisch oder Niederländisch) und – für Deutschland – ob das Wetter von DWD oder Open-Meteo kommt. Alle anderen Länder nutzen Open-Meteo. Radar und amtliche Warnungen bleiben DWD-only. Die Suche umfasst immer die ganze Welt.

In der Suche lässt sich jeder Ort der Welt eingeben – auch Orte, die nicht in der mitgelieferten Städteauswahl sind. Mit dem Stern neben einem Treffer wird er dauerhaft zu den Favoriten hinzugefügt.

## Monitor-Verhalten auf Hyprland

`brise-launch` registriert vor dem Start eine Fensterregel, die das Fenster **geteilt (`tile=true`) auf dem Monitor unter dem Mauszeiger** öffnet. Die genaue Position innerhalb des Layouts bestimmt Hyprland. Ein Monitor kann auch ausdrücklich vorgegeben werden:

```bash
BRISE_MONITOR=DP-1 brise-launch
```

Die App selbst übernimmt die Auswahl, wenn kein Compositor die Platzierung steuert.

## Projektstruktur

```text
.
├── dist/                   # Launcher, Desktop-Datei, Installer, Paket
├── src-qt/                 # nativer Qt-Quick-Client
│   ├── brise_app.py        # Controller und Einstiegspunkt
│   ├── brise_model.py      # Einstellungen und Orte
│   ├── brise_weather.py    # DWD/Bright Sky und Open-Meteo
│   ├── brise_i18n.py       # Deutsch, Englisch, Niederländisch
│   ├── qml/                # Oberfläche
│   └── assets/             # Icons, Art, Schriften
├── ui/                     # Referenz-Layout der Version 1.1.0
└── aur-v2/PKGBUILD         # lokales AUR-Rezept für 2.1.0
```

## Datenquellen & Danksagungen

- **Deutscher Wetterdienst (DWD)** — Open Data, vermittelt über [Bright Sky](https://api.brightsky.dev/) (keine Registrierung nötig).
- **Open-Meteo** — kostenlose Wettervorhersagen ohne API-Key und Konto, für Deutschland (optional) und alle anderen Länder.
- **Open-Meteo Geocoding** mit **GeoNames** — Namensauflösung für Orte in allen Ländern.
- **Natural Earth** — Geodaten für die Deutschlandkarte (gemeinfrei).
- **Inter** und **Space Grotesk** — Schriften unter SIL Open Font License.

Brise ist ein unabhängiges Projekt und ist **nicht** mit dem Deutschen Wetterdienst verbunden. Details zu Lizenzen und Namensnennungen stehen in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Mitmachen

Issues und Pull Requests sind willkommen. Die native Oberfläche liegt in `src-qt/qml/`; die Wetterlogik in `src-qt/brise_weather.py`. Vor dem Installieren genügt `python3 -m py_compile src-qt/*.py` und `qmllint src-qt/qml/*.qml`.

## Lizenz

Brise steht unter der [MIT-Lizenz](LICENSE).
