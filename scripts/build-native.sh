#!/usr/bin/env bash
# Build a standalone native Brise executable from the Qt Quick sources.
# No app window is opened during the build.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
venv="${BRISE_BUILD_VENV:-/tmp/opencode/brise-build-venv}"
dist="$root/dist"
build="$(mktemp -d "${TMPDIR:-/tmp/opencode}/brise-build.XXXXXX")"
trap 'rm -rf "$build"' EXIT

if [ ! -x "$venv/bin/pyinstaller" ]; then
  python3 -m venv --system-site-packages "$venv"
  "$venv/bin/pip" install -q pyinstaller
fi

(
  cd "$root/src-qt"
  "$venv/bin/pyinstaller" \
    --noconfirm --clean --onefile \
    --distpath "$build/dist" \
    --workpath "$build/work" \
    --specpath "$build" \
    --name brise-native \
    --add-data "$root/src-qt/qml:qml" \
    --add-data "$root/src-qt/assets:assets" \
    brise_app.py
)

install -m 0755 "$build/dist/brise-native" "$dist/brise-native"
echo "$dist/brise-native"
