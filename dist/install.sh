#!/usr/bin/env bash
# Install the native Brise client into a prefix (default: ~/.local).
# Usage: ./install.sh [PREFIX]
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
prefix="${1:-${PREFIX:-$HOME/.local}}"
bin="$prefix/bin"
apps="$prefix/share/applications"
icons="$prefix/share/icons/hicolor"
appdata="$prefix/share/brise/src-qt"

if [ -d "$here/../src-qt" ]; then
  source_dir="$here/../src-qt"
elif [ -d "$here/src-qt" ]; then
  source_dir="$here/src-qt"
else
  echo "Brise application sources not found." >&2
  exit 1
fi

mkdir -p "$bin" "$apps" "$appdata" \
  "$icons/128x128/apps" "$icons/256x256/apps" \
  "$icons/512x512/apps" "$icons/scalable/apps"

cp -R "$source_dir/." "$appdata/"
find "$appdata" -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true

if [ -d "$here/brise-runtime" ]; then
  rm -rf "$prefix/lib/brise"
  mkdir -p "$prefix/lib"
  cp -R "$here/brise-runtime" "$prefix/lib/brise"
  install -m 0755 "$here/brise-native" "$bin/brise"
elif [ -x "$here/brise-native" ]; then
  install -m 0755 "$here/brise-native" "$bin/brise"
else
  install -m 0755 "$here/brise" "$bin/brise"
fi
install -m 0755 "$here/brise-launch" "$bin/brise-launch"
install -m 0644 "$here/brise.desktop" "$apps/brise.desktop"
rm -f "$apps/brise-v2.desktop" "$bin/libbrise-vblank.so"

install -m 0644 "$here/icons/128x128.png" "$icons/128x128/apps/brise.png" 2>/dev/null || true
install -m 0644 "$here/icons/128x128@2x.png" "$icons/256x256/apps/brise.png" 2>/dev/null || true
install -m 0644 "$here/icons/512x512.png" "$icons/512x512/apps/brise.png" 2>/dev/null || true
install -m 0644 "$here/icons/brise.svg" "$icons/scalable/apps/brise.svg" 2>/dev/null || true

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$apps" >/dev/null 2>&1 || true
fi

echo "Brise installiert nach $prefix"
echo "Start: $bin/brise-launch"
