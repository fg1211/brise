# Brise 2.0.0

Brise 2 is a native Linux weather application written entirely in Rust. Its user interface uses GTK 4 and libadwaita; there is no embedded web view, no HTML, no JavaScript and no Electron.

## Features

- Native GTK 4 / libadwaita window with Wayland support
- Weather from DWD/Bright Sky for places in Germany and Open-Meteo worldwide
- No API key, no account and no tracking
- Worldwide place search and persistent favourites
- Current conditions, hourly and daily forecast, weather alerts
- Radar animation for places in Germany
- German, English and Dutch interface
- System, light and dark themes; Celsius/Fahrenheit units
- Local cache for offline use and configurable refresh interval

Brise 1.1.0 remains available as the previous Tauri/WebKit version. Version 2 is a separate release line.

## Requirements

- Rust 1.82 or newer
- GTK 4.24 or newer
- libadwaita 1.10 or newer
- pkg-config

## Build

```sh
cd src-gtk
cargo build --release --locked
./target/release/brise
```

## Files

Settings, favourites, custom places and cached weather are stored in `~/.config/brise/v2/`.

## Licence

MIT
