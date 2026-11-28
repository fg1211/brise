#!/usr/bin/env bash
# Build the native Brise client as a PyInstaller directory bundle.
# A directory bundle starts immediately; a onefile bundle would unpack 300 MB
# into /tmp on every launch, which is what made opening the app feel slow.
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
    --noconfirm --clean --onedir \
    --distpath "$build/dist" \
    --workpath "$build/work" \
    --specpath "$build" \
    --name brise-native \
    --add-data "$root/src-qt/qml:qml" \
    --add-data "$root/src-qt/assets:assets" \
    brise_app.py
)

rm -rf "$dist/brise-runtime"
cp -R "$build/dist/brise-native" "$dist/brise-runtime"

cat > "$dist/brise-native" <<'WRAPPER'
#!/usr/bin/env bash
# Launch the prebuilt directory bundle without unpacking it first.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -x "$here/brise-runtime/brise-native" ]; then
  exec "$here/brise-runtime/brise-native" "$@"
elif [ -x "$here/../lib/brise/brise-native" ]; then
  exec "$here/../lib/brise/brise-native" "$@"
fi
echo "Brise runtime not found." >&2
exit 1
WRAPPER
chmod 0755 "$dist/brise-native"
echo "$dist/brise-native"
