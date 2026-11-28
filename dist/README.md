<div align="center">

<img src="https://raw.githubusercontent.com/fg1211/brise/main/ui/assets/logo.svg" alt="Brise" width="96">

# Brise

**Weather wherever you are — with real, free data.**

A native Qt Quick weather app for Linux. No API key, no account, no tracking and no made-up features. The interface matches Brise 1.1.0; it is not a web view or Electron app.

[🇩🇪 Deutsche Fassung](https://github.com/fg1211/brise/blob/main/README.de.md)

</div>

## About Brise

Brise shows observations and forecasts from the **German Weather Service (DWD)** via the open Bright Sky API, and weather for the rest of the world from the free **Open-Meteo** API. For Germany you can choose your provider yourself. The interface is native Qt Quick with custom window decorations.

Place search is **worldwide** via the free Open-Meteo geocoding API — no API key, no account. Found places are saved permanently and can be added to favourites. The interface speaks German, English and Dutch — independently of the country you are looking at.

## Features

- Current weather for any place: temperature, feels like, wind, precipitation, humidity, pressure and visibility.
- Hourly and daily forecasts with real measurements and clear charts.
- Sun & moon, official DWD warnings, animated rain radar and a map of Germany with city rankings.
- Search & favourites, persistent settings, units, five colour themes and six accent colours.
- Smooth native scrolling and calm animations — with no WebKit layer.
- Offline fallback with a clearly marked cache status.
- Wayland-tuned launcher that opens the window tiled on the monitor under the pointer.

## Installation

```bash
./install.sh                  # installs into ~/.local
./install.sh /usr/local       # system-wide (needs root)
```

This installs a single launcher entry named **Brise**: `brise`, `brise-launch`, `brise.desktop`, icons and the Qt Quick application data. Start it with `brise-launch`.

If `brise-native` is present in this directory, the installer uses that standalone executable instead of the Python entry script. Build it from the repository with `scripts/build-native.sh`.

## Usage

| Key | Action |
| --- | --- |
| `Ctrl` + `K` | Open place search |
| `Ctrl` + `,` | Open settings |
| `Ctrl` + `R` | Reload weather data |
| `1` / `2` / `3` | Weather / radar / map of Germany |
| `Esc` | Close dialog |

For Germany, settings let you choose DWD or Open-Meteo per city. Other countries always use Open-Meteo. Radar and official warnings remain DWD-only. Search always covers the whole world.

## Monitor behaviour on Hyprland

`brise-launch` registers a window rule before starting, so the window opens **tiled on the monitor under the mouse pointer**. Hyprland decides the exact position in your layout. You can force a monitor:

```bash
BRISE_MONITOR=DP-1 brise-launch
```

## Data sources & credits

- **German Weather Service (DWD)** — open data via [Bright Sky](https://api.brightsky.dev/), no registration required.
- **Open-Meteo** and **Open-Meteo Geocoding** with GeoNames — free weather and place lookup.
- **Natural Earth** — map data for Germany (public domain).
- **Inter** and **Space Grotesk** — fonts under the SIL Open Font License.

Brise is an independent project and is not affiliated with the German Weather Service. License details are in [THIRD_PARTY_NOTICES.md](https://github.com/fg1211/brise/blob/main/THIRD_PARTY_NOTICES.md).
